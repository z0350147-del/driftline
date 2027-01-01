#version 440
// святковий стіл поверх шпалери: ніч, сяйво, сніг і гірлянда
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; vec2 res; vec4 accent; float night; };
float h1(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float n1(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
vec3 bulb(float k) { k = mod(k, 5.0); return k < 1.0 ? vec3(1.0, 0.74, 0.28) : k < 2.0 ? vec3(1.0, 0.30, 0.38) : k < 3.0 ? vec3(0.34, 0.74, 1.0) : k < 4.0 ? vec3(0.45, 0.95, 0.50) : vec3(0.82, 0.52, 1.0); }
void main() {
    float asp = res.x / res.y; vec2 u = qt_TexCoord0, p = vec2(u.x * asp, u.y);
    float dark = mix(0.80, 0.46, smoothstep(0.0, 0.9, u.y)) * night;
    vec3 c = vec3(0.020, 0.028, 0.085) * dark;
    for (int j = 0; j < 2; j++) {       // сяйво: дві завіси
        float s = float(j), y = 0.20 + 0.10 * s + 0.09 * n1(vec2(p.x * 1.3 + t * 0.035, s * 9.0 + t * 0.03)) + 0.05 * sin(p.x * 2.1 + t * 0.12 + s * 2.0);
        float v = y + 0.16 - u.y, ray = 0.45 + 0.55 * n1(vec2(p.x * 17.0 + t * 0.25 * (1.0 - 2.0 * s), s * 5.0 + t * 0.1));
        float a = smoothstep(0.0, 0.03, v) * exp(-max(v, 0.0) * (6.0 + 5.0 * n1(vec2(p.x * 3.0 - t * 0.06, 3.0 + s)))) * ray;
        c += mix(vec3(0.16, 0.95, 0.62), vec3(0.62, 0.30, 1.0), clamp(v * 4.0 + s * 0.35, 0.0, 1.0)) * a * (0.62 - 0.16 * s);
    }
    for (int j = 0; j < 5; j++) {       // сніг: далекий дрібний, близький великий і м'який
        float s = float(j), z = 22.0 - 4.2 * s, f = 0.035 + 0.022 * s;
        vec2 g = vec2(p.x + 0.025 * sin(t * 0.5 + p.y * 3.0 + s * 2.0) + t * 0.008 * (s - 1.0), p.y - t * f) * z; vec2 id = floor(g), e = fract(g) - 0.5;
        float k = h1(id + s * 31.0);
        if (k > 0.5) { e -= (vec2(h1(id + 7.0), h1(id + 13.0)) - 0.5) * 0.7; float r = 0.035 + 0.045 * h1(id + 3.0); c += vec3(0.92, 0.95, 1.0) * smoothstep(r, r * (0.55 - 0.10 * s), length(e)) * (0.38 + 0.11 * s); }
    }
    // гірлянда вздовж верхнього краю
    float w = asp / floor(asp * 3.4), x = p.x / w, cell = floor(x), f = fract(x), dip = 0.030 + 0.014 * h1(vec2(cell, 4.0));
    float sway = 0.0022 * sin(t * 0.9 + cell), y = 0.004 + 4.0 * f * (1.0 - f) * dip + sway * f * (1.0 - f) * 4.0, slope = 4.0 * (1.0 - 2.0 * f) * dip / w;
    float wire = abs(p.y - y) / sqrt(1.0 + slope * slope), cover = smoothstep(0.0016, 0.0006, wire) * 0.85;
    c *= 1.0 - cover;
    float n = 7.0, b = clamp(floor(f * n), 0.0, n - 1.0), bf = (b + 0.5) / n; vec2 at = vec2((cell + bf) * w, 0.004 + 4.0 * bf * (1.0 - bf) * dip + sway + 0.0085);
    float id = cell * n + b, d = length((p - at) * vec2(1.25, 1.0));
    // вогники біжать хвилею, часом усі разом спалахують
    float on = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * 2.2 - id * 0.9), 2.0); on = mix(on, 1.0, pow(0.5 + 0.5 * sin(t * 0.7), 8.0));
    vec3 lamp = bulb(id);
    c += lamp * (exp(-d * d * 2600.0) * 0.55 + exp(-d * 34.0) * 0.28) * on;
    float body = smoothstep(0.0068, 0.0056, d); c = mix(c, mix(lamp * 0.35, mix(lamp, vec3(1.0), 0.55), on), body);
    float al = max(max(dark, cover), max(body, max(c.r, max(c.g, c.b))));
    fragColor = vec4(min(c, vec3(1.0)), clamp(al, 0.0, 1.0)) * qt_Opacity;
}
