#version 330 core

// uColor is linear and premultiplied by its opacity.
uniform vec4 uColor;
out vec4 FragColor;

void main() {
    FragColor = uColor;
}
