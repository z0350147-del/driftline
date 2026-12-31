#version 440
// нуль у році: ялинковий вінок із кульками, вогниками, снігом і бантом
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; };
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float seg(vec2 p, vec2 a, vec2 b, out float k) { vec2 d = b - a; k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * k); }
const float PI = 3.1415927, R = 0.335;
vec4 over(vec4 o, vec3 c, float a) { a = clamp(a, 0.0, 1.0); return vec4(mix(o.rgb, c, a), a + o.a * (1.0 - a)); }
void main() {
    vec2 p = qt_TexCoord0 - 0.5; float r = length(p), w = atan(p.y, p.x), px = fwidth(p.x) * 0.9;
    float grow = smoothstep(0.5, 4.5, t); vec4 o = vec4(0.0);
    float body = smoothstep(0.088, 0.070, abs(r - R)); o = over(o, vec3(0.016, 0.085, 0.050), body);
    if (abs(r - R) < 0.17) for (int j = 0; j < 13; j++) {           // хвоя шарами, верхні світліші
        float s = float(j), n = 58.0, u = (w + PI) / (2.0 * PI) * n + h(s) , c = floor(u);
        for (int i = -1; i <= 1; i++) {
            float id = mod(c + float(i), n) + s * 71.0, at = (c + float(i) + 0.5 - h(s) + 0.6 * (h(id) - 0.5)) / n * 2.0 * PI - PI;
            float side = h(id + 1.3) - 0.5, rad = R + side * 0.115; vec2 d = vec2(cos(at), sin(at)), q = vec2(-d.y, d.x);
            vec2 a = d * rad, b = a + normalize(q * 0.9 + d * side * 3.4) * (0.050 + 0.035 * h(id + 2.7)); float k, l = seg(p, a, b, k);
            float lit = 0.35 + 0.65 * s / 12.0; vec3 g = mix(vec3(0.03, 0.20, 0.10), vec3(0.20, 0.56, 0.27), lit * (0.45 + 0.55 * h(id + 4.1))) * (0.65 + 0.5 * k);
            float frost = grow * smoothstep(0.35, 0.95, h(id + 6.6) * 0.75 + 0.5 * (-d.y * sign(side) * 0.8 + 0.2)) * smoothstep(5.0, 9.0, s); g = mix(g, vec3(0.90, 0.95, 1.0), frost);
            o = over(o, g, smoothstep(0.0042 + px, 0.0042 - px, l + 0.0022 * k));
        }
    }
    for (int i = 0; i < 9; i++) {                                    // кульки
        float f = float(i), at = f / 9.0 * 2.0 * PI + 0.35, z = 0.026 + 0.010 * h(f + 2.0); vec2 c = vec2(cos(at), sin(at)) * (R + 0.055 * (h(f + 5.0) - 0.5)), q = (p - c) / z; float l = length(q);
        if (at > 1.2 && at < 1.95) continue;
        vec3 m = mod(f, 3.0) < 0.5 ? vec3(0.86, 0.07, 0.13) : mod(f, 3.0) < 1.5 ? vec3(1.0, 0.72, 0.22) : vec3(0.80, 0.88, 1.0);
        o = over(o, vec3(0.0, 0.03, 0.01), 0.5 * smoothstep(1.5, 0.8, length(q - vec2(0.12, 0.25))));
        vec3 b = m * (0.30 + 0.80 * smoothstep(1.1, -0.9, dot(q, vec2(0.45, 0.75)))) + m * 0.35 * smoothstep(0.65, 1.0, l) * smoothstep(0.0, 0.9, q.y);
        b += vec3(1.0) * exp(-dot(q - vec2(-0.32, -0.40), q - vec2(-0.32, -0.40)) * 16.0) * 0.95; o = over(o, min(b, vec3(1.0)), smoothstep(1.0 + px / z, 1.0 - px / z, l));
    }
    vec3 glow = vec3(0.0);
    for (int i = 0; i < 22; i++) {                                   // вогники біжать колом
        float f = float(i), at = (f + 0.5) / 22.0 * 2.0 * PI; vec2 c = vec2(cos(at), sin(at)) * (R + 0.075 * sin(f * 2.4)); float l = length(p - c), on = 0.30 + 0.70 * pow(0.5 + 0.5 * sin(t * 6.2831853 * 0.5 - f * 1.142), 2.0);
        vec3 m = mod(f, 4.0) < 0.5 ? vec3(1.0, 0.78, 0.36) : mod(f, 4.0) < 1.5 ? vec3(1.0, 0.32, 0.36) : mod(f, 4.0) < 2.5 ? vec3(0.42, 0.78, 1.0) : vec3(1.0, 0.92, 0.72);
        o = over(o, mix(m, vec3(1.0), 0.65 * on), smoothstep(0.0085, 0.0060, l) * (0.4 + 0.6 * on)); glow += m * on * (exp(-l * l * 1500.0) * 0.55 + exp(-l * 42.0) * 0.20);
    }
    // бант знизу
    vec2 b = p - vec2(0.0, R + 0.015); vec3 red = vec3(0.84, 0.07, 0.12); float sx = sign(b.x), ax = abs(b.x);
    vec2 tl = vec2(ax - 0.012 - (b.y) * 0.42, b.y); float tail = smoothstep(0.024 + px, 0.024 - px, abs(tl.x)) * step(0.0, b.y) * smoothstep(0.0, px * 2.0, 0.128 - abs(tl.x) * 0.9 * 0.0 - b.y - 0.022 * (1.0 - abs(tl.x) / 0.024));
    o = over(o, red * (0.62 + 0.25 * cos(tl.x * 90.0)), tail);
    vec2 q = vec2(ax - 0.066, b.y + 0.018 + 0.10 * (ax - 0.06)); q = vec2(q.x * 0.96 + q.y * 0.28, -q.x * 0.28 + q.y * 0.96); float hh = 0.036 * smoothstep(-0.075, 0.02, q.x) + 0.008, lp = max(abs(q.y) / hh, 0.0), en = smoothstep(0.060 + px, 0.060 - px, abs(q.x)); float rr = length(vec2(max(q.x - 0.025, 0.0) / 0.036, q.y / hh));
    float loop = smoothstep(1.0 + 0.08, 1.0 - 0.02, q.x > 0.025 ? rr : lp) * step(-0.066, q.x); float hole = smoothstep(1.0, 0.8, length(vec2((q.x - 0.022) / 0.024, q.y / (hh * 0.50))));
    vec3 lc = red * (0.70 + 0.55 * smoothstep(0.9, -0.9, q.y / hh) + 0.18 * sin(q.x * 120.0 + q.y * 60.0)); o = over(o, mix(lc, red * 0.33, hole * 0.85), loop);
    float kn = length(b / vec2(0.022, 0.026) + vec2(0.0, 0.35)); o = over(o, red * (1.15 - 0.45 * smoothstep(0.0, 1.0, kn)) + 0.25 * exp(-dot(b + vec2(0.007, 0.018), b + vec2(0.007, 0.018)) * 9000.0), smoothstep(1.06, 0.94, kn));
    fragColor = vec4(o.rgb * o.a + glow, clamp(max(o.a, max(glow.r, max(glow.g, glow.b)) * 0.8), 0.0, 1.0)) * qt_Opacity;
}
