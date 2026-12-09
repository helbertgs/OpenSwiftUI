#version 330 core

in vec2 vPosition;
out vec4 FragColor;

uniform sampler2D uImage;
// Maps device space to tile space, where one tile spans 0...1 in both axes (y-down, top-left origin).
uniform mat3 uTextureTransform;
// The tile inside the image in unit space: x, y, width, height.
uniform vec4 uSourceRect;
uniform float uOpacity;
// 1 when the texture holds straight (not premultiplied) alpha.
uniform int uStraightAlpha;
// 1 when the texture holds sRGB-encoded gray in its red channel.
uniform int uEncodedGray;

vec3 srgbToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void main() {
    vec2 tile = (uTextureTransform * vec3(vPosition, 1.0)).xy;
    tile = tile - floor(tile);
    vec2 uv = uSourceRect.xy + tile * uSourceRect.zw;
    vec4 texel = texture(uImage, uv);
    if (uEncodedGray != 0) {
        texel.rgb = srgbToLinear(texel.rgb);
    }
    if (uStraightAlpha != 0) {
        texel.rgb *= texel.a;
    }
    FragColor = texel * uOpacity;
}
