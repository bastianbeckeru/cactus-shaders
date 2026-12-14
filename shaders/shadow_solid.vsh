// Cactus: shadow pass for solid terrain (stone, dirt, logs...), most of what the shadow map holds.
// Same position as shadow.vsh, without the texture coordinates: nothing here is cut out.
#version 120

#include "/lib/settings.glsl"
#include "/lib/shadow_space.glsl"

//False in the Nether and the End: nothing is drawn into the shadow map there (see shadow.vsh).
uniform bool hasSkylight;

void main()
{
    gl_Position = ftransform();
    gl_Position.xyz = distortShadow(gl_Position.xyz);
    if (!hasSkylight) gl_Position = vec4(10.0, 10.0, 10.0, 1.0);
}
