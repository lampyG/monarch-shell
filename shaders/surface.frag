#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// One shader draws the screen frame and every panel body. They share the same
// SDF union (smooth minimum) so a panel melts out of the frame and snaps free.
// std140: frame/body fills are vec4, bodies are (x,y,w,h), metas are
// (radius, link, k, alpha) in logical pixels.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    float frameThickness;
    float frameRounding;
    float accentBoost;      // popup-driven spring: widen + jump inner accent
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

    float dBodies = 1e5;
    dBodies = min(dBodies, bodyDist(b0, m0, p));
    dBodies = min(dBodies, bodyDist(b1, m1, p));
    dBodies = min(dBodies, bodyDist(b2, m2, p));
    dBodies = min(dBodies, bodyDist(b3, m3, p));

    float k = max(max(m0.z, m1.z), max(m2.z, m3.z));
    float d = smin(dFrame, dBodies, max(k, 0.001));

    float aa = max(fwidth(d), 0.001);
    float coverage = clamp(0.5 - d / aa, 0.0, 1.0);

    // Bodies keep their own tint; the neck is a blend of the two fills.
    float bodyMix = smoothstep(-2.0, 2.0, dFrame - dBodies);
    vec4 fill = mix(frameFill, bodyFill, bodyMix);

    // A thin specular line on the inner edge makes the frame readable without
    // turning the whole band bright. Popups spring it wider + brighter and
    // keep it from disappearing at their melt points; at rest it is unchanged.
    float boost = clamp(accentBoost, 0.0, 1.3);
    float accentWidth = 1.5 + boost * 4.0;
    float innerLine = 1.0 - smoothstep(0.0, accentWidth, abs(inner));
    float accentPresence = mix(1.0 - bodyMix, 1.0, clamp(boost * 0.45, 0.0, 1.0));
    float accentStrength = clamp(
        innerLine * accentPresence * (0.85 + boost * 0.15), 0.0, 1.0);
    fill = mix(fill, edgeFill, accentStrength);

    fragColor = vec4(fill.rgb * fill.a, fill.a) * coverage * qt_Opacity;
}
