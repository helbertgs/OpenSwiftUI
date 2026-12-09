#version 330 core

in vec2 vPosition;
out vec4 FragColor;
uniform vec2 uStartCenter;
uniform float uStartRadius;
uniform vec2 uEndCenter;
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


// One circle pair covers both radial and two-point (radial2) gradients.
float gradientPosition() {
    vec2 centerDelta = uEndCenter - uStartCenter;
    float radiusDelta = uEndRadius - uStartRadius;
    vec2 point = vPosition - uStartCenter;
    if (dot(centerDelta, centerDelta) < 1.0e-12) {
        float d = length(point);
        return radiusDelta != 0.0 ? (d - uStartRadius) / radiusDelta : (d < uStartRadius ? 0.0 : 1.0);
    }
    float a = dot(centerDelta, centerDelta) - radiusDelta * radiusDelta;
    float b = dot(point, centerDelta) + uStartRadius * radiusDelta;
    float c = dot(point, point) - uStartRadius * uStartRadius;
    if (abs(a) < 1.0e-12) {
        return abs(b) > 1.0e-12 ? c / (2.0 * b) : 0.0;
    }
    float discriminant = b * b - a * c;
    if (discriminant < 0.0) {
        return 0.0;
    }
    float root = sqrt(discriminant);
    float s1 = (b + root) / a;
    float s2 = (b - root) / a;
    float high = max(s1, s2);
    float low = min(s1, s2);
    if (uStartRadius + high * radiusDelta >= 0.0) {
        return high;
    }
    if (uStartRadius + low * radiusDelta >= 0.0) {
        return low;
    }
    return 0.0;
}

void main() {
    FragColor = evaluateStops(gradientPosition());
}
