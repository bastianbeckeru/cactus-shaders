// Cactus: shared body of gbuffers_textured and gbuffers_water. Water code is compiled only
// when WATER_PROGRAM is defined.

#include "/lib/settings.glsl"
#include "/lib/lighting.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#ifdef SHADOWS
#include "/lib/shadow_space.glsl"
#endif


#if defined WATER_PROGRAM || defined WAVING_PLANTS
uniform vec3 cameraPosition;
#endif
#ifdef WATER_PROGRAM
//1 for water (block id 2), 2 for ice (block id 8); glass and other translucents use the normal path.
varying float isWater;
//Camera-relative world position, and world normal.
varying vec3 worldPos;
varying vec3 worldNormal;
#endif

//Block ID from block.properties: 1 = flat plants, 2 = water, 3 = leaves, 4 = light sources,
//5-7 = plants that sway (lib/waving.glsl); they light like flat plants.
attribute float mc_Entity;

uniform mat4 gbufferModelViewInverse;
#ifdef WAVING_PLANTS
uniform mat4 gbufferModelView;
#endif
//World sun direction, per frame (shaders.properties), and 0-1 rain amount.
uniform vec3 pxSunDir;
uniform float rainStrength;
#ifdef WAVING_PLANTS
#include "/lib/waving.glsl"
#endif
//Darkness effect (Warden, sculk shrieker): 0-1, pulsing. Vanilla's lightmap already dims block
//light with it; the sun and sky light are Cactus's own, so they are dimmed here.
uniform float darknessLightFactor;
uniform sampler2D lightmap;
uniform int isEyeInWater;
#ifdef SHADOWS
//Shadow space matrices; world light direction (sun by day, moon by night) and 0-1 daylight
//(0 at night and in rain), per frame (shaders.properties).
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform vec3 pxShadowLightDir;
#endif

varying vec4 color;
varying vec2 coord0;
varying vec2 coord1;
//Sun/moon light on this face before shadows, and sky light on this face. Linear.
varying vec3 directLight;
//1 for leaves: light passes through and they do not shadow each other.
varying float foliage;
//1 for light sources (block id 4): their bright pixels glow.
varying float emissive;
varying vec3 ambientLight;
//Block light at this vertex (lightmap, torch tint and warm core). Linear.
varying vec3 blockLightV;
#ifdef WATER_PROGRAM
//Sky light before cover, for the water's dim reflection where the sky is hidden.
varying vec3 ambientSky;
#endif
//Vanilla fog color with the sky's sunset tint. Linear.
varying vec3 fogColor;
#ifdef SHADOWS
//Undistorted shadow clip position, and N·L toward the shadow light.
varying vec3 shadowClip;
varying float sunNdotL;
#endif

void main()
{
    //World space position, relative to the camera.
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    vec3 pos = mat3(gbufferModelViewInverse) * viewPos.xyz + gbufferModelViewInverse[3].xyz;
#ifdef WAVING_PLANTS
    vec3 wind = windOffset(pos + cameraPosition, mc_Entity);
    pos += wind;
    viewPos.xyz += mat3(gbufferModelView) * wind;
#endif

    gl_Position = gl_ProjectionMatrix * viewPos;
    gl_FogFragCoord = length(pos);

    //World normal. Flat plants (grass, flowers) use "up" so they light like the ground they stand on.
    vec3 normal = gl_NormalMatrix * gl_Normal;
    bool flatLit = mc_Entity == 1.0 || (mc_Entity > 4.5 && mc_Entity < 7.5);
    normal = flatLit ? vec3(0,1,0) : normalize((gbufferModelViewInverse * vec4(normal,0)).xyz);

    //Vertex color carries biome tint and vanilla ambient occlusion. Vanilla's fixed per-face
    //shading is gone: faces are now lit by the actual sun direction.
    color = gl_Color;
    //The End has no sun to give faces their shape: vanilla's fixed per-face shading comes back there.
    if (pxEnd > 0.5) color.rgb *= 0.75 + 0.25 * normal.y - 0.15 * abs(normal.x);
    coord0 = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    coord1 = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;

    vec3 sunDir = pxSunDir;
    foliage = (mc_Entity == 3.0) ? 1.0 : 0.0;
    emissive = (mc_Entity == 4.0) ? 1.0 : 0.0;
    skyLight(normal, sunDir, foliage, directLight, ambientLight);
    directLight *= 1.0 - darknessLightFactor;
    ambientLight *= 1.0 - darknessLightFactor;
#ifdef WATER_PROGRAM
    ambientSky = ambientLight;
#endif
    //Lightmap terms per vertex, as vanilla does: block light, and how much sky and sun reach.
    blockLightV = blockLight(lightmap, coord1.x);
    vec2 masks = skyMasks(coord1.y, (isEyeInWater == 1) ? 1.0 : 0.0);
    ambientLight *= masks.x;
    directLight *= masks.y;

#ifdef WATER_PROGRAM
    isWater = (mc_Entity == 2.0) ? 1.0 : (mc_Entity == 8.0) ? 2.0 : 0.0;
    worldPos = pos;
    worldNormal = normal;
#endif

    //Fog takes the same afternoon/sunset colors as the sky horizon, so distant terrain blends in.
    vec3 viewDir = normalize(pos);
    //In rain the distance turns into a gray mist.
    //The End keeps vanilla's dark violet fog: the distance fades into the void.
    fogColor = toLinear((pxEnd > 0.5) ? gl_Fog.color.rgb :
        rainySky(sunsetSky(hazySky(gl_Fog.color.rgb, 0.0), vec3(viewDir.x, 0.0, viewDir.z), sunDir), rainStrength));

#ifdef SHADOWS
    //Shadow lookup position, pushed out along the normal by a few shadow texels (more for softer
    //shadows) so surfaces do not shadow themselves (shadow acne).
    vec3 lightDir = pxShadowLightDir;
    sunNdotL = dot(normal, lightDir);

    vec3 sc = (shadowProjection * (shadowModelView * vec4(pos, 1.0))).xyz;
    float texel = 2.0 * shadowDistance / float(shadowMapResolution);
#if SHADOW_FILTER == 1
    //One hardware-filtered sample: no softness, so no extra push.
    float bias = texel * shadowDistortFactor(sc.xy) + 0.02;
#else
    float bias = (1.0 + 0.5 * SHADOW_SOFTNESS) * texel * shadowDistortFactor(sc.xy) + 0.02;
#endif
    //Leaves look up the shadow map from about 1.5 blocks toward the light, so the rest of their
    //own canopy does not shadow them; other trees and terrain still do.
    vec3 offset = normal * bias + lightDir * (1.5 * foliage);
    //The shadow projection is orthographic, so the offset can be added after the transform.
    shadowClip = sc + mat3(shadowProjection) * (mat3(shadowModelView) * offset);
#endif
}
