// Pixel: warm lighting helpers.
// The whole effect costs a few multiplies per vertex and two extra lightmap reads per pixel.
// No shadow pass and no extra fullscreen passes.

// Lightmap coordinate of light level 0 (texel center of a 16x16 lightmap).
const float LM_MIN = 0.5 / 16.0;

// Target colors, normalized so their luminance is 1: they change hue, not brightness.
const vec3 TORCH_TINT  = vec3(1.30, 0.95, 0.58);
const vec3 SUN_TINT    = vec3(1.06, 1.00, 0.90);
const vec3 GOLDEN_TINT = vec3(1.22, 0.97, 0.70);
const vec3 MOON_TINT   = vec3(0.90, 0.99, 1.16);

float luma(vec3 c)
{
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Per-vertex sun term: color and brightness that sky-lit surfaces receive.
// worldNormal: surface normal in world space. sunPos: sunPosition uniform (view space).
vec3 sunTerm(vec3 worldNormal, vec3 sunPos, mat4 modelViewInverse, float rain)
{
    vec3 sunDir = normalize(mat3(modelViewInverse) * sunPos);

    // 1 by day, 0 by night, with a short fade around the horizon.
    float day = smoothstep(-0.05, 0.15, sunDir.y);
    // Peaks while the sun is low: sunrise and sunset.
    float golden = day * (1.0 - smoothstep(0.10, 0.45, sunDir.y));
    float clear = 1.0 - rain;

    vec3 dayTint = mix(SUN_TINT, GOLDEN_TINT, golden);
    vec3 tint = mix(vec3(1.0), dayTint, day * clear * SUN_WARMTH);
    tint = mix(tint, MOON_TINT, (1.0 - day) * MOON_COOL);

    // Faces toward the sun get brighter, faces away get a bit darker.
    float facing = max(dot(worldNormal, sunDir), 0.0);
    float side = 1.0 + SUN_SIDE_LIGHT * (facing - 0.4) * day * clear;

    return tint * side;
}

// Per-pixel light: vanilla lightmap, tinted by whichever source dominates.
// lmCoord: lightmap coordinate (x = block light, y = sky light).
vec3 warmLight(sampler2D lightmapTex, vec2 lmCoord, vec3 sun)
{
    vec3 vanilla  = texture2D(lightmapTex, lmCoord).rgb;
    vec3 blockOnly = texture2D(lightmapTex, vec2(lmCoord.x, LM_MIN)).rgb;
    vec3 skyOnly   = texture2D(lightmapTex, vec2(LM_MIN, lmCoord.y)).rgb;

    // How much brighter block light is here than sky light: torches at night or in caves.
    float torch = smoothstep(0.0, 0.35, luma(blockOnly) - luma(skyOnly));
    // How exposed to the sky the surface is; caves get no sun or moon tint.
    float sky = smoothstep(0.35, 0.9, lmCoord.y) * (1.0 - torch);

    vec3 tint = mix(vec3(1.0), TORCH_TINT, torch * TORCH_WARMTH);
    tint *= mix(vec3(1.0), sun, sky);

    return vanilla * tint;
}
