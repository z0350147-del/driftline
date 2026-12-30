#version 440
// похила картка шпалери: заокруглений паралелограм, обрізка під розмір, обвід і сяйво
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float skew;     // нахил: зсув по x на піксель висоти
    float light;    // яскравість картинки
    float glow;     // обвід і сяйво
    float shift;    // паралакс усередині картки, -1..1
    float shown;    // картинка вже завантажена
    float ratio;    // ширина картинки до висоти
    float rad;
    vec2 res;       // розмір елемента
    vec2 box;       // розмір самої картки
    vec4 accent;
};
layout(binding = 1) uniform sampler2D pic;
void main() {
    vec2 q = (qt_TexCoord0 - 0.5) * res;
    q.x += q.y * skew;
    vec2 e = abs(q) - box * 0.5 + rad;
    float d = (length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - rad) / sqrt(1.0 + skew * skew);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    // картинка стоїть рівно, хилиться лише рамка: тому додаємо назад нахил
    vec2 span = vec2(box.x + box.y * abs(skew), box.y);
    vec2 v = vec2(q.x - q.y * skew, q.y) / span;
    float have = span.x / span.y;
    v *= have > ratio ? vec2(1.0, ratio / have) : vec2(have / ratio, 1.0);
    float room = have > ratio ? 0.0 : 0.5 * (1.0 - have / ratio);
    v = v * 0.96 + 0.5 + vec2(shift * room * 0.8, 0.0);
    vec3 c = mix(vec3(0.10), texture(pic, clamp(v, 0.002, 0.998)).rgb, shown) * light;
    c += (1.0 - smoothstep(0.0, 1.6, abs(d + 1.0))) * 0.16;
    float line = smoothstep(-4.2, -3.2, d) * glow;
    c = mix(c, accent.rgb, line);
    float out1 = max(d, 0.0);
    float dark = exp(-out1 / 14.0) * 0.45, halo = exp(-out1 / 9.0) * 0.32 * glow;
    float cut = smoothstep(0.0, 14.0, min(min(qt_TexCoord0.x, 1.0 - qt_TexCoord0.x) * res.x, min(qt_TexCoord0.y, 1.0 - qt_TexCoord0.y) * res.y));
    vec4 o = vec4(accent.rgb * halo, max(dark, halo)) * cut;
    fragColor = mix(o, vec4(c, 1.0), inside) * qt_Opacity;
}
