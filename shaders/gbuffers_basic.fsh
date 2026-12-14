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
#include "/lib/underwater.glsl"

//0-1 amount of blindness.
uniform float blindness;
//0 = default, 1 = water, 2 = lava.
uniform int isEyeInWater;

//Vertex color.
varying vec4 color;

void main()
{
    vec4 col = color;

    //Pixel: water fog like the rest of the scene.
    if (isEyeInWater == 1)
    {
        gl_FragData[0] = vec4(underwaterFog(toLinear(col.rgb * (1.-blindness)), gl_FogFragCoord, underwaterColor(gl_Fog.color.rgb)), col.a);
        return;
    }

    //Calculate fog intensity in or out of water.
    float fog = (isEyeInWater>0) ? 1.-exp(-gl_FogFragCoord * gl_Fog.density):
    clamp((gl_FogFragCoord-gl_Fog.start) * gl_Fog.scale, 0., 1.);

    //Apply the fog.
    col.rgb = mix(col.rgb, gl_Fog.color.rgb, fog);

    //Output the result.
    //Pixel: linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(col.rgb * (1.-blindness)), col.a);
}
