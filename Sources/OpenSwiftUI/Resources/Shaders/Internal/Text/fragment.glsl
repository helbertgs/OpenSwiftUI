#version 330 core

in vec2 vTextureCoordinate;
out vec4 FragColor;

uniform sampler2D uAtlas;
// Linear and premultiplied.
uniform vec4 uColor;

void main() {
    float coverage = texture(uAtlas, vTextureCoordinate).r;
    FragColor = uColor * coverage;
}
