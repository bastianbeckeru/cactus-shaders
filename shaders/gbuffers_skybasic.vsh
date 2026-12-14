// Pixel: sky gradient, stars and sunset fan. Same as vanilla plus a halo around the sun.
#version 120

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 sunPosition;

varying vec4 color;
//Direction of this sky vertex and of the sun, world space.
varying vec3 skyPos;
varying vec3 sunDir;

void main()
{
    vec3 pos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    pos = (gbufferModelViewInverse * vec4(pos,1)).xyz;

    gl_Position = gl_ProjectionMatrix * gbufferModelView * vec4(pos,1);
    gl_FogFragCoord = length(pos);

    color = gl_Color;
    skyPos = pos;
    sunDir = normalize(mat3(gbufferModelViewInverse) * sunPosition);
}
