/*
    XorDev's "Default Shaderpack"

    This was put together by @XorDev to make it easier for anyone to make their own shaderpacks in Minecraft (Optifine).
    You can do whatever you want with this code! Credit is not necessary, but always appreciated!

    You can find more information about shaders in Optfine here:
    https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt

*/
//Declare GL version.
#version 120

#include "/lib/settings.glsl"
#include "/lib/warm_light.glsl"
#include "/lib/atmosphere.glsl"
#ifdef SHADOWS
#include "/lib/shadow_space.glsl"
#endif

//Get Entity id.
attribute float mc_Entity;

//Model * view matrix and it's inverse.
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
//Sun position in view space and 0-1 rain amount.
uniform vec3 sunPosition;
uniform float rainStrength;
#ifdef SHADOWS
//Pixel: shadow space matrices and light direction (sun by day, moon by night), view space.
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
uniform vec3 shadowLightPosition;
#endif

//Pass vertex information to fragment shader.
varying vec4 color;
varying vec2 coord0;
varying vec2 coord1;
//Pixel: warm sun/moon tint and directional brightness for sky-lit surfaces.
varying vec3 sun;
//Pixel: vanilla fog color, warmed when looking toward a low sun.
varying vec3 fogColor;
#ifdef SHADOWS
//Pixel: undistorted shadow clip position; x = N·L, y = daylight (0 at night or in rain).
varying vec3 shadowClip;
varying vec2 sunInfo;
#endif

void main()
{
    //Calculate world space position.
    vec3 pos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    pos = (gbufferModelViewInverse * vec4(pos,1)).xyz;

    //Output position and fog to fragment shader.
    gl_Position = gl_ProjectionMatrix * gbufferModelView * vec4(pos,1);
    gl_FogFragCoord = length(pos);

    //Calculate view space normal.
    vec3 normal = gl_NormalMatrix * gl_Normal;
    //Use flat for flat "blocks" or world space normal for solid blocks.
    normal = (mc_Entity==1.) ? vec3(0,1,0) : (gbufferModelViewInverse * vec4(normal,0)).xyz;

    //Calculate simple lighting. Thanks to @PepperCode1
    float light = min(normal.x * normal.x * 0.6f + normal.y * normal.y * 0.25f * (3.0f + normal.y) + normal.z * normal.z * 0.8f, 1.0f);

    //Output color with lighting to fragment shader.
    color = vec4(gl_Color.rgb * light, gl_Color.a);
    //Output diffuse and lightmap texture coordinates to fragment shader.
    coord0 = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    coord1 = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;

    //Pixel: warm sun term, applied in the fragment shader according to sky exposure.
    vec3 sunDir = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    sun = sunTerm(normal, sunDir, rainStrength);

    //Pixel: golden fog toward the sun at sunrise and sunset.
    float day = smoothstep(-0.05, 0.15, sunDir.y);
    float golden = day * (1.0 - smoothstep(0.10, 0.45, sunDir.y)) * (1.0 - rainStrength);
    float toSun = max(dot(normalize(pos), sunDir), 0.0);
    fogColor = gl_Fog.color.rgb * mix(vec3(1.0), GOLDEN_FOG, golden * toSun * toSun * SUN_WARMTH);

#ifdef SHADOWS
    //Pixel: shadow lookup position, pushed out along the normal by a few shadow texels (more for softer shadows)
    //so surfaces do not shadow themselves (shadow acne).
    vec3 lightDir = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    sunInfo = vec2(dot(normal, lightDir), daylight(sunDir, rainStrength));

    vec4 sc = shadowProjection * (shadowModelView * vec4(pos, 1.0));
    float texel = 2.0 * shadowDistance / float(shadowMapResolution);
    float bias = (1.0 + 0.5 * SHADOW_SOFTNESS) * texel * shadowDistortFactor(sc.xy) + 0.02;
    shadowClip = (shadowProjection * (shadowModelView * vec4(pos + normal * bias, 1.0))).xyz;
#endif
}
