// Pixel: warm lighting helpers.
// The whole effect costs a few multiplies per vertex and a few lightmap reads per pixel.

// Lightmap coordinate of light level 0 (texel center of a 16x16 lightmap).
const float LM_MIN = 0.5 / 16.0;

// Target colors, normalized so their luminance is about 1: they change hue, not brightness.
const vec3 TORCH_TINT  = vec3(1.30, 0.95, 0.58);
const vec3 SUN_TINT    = vec3(1.06, 1.00, 0.90);
const vec3 GOLDEN_TINT = vec3(1.22, 0.97, 0.70);
const vec3 MOON_TINT   = vec3(0.90, 0.99, 1.16);
// Shade is lit by the blue sky, not the sun: a cool tint makes the sunlit side read warmer.
const vec3 SHADE_TINT  = vec3(0.90, 0.99, 1.15);

float luma(vec3 c)
{
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// 1 by day, 0 by night, with a short fade around the horizon; 0 when it rains.
float daylight(vec3 sunDirWorld, float rain)
{
    return smoothstep(-0.05, 0.15, sunDirWorld.y) * (1.0 - rain);
}

// Per-vertex sun term: color and brightness that sky-lit surfaces receive.
vec3 sunTerm(vec3 worldNormal, vec3 sunDirWorld, float rain)
{
    float day = smoothstep(-0.05, 0.15, sunDirWorld.y);
    // Peaks while the sun is low: sunrise and sunset.
    float golden = day * (1.0 - smoothstep(0.10, 0.45, sunDirWorld.y));
    float clear = 1.0 - rain;

    vec3 dayTint = mix(SUN_TINT, GOLDEN_TINT, golden);
    vec3 tint = mix(vec3(1.0), dayTint, day * clear * SUN_WARMTH);
    tint = mix(tint, MOON_TINT, (1.0 - day) * MOON_COOL);

    // Faces toward the sun get brighter, faces away get a bit darker.
    float facing = max(dot(worldNormal, sunDirWorld), 0.0);
    float side = 1.0 + SUN_SIDE_LIGHT * (facing - 0.4) * day * clear;

    return tint * side;
}

// Per-pixel light: vanilla lightmap, tinted by whichever source dominates.
// lmCoord: lightmap coordinate (x = block light, y = sky light).
// sunVis: 1 = in direct sun, 0 = in shadow (always 1 when shadows are off).
vec3 warmLight(sampler2D lightmapTex, vec2 lmCoord, vec3 sun, float sunVis)
{
    // In shadow, read the lightmap as if the sky light were dimmer: keeps vanilla's
    // day/night curve and the player's brightness setting, and leaves torches untouched.
    float skyLevel = lmCoord.y * mix(1.0 - SHADOW_DARKNESS, 1.0, sunVis);

    vec3 vanilla   = texture2D(lightmapTex, vec2(lmCoord.x, skyLevel)).rgb;
    vec3 blockOnly = texture2D(lightmapTex, vec2(lmCoord.x, LM_MIN)).rgb;
    vec3 skyOnly   = texture2D(lightmapTex, vec2(LM_MIN, skyLevel)).rgb;

    // How much brighter block light is here than sky light: torches at night or in caves.
    float torch = smoothstep(0.0, 0.35, luma(blockOnly) - luma(skyOnly));
    // How exposed to the sky the surface is; caves get no sun or moon tint.
    float sky = smoothstep(0.35, 0.9, lmCoord.y) * (1.0 - torch);

    vec3 tint = mix(vec3(1.0), TORCH_TINT, torch * TORCH_WARMTH);
    tint *= mix(vec3(1.0), sun, sky * sunVis);
    tint *= mix(vec3(1.0), SHADE_TINT, sky * (1.0 - sunVis) * SUN_WARMTH);

    return vanilla * tint;
}
