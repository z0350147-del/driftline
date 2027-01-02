#version 440
// лого Driftline одним малюнком: хвилі течуть у колі, на лінії гойдається куля. t 0..1 по колу, level 0..1 вода прибуває
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float level; float px; vec4 c1; vec4 c2; };
const float T = 6.2831853;
float wave(float x, float base, float amp, float shift) { return base + amp * sin(T * (x + shift)) + (1.0 - level) * 0.55; }
void over(inout vec3 c, vec3 k, float a) { c = mix(c, k, clamp(a, 0.0, 1.0)); }
void main() {
    vec2 u = qt_TexCoord0; float r = length(u - 0.5);
    vec3 c = mix(vec3(0.043, 0.039, 0.07), c2.rgb, 0.22);
    float y = wave(u.x, 0.47, 0.05, 0.35 - t);
    over(c, c2.rgb, smoothstep(y - px, y + px, u.y) * mix(0.55, 0.2, clamp((u.y - y) * 2.0, 0.0, 1.0)));
    float ox = 0.5 + 0.1 * sin(T * t); vec2 o = vec2(ox, wave(ox, 0.6, 0.062, t) - 0.156); float d = length(u - o);
    for (int i = 0; i < 3; i++) { float k = 0.125 * (2.1 - float(i) * 0.32); over(c, c1.rgb, 0.1 * smoothstep(k + px, k - px, d)); }
    over(c, mix(vec3(1.0), mix(c1.rgb, vec3(1.0), 0.4), clamp((u.y - o.y + 0.125) * 4.0, 0.0, 1.0)), smoothstep(0.125 + px, 0.125 - px, d));
    y = wave(u.x, 0.6, 0.062, t);
    over(c, mix(c1.rgb, c2.rgb, clamp((u.y - y) * 2.4, 0.0, 1.0)), smoothstep(y - px, y + px, u.y));
    y = wave(u.x, 0.74, 0.045, 0.6 - 2.0 * t);
    over(c, c2.rgb, smoothstep(y - px, y + px, u.y) * 0.82);
    over(c, c1.rgb, 0.35 * smoothstep(0.5 - 0.011 - px, 0.5 - 0.011 + px, r));
    float a = smoothstep(0.5, 0.5 - 2.0 * px, r) * qt_Opacity;
    fragColor = vec4(c * a, a);
}
