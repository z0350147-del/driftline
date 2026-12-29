#version 440
// завіса запуску: темна вода, що відкриває стіл. open від 0 до 1
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float open;
    float beam;
    float mode;
    float t;
    vec2 res;
    vec4 accent;
};
void main() {
    vec2 u = qt_TexCoord0;
    float asp = res.x / max(res.y, 1.0);
    // повільне сяйво в темряві
    vec2 g1 = (u - vec2(0.5 + 0.22 * sin(t * 0.9), 0.62 + 0.08 * cos(t * 1.3))) * vec2(asp, 1.4);
    vec2 g2 = (u - vec2(0.5 - 0.26 * cos(t * 0.7), 0.4)) * vec2(asp, 1.6);
    vec3 col = vec3(0.022, 0.02, 0.04) + accent.rgb * (0.13 * exp(-dot(g1, g1) * 3.0) + 0.07 * exp(-dot(g2, g2) * 4.0));
    float dither = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) / 255.0;
    col += dither;
    float al = 1.0, px = 1.5 / res.y;
    int m = int(mode + 0.5);
    if (m == 0) {            // відплив
        float am = 0.03 + 0.03 * sin(3.14159 * open);
        float e = -0.2 + 1.4 * open + am * sin(u.x * 6.0 + t * 3.0) + am * 0.5 * sin(u.x * 13.0 - t * 4.0);
        float e2 = e - 0.05 - 0.025 * sin(u.x * 5.0 - t * 2.6), e3 = e2 - 0.045 - 0.02 * sin(u.x * 4.0 + t * 2.0);
        float f1 = smoothstep(e - px, e + px, u.y), f2 = smoothstep(e2 - px, e2 + px, u.y), f3 = smoothstep(e3 - px, e3 + px, u.y);
        col += accent.rgb * exp(-max(0.0, u.y - e) * 26.0) * 0.5 * smoothstep(0.0, 0.1, open);
        al = max(f1, max(f2 * 0.55, f3 * 0.25));
        col = mix(accent.rgb * 0.75, col, f1);
    } else if (m == 1) {     // промінь: лінія світла розсуває темряву
        float h = open * 0.56, d = abs(u.y - 0.5);
        al = smoothstep(h - px, h + px, d + (open <= 0.0 ? 1.0 : 0.0));
        float len = smoothstep(beam * 0.55, beam * 0.55 - 0.2, abs(u.x - 0.5)) * step(0.001, beam);
        float glow = exp(-abs(d - h) * 240.0) + 0.35 * exp(-abs(d - h) * 32.0);
        float gl = glow * len * (1.0 - open);
        col += accent.rgb * gl; al = max(al, min(1.0, gl));
    } else {                 // коло: відкривається з острова
        float r = open * length(vec2(asp * 0.5, 1.0)) * 1.05, l = length((u - vec2(0.5, 0.024)) * vec2(asp, 1.0));
        al = open <= 0.0 ? 1.0 : smoothstep(r - px, r + px, l);
        col += accent.rgb * exp(-abs(l - r) * 34.0) * 0.6 * step(0.001, open) * (1.0 - open);
    }
    fragColor = vec4(col * al, al) * qt_Opacity;
}
