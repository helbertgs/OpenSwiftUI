#version 330 core

out vec4 FragColor;

// Premultiplied linear source, and a mask whose alpha channel is the coverage.
uniform sampler2D uSource;
uniform sampler2D uMask;
uniform float uOpacity;
// Where the source and mask textures start, relative to this framebuffer: texel = fragment + uOffset (bottom-left origin).
uniform ivec2 uOffset;
// 1 keeps the source where the mask is empty.
uniform int uInvertMask;

void main() {
    ivec2 pixel = ivec2(gl_FragCoord.xy) + uOffset;
    float coverage = texelFetch(uMask, pixel, 0).a;
    if (uInvertMask != 0) {
        coverage = 1.0 - coverage;
    }
    FragColor = texelFetch(uSource, pixel, 0) * (coverage * uOpacity);
}
