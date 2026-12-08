#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// One shader draws the screen frame and every panel body. They share the same
// SDF union (smooth minimum) so a panel melts out of the frame and snaps free.
// renderMode: 0 = full, 1 = panel bodies only, 2 = border + melt connectors
// on top. The QML scene graph places panel content between modes 1 and 2.
// std140: frame/body fills are vec4, bodies are (x,y,w,h), metas are
// (radius, link, k, alpha) in logical pixels.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    float frameThickness;
    float frameRounding;
    float renderMode;
    vec4 frameFill;
    vec4 bodyFill;
    vec4 edgeFill;      // specular line on the inner edge of the frame
    vec4 b0;
    vec4 b1;
    vec4 b2;
    vec4 b3;
    vec4 m0;
    vec4 m1;
    vec4 m2;
    vec4 m3;
};

// Signed distance to a rounded rectangle. Negative inside.
float sdRoundBox(vec2 p, vec2 halfSize, float radius) {
    float r = clamp(radius, 0.0, min(halfSize.x, halfSize.y));
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Polynomial smooth union: the "gooey" neck.
float smin(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

float bodyDist(vec4 box, vec4 meta, vec2 p) {
    if (box.z <= 0.5 || box.w <= 0.5 || meta.w <= 0.001) return 1e5;
    return sdRoundBox(p - (box.xy + box.zw * 0.5), box.zw * 0.5, meta.x);
}

float mergeBody(float accumulated, float body, float k) {
    if (body >= 1e4) return accumulated;
    if (accumulated >= 1e4) return body;
    return smin(accumulated, body, max(k, 0.001));
}

vec4 emit(vec4 fill, float coverage, float opacity) {
    return vec4(fill.rgb * fill.a, fill.a) * coverage * opacity;
}

void main() {
    vec2 p = qt_TexCoord0 * res;
    vec2 halfRes = res * 0.5;

    // Inverted rounded rectangle: everything outside the inner cutout.
    // The outer boundary is the square screen edge, so corners stay filled;
    // only the hole is rounded.
    float outerR = clamp(frameRounding, 0.0, min(halfRes.x, halfRes.y));
    vec2 innerHalf = max(halfRes - vec2(frameThickness), vec2(0.0));
    float innerR = max(outerR - frameThickness, 0.0);
    float inner = sdRoundBox(p - halfRes, innerHalf, innerR);
    float dFrame = -inner;

    float k = max(max(m0.z, m1.z), max(m2.z, m3.z));
    float dBodies = 1e5;
    dBodies = mergeBody(dBodies, bodyDist(b0, m0, p), m0.z);
    dBodies = mergeBody(dBodies, bodyDist(b1, m1, p), m1.z);
    dBodies = mergeBody(dBodies, bodyDist(b2, m2, p), m2.z);
    dBodies = mergeBody(dBodies, bodyDist(b3, m3, p), m3.z);

    float d = smin(dFrame, dBodies, max(k, 0.001));
    float aa = max(fwidth(d), 0.001);
    float coverage = clamp(0.5 - d / aa, 0.0, 1.0);

    if (renderMode < 0.5) {
        // Full single-pass rendering (kept for standalone reuse).
        float bodyMix = smoothstep(-2.0, 2.0, dFrame - dBodies);
        vec4 fill = mix(frameFill, bodyFill, bodyMix);
        float innerLine = 1.0 - smoothstep(0.0, 1.5, abs(inner));
        fill = mix(fill, edgeFill, innerLine * 0.85);
        fragColor = emit(fill, coverage, qt_Opacity);
        return;
    }

    if (renderMode < 1.5) {
        // Panel bodies only; frame + connectors are rendered in a later pass.
        float bodyAa = max(fwidth(dBodies), 0.001);
        float bodyCoverage = clamp(0.5 - dBodies / bodyAa, 0.0, 1.0);
        fragColor = emit(bodyFill, bodyCoverage, qt_Opacity);
        return;
    }

    // Border pass. Frame stays click-through; panels have already rendered
    // below it, but the shared SDF still bends frame + accent toward panels.
    float bodyMix = smoothstep(-2.0, 2.0, dFrame - dBodies);
    vec4 fill = mix(frameFill, bodyFill, bodyMix);
    float innerLine = 1.0 - smoothstep(0.0, 1.5, abs(inner));
    fill = mix(fill, edgeFill, innerLine * 0.85);

    float frameAa = max(fwidth(dFrame), 0.001);
    float frameCoverage = clamp(0.5 - dFrame / frameAa, 0.0, 1.0);
    bool connector = d < 0.0 && dFrame > 0.0 && dBodies > 0.0;

    // Frame interior is opaque; boundaries antialias; connectors use the
    // smin union coverage only outside frame + body, never repaint panels.
    float mask = 0.0;
    if (dFrame < 0.0) mask = 1.0;
    else if (connector) mask = coverage;
    else if (dFrame < frameAa) mask = frameCoverage;

    fragColor = emit(fill, mask, qt_Opacity);
}
