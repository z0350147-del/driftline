#version 440
// цифри року: золото з відблиском, іскри й сніг, що поволі лягає на верхні краї
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float em; vec2 res; };
layout(binding = 1) uniform sampler2D source;
float h(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float n1(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(vec2(i, 3.0)), h(vec2(i + 1.0, 3.0)), f); }
float A(vec2 p) { return texture(source, p * em / res).a; }       // p у частках кегля
float S(vec2 p) { return textureLod(source, p * em / res, log2(em * 0.022)).a; }     // розмите: для фаски й сяйва без сходинок
void main() {
    vec2 p = qt_TexCoord0 * res / em; float a = A(p), aa = 1.5 / em;
    vec2 g = vec2(0.0); float in1 = 0.0;
    for (int i = 0; i < 16; i++) { float w = float(i) * 0.3927 + 0.1; vec2 d = vec2(cos(w), sin(w)); float k = S(p + d * 0.020), m = S(p + d * 0.046); g += d * (k + m); in1 += k + m; }
    in1 /= 32.0; vec2 n = -g / 7.0;
    float sky = 0.5 - 0.62 * n.y - 0.16 * n.x, y = clamp((p.y - 0.30) / 0.80, 0.0, 1.0);
    vec3 gold = mix(vec3(1.0, 0.87, 0.52), vec3(0.95, 0.62, 0.18), y);
    gold = mix(gold, vec3(0.52, 0.22, 0.05), smoothstep(0.42, -0.10, sky) * 0.9);
    gold = mix(gold, vec3(1.0, 0.98, 0.86), smoothstep(0.58, 1.10, sky) * 0.85);
    float band = p.x * 0.8 + p.y * 0.55 - fract(t * 0.30) * 3.6 + 0.9; gold += vec3(1.0, 0.92, 0.70) * exp(-band * band * 130.0) * 0.50;
    vec2 c = floor(p * 30.0), e = fract(p * 30.0) - 0.5; float s = h(c), tw = step(0.86, s) * pow(max(0.0, sin(t * (2.0 + 3.0 * h(c + 7.0)) + s * 90.0)), 8.0);
    float star = tw * (exp(-dot(e, e) * 90.0) + 0.8 * exp(-abs(e.x * e.y) * 420.0) * smoothstep(0.48, 0.05, length(e)));
    gold += vec3(1.0, 0.95, 0.8) * star;
    // сніг: шапка на верхніх краях, знизу хвиляста; на крутих схилах тонша
    float grow = smoothstep(0.4, 4.0, t);
    float lo = 0.0, hi = 0.0; for (int i = 0; i < 10; i++) { float k = 0.13 * (float(i) + 0.5) / 10.0; lo += S(p - vec2(0.018, k)); hi += S(p - vec2(-0.018, k)); }
    float slope = (hi - lo) * 0.013 / 0.036, flat_ = 1.0 / (1.0 + 0.9 * slope * slope);        // нахил верхнього краю
    float deep = 0.078 * grow * (0.35 + 0.45 * n1(p.x * 9.0) + 0.55 * pow(n1(p.x * 17.0 + 9.0), 2.0)) * (0.12 + 0.88 * flat_), over = 0.034 * grow * (0.45 + 0.55 * n1(p.x * 6.0 + 4.0));
    float D = 0.0, U = 0.0; for (int i = 0; i < 20; i++) { float k = (float(i) + 0.5) / 20.0; D += A(p - vec2(0.0, 0.13 * k)); U += A(p + vec2(0.0, 0.045 * k)); }
    D *= 0.0065; U = 0.045 - U * 0.00225;                            // скільки металу над точкою і скільки повітря під нею
    float pile = smoothstep(over + aa, over - aa, U) * step(0.002, over), area = max(a, pile);
    float cap = area * smoothstep(deep + aa * 1.5, deep - aa * 1.5, D) * smoothstep(0.0, 0.05, grow);
    vec3 snow = mix(vec3(1.0), vec3(0.70, 0.82, 0.98), smoothstep(0.35, 1.0, D / max(deep, 0.001)) * 0.75) + star * 0.4;
    gold *= 1.0 - 0.35 * smoothstep(deep + 0.022, deep, D) * step(deep, D) * grow;      // тінь під шапкою
    vec3 col = mix(gold, snow, cap / max(area, 0.001)); float al = area;
    float glow = smoothstep(0.0, 0.9, in1) * (1.0 - al) * 0.5;
    fragColor = (vec4(min(col, vec3(1.0)) * al, al) + vec4(vec3(1.0, 0.62, 0.20) * glow * 0.8, glow * 0.6)) * qt_Opacity;
}
