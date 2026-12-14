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
#include "/lib/shadows.glsl"
#endif

//Diffuse (color) texture.
uniform sampler2D texture;
//Lighting from day/night + shadows + light sources.
uniform sampler2D lightmap;

//RGB/intensity for hurt entities and flashing creepers.
uniform vec4 entityColor;
//0-1 amount of blindness.
uniform float blindness;
//0 = default, 1 = water, 2 = lava.
uniform int isEyeInWater;
//Pixel: render distance in blocks and smoothed sky/block light at the camera (0-240).
uniform float far;
uniform ivec2 eyeBrightnessSmooth;

//Vertex color.
varying vec4 color;
//Diffuse and lightmap texture coordinates.
varying vec2 coord0;
varying vec2 coord1;
//Pixel: warm sun/moon tint from the vertex shader.
varying vec3 sun;
varying vec3 fogColor;
#ifdef SHADOWS
varying vec3 shadowClip;
varying vec2 sunInfo;
#endif

void main()
{
    //Combine lightmap with blindness.
    //Pixel: 1 in direct sun, 0 in shadow. Skipped at night, in rain and where no sky light reaches.
    float sunVis = 1.0;
#ifdef SHADOWS
    if (sunInfo.y > 0.001 && coord1.y > 0.3)
        sunVis = mix(1.0, shadowVisibility(shadowClip, sunInfo.x), sunInfo.y);
#endif

    //Pixel: vanilla lightmap with warm torches and sun, dimmed in shadow.
    vec3 light = (1.-blindness) * warmLight(lightmap, coord1, sun, sunVis);
    //Sample texture times lighting.
    vec4 col = color * vec4(light,1) * texture2D(texture,coord0);
    //Apply entity flashes.
    col.rgb = mix(col.rgb,entityColor.rgb,entityColor.a);

    //Underwater and in lava: vanilla fog. Otherwise Pixel's eased fog plus distance haze.
    if (isEyeInWater > 0)
    {
        float fog = 1.-exp(-gl_FogFragCoord * gl_Fog.density);
        col.rgb = mix(col.rgb, gl_Fog.color.rgb, fog);
    }
    else
    {
        float skyAtEye = float(eyeBrightnessSmooth.y) / 240.0;
        col.rgb = applyAtmosphere(col.rgb, gl_FogFragCoord, far, skyAtEye, fogColor);
    }

    //Output the result.
    gl_FragData[0] = col;
}
