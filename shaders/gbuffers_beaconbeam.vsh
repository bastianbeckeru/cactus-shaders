// Cactus: beacon beam. A light source: no lighting, only vanilla fog.
#version 120

varying vec4 color;
varying vec2 coord0;

void main()
{
    gl_Position = ftransform();
    gl_FogFragCoord = length((gl_ModelViewMatrix * gl_Vertex).xyz);
    color = gl_Color;
    coord0 = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
}
