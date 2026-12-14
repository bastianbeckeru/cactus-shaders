/*
    Based on XorDev's "Default Shaderpack" (free to use, credit appreciated).
    Pixel v2: lighting rewritten as sun + sky + block light in linear HDR.
*/
#version 120

#include "/lib/settings.glsl"
#include "/lib/lighting.glsl"
#include "/lib/atmosphere.glsl"
#ifdef SHADOWS
#include "/lib/shadows.glsl"
#endif

uniform sampler2D texture;
uniform sampler2D lightmap;

//RGB/intensity for hurt entities and flashing creepers.
uniform vec4 entityColor;
uniform float blindness;
//0 = default, 1 = water, 2 = lava.
uniform int isEyeInWater;
//Render distance in blocks and smoothed sky/block light at the camera (0-240).
uniform float far;
uniform ivec2 eyeBrightnessSmooth;

varying vec4 color;
varying vec2 coord0;
varying vec2 coord1;
varying vec3 directLight;
varying float foliage;
varying vec3 ambientLight;
varying vec3 fogColor;
#ifdef SHADOWS
varying vec3 shadowClip;
varying vec2 sunInfo;
#endif

void main()
{
    vec4 albedo = color * texture2D(texture, coord0);

    //1 in direct sun, 0 in shadow. Skipped at night, in rain and where no sky light reaches.
    float sunVis = 1.0;
#ifdef SHADOWS
    if (sunInfo.y > 0.001 && coord1.y > 0.3)
        sunVis = mix(1.0, shadowVisibility(shadowClip, sunInfo.x, foliage), sunInfo.y);
#endif

    vec3 light = surfaceLight(lightmap, coord1, directLight, ambientLight, sunVis) * (1.0 - blindness);
    vec3 col = toLinear(albedo.rgb) * light;

    //Hurt and creeper flashes.
    col = mix(col, toLinear(entityColor.rgb), entityColor.a);

    //Underwater and in lava: vanilla fog. Otherwise eased fog plus distance haze.
    if (isEyeInWater > 0)
    {
        float fog = 1.0 - exp(-gl_FogFragCoord * gl_Fog.density);
        col = mix(col, toLinear(gl_Fog.color.rgb), fog);
    }
    else
    {
        float skyAtEye = float(eyeBrightnessSmooth.y) / 240.0;
        col = applyAtmosphere(col, gl_FogFragCoord, far, skyAtEye, toLinear(fogColor));
    }

    gl_FragData[0] = vec4(col, albedo.a);
}
