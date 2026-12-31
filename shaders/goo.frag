#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    vec4 a;      // острів: x, y, ширина, висота
    vec4 b;      // крапля
    float ra;
    float rb;
    float k;     // наскільки "липка" вода
    vec4 tint;
};
float box(vec2 p, vec4 r, float rad) {
    rad = min(rad, min(r.z, r.w) * 0.5);
    vec2 q = abs(p - r.xy - r.zw * 0.5) - r.zw * 0.5 + rad;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
}
void main() {
    vec2 p = qt_TexCoord0 * res;
    float da = box(p, a, ra);
    float db = box(p, b, rb);
    float s = max(k, 0.001);
    float h = clamp(0.5 + 0.5 * (db - da) / s, 0.0, 1.0);
    float d = mix(db, da, h) - s * h * (1.0 - h);
    // м'який край завширшки півтора фізичні пікселі за будь-якого масштабу
    float aa = 0.75 * fwidth(p.x);
    float all = 1.0 - smoothstep(-aa, aa, d);
    float own = 1.0 - smoothstep(-aa, aa, da);
    // острів уже намальований сам: додаємо лише те, чого бракує, щоб край не
    // накладався двічі (і щоб не закрити його вміст)
    float cover = own > 0.999 ? 0.0 : clamp((all - own) / (1.0 - own), 0.0, 1.0);
    fragColor = tint * cover * qt_Opacity;
}
