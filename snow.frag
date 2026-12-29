#version 440
// сніг: чотири шари сітки, у кожній клітинці одна сніжинка
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; vec2 res; };
float h(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
void main() {
    vec2 px = qt_TexCoord0 * res;
    float a = 0.0;
    for (int i = 0; i < 4; i++) {
        float k = float(i) / 3.0, cell = mix(210.0, 330.0, k), r = mix(1.3, 3.4, k);
        // t проходить 0..1 за 120 с; кожен шар зсувається на ціле число клітинок, тому повтор непомітний
        float col = floor(px.x / cell), run = i == 0 ? 16.0 : i == 1 ? 24.0 : i == 2 ? 32.0 : 40.0;
        float y = px.y / cell - t * run + h(vec2(col, float(i))) * 9.0;
        vec2 id = vec2(col, mod(floor(y), 8.0)) + float(i) * 17.0;
        vec2 at = vec2(0.25 + 0.5 * h(id) + 0.12 * sin(6.2832 * (t * 24.0 + h(id + 3.0))), 0.2 + 0.6 * h(id + 7.0));
        float d = length((vec2(px.x / cell - col, fract(y)) - at) * cell);
        a = max(a, smoothstep(r + 0.7, r - 0.7, d) * mix(0.4, 0.8, k));
    }
    fragColor = vec4(a) * qt_Opacity;
}
