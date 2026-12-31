#version 440
// уламок екрана: одна половина клітинки, що летить від центру й перевертається
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 uv;
layout(location = 1) out vec4 look;     // світло, відблиск, прозорість
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float part; vec2 cell; vec2 res; };
const vec2 N = vec2(14.0, 8.0);
float h1(vec2 v) { v = fract(v * vec2(0.1031, 0.1030)); v += dot(v, v.yx + 33.33); return fract((v.x + v.y) * v.x * 7.13); }
// вузол сітки уламків: краї екрана рівні, решта зсунута
vec2 knot(vec2 i) {
    vec2 j = vec2(h1(i + 3.7), h1(i.yx + 19.1)) - 0.5;
    if (i.x < 0.5 || i.x > N.x - 0.5) j.x = 0.0;
    if (i.y < 0.5 || i.y > N.y - 0.5) j.y = 0.0;
    return (i + j * 0.62) / N;
}
void main() {
    vec2 a = knot(cell), b = knot(cell + vec2(1, 0)), c = knot(cell + vec2(0, 1)), d = knot(cell + 1.0);
    vec2 mid = part < 0.5 ? (a + b + c) / 3.0 : (b + c + d) / 3.0;
    uv = (cell - 0.35 + qt_MultiTexCoord0 * 1.7) / N;
    vec2 m = mid * res, o = (uv - mid) * res;
    vec2 away = (mid - 0.5) * vec2(res.x / res.y, 1.0);
    float far = length(away), r1 = h1(cell * 1.7 + part * 5.0 + 2.0), r2 = h1(cell.yx * 2.3 + part * 9.0 + 7.0), r3 = h1(cell + part * 3.0 + 41.0);
    float s = max(0.0, t - far * 0.16);
    // спершу удар, потім політ
    float go = s + 0.12 * (1.0 - exp(-s * 9.0));
    vec3 ax = normalize(vec3(r1 - 0.5, r2 - 0.5, (r3 - 0.5) * 0.7) + 0.001);
    float an = go * (2.0 + 5.0 * r2);
    float ca = cos(an), sa = sin(an);
    vec3 p = vec3(o, 0.0); p = p * ca + cross(ax, p) * sa + ax * dot(ax, p) * (1.0 - ca);
    vec3 n = vec3(0, 0, 1); n = n * ca + cross(ax, n) * sa + ax * dot(ax, n) * (1.0 - ca);
    vec2 dir = normalize(away + (vec2(r1, r2) - 0.5) * 0.25 + 0.0001);
    vec2 pos = m + (dir * (0.35 + 0.75 * r3) * go + vec2(0.0, 1.05 * go * go - 0.22 * r1 * go)) * res.y;
    if (t < 0.0) {
        float w = (t + 0.5) * 2.0; w *= w;
        pos += (dir * 0.006 * w + 0.0035 * w * vec2(sin(t * (150.0 + 60.0 * r1) + r2 * 40.0), cos(t * (140.0 + 70.0 * r2) + r1 * 40.0))) * res.y;
    }
    float z = p.z / res.y + go * (r1 * 1.1 - 0.15);
    float k = 1.0 / max(0.12, 1.0 - z * 0.75);
    vec2 q = res * 0.5 + (pos + p.xy - res * 0.5) * k;
    look = vec4(0.35 + 0.65 * abs(n.z), pow(max(0.0, 1.0 - abs(abs(n.z) - 0.72) * 5.0), 2.0) * step(0.001, s), 1.0 - smoothstep(1.5, 2.3, t), max(smoothstep(0.0, 0.05, s), smoothstep(-0.5, -0.1, t) * 0.5));
    gl_Position = qt_Matrix * vec4(q, 0.0, 1.0);
}
