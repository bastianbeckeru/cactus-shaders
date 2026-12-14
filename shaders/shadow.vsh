// Cactus: shadow pass. Renders shadow casters from the sun into a distorted shadow map.
#version 120

#include "/lib/settings.glsl"
#include "/lib/shadow_space.glsl"
#ifdef WAVING_PLANTS
uniform float rainStrength;
#include "/lib/waving.glsl"
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform vec3 cameraPosition;
#endif

attribute float mc_Entity;
//False in the Nether and the End: no sun, so nothing is drawn into the shadow map there.
uniform bool hasSkylight;

varying vec4 color;
varying vec2 coord0;
// 1 for leaves: they cast a solid shadow instead of a dotted one.
varying float solid;

void main()
{
#ifdef WAVING_PLANTS
    //Same sway as in the gbuffers, so the shadows follow the plants.
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    vec3 world = mat3(shadowModelViewInverse) * viewPos.xyz + shadowModelViewInverse[3].xyz + cameraPosition;
    viewPos.xyz += mat3(shadowModelView) * windOffset(world, mc_Entity);
    gl_Position = gl_ProjectionMatrix * viewPos;
#else
    gl_Position = ftransform();
#endif
    gl_Position.xyz = distortShadow(gl_Position.xyz);

    // Nothing casts shadows without a sky (Nether, End): push it outside the clip volume, so the
    // GPU skips rasterizing it. (Iris cannot turn the pass off per dimension without a separate
    // copy of the pack for each one.) Water never gets here: shadowTranslucent keeps it out.
    if (!hasSkylight) gl_Position = vec4(10.0, 10.0, 10.0, 1.0);

    solid = (mc_Entity == 3.0) ? 1.0 : 0.0;
    color = gl_Color;
    coord0 = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
}
