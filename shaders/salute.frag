#version 440
// салют: кулі, кільця, подвійні й золоті верби; спалахи рівно на кожен удар музики. Плюс конфеті
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;        // секунди від півночі, перша ракета летить трохи раніше
    float last;     // коли розкривається останній
    vec2 res;
    vec4 accent;
};
const float STEP = 0.5, UP = 0.6;
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec3 paint(float k) {
    k = floor(k * 6.0);
    return k < 1.0 ? vec3(1.0, 0.80, 0.36) : k < 2.0 ? vec3(1.0, 0.36, 0.55) : k < 3.0 ? vec3(0.36, 0.78, 1.0) : k < 4.0 ? vec3(0.66, 1.0, 0.42) : k < 5.0 ? vec3(0.78, 0.55, 1.0) : accent.rgb;
}
void main() {
    float asp = res.x / res.y;
    vec2 p = vec2(qt_TexCoord0.x * asp, qt_TexCoord0.y);
    vec3 c = vec3(0.0);
    float now = floor((t + UP) / STEP);
    for (int k = 0; k < 9; k++) {
        float i = now - float(k);
        if (i < 0.0 || i * STEP > last) continue;
        float a = t - i * STEP;
        vec2 o = vec2(asp * (mod(i, 2.0) < 0.5 ? 0.08 + 0.36 * h(i) : 0.56 + 0.36 * h(i)), 0.14 + 0.36 * h(i + 3.1));
        vec3 ink = paint(h(i + 7.3)), ink2 = paint(h(i + 9.9));
        if (a < 0.0) {           // ракета летить угору
            float e = 1.0 - pow(-a / UP, 2.0);
            float y = mix(1.04, o.y, e), len = 0.16 * (1.0 - e) + 0.006;
            float along = clamp((p.y - y) / len, 0.0, 1.0), x = p.x - o.x - 0.004 * sin(p.y * 90.0 + i);
            float d = length(vec2(x, p.y - y - along * len));
            c += mix(ink, vec3(1.0), 0.6) * (smoothstep(0.0028, 0.0, d) + 0.25 * exp(-d * d * 9000.0)) * (1.0 - along);
            continue;
        }
        float form = h(i + 11.7);           // куля, кільце, верба
        bool ring = form > 0.62 && form < 0.8, willow = form >= 0.8;
        if (willow) ink = ink2 = vec3(1.0, 0.76, 0.36);
        float live = (willow ? 2.9 : 1.9) + 0.6 * h(i + 5.7);
        if (a > live) continue;
        float size = (0.24 + 0.19 * h(i + 1.9)) * (i < 0.5 ? 1.35 : 1.0), drag = willow ? 2.0 : 2.9;
        float r = size * (1.0 - exp(-drag * a)), back = size * (1.0 - exp(-drag * max(0.0, a - (willow ? 0.34 : 0.17))));
        float sag = willow ? 0.085 : 0.035;
        vec2 q = p - o - vec2(0.0, sag * a * a);
        float far = length(q);
        // небо навколо спалаху світлішає
        c += ink * exp(-a * 6.0) * (0.30 * exp(-far * far * 60.0) + 0.05 * exp(-far * far * 4.0));
        if (far > r + 0.05) continue;
        float fade = 1.0 - smoothstep(0.45, 1.0, a / live);
        for (int j = 0; j < 4; j++) {
            if (ring && j > 1) break;
            float n = ring ? 38.0 - 20.0 * float(j) : 36.0 - 8.0 * float(j), s = i * 13.0 + float(j) * 101.0;
            float w = 6.2831853 / n, turn = h(s) * w;
            float cell = floor((atan(q.y, q.x) + 3.1415927 + turn) / w), id = mod(cell, n) + s;
            float dir = (cell + 0.5 + (ring ? 0.0 : 0.46) * (h(id) - 0.5)) * w - 3.1415927 - turn;
            float m = ring ? 1.0 - 0.62 * float(j) : (1.0 - 0.24 * float(j)) * (0.84 + 0.16 * h(id + 0.5));
            vec2 v = vec2(cos(dir), sin(dir));
            float hi = r * m, lo = back * m, at = clamp(dot(q, v), lo, hi), d = length(q - v * at), tail = (at - lo) / max(hi - lo, 0.0001);
            float blink = mix(1.0, step(0.45, h(id + floor(t * 18.0))), smoothstep(0.5, 0.75, a / live));
            float lit = smoothstep(0.0034, 0.0004, d) * (0.15 + 0.85 * tail * tail) + 0.22 * exp(-d * d * 16000.0) * tail;
            c += mix(j > 1 ? ink2 : ink, vec3(1.0), 0.6 * exp(-a * 2.4)) * lit * fade * blink * 1.15;
        }
    }
    float al = max(c.r, max(c.g, c.b));
    // конфеті: вилітає вгору в мить удару й падає, перевертаючись
    if (t > 0.0 && t < 9.5) for (int j = 0; j < 3; j++) {
        float z = 17.0 + 7.0 * float(j), f = 0.16 + 0.05 * float(j);
        vec2 g = vec2(p.x + 0.02 * sin(t * 1.3 + p.y * 5.0 + float(j)), p.y - (t * f - 0.55 * exp(-t * 2.2)) ) * z, id = floor(g), e = fract(g) - 0.5;
        float s = h(id.x * 3.1 + id.y * 17.7 + float(j) * 57.0);
        float top = (id.y + 0.5) / z;           // лист уже вилетів і ще не весь упав
        if (s > 0.74 && top < -0.05 + 0.75 * h(s * 91.0) && top > -2.1) {
            e -= (vec2(h(s * 13.0), h(s * 29.0)) - 0.5) * 0.45;
            float an = s * 40.0 + t * (2.0 + 4.0 * h(s * 7.0)), fl = cos(t * (4.0 + 7.0 * h(s * 5.0)) + s * 30.0);
            e = mat2(cos(an), -sin(an), sin(an), cos(an)) * e; e.y /= max(abs(fl), 0.08);
            vec2 b = abs(e) - vec2(0.19, 0.105); float m = smoothstep(0.03, -0.03, max(b.x, b.y)) * (1.0 - smoothstep(7.0, 9.5, t));
            vec3 col = paint(h(s * 3.0)) * (0.55 + 0.45 * abs(fl)) + 0.35 * pow(abs(fl), 12.0);
            c = mix(c, col, m); al = max(al, m);
        }
    }
    c = min(c, vec3(1.0));
    fragColor = vec4(c, clamp(al, 0.0, 1.0)) * qt_Opacity;
}
