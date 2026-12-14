/*
    XorDev's "Default Shaderpack"

    This was put together by @XorDev to make it easier for anyone to make their own shaderpacks in Minecraft (Optifine).
    You can do whatever you want with this code! Credit is not necessary, but always appreciated!

    You can find more information about shaders in Optfine here:
    https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt

*/
//Declare GL version.
#version 120

#include "/lib/color_space.glsl"
#include "/lib/settings.glsl"
#include "/lib/sky.glsl"
#include "/lib/underwater.glsl"

uniform vec3 pxSunDir;
uniform mat4 gbufferModelViewInverse;
uniform float rainStrength;

//Diffuse (color) texture.
uniform sampler2D texture;

//0-1 amount of blindness.
uniform float blindness;
//0 = default, 1 = water, 2 = lava.
uniform int isEyeInWater;

//Vertex color.
varying vec4 color;
//Diffuse texture coordinates.
varying vec2 coord0;
varying vec3 worldPos;

//Sunset cloud tints (relative, brightness kept): peach where the sun and sky light them, dusty
//blue underneath, after MakeUp.
const vec3 CLOUD_SUNSET_LIT   = vec3(1.15, 0.88, 0.70);
const vec3 CLOUD_SUNSET_SHADE = vec3(0.80, 0.86, 1.05);

void main()
{
    //Visibility amount.
    vec3 light = vec3(1.-blindness);
    //Sample texture times Visibility.
    vec4 col = color * vec4(light,1) * texture2D(texture,coord0);

    vec3 sunDir = pxSunDir;
    float sunset = sunsetAmount(sunDir, rainStrength);

    //Pixel: clouds keep their vanilla shape and shading. At sunset they turn peach where the low sun
    //reaches them (tops, undersides, sides facing it) and dusty blue only on sides facing away. The
    //face normal comes from screen derivatives (clouds are flat boxes), flipped toward the camera.
    //Near the sun they glow brighter, as thin cloud scatters sunlight forward.
    vec3 viewDir = normalize(worldPos);
    if (sunset > 0.0)
    {
        const vec3 W = vec3(0.2126, 0.7152, 0.0722);
        vec3 n = normalize(cross(dFdx(worldPos), dFdy(worldPos)));
        if (dot(n, worldPos) > 0.0) n = -n;
        float lit = clamp(0.75 + 0.6 * dot(n, sunDir), 0.0, 1.0);
        vec3 tint = mix(CLOUD_SUNSET_SHADE / dot(CLOUD_SUNSET_SHADE, W), CLOUD_SUNSET_LIT / dot(CLOUD_SUNSET_LIT, W), lit);
        float c = max(dot(viewDir, sunDir), 0.0);
        float c2 = c * c;
        float forward = c2 * c2 * c2 * c2;
        tint *= 1.0 + 0.6 * forward;
        col.rgb = mix(col.rgb, col.rgb * tint, sunset * 0.85);
    }

    //Pixel: from inside water, clouds are too far to be seen.
    if (isEyeInWater == 1)
    {
        gl_FragData[0] = vec4(underwaterFog(toLinear(col.rgb), gl_FogFragCoord, underwaterColor(gl_Fog.color.rgb)), col.a);
        return;
    }

    //Fog toward the same sunset-tinted horizon color as the terrain.
    vec3 fogCol = (isEyeInWater > 0) ? gl_Fog.color.rgb :
        sunsetSky(hazySky(gl_Fog.color.rgb, 0.0), vec3(viewDir.x, 0.0, viewDir.z), sunDir, rainStrength);
    float fog = (isEyeInWater>0) ? 1.-exp(-gl_FogFragCoord * gl_Fog.density):
    clamp((gl_FogFragCoord-gl_Fog.start) * gl_Fog.scale, 0., 1.);
    col.rgb = mix(col.rgb, fogCol, fog);

    //Output the result.
    //Pixel: linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(col.rgb), col.a);
}
