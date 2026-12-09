#version 330 core

in vec2 vPosition;
out vec4 FragColor;

uniform vec4 uBounds;
uniform float uArg0;
uniform vec4 uArg1;

void main() {
    float wave = 0.5 + 0.5 * sin(distance(vPosition, uBounds.xy + 0.5 * uBounds.zw) * uArg0);
    FragColor = uArg1 * wave;
}
