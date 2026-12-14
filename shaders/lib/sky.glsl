// Cactus: afternoon and sunset sky colors, shared by the sky, the fog and the clouds,
// so the horizon, distant terrain and clouds always agree. Requires settings.glsl.

#ifndef CACTUS_SKY
#define CACTUS_SKY

#include "/lib/color_space.glsl"
#include "/lib/time_of_day.glsl"

// Sunset palette (sRGB), after MakeUp: a long gradient from a pale peach-cream horizon through a
// dusty mauve to a deep, muted blue overhead, plus an orange glow low on the sun's side.
const vec3 SUNSET_HORIZON = vec3(1.00, 0.78, 0.58);
const vec3 SUNSET_MID     = vec3(0.64, 0.56, 0.52);
const vec3 SUNSET_ZENITH  = vec3(0.16, 0.25, 0.38);
const vec3 SUNSET_SUNSIDE = vec3(1.00, 0.62, 0.35);
// Sunset cloud tints (relative, brightness kept): peach where the low sun reaches, dusty blue in
// shade, orange right around the sun. Used by Cactus clouds and by vanilla clouds when those are on.
const vec3 CLOUD_SUNSET_LIT   = vec3(1.15, 0.88, 0.70);
const vec3 CLOUD_SUNSET_SHADE = vec3(0.80, 0.86, 1.05);
const vec3 CLOUD_SUNSET_GLOW  = vec3(1.25, 0.75, 0.45);

// Hazy horizon: the sky loses saturation and lightens toward the horizon, like humid air.
// col: vanilla sky or fog color (sRGB). dirY: y of the normalized world view direction.
vec3 hazySky(vec3 col, float dirY)
{
    float l = luma(col);
    float horizon = 1.0 - smoothstep(0.0, 0.5, max(dirY, 0.0));
    vec3 hazeCol = mix(vec3(l), col, 0.35) * 1.08;
    col = mix(col, mix(vec3(l), col, 0.8), SKY_HAZE);
    return mix(col, hazeCol, horizon * SKY_HAZE * 0.7);
}

// Overcast: in rain the sky, fog and their reflections turn a soft gray instead of vanilla's
// saturated blue (MakeUp-like). col: sRGB.
vec3 rainySky(vec3 col, float rain)
{
    return mix(col, vec3(luma(col)) * vec3(0.96, 0.98, 1.03), rain * 0.7);
}

// col: vanilla sky or fog color (sRGB). dir: normalized world view direction. sunDir: world sun direction.
vec3 sunsetSky(vec3 col, vec3 dir, vec3 sunDir)
{
    float s = pxSunsetAmt;
    if (s <= 0.0) return col;

    // sqrt spreads the warm part over the lower half of the sky; three stops keep the change from
    // peach to blue gradual instead of two bands.
    float u = (dir.y > 0.0) ? sqrt(min(dir.y, 1.0)) : 0.0;
    vec2 flatDir = dir.xz / max(length(dir.xz), 0.001);
    vec2 flatSun = sunDir.xz / max(length(sunDir.xz), 0.001);
    float toSun = dot(flatDir, flatSun) * 0.5 + 0.5;

    vec3 grad = (u < 0.45) ? mix(SUNSET_HORIZON, SUNSET_MID, smoothstep(0.0, 0.45, u))
                           : mix(SUNSET_MID, SUNSET_ZENITH, smoothstep(0.45, 0.9, u));
    float low = 1.0 - u;
    grad = mix(grad, SUNSET_SUNSIDE, low * low * toSun * toSun * toSun * 0.55);

    // Follow vanilla's brightness (the sky darkens on its own as the sun goes down), relative to
    // a typical clear-day sky.
    float bright = clamp(luma(col) / 0.6, 0.25, 1.2);
    // Nearly replaces the vanilla blue, which is too saturated at this hour.
    return mix(col, grad * bright, s * 0.95);
}

#endif
