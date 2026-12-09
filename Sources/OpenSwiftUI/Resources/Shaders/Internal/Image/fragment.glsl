#version 330 core

in vec2 vTextureCoordinate;
out vec4 FragColor;

uniform sampler2D uImage;
// 1 when the texture holds straight (not premultiplied) alpha.
uniform int uStraightAlpha;
// Linear and premultiplied. Used only when uIsTemplate is 1.
uniform vec4 uTint;
// 1 for template images: the texture alpha is a mask filled with uTint.
uniform int uIsTemplate;
uniform float uOpacity;
// 1 when the texture holds sRGB-encoded gray in its red channel (an R8 texture the hardware does not decode).
uniform int uEncodedGray;

vec3 srgbToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void main() {
    vec4 texel = texture(uImage, vTextureCoordinate);
    if (uEncodedGray != 0) {
        texel.rgb = srgbToLinear(texel.rgb);
    }
    if (uStraightAlpha != 0) {
        texel.rgb *= texel.a;
    }
    if (uIsTemplate != 0) {
        texel = uTint * texel.a;
    }
    FragColor = texel * uOpacity;
}
