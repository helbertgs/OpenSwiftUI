#version 330 core

in vec2 vPosition;
out vec4 FragColor;
uniform mat3 uGradientTransform;
uniform float uStartRadius;
uniform float uEndRadius;

// BEGIN stops
// Canonical copy: ShapeStyle/LinearGradient/fragment.glsl. Keep the four copies byte-identical (ShaderUniformContractTests).
const int MAX_COLOR_STOPS = 128;
uniform int uStopCount;
uniform vec4 uColors[MAX_COLOR_STOPS];
uniform float uLocations[MAX_COLOR_STOPS];
uniform int uSpread;
uniform int uLinearColor;

// 0 = pad, 1 = repeat, 2 = mirror.
float applySpread(float t) {
    if (uSpread == 1) {
        return t - floor(t);
    }
    if (uSpread == 2) {
        float phase = t - 2.0 * floor(t / 2.0);
        return phase <= 1.0 ? phase : 2.0 - phase;
    }
    return clamp(t, 0.0, 1.0);
}

vec3 srgbToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// Interpolates the straight stop colors (sRGB-encoded, or linear when uLinearColor is 1), then converts to linear and premultiplies.
vec4 evaluateStops(float t) {
    if (uStopCount <= 0) {
        return vec4(0.0);
    }
    float p = applySpread(t);
    vec4 c;
    if (uStopCount == 1 || p <= uLocations[0]) {
        c = uColors[0];
    } else if (p >= uLocations[uStopCount - 1]) {
        c = uColors[uStopCount - 1];
    } else {
        int upper = 1;
        for (int i = 1; i < MAX_COLOR_STOPS - 1; i++) {
            if (upper >= uStopCount - 1 || uLocations[upper] >= p) {
                break;
            }
            upper++;
        }
        float span = uLocations[upper] - uLocations[upper - 1];
        float f = span > 0.0 ? (p - uLocations[upper - 1]) / span : 1.0;
        c = mix(uColors[upper - 1], uColors[upper], f);
    }
    vec3 rgb = uLinearColor == 1 ? c.rgb : srgbToLinear(c.rgb);
    return vec4(rgb * c.a, c.a);
}
// END stops


// uGradientTransform maps device space to the unit space of the ellipse: its center is the origin and its width and height are 1.
float gradientPosition() {
    vec2 p = (uGradientTransform * vec3(vPosition, 1.0)).xy;
    float d = length(p);
    return uEndRadius != uStartRadius ? (d - uStartRadius) / (uEndRadius - uStartRadius) : (d < uStartRadius ? 0.0 : 1.0);
}

void main() {
    FragColor = evaluateStops(gradientPosition());
}
