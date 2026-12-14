// Pixel: shared body of gbuffers_textured and gbuffers_water. Water code is compiled only
// when WATER_PROGRAM is defined.

#include "/lib/settings.glsl"
#include "/lib/lighting.glsl"
#include "/lib/atmosphere.glsl"
#ifdef SHADOWS
#include "/lib/shadows.glsl"
#endif

#ifdef WATER_PROGRAM
#include "/lib/sky.glsl"
#include "/lib/water.glsl"
uniform vec3 cameraPosition;
uniform vec3 skyColor;
uniform float rainStrength;
uniform float frameTimeCounter;
varying float isWater;
varying vec3 worldPos;
varying vec3 worldNormal;
varying vec3 lightDirW;
varying vec3 specLight;
varying vec3 sunDirW;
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

#ifdef WATER_PROGRAM
    //Water: less saturated biome tint, softer texture (mixed toward its average, a coarse mip
    //level) and more transparent, so the bottom shows and the color comes from the sky reflection.
    if (isWater > 0.5)
    {
        vec3 tint = mix(vec3(dot(color.rgb, vec3(0.2126, 0.7152, 0.0722))), color.rgb, WATER_TINT);
        vec3 tex = mix(texture2D(texture, coord0, 4.0).rgb, texture2D(texture, coord0).rgb, WATER_TEXTURE);
        albedo.rgb = tint * tex;
        albedo.a *= WATER_OPACITY;
    }
#endif

    vec3 light = surfaceLight(lightmap, coord1, directLight, ambientLight, sunVis) * (1.0 - blindness);
    vec3 col = toLinear(albedo.rgb) * light;

#ifdef WATER_PROGRAM
    //Water seen from above: blend toward the sky reflection at grazing angles, plus a sun highlight.
    //Alpha grows with the reflection, so the bottom shows when looking down and the sky when looking across.
    if (isWater > 0.5 && isEyeInWater == 0)
    {
        vec3 viewDir = normalize(worldPos);
        float dist = length(worldPos);
        vec3 n = normalize(worldNormal);
        //Waves only on top faces, fading out with distance so they do not shimmer.
        if (n.y > 0.5)
        {
            float waves = WATER_WAVES * (1.0 - smoothstep(12.0, 48.0, dist));
            n = waterNormal(worldPos.xz + cameraPosition.xz, frameTimeCounter, waves);
        }
        vec3 r = reflect(viewDir, n);
        r.y = abs(r.y);

        //Where the sky is hidden (under trees, in caves) water reflects a dim version of the ambient light.
        float skyOpen = smoothstep(0.4, 0.95, coord1.y);
        vec3 sky = waterSkyReflection(r, skyColor, gl_Fog.color.rgb, sunDirW, rainStrength);
        vec3 refl = mix(ambientLight * 0.35, sky, skyOpen) * (1.0 - blindness);

        float F = waterFresnel(dot(-viewDir, n)) * WATER_REFLECTION;
        float spec = pow(max(dot(r, lightDirW), 0.0), 300.0) * 8.0 * WATER_SPECULAR * sunVis * skyOpen;

        float a = mix(albedo.a, 1.0, F);
        col = (col * albedo.a * (1.0 - F) + refl * F + specLight * spec) / a;
        albedo.a = a;
    }
#endif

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
