#version 330 core

out vec4 FragColor;

// Premultiplied linear source and destination, read by pixel with texelFetch.
uniform sampler2D uSource;
uniform sampler2D uDestination;
// GraphicsContext.BlendMode.rawValue.
uniform int uMode;
uniform float uOpacity;
// Where each texture starts, relative to this framebuffer: texel = fragment + offset (bottom-left origin).
uniform ivec2 uSourceOffset;
uniform ivec2 uDestinationOffset;

// The separable modes. Colors are straight. Mode numbers are BlendMode raw values.
float blendChannel(int mode, float backdrop, float source) {
    if (mode == 1) {
        return min(backdrop, source);
    } else if (mode == 2) {
        return backdrop * source;
    } else if (mode == 3) {
        return backdrop >= 1.0 ? 1.0 : (source <= 0.0 ? 0.0 : 1.0 - min(1.0, (1.0 - backdrop) / source));
    } else if (mode == 4) {
        return max(0.0, backdrop + source - 1.0);
    } else if (mode == 5) {
        return max(backdrop, source);
    } else if (mode == 6) {
        return backdrop + source - backdrop * source;
    } else if (mode == 7) {
        return backdrop == 0.0 ? 0.0 : (source >= 1.0 ? 1.0 : min(1.0, backdrop / (1.0 - source)));
    } else if (mode == 8) {
        return min(1.0, backdrop + source);
    } else if (mode == 9) {
        // overlay is hard light with the layers swapped
        return backdrop <= 0.5
            ? source * 2.0 * backdrop
            : source + (2.0 * backdrop - 1.0) - source * (2.0 * backdrop - 1.0);
    } else if (mode == 10) {
        if (source <= 0.5) {
            return backdrop - (1.0 - 2.0 * source) * backdrop * (1.0 - backdrop);
        }
        float curve = backdrop <= 0.25
            ? ((16.0 * backdrop - 12.0) * backdrop + 4.0) * backdrop
            : sqrt(backdrop);
        return backdrop + (2.0 * source - 1.0) * (curve - backdrop);
    } else if (mode == 11) {
        return source <= 0.5
            ? backdrop * 2.0 * source
            : backdrop + (2.0 * source - 1.0) - backdrop * (2.0 * source - 1.0);
    } else if (mode == 12) {
        return abs(backdrop - source);
    } else if (mode == 13) {
        return backdrop + source - 2.0 * backdrop * source;
    }
    return source;
}

float luminosity(vec3 color) {
    return 0.3 * color.r + 0.59 * color.g + 0.11 * color.b;
}

float saturation(vec3 color) {
    return max(max(color.r, color.g), color.b) - min(min(color.r, color.g), color.b);
}

vec3 clipColor(vec3 color) {
    float level = luminosity(color);
    float lowest = min(min(color.r, color.g), color.b);
    float highest = max(max(color.r, color.g), color.b);
    vec3 result = color;
    if (lowest < 0.0) {
        result = vec3(level) + (result - level) * (level / (level - lowest));
    }
    if (highest > 1.0) {
        result = vec3(level) + (result - level) * ((1.0 - level) / (highest - level));
    }
    return result;
}

vec3 setLuminosity(vec3 color, float level) {
    return clipColor(color + (level - luminosity(color)));
}

vec3 setSaturation(vec3 color, float level) {
    float lowest = min(min(color.r, color.g), color.b);
    float highest = max(max(color.r, color.g), color.b);
    if (highest <= lowest) {
        return vec3(0.0);
    }
    return (color - lowest) * (level / (highest - lowest));
}

// hue 14, saturation 15, color 16, luminosity 17
vec3 nonSeparableBlend(int mode, vec3 backdrop, vec3 source) {
    if (mode == 14) {
        return setLuminosity(setSaturation(source, saturation(backdrop)), luminosity(backdrop));
    } else if (mode == 15) {
        return setLuminosity(setSaturation(backdrop, saturation(source)), luminosity(backdrop));
    } else if (mode == 16) {
        return setLuminosity(source, luminosity(backdrop));
    }
    return setLuminosity(backdrop, luminosity(source));
}

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec4 destination = texelFetch(uDestination, pixel + uDestinationOffset, 0);
    vec4 sourcePremultiplied = texelFetch(uSource, pixel + uSourceOffset, 0) * uOpacity;
    float sourceAlpha = sourcePremultiplied.a;
    float destinationAlpha = destination.a;
    vec3 source = sourceAlpha > 0.0 ? sourcePremultiplied.rgb / sourceAlpha : vec3(0.0);
    vec3 backdrop = destinationAlpha > 0.0 ? destination.rgb / destinationAlpha : vec3(0.0);
    vec3 blended = uMode >= 14
        ? nonSeparableBlend(uMode, backdrop, source)
        : vec3(
            blendChannel(uMode, backdrop.r, source.r),
            blendChannel(uMode, backdrop.g, source.g),
            blendChannel(uMode, backdrop.b, source.b)
        );
    vec3 color = (1.0 - sourceAlpha) * destination.rgb
        + (1.0 - destinationAlpha) * sourcePremultiplied.rgb
        + sourceAlpha * destinationAlpha * blended;
    float alpha = sourceAlpha + destinationAlpha - sourceAlpha * destinationAlpha;
    FragColor = vec4(color, alpha);
}
