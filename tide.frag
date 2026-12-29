#version 440
// вода: дві хвилі, задня прозора
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float level; float phase; float len; vec2 res; vec4 tint; };
float wave(vec2 p, float shift) { return smoothstep(-0.7, 0.7, p.y - (res.y * (1.0 - level) + 7.0 + sin(p.x / len + phase + shift) * 5.0)); }
void main() {
    vec2 p = qt_TexCoord0 * res;
    float a = level <= 0.0 ? 0.0 : max(wave(p, 0.0), 0.4 * wave(p, 2.2));
    fragColor = tint * a * qt_Opacity;
}
