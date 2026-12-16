#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Draws a texture clipped to a rounded rectangle with an anti-aliased edge and
// an optional inner outline, all in one pass so the picture, its corners and
// its border can never disagree by a pixel.
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;          // item size in logical pixels
    float radius;       // corner radius in logical pixels
    float borderWidth;  // inner outline width, 0 = none
    float imageAspect;  // texture width / height
    vec4 borderColor;   // straight (non-premultiplied) colour
};

layout(binding = 1) uniform sampler2D source;

float sdRoundBox(vec2 p, vec2 halfSize, float r) {
    r = clamp(r, 0.0, min(halfSize.x, halfSize.y));
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float d = sdRoundBox(p, size * 0.5, radius);
    // One device pixel of softness, whatever the item's scale is.
    float aa = max(fwidth(d), 0.0001);

    float cover = 1.0 - smoothstep(-aa, aa, d);
    // Cover-crop: scale the picture uniformly to fill the card, centred.
    float cardAspect = size.x / size.y;
    vec2 uv = qt_TexCoord0 - 0.5;
    if (cardAspect > imageAspect) uv.y *= imageAspect / cardAspect;
    else uv.x *= cardAspect / imageAspect;
    vec4 img = texture(source, uv + 0.5);
    // Texture is premultiplied; undo it so the outline mixes cleanly.
    vec3 rgb = img.a > 0.0 ? img.rgb / img.a : vec3(0.0);

    float ring = borderWidth > 0.0
        ? smoothstep(-borderWidth - aa, -borderWidth + aa, d) : 0.0;
    vec3 col = mix(rgb, borderColor.rgb, ring * borderColor.a);
    float a = mix(img.a, 1.0, ring * borderColor.a) * cover;

    fragColor = vec4(col * a, a) * qt_Opacity;
}
