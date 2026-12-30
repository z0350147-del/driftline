#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float edge;     // 1: краї розчиняються
    vec4 tint;
    vec2 size;
    mat4 lv;        // 16 рівнів звуку: від середини до країв
};
float level(float x) {
    float p = abs(x - 0.5) * 30.0; int i = int(clamp(floor(p), 0.0, 14.0)); float f = smoothstep(0.0, 1.0, p - float(i));
    return mix(lv[i % 4][i / 4], lv[(i + 1) % 4][(i + 1) / 4], f);
}
void main() {
    vec2 uv = qt_TexCoord0; float y = 1.0 - uv.y, w = size.x / size.y, sum = 0.0, px = 1.0 / size.y;
    for (int i = 0; i < 3; i++) {
        float n = float(i), x = uv.x * w;
        float h = 0.40 - n * 0.10 + 0.055 * sin(x * (1.1 + n * 0.35) + time * (0.55 + n * 0.22) + n * 2.1) + 0.03 * sin(x * (2.6 - n * 0.4) - time * (0.8 - n * 0.15) + n);
        h += level(clamp(uv.x + (n - 1.0) * 0.018, 0.0, 1.0)) * (0.50 - n * 0.09);
        float body = smoothstep(px, -px, y - h);
        float deep = clamp((h - y) / 0.45, 0.0, 1.0);
        float a = body * (0.14 + n * 0.12) * (1.0 - deep) * (1.0 - deep * 0.5);      // світиться під гребенем, углиб тане
        a += exp(-abs(y - h) / px * 0.55) * (0.75 - n * 0.2);                                      // гребінь
        sum = sum + a * (1.0 - sum);
    }
    sum *= mix(1.0, smoothstep(0.0, 0.12, uv.x) * smoothstep(1.0, 0.88, uv.x) * smoothstep(0.0, 0.15, y), edge);
    fragColor = vec4(tint.rgb, 1.0) * clamp(sum, 0.0, 1.0) * qt_Opacity;
}
