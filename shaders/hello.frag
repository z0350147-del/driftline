#version 440
// вітання: лінія світла дрейфує екраном, довкола неї зорі
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float grow;     // 0..1: лінія росте від центру до країв
    float amp;      // висота хвилі
    float y0;       // де лінія, частка висоти
    float t;
    vec2 res;
    vec4 accent;
    vec4 second;
};
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void main() {
    vec2 u = qt_TexCoord0;
    float x = (u.x - 0.5) * res.x / res.y;
    float reach = smoothstep(grow * 1.15, grow * 1.15 - 0.35, abs(u.x - 0.5) * 2.0) * step(0.001, grow);
    vec3 c = vec3(0.0);
    for (int i = 0; i < 4; i++) {
        float f = float(i);
        float w = sin(x * (2.1 + f * 0.7) + t * (0.8 + f * 0.17) + f * 1.3) * 0.6 + sin(x * (4.3 - f * 0.5) - t * (0.6 + f * 0.1) + f) * 0.4;
        float d = abs(u.y - y0 - w * amp * (1.0 - f * 0.12) * (0.35 + 0.65 * exp(-x * x * 0.6)));
        float g = 0.0011 / (d + 0.0009) + 0.10 * exp(-d * 26.0);
        c += mix(accent.rgb, second.rgb, f / 3.0) * g * (f < 0.5 ? 1.0 : 0.38);
    }
    c *= reach;
    // зорі: повільно пливуть угору й мерехтять
    for (int k = 0; k < 2; k++) {
        float s = k == 0 ? 26.0 : 44.0;
        vec2 p = vec2(u.x * res.x / res.y, u.y + t * (k == 0 ? 0.012 : 0.006)) * s, id = floor(p), q = fract(p) - 0.5;
        float h = hash(id + float(k) * 17.0);
        vec2 off = (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.7;
        float star = smoothstep(0.07, 0.0, length(q - off)) * step(0.86, h) * (0.5 + 0.5 * sin(t * (1.0 + h * 2.0) + h * 40.0));
        c += mix(vec3(1.0), accent.rgb, 0.4) * star * 0.6 * smoothstep(0.0, 0.5, grow);
    }
    c = 1.0 - exp(-c * 1.15);
    float a = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0);
    fragColor = vec4(c, a) * qt_Opacity;
}
