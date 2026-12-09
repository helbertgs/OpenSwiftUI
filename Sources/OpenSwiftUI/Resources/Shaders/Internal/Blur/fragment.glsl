#version 330 core

out vec4 FragColor;

uniform sampler2D uSource;
// (1, 0) for the horizontal pass, (0, 1) for the vertical pass.
uniform ivec2 uDirection;
uniform float uSigma;
uniform int uRadius;
// 4 blurs red, green, blue and alpha. 1 blurs alpha only and writes it to every channel.
uniform int uChannels;

// One pass of a separable Gaussian over the alpha channel. The source reads as zero outside its size, like the software renderer.
void main() {
    ivec2 size = textureSize(uSource, 0);
    ivec2 pixel = ivec2(gl_FragCoord.xy);
    vec4 total = vec4(0.0);
    float weightSum = 0.0;
    for (int step = -uRadius; step <= uRadius; step++) {
        float weight = exp(-float(step * step) / (2.0 * uSigma * uSigma));
        weightSum += weight;
        ivec2 coordinate = pixel + uDirection * step;
        if (coordinate.x >= 0 && coordinate.y >= 0 && coordinate.x < size.x && coordinate.y < size.y) {
            total += texelFetch(uSource, coordinate, 0) * weight;
        }
    }
    vec4 value = total / weightSum;
    FragColor = uChannels == 4 ? value : vec4(value.a);
}
