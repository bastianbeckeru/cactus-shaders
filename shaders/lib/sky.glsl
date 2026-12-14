// Pixel: afternoon and sunset sky colors, shared by the sky, the fog and the clouds,
// so the horizon, distant terrain and clouds always agree.

#include "/lib/time_of_day.glsl"

// Sunset gradient: lilac overhead, pink toward the horizon, gold on the sun's side.
const vec3 SUNSET_HIGH    = vec3(0.75, 0.70, 0.95);
const vec3 SUNSET_LOW     = vec3(1.00, 0.72, 0.68);
const vec3 SUNSET_SUNSIDE = vec3(1.00, 0.62, 0.35);

// Hazy horizon: the sky loses saturation and lightens toward the horizon, like humid air.
// col: vanilla sky or fog color (sRGB). dirY: y of the normalized world view direction.
vec3 hazySky(vec3 col, float dirY)
{
    float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
    float horizon = 1.0 - smoothstep(0.0, 0.5, max(dirY, 0.0));
    vec3 hazeCol = mix(vec3(l), col, 0.35) * 1.08;
    col = mix(col, mix(vec3(l), col, 0.8), SKY_HAZE);
    return mix(col, hazeCol, horizon * SKY_HAZE * 0.7);
}

// col: vanilla sky or fog color (sRGB). dir: normalized world view direction. sunDir: world sun direction.
vec3 sunsetSky(vec3 col, vec3 dir, vec3 sunDir, float rain)
{
    float s = sunsetAmount(sunDir, rain);
    if (s <= 0.0) return col;

    const vec3 W = vec3(0.2126, 0.7152, 0.0722);
    float horizon = 1.0 - smoothstep(0.0, 0.6, max(dir.y, 0.0));
    vec2 flatDir = dir.xz / max(length(dir.xz), 0.001);
    vec2 flatSun = sunDir.xz / max(length(sunDir.xz), 0.001);
    float toSun = dot(flatDir, flatSun) * 0.5 + 0.5;

    // The whole sky takes the gradient, not just the horizon: lilac high up, pink low,
    // and gold low on the sun's side.
    vec3 grad = mix(SUNSET_HIGH, SUNSET_LOW, horizon);
    grad = mix(grad, SUNSET_SUNSIDE, horizon * toSun * toSun);
    grad /= dot(grad, W);

    // Keep the vanilla brightness (the sky darkens on its own), a bit brighter at the horizon.
    float l = dot(col, W);
    vec3 target = grad * max(l, 0.25) * mix(1.0, 1.2, horizon);
    return mix(col, target, s * 0.85);
}
