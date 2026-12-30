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
// за краєм картинка віддзеркалюється, а не тягнеться смугами
vec2 mir(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
// розмиття вздовж руху: d за кадр
vec3 blurA(vec2 u, vec2 d) { vec3 c = vec3(0.0); for (int i = 0; i < 10; i++) c += A(mir(u + d * (float(i) / 9.0 - 0.5))); return c / 10.0; }
vec3 blurB(vec2 u, vec2 d) { vec3 c = vec3(0.0); for (int i = 0; i < 10; i++) c += B(mir(u + d * (float(i) / 9.0 - 0.5))); return c / 10.0; }
void main() {
    vec2 u = qt_TexCoord0;
    float asp = res.x / max(res.y, 1.0);
    vec2 s = vec2(asp, 1.0);
    vec3 c;
    int m = int(mode + 0.5);
    if (m == 1) {            // зум: стара летить повз, нова наздоганяє
        vec2 d = u - origin, w = d * 0.16 * sin(PI * p);
        c = mix(blurA(d / (1.0 + 0.6 * p) + origin, w), blurB(d / (1.3 - 0.3 * p) + origin, w), smoothstep(0.2, 0.8, p));
    } else if (m == 2) {     // коло зі світлим краєм
        vec2 d = (u - origin) * s;
        float far = length(max(origin, 1.0 - origin) * s) + 0.12, l = length(d), r = p * far;
        float lens = exp(-pow((l - r) * 14.0, 2.0)) * (1.0 - p);
        vec2 w = l > 0.0 ? d / l / s * lens * 0.03 : vec2(0.0);
        c = mix(B(u - w), A(u - w), smoothstep(r - 0.004, r + 0.004, l)) + accent.rgb * lens * 0.35;
    } else if (m == 3) {     // штора: половини роз'їжджаються
        float h = p * 0.5, x = abs(u.x - 0.5), dir = sign(u.x - 0.5);
        vec3 n = B((u - 0.5) / (1.12 - 0.12 * p) + 0.5) * mix(1.0, 0.55, smoothstep(h - 0.12, h, x) * (1.0 - p));
        float edge = exp(-abs(x - h) * 55.0) * sin(PI * p);
        c = mix(n, A(vec2(u.x - dir * h, u.y)), smoothstep(h - 0.0006, h + 0.0006, x)) + accent.rgb * edge * 0.45;
    } else if (m == 4) {     // зсув убік із паралаксом
        float e = 1.0 - p; vec2 w = vec2(0.05 * sin(PI * p), 0.0);
        c = u.x > e ? blurB(vec2(mix(u.x - e, u.x, p), u.y), w) : blurA(vec2(u.x + p * 0.35, u.y), w) * mix(1.0, 0.45, smoothstep(e - 0.16, e, u.x) * min(1.0, p * 4.0));
    } else if (m == 5) {     // підйом знизу
        float e = 1.0 - p; vec2 w = vec2(0.0, 0.07 * sin(PI * p));
        c = u.y > e ? blurB(vec2(u.x, mix(u.y - e, u.y, p)), w) : blurA(vec2(u.x, u.y + p * 0.3), w) * mix(1.0, 0.45, smoothstep(e - 0.2, e, u.y) * min(1.0, p * 4.0));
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
    } else if (m == 11) {    // скло: навскіс проїжджає рифлена шибка
        float x = u.x + (0.5 - u.y) * 0.34 / asp, q = x - mix(-0.42, 1.42, p);
        float k = 1.0 - smoothstep(0.05, 0.3, abs(q)), r = fract(x * asp * 8.0) - 0.5;
        float o = r * 0.10 * k, n = smoothstep(-0.05, 0.05, -q - r * 0.12 * k);
        vec2 ur = mir(u + vec2(o * 0.8, 0.0)), ug = mir(u + vec2(o, 0.0)), ub = mir(u + vec2(o * 1.2, 0.0));
        c = vec3(mix(A(ur).r, B(ur).r, n), mix(A(ug).g, B(ug).g, n), mix(A(ub).b, B(ub).b, n));
        c = c * (1.0 - 0.22 * k * (0.5 - r)) + mix(accent.rgb, vec3(1.0), 0.5) * pow(abs(r) * 2.0, 10.0) * k * 0.22;
    } else if (m == 12) {    // вир: стара закручується, нова розкручується з неї
        vec2 d = (u - origin) * s;
        float l = length(d), far = length(max(origin, 1.0 - origin) * s), g = sin(PI * p);
        float an = 5.2 * g * g * exp(-l * 1.7), r = p * (far + 0.6) - 0.3;
        mat2 t = mat2(cos(an), sin(an), -sin(an), cos(an));
        vec2 v = mir(t * d * (1.0 - 0.25 * g * exp(-l * 2.0)) / s + origin);
        float k = smoothstep(r + 0.3, r - 0.3, l);
        c = mix(A(v), B(v), k) + accent.rgb * k * (1.0 - k) * g * 0.45;
    } else if (m == 13) {    // світло: засвітка пропалює стару, з неї проступає нова
        float n = fbm(u * s * 1.6 + vec2(p * 0.7, seed)), q = u.x * 0.7 + (1.0 - u.y) * 0.3 + (n - 0.5) * 0.55 - mix(-0.7, 1.7, p);
        float k = smoothstep(0.12, -0.12, q), l = exp(-q * q * 20.0);
        c = mix(A(u + vec2(l * 0.015, 0.0)), B(u - vec2(l * 0.015, 0.0)), k);
        vec3 leak = (accent.rgb * l * 0.6 + vec3(1.0) * pow(l, 6.0) * 0.22) * min(1.0, 6.0 * min(p, 1.0 - p));
        c = 1.0 - (1.0 - c) * (1.0 - clamp(leak, 0.0, 1.0));
    } else {                 // розчин: світлі місця проступають першими
        vec3 n = B((u - 0.5) / (1.05 - 0.05 * p) + 0.5);
        float lum = dot(n, vec3(0.3, 0.59, 0.11));
        c = mix(A((u - 0.5) / (1.0 + 0.05 * p) + 0.5), n, smoothstep(0.0, 1.0, clamp(p * 1.5 - (1.0 - lum) * 0.5, 0.0, 1.0)));
    }
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
