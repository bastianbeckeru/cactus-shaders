// Pixel: sky gradient, stars and sunset fan. Same as vanilla plus a halo around the sun.
#version 120

#include "/lib/settings.glsl"
#include "/lib/sun.glsl"
#include "/lib/sky.glsl"
#include "/lib/color_space.glsl"
#include "/lib/underwater.glsl"

uniform float blindness;
uniform int isEyeInWater;
uniform float rainStrength;
uniform int renderStage;

varying vec4 color;
varying vec3 skyPos;
varying vec3 sunDir;

void main()
{
    //Pixel: from inside water the sky is only seen through the surface: water color, lighter
    //looking up. Stars and the sunset fan are hidden.
    if (isEyeInWater == 1)
    {
        if (renderStage != MC_RENDER_STAGE_SKY) discard;
        float up = max(normalize(skyPos).y, 0.0);
        vec3 water = underwaterColor(gl_Fog.color.rgb) * (1.0 + up * up);
        gl_FragData[0] = vec4(water * (1.0 - blindness), 1.0);
        return;
    }

    vec4 col = color;

    float fog = (isEyeInWater>0) ? 1.-exp(-gl_FogFragCoord * gl_Fog.density):
    clamp((gl_FogFragCoord-gl_Fog.start) * gl_Fog.scale, 0., 1.);
    col.rgb = mix(col.rgb, gl_Fog.color.rgb, fog);

    //Pixel: sunset colors and halo only on the sky gradient itself, not on stars or the sunset fan.
    if (renderStage == MC_RENDER_STAGE_SKY && isEyeInWater == 0)
    {
        vec3 viewDir = normalize(skyPos);
        col.rgb = hazySky(col.rgb, viewDir.y);
        col.rgb = sunsetSky(col.rgb, viewDir, sunDir, rainStrength);
        //Halo around the sun; at sunset it grows into a wide warm glow over that part of the sky.
        float c = max(dot(viewDir, sunDir), 0.0);
        float c2 = c * c;
        float sunset = sunsetAmount(sunDir, rainStrength);
        float halo = sunHalo(c) * (1.0 + sunset) + sunset * 0.3 * c2 * c2 * c2;
        col.rgb += sunHaloColor(sunDir.y, rainStrength) * halo * SUN_GLOW;
    }

    //Linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(col.rgb * (1.-blindness)), col.a);
}
