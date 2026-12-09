#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec2  size;        // item size in px
    float radius;      // corner radius in px
    float refraction;  // max edge displacement in px
    float blurRadius;  // backdrop blur radius in px
    float chroma;      // chromatic aberration (0..0.3)
    float edgeWidth;   // width of the bent-light rim in px
    float pressed;     // 0..1
    float hover;       // 0..1
    vec2  lightDir;    // direction light comes from (screen space)
    vec4  tint;        // rgb = tint colour, a = amount
};

layout(binding = 1) uniform sampler2D source;

float sdRoundBox(vec2 p, vec2 halfSize, float r)
{
    r = min(r, min(halfSize.x, halfSize.y));
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdf(vec2 px)
{
    return sdRoundBox(px, 0.5 * size, radius);
}

// Cheap golden-angle disc blur. Offsets are in px, converted to uv.
vec3 blurSample(vec2 uv, float rad)
{
    const int N = 8;
    const float golden = 2.39996323;
    vec3 acc = texture(source, uv).rgb;
    for (int i = 0; i < N; ++i) {
        float r = sqrt((float(i) + 0.5) / float(N)) * rad;
        float a = float(i) * golden;
        acc += texture(source, uv + vec2(cos(a), sin(a)) * r / size).rgb;
    }
    return acc / float(N + 1);
}

void main()
{
    vec2 uv = qt_TexCoord0;
    vec2 px = (uv - 0.5) * size;

    float d = sdf(px);
    float mask = clamp(0.5 - d, 0.0, 1.0);          // anti-aliased shape
    if (mask <= 0.0) { fragColor = vec4(0.0); return; }

    // Outward normal from the SDF gradient.
    vec2 e = vec2(1.0, 0.0);
    vec2 n = vec2(sdf(px + e.xy) - sdf(px - e.xy),
                  sdf(px + e.yx) - sdf(px - e.yx));
    n = normalize(n + vec2(1e-5));

    // 0 at the rim -> 1 deep inside.
    float depth = clamp(-d / max(edgeWidth, 1.0), 0.0, 1.0);
    // Lens profile: strong bend at the rim, flat in the middle.
    float bulge = 1.0 - sqrt(max(1.0 - (1.0 - depth) * (1.0 - depth), 0.0));

    float amount = refraction * (1.0 + 0.35 * pressed);
    vec2 offPx = -n * bulge * amount;

    // Slight magnification when pressed.
    vec2 base = 0.5 + (uv - 0.5) * (1.0 - 0.05 * pressed);

    // Per-channel displacement -> chromatic fringes at the rim.
    vec2 uvR = base + offPx * (1.0 - chroma) / size;
    vec2 uvG = base + offPx / size;
    vec2 uvB = base + offPx * (1.0 + chroma) / size;

    vec3 col = vec3(blurSample(uvR, blurRadius).r,
                    blurSample(uvG, blurRadius).g,
                    blurSample(uvB, blurRadius).b);

    // Slight saturation lift + tint.
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(vec3(luma), col, 1.18);
    col = mix(col, tint.rgb, tint.a);

    // Lighting: key light on one side, dimmer bounce on the other.
    vec2 L = normalize(lightDir + vec2(1e-5));
    float facing = dot(n, L);
    float rim = pow(1.0 - depth, 3.0);
    float spec = rim * (max(facing, 0.0) + 0.35 * max(-facing, 0.0));
    float hairline = 1.0 - smoothstep(0.0, 1.6, -d);

    col += vec3(spec * 0.85);
    col += vec3(hairline * (0.18 + 0.22 * abs(facing)));
    col += vec3(0.05) * (1.0 - uv.y);                // soft top gloss
    col += vec3(0.06 * hover);
    col *= 1.0 - 0.06 * pressed;

    float alpha = mask * qt_Opacity;
    fragColor = vec4(clamp(col, 0.0, 1.0) * alpha, alpha);
}
