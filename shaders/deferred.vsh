#version 120
// Cactus: fullscreen pass after opaque geometry, before water and other translucents.

varying vec2 texcoord;

void main()
{
    gl_Position = ftransform();
    texcoord = gl_MultiTexCoord0.xy;
}
