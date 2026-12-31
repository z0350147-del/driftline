#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float off;      // як видно вимкнені крапки
    float soft;     // згладжування краю, у частках клітинки
    vec4 ink;
    vec4 tint;
    vec2 grid;
};
layout(binding = 1) uniform sampler2D src;
// один квадратик картинки src це одна крапка: червоний це яскравість, зелений це частка акценту
void main() {
    vec2 p = qt_TexCoord0 * grid, c = floor(p);
    vec4 t = texture(src, (c + 0.5) / grid);
    float d = length(p - c - 0.5), on = t.r;
    float a = smoothstep(0.42 + soft, 0.42 - soft, d) * mix(off, 1.0, on);
    fragColor = vec4(mix(ink.rgb, tint.rgb, t.g), 1.0) * a * qt_Opacity;
}
