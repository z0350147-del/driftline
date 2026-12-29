#version 440
// хвилясте кільце зі значенням
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float value; vec2 res; vec4 tint; vec4 track; };
const float TAU = 6.2831853;
float radius(float a) { return res.x * 0.5 - 14.0 + sin(a * 12.0) * 3.5; }
vec2 at(float a) { return radius(a) * vec2(cos(a), sin(a)); }
float ink(float d) { return smoothstep(5.1, 3.9, d); }
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * res;
    float a = atan(p.y, p.x), r = length(p), slope = 42.0 * cos(a * 12.0) / radius(a);
    float d = abs(r - radius(a)) / sqrt(1.0 + slope * slope);
    float turn = fract((a + TAU * 0.25) / TAU), from = -TAU * 0.25;
    float full = ink(d), part = turn <= value ? full : 0.0;
    part = max(part, max(ink(distance(p, at(from))), ink(distance(p, at(from + TAU * value)))));
    vec4 c = track * full;
    fragColor = (tint * part + c * (1.0 - part * tint.a)) * qt_Opacity;
}
