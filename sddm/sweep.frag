#version 440
// зміна теми: старий вигляд розступається хвилею від кнопки
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float ring; float far; vec2 from; vec2 res; vec4 glow; };
layout(binding = 1) uniform sampler2D shot;
void main() {
    vec2 v = qt_TexCoord0 * res - from; float d = length(v), a = atan(v.y, v.x), s = res.y / 1080.0, left = max(0.0, 1.0 - ring / far) * smoothstep(40.0, 420.0, ring / (res.y / 1080.0));
    float fade = max(0.0, 1.0 - ring / far);
    float e = ring + s * left * (16.0 * sin(a * 9.0 + ring * 0.012 / s) + 9.0 * sin(a * 17.0 - ring * 0.02 / s));
    float keep = ring <= 0.0 ? 1.0 : smoothstep(e - s, e + s, d);
    float rim = ring <= 0.0 ? 0.0 : exp(-max(0.0, d - e) / (34.0 * s)) * keep * 0.55 * fade;
    vec3 c = mix(texture(shot, qt_TexCoord0).rgb, glow.rgb, rim);
    fragColor = vec4(c, 1.0) * keep * qt_Opacity;
}
