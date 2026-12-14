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

uniform vec3 sunPosition;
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

void main()
{
    //Visibility amount.
    vec3 light = vec3(1.-blindness);
    //Sample texture times Visibility.
    vec4 col = color * vec4(light,1) * texture2D(texture,coord0);

    //Calculate fog intensity in or out of water.
    float fog = (isEyeInWater>0) ? 1.-exp(-gl_FogFragCoord * gl_Fog.density):
    clamp((gl_FogFragCoord-gl_Fog.start) * gl_Fog.scale, 0., 1.);

    //Apply the fog.
    col.rgb = mix(col.rgb, gl_Fog.color.rgb, fog);

    //Pixel: clouds keep their vanilla shape; in the afternoon they pick up the sky's warm light.
    vec3 sunDir = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    // Sunset: clouds turn pink-orange, keeping their brightness.
    vec3 cloudTint = vec3(1.0, 0.80, 0.72) / dot(vec3(1.0, 0.80, 0.72), vec3(0.2126, 0.7152, 0.0722));
    col.rgb = mix(col.rgb, col.rgb * cloudTint, 0.7 * sunsetAmount(sunDir, rainStrength));

    //Output the result.
    //Pixel: linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(col.rgb), col.a);
}
