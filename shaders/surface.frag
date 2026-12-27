#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// One shader draws the screen frame and every panel body. They share the same
// SDF union (smooth minimum) so a panel melts out of the frame and snaps free.
// Up to eight bodies are supported; unused slots are culled by bodyDist().
// std140: frame/body fills are vec4, bodies are (x,y,w,h), metas are
// (radius, link, k, alpha) in logical pixels.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    float frameThickness;
    float frameRounding;
    float contourHidden;    // 1 when "Hide contour" is enabled
    float joinK;            // neck size where body 5 (dashboard) meets body 0 (top bar)
    vec4 frameFill;
    vec4 bodyFill;
    vec4 edgeFill;      // accent line along the edge of the merged shape
    vec4 b0;
    vec4 b1;
    vec4 b2;
    vec4 b3;
    vec4 b4;
    vec4 b5;
    vec4 b6;
    vec4 b7;
    vec4 m0;
    vec4 m1;
    vec4 m2;
    vec4 m3;
    vec4 m4;
    vec4 m5;
    vec4 m6;
    vec4 m7;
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

// 1 while a panel touches the frame, fading to 0 once it is 16 px away.
float docked(vec4 box, vec4 meta) {
    if (box.z <= 0.5 || box.w <= 0.5 || meta.w <= 0.001) return 0.0;
    vec2 farSide = res - box.xy - box.zw;
    float space = min(min(box.x, box.y), min(farSide.x, farSide.y)) - frameThickness;
    return 1.0 - smoothstep(0.0, 16.0, space);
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
    float dFrame = frameThickness > 0.0 ? -inner : 1e5;   // 0 = frame off

    // The dashboard (5) hangs from the stretched top bar (0): those two melt
    // together with a flared neck instead of meeting in a sharp corner.
    float dBodies = smin(bodyDist(b0, m0, p), bodyDist(b5, m5, p), max(joinK, 0.001));
    dBodies = min(dBodies, bodyDist(b1, m1, p));
    dBodies = min(dBodies, bodyDist(b2, m2, p));
    dBodies = min(dBodies, bodyDist(b3, m3, p));
    dBodies = min(dBodies, bodyDist(b4, m4, p));
    dBodies = min(dBodies, bodyDist(b6, m6, p));
    dBodies = min(dBodies, bodyDist(b7, m7, p));

    float k = max(max(max(m0.z, m1.z), max(m2.z, m3.z)),
                  max(max(m4.z, m5.z), max(m6.z, m7.z)));
    // A panel touching the frame (the top bar) keeps a soft blend, so the
    // contour curves around it instead of pinching at its corners.
    float dock = max(max(max(docked(b0, m0), docked(b1, m1)),
                         max(docked(b2, m2), docked(b3, m3))),
                     max(max(docked(b4, m4), docked(b5, m5)),
                         max(docked(b6, m6), docked(b7, m7))));
    float d = smin(dFrame, dBodies, max(max(k, (joinK > 0.0 ? 32.0 : 0.0) * dock), 0.001));

    float aa = max(fwidth(d), 0.001);
    float coverage = clamp(0.5 - d / aa, 0.0, 1.0);

    // Bodies keep their own tint; the neck is a blend of the two fills.
    float bodyMix = smoothstep(-2.0, 2.0, dFrame - dBodies);
    vec4 fill = mix(frameFill, bodyFill, bodyMix);

    // The contour follows the merged frame + panel shape, so it curves and
    // stretches with the neck. Dividing by the field's slope keeps the line
    // the same width where the blend would otherwise smear it.
    float pixel = max(abs(dFdx(p.x)), 0.0001);
    float slope = length(vec2(dFdx(d), dFdy(d))) / pixel;
    float edgeDist = abs(d) / clamp(slope, 0.5, 1.0);
    float accent = (1.0 - smoothstep(0.0, 1.5, edgeDist)) * 0.85;
    accent *= 1.0 - clamp(contourHidden, 0.0, 1.0);
    fill = mix(fill, edgeFill, accent);

    fragColor = vec4(fill.rgb * fill.a, fill.a) * coverage * qt_Opacity;
}
