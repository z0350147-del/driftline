#version 440
layout(location = 0) in vec2 uv;
layout(location = 1) in vec4 look;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; float part; vec2 cell; vec2 res; };
layout(binding = 1) uniform sampler2D src;
const vec2 N = vec2(14.0, 8.0);
float h1(vec2 v) { v = fract(v * vec2(0.1031, 0.1030)); v += dot(v, v.yx + 33.33); return fract((v.x + v.y) * v.x * 7.13); }
// вузол сітки уламків: краї екрана рівні, решта зсунута
vec2 knot(vec2 i) {
    vec2 j = vec2(h1(i + 3.7), h1(i.yx + 19.1)) - 0.5;
    if (i.x < 0.5 || i.x > N.x - 0.5) j.x = 0.0;
    if (i.y < 0.5 || i.y > N.y - 0.5) j.y = 0.0;
    return (i + j * 0.62) / N;
}
float side(vec2 p, vec2 a, vec2 b) { vec2 e = b - a; return ((p.x - a.x) * e.y - (p.y - a.y) * e.x) / length(e); }
void main() {
    vec2 b = knot(cell + vec2(1, 0)) * res, c = knot(cell + vec2(0, 1)) * res, a = (part < 0.5 ? knot(cell) : knot(cell + 1.0)) * res, p = uv * res;
    float s = sign(side(c, a, b)), d = min(min(side(p, a, b) * s, side(p, b, c) * s), side(p, c, a) * s);
    // поки нічого не рухається, уламки трохи заходять один на одного, щоб не було щілин
    float in_ = clamp(d + mix(1.5, 0.5, look.w), 0.0, 1.0);
    if (in_ <= 0.0) discard;
    vec3 col = texture(src, clamp(uv, 0.0005, 0.9995)).rgb * mix(1.0, look.x, look.w);
    col += look.y * 0.55 + exp(-d * 0.55) * 0.75 * look.w;
    float al = in_ * look.z * qt_Opacity;
    fragColor = vec4(min(col, vec3(1.0)) * al, al);
}
