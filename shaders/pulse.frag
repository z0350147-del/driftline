#version 440
// відлік: ударне коло, промені, що мчать від центру, і тріщини по склу
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float beat; float togo; float crack; vec2 res; vec4 accent; };
const vec2 N = vec2(14.0, 8.0);
float h1(vec2 v) { v = fract(v * vec2(0.1031, 0.1030)); v += dot(v, v.yx + 33.33); return fract((v.x + v.y) * v.x * 7.13); }
// вузол сітки уламків: краї екрана рівні, решта зсунута
vec2 knot(vec2 i) {
    vec2 j = vec2(h1(i + 3.7), h1(i.yx + 19.1)) - 0.5;
    if (i.x < 0.5 || i.x > N.x - 0.5) j.x = 0.0;
    if (i.y < 0.5 || i.y > N.y - 0.5) j.y = 0.0;
    return (i + j * 0.62) / N;
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 e = b - a, q = p - a; return length(q - e * clamp(dot(q, e) / dot(e, e), 0.0, 1.0)); }
void main() {
    vec2 u = qt_TexCoord0, asp = vec2(res.x / res.y, 1.0), d = (u - 0.5) * asp;
    float l = length(d), heat = 1.0 - togo / 10.0;
    vec3 c = vec3(0.0); float dark = 0.0;
    // коло від удару: спереду гостре, ззаду тягнеться світло
    float r = 1.25 * (1.0 - pow(1.0 - beat, 3.0)), q = l - r, fade = pow(1.0 - beat, 1.6);
    c += accent.rgb * (exp(-q * q * 9000.0) * 1.0 + (q < 0.0 ? exp(q * 7.0) * 0.20 : 0.0)) * fade;
    float r2 = r * 0.72; c += vec3(1.0) * exp(-pow(l - r2, 2.0) * 20000.0) * fade * 0.35;
    // промені
    float an = atan(d.y, d.x) / 6.2831853 + 0.5, k = 96.0, id = floor(an * k), h = h1(vec2(id, 5.0)), h2 = h1(vec2(id + 9.0, 71.0));
    float run = fract(h2 + t * (0.35 + 0.9 * heat) * (0.6 + 0.8 * h)), at = 0.22 + run * 1.1;
    float w = abs(fract(an * k) - 0.5) / k * 6.2831853 * l;
    float len = 0.05 + 0.20 * heat;
    c += mix(accent.rgb, vec3(1.0), h) * smoothstep(0.0022, 0.0, w) * smoothstep(at - len, at, l) * step(l, at) * step(1.0 - heat * 0.85, h2 + 0.12) * run * (0.35 + 0.65 * heat);
    // краї екрана б'ються в такт
    float edge = smoothstep(0.42, 1.05, l); c += accent.rgb * edge * fade * (0.25 + 0.4 * heat); dark = edge * 0.55 * heat;
    if (crack > 0.0) {
        vec2 g = floor(u * N); float m = 9.0, near = 1.0;
        for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
            vec2 i = g + vec2(x, y); if (i.x < 0.0 || i.y < 0.0 || i.x >= N.x || i.y >= N.y) continue;
            vec2 a = knot(i), b = knot(i + vec2(1, 0)), e = knot(i + vec2(0, 1));
            m = min(m, min(seg(u * res, a * res, b * res), min(seg(u * res, a * res, e * res), seg(u * res, b * res, e * res))));
        }
        float reach = crack * (0.75 + 0.5 * h1(floor(vec2(an * 23.0, 3.0))));
        float on = smoothstep(reach, reach - 0.10, l), px = res.y / 1080.0;
        c += vec3(1.0) * smoothstep(1.5 * px, 0.2 * px, m) * on * 0.85 + accent.rgb * exp(-m / (7.0 * px)) * on * (0.18 + 0.5 * fade);
        dark = max(dark, smoothstep(3.5 * px, 1.0 * px, m) * on * 0.5);
    }
    c = min(c, vec3(1.0));
    fragColor = vec4(c, max(max(c.r, max(c.g, c.b)), dark)) * qt_Opacity;
}
