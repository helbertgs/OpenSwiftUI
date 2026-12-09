#version 330 core

in vec2 vPosition;
out vec4 FragColor;

// A premultiplied linear color: the first argument of the shader.
uniform vec4 uArg0;

void main() {
    FragColor = uArg0;
}
