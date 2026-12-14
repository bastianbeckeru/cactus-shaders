// Cactus: shared body of gbuffers_textured and gbuffers_water. Water code is compiled only
// when WATER_PROGRAM is defined.

#include "/lib/settings.glsl"
#include "/lib/lighting.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/sky.glsl"
#ifdef SHADOWS
#include "/lib/shadow_space.glsl"
#endif

#ifdef WATER_PROGRAM
uniform vec3 cameraPosition;
//1 for water (block id 2); glass, ice and other translucents use the normal path.
varying float isWater;
//Camera-relative world position, and world normal.
varying vec3 worldPos;
varying vec3 worldNormal;
//Sun (or moon) direction and its light color at full strength, for the highlight. Linear.
varying vec3 lightDirW;
varying vec3 specLight;
varying vec3 sunDirW;
#endif

//Block ID from block.properties: 1 = flat plants, 2 = water, 3 = leaves.
attribute float mc_Entity;

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
//Sun position in view space and 0-1 rain amount.
//World sun direction, per frame (shaders.properties).
uniform vec3 pxSunDir;
uniform float rainStrength;
//Darkness effect (Warden, sculk shrieker): 0-1, pulsing. Vanilla's lightmap already dims block
//light with it; the sun and sky light are Cactus's own, so they are dimmed here.
uniform float darknessLightFactor;
#ifdef SHADOWS
//Shadow space matrices and light direction (sun by day, moon by night), view space.
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform vec3 shadowLightPosition;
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
//Vanilla fog color with the sky's sunset tint. Linear.
varying vec3 fogColor;
//Haze multiplier: the distance gets hazier and golden at sunset.
varying float hazeMul;
#ifdef SHADOWS
//Undistorted shadow clip position; x = N·L toward the shadow light, y = daylight (0 at night or in rain).
varying vec3 shadowClip;
varying vec2 sunInfo;
#endif

void main()
{
    //World space position, relative to the camera.
    vec3 pos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    pos = (gbufferModelViewInverse * vec4(pos,1)).xyz;

    gl_Position = gl_ProjectionMatrix * gbufferModelView * vec4(pos,1);
    gl_FogFragCoord = length(pos);

    //World normal. Flat plants (grass, flowers) use "up" so they light like the ground they stand on.
    vec3 normal = gl_NormalMatrix * gl_Normal;
    normal = (mc_Entity==1.) ? vec3(0,1,0) : normalize((gbufferModelViewInverse * vec4(normal,0)).xyz);

    //Vertex color carries biome tint and vanilla ambient occlusion. Vanilla's fixed per-face
    //shading is gone: faces are now lit by the actual sun direction.
    color = gl_Color;
    coord0 = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    coord1 = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;

    vec3 sunDir = pxSunDir;
    foliage = (mc_Entity == 3.0) ? 1.0 : 0.0;
    emissive = (mc_Entity == 4.0) ? 1.0 : 0.0;
    skyLight(normal, sunDir, rainStrength, foliage, directLight, ambientLight);
    directLight *= 1.0 - darknessLightFactor;
    ambientLight *= 1.0 - darknessLightFactor;

#ifdef WATER_PROGRAM
    isWater = (mc_Entity == 2.0) ? 1.0 : 0.0;
    worldPos = pos;
    worldNormal = normal;
    sunDirW = sunDir;
    //Sun by day, moon by night. Lighting a face that looks straight at it gives its full color.
    lightDirW = (sunDir.y > -0.05) ? sunDir : -sunDir;
    vec3 unusedAmbient;
    skyLight(lightDirW, sunDir, rainStrength, 0.0, specLight, unusedAmbient);
#endif

    //Fog takes the same afternoon/sunset colors as the sky horizon, so distant terrain blends in.
    vec3 viewDir = normalize(pos);
    //In rain the distance turns into a gray mist.
    hazeMul = (1.0 + 0.8 * sunsetAmount(sunDir, rainStrength)) * (1.0 + 1.5 * rainStrength);
    fogColor = toLinear(rainySky(sunsetSky(hazySky(gl_Fog.color.rgb, 0.0), vec3(viewDir.x, 0.0, viewDir.z), sunDir, rainStrength), rainStrength));

#ifdef SHADOWS
    //Shadow lookup position, pushed out along the normal by a few shadow texels (more for softer
    //shadows) so surfaces do not shadow themselves (shadow acne).
    vec3 lightDir = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    sunInfo = vec2(dot(normal, lightDir), daylight(sunDir, rainStrength));

    vec3 sc = (shadowProjection * (shadowModelView * vec4(pos, 1.0))).xyz;
    float texel = 2.0 * shadowDistance / float(shadowMapResolution);
    float bias = (1.0 + 0.5 * SHADOW_SOFTNESS) * texel * shadowDistortFactor(sc.xy) + 0.02;
    //Leaves look up the shadow map from about 1.5 blocks toward the light, so the rest of their
    //own canopy does not shadow them; other trees and terrain still do.
    vec3 offset = normal * bias + lightDir * (1.5 * foliage);
    //The shadow projection is orthographic, so the offset can be added after the transform.
    shadowClip = sc + mat3(shadowProjection) * (mat3(shadowModelView) * offset);
#endif
}
