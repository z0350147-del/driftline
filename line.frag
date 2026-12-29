#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    float flatW;
    float amp;
    float t;
    float energy;
    vec4 c1;
    vec4 c2;
    vec4 ages;
    vec2 ages2;
};

// хвиля від клавіші
float wave(float age, float d) {
    if (age >= 1.1) return 0.0;
    float q = (d - flatW - age * 850.0) / 50.0;
    return 22.0 * exp(-q * q) * (1.0 - age / 1.1);
}

void main() {
    vec2 p = qt_TexCoord0 * res;
    float u = qt_TexCoord0.x;
    float d = abs(p.x - res.x * 0.5);
    float side = smoothstep(0.0, 1.0, (d - flatW) / 240.0);
    float edge = sin(3.14159265 * u);
    float kick = (wave(ages.x, d) + wave(ages.y, d) + wave(ages.z, d) + wave(ages.w, d)
                + wave(ages2.x, d) + wave(ages2.y, d)) * side;
    vec4 col = mix(c2, c1, 1.0 - abs(u * 2.0 - 1.0));
    float taper = 0.2 + 0.8 * edge;

    vec3 widths = vec3(14.0, 1.6, 3.5);
    vec3 phases = vec3(0.0, 2.1, 0.0);
    vec3 speeds = vec3(1.0, 0.7, 1.0);
    vec3 alphas = vec3(0.18, 0.55, 1.0);
    vec4 result = vec4(0.0);
    for (int i = 0; i < 3; i++) {
        float y = res.y * 0.5 - kick
            + (sin(u * 9.4 + t * 1.2 * speeds[i] + phases[i]) * 26.0
             + sin(u * 21.0 - t * 2.0 * speeds[i] + phases[i] * 2.0) * 10.0)
              * edge * side * amp * (1.0 + energy);
        float dy = p.y - y;
        float slope = fwidth(y);
        float dist = abs(dy) / sqrt(1.0 + slope * slope);
        float a = clamp(widths[i] * taper * 0.5 - dist + 0.5, 0.0, 1.0) * alphas[i];
        result = vec4(col.rgb * a, a) + result * (1.0 - a);
    }
    fragColor = result * qt_Opacity;
}
