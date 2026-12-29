#version 440
// переходи між шпалерами: a стара, b нова, p від 0 до 1
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float p;
    float mode;
    float seed;
    vec2 res;
    vec2 origin;
    vec4 accent;
};
layout(binding = 1) uniform sampler2D a;
layout(binding = 2) uniform sampler2D b;
const float PI = 3.14159265;
vec3 A(vec2 u) { return texture(a, clamp(u, 0.001, 0.999)).rgb; }
vec3 B(vec2 u) { return texture(b, clamp(u, 0.001, 0.999)).rgb; }
float hash(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float noise(vec2 v) {
    vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 v) { return noise(v) * 0.55 + noise(v * 2.1) * 0.28 + noise(v * 4.3) * 0.17; }
void main() {
    vec2 u = qt_TexCoord0;
    float asp = res.x / max(res.y, 1.0);
    vec2 s = vec2(asp, 1.0);
    vec3 c;
    int m = int(mode + 0.5);
    if (m == 1) {            // зум: стара летить повз, нова наздоганяє
        c = mix(A((u - origin) / (1.0 + 0.5 * p) + origin), B((u - origin) / (1.25 - 0.25 * p) + origin), smoothstep(0.15, 0.85, p));
    } else if (m == 2) {     // коло зі світлим краєм
        vec2 d = (u - origin) * s;
        float far = length(max(origin, 1.0 - origin) * s) + 0.12, l = length(d), r = p * far;
        float lens = exp(-pow((l - r) * 14.0, 2.0)) * (1.0 - p);
        vec2 w = l > 0.0 ? d / l / s * lens * 0.03 : vec2(0.0);
        c = mix(B(u - w), A(u - w), smoothstep(r - 0.004, r + 0.004, l)) + accent.rgb * lens * 0.35;
    } else if (m == 3) {     // штора: половини роз'їжджаються
        float h = p * 0.5, x = abs(u.x - 0.5), dir = sign(u.x - 0.5);
        vec3 n = B((u - 0.5) / (1.12 - 0.12 * p) + 0.5) * mix(1.0, 0.55, smoothstep(h - 0.12, h, x) * (1.0 - p));
        c = x < h ? n : A(vec2(u.x - dir * h, u.y));
    } else if (m == 4) {     // зсув убік із паралаксом
        float e = 1.0 - p;
        c = u.x > e ? B(vec2(u.x - e * 0.7 + 0.0, u.y)) : A(vec2(u.x + p * 0.35, u.y)) * mix(1.0, 0.45, smoothstep(e - 0.16, e, u.x) * min(1.0, p * 4.0));
        if (u.x > e) c = B(vec2(mix(u.x - e, u.x, p), u.y));
    } else if (m == 5) {     // підйом знизу
        float e = 1.0 - p;
        c = u.y > e ? B(vec2(u.x, mix(u.y - e, u.y, p))) : A(vec2(u.x, u.y + p * 0.3)) * mix(1.0, 0.45, smoothstep(e - 0.2, e, u.y) * min(1.0, p * 4.0));
    } else if (m == 6) {     // приплив: хвиля затоплює екран
        float amp = 0.035 + 0.03 * sin(PI * p);
        float y1 = 1.12 - 1.26 * p + amp * sin(u.x * 7.0 + p * 9.0 + seed) + amp * 0.5 * sin(u.x * 15.0 - p * 13.0);
        float y2 = y1 - 0.05 - 0.03 * sin(u.x * 5.0 - p * 7.0 + 1.0);
        float deep = max(0.0, u.y - y1);
        vec2 w = vec2(sin(u.y * 38.0 + p * 22.0), cos(u.x * 30.0 + p * 18.0)) * 0.012 * exp(-deep * 5.0) * (1.0 - p);
        vec3 old = A(u), wet = mix(A(u + w), accent.rgb, 0.35);
        c = u.y > y1 ? B(u + w) + accent.rgb * exp(-deep * 60.0) * 0.55 * (1.0 - p * p) : u.y > y2 ? wet : old;
        float aa = 1.5 / res.y;
        c = mix(c, old, smoothstep(y2 + aa, y2 - aa, u.y));
    } else if (m == 7) {     // крапля: кола по воді
        vec2 d = (u - origin) * s;
        float far = length(max(origin, 1.0 - origin) * s) + 0.35, l = length(d), r = p * far, q = l - r;
        float env = exp(-q * q * 26.0) * (1.0 - p);
        float wv = sin(q * 62.0) * env;
        vec2 w = l > 0.0 ? d / l / s * wv * 0.028 : vec2(0.0);
        c = mix(B(u + w), A(u + w), smoothstep(-0.16, 0.06, q)) + accent.rgb * max(0.0, wv) * 0.22;
    } else if (m == 8) {     // дим
        float n = fbm(u * s * 3.2 + vec2(0.0, p * 0.5)), t = p * 1.5 - 0.25, k = smoothstep(t + 0.16, t - 0.16, n);
        c = mix(A(u + (n - 0.5) * 0.08 * p), B(u - (n - 0.5) * 0.08 * (1.0 - p)), k) + accent.rgb * k * (1.0 - k) * 0.7;
    } else if (m == 9) {     // стрічки, одна за одною
        float n = 14.0, i = floor(u.x * n), q = clamp(p * 1.9 - i / n * 0.9, 0.0, 1.0);
        q = q * q * (3.0 - 2.0 * q);
        float up = mod(i, 2.0) < 0.5 ? 1.0 : -1.0, y = up > 0.0 ? u.y : 1.0 - u.y;
        c = y > 1.0 - q ? B(vec2(u.x, u.y - up * (1.0 - q) * 0.3)) : A(vec2(u.x, u.y + up * q * 0.3)) * (1.0 - 0.4 * q);
    } else if (m == 10) {    // мозаїка: розсипається на плитки й збирається
        float k = sin(PI * p), big = res.y / 11.0, cell = mix(1.0, big, k * k);
        vec2 g = (floor(u * res / cell) + 0.5) * cell / res;
        g = cell < 1.5 ? u : g;
        float o = smoothstep(0.35, 0.65, p + (hash(floor(u * res / big)) - 0.5) * 0.25);
        c = mix(A(g), B(g), o);
    } else {
        c = mix(A(u), B(u), smoothstep(0.0, 1.0, p));
    }
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
