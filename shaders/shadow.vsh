// Cactus: shadow pass. Renders shadow casters from the sun into a distorted shadow map.
#version 120

#include "/lib/settings.glsl"
#include "/lib/shadow_space.glsl"

attribute float mc_Entity;
//False in the Nether and the End: no sun, so nothing is drawn into the shadow map there.
uniform bool hasSkylight;

varying vec4 color;
varying vec2 coord0;
// 1 for leaves: they cast a solid shadow instead of a dotted one.
varying float solid;

void main()
{
    gl_Position = ftransform();
    gl_Position.xyz = distortShadow(gl_Position.xyz);

    // Water does not cast shadows (shadowTranslucent already keeps it out), and nothing does without a sky (Nether, End): push it outside
    // the clip volume, so the GPU skips rasterizing it. (Iris cannot turn the pass off per
    // dimension without a separate copy of the pack for each one.)
    if (mc_Entity == 2.0 || !hasSkylight) gl_Position = vec4(10.0, 10.0, 10.0, 1.0);

    solid = (mc_Entity == 3.0) ? 1.0 : 0.0;
    color = gl_Color;
    coord0 = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
}
