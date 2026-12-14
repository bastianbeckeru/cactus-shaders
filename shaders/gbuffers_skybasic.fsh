// Cactus: sky gradient, stars and sunset fan. Same as vanilla plus a halo around the sun.
#version 120

#include "/lib/settings.glsl"
#include "/lib/sun.glsl"
#include "/lib/sky.glsl"

uniform float blindness;
uniform int isEyeInWater;
uniform float rainStrength;
uniform int renderStage;
uniform vec3 pxSunDir;

varying vec4 color;
varying vec3 skyPos;

void main()
{
    vec4 col = color;

    //Cactus: from inside water the sky is only seen through the surface; the final pass adds the
    //water fog, so no vanilla fog here.
    float fog = (isEyeInWater == 1) ? 0. : (isEyeInWater>0) ? 1.-exp(-gl_FogFragCoord * gl_Fog.density):
    clamp((gl_FogFragCoord-gl_Fog.start) * gl_Fog.scale, 0., 1.);
    col.rgb = mix(col.rgb, gl_Fog.color.rgb, fog);

    //Cactus: sunset colors and halo only on the sky gradient itself, not on stars or the sunset fan.
    //(Not in the End: its sky stays vanilla, a black void.)
    if (renderStage == MC_RENDER_STAGE_SKY && isEyeInWater <= 1 && pxEnd < 0.5)
    {
        vec3 sunDir = pxSunDir;
        vec3 viewDir = normalize(skyPos);
        col.rgb = hazySky(col.rgb, viewDir.y);
        col.rgb = sunsetSky(col.rgb, viewDir, sunDir);
        col.rgb = rainySky(col.rgb, rainStrength);
        //Halo around the sun; at sunset it grows into a wide warm glow over that part of the sky.
        float c = max(dot(viewDir, sunDir), 0.0);
        float c2 = c * c;
        float sunset = pxSunsetAmt;
        float halo = sunHalo(c) * (1.0 + sunset) + sunset * 0.3 * c2 * c2 * c2;
        col.rgb += sunHaloColor(sunDir.y, rainStrength) * halo * SUN_GLOW;
        //Clouds are added over the visible sky in the deferred pass.
    }

    //Sunset fan: vanilla fades it to alpha 0 at the rim, a fade meant for blending in sRGB. Blended
    //in linear light over the dark evening sky, the orange stays strong almost to the rim and ends
    //in a hard line across the sky. Squaring the alpha restores vanilla's soft fade.
    if (renderStage == MC_RENDER_STAGE_SUNSET) col.a *= col.a;

    //Linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(col.rgb * (1.-blindness)), col.a);
}
