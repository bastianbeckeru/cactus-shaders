// Cactus: sky gradient, stars and sunset fan. Same as vanilla plus a halo around the sun.
#version 120

uniform mat4 gbufferModelViewInverse;

varying vec4 color;
//Direction of this sky vertex, world space.
varying vec3 skyPos;

void main()
{
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    gl_Position = gl_ProjectionMatrix * viewPos;
    skyPos = mat3(gbufferModelViewInverse) * viewPos.xyz + gbufferModelViewInverse[3].xyz;
    gl_FogFragCoord = length(skyPos);

    color = gl_Color;
}
