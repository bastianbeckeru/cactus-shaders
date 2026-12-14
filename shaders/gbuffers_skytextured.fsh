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
#include "/lib/sun.glsl"

uniform int renderStage;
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

void main()
{
    //Visibility amount.
    vec3 light = vec3(1.-blindness);
    //Sample texture times Visibility.
    vec4 col = color * vec4(light,1) * texture2D(texture,coord0);

    //Pixel: the sun disc keeps its vanilla shape and texture, tinted warm (gold when low).
    if (renderStage == MC_RENDER_STAGE_SUN)
    {
        float sunHeight = pxSunDir.y;
        float golden = 1.0 - smoothstep(0.05, 0.40, sunHeight);
        col.rgb *= mix(vec3(1.0, 0.93, 0.78), vec3(1.0, 0.70, 0.42), golden);
    }

    //Pixel: from inside water only a faint glow of the sun or moon gets through.
    if (isEyeInWater == 1) col.rgb *= 0.15;

    //Output the result.
    //Pixel: linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(col.rgb), col.a);
}
