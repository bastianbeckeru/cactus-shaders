// Pixel: afternoon and sunset sky colors, shared by the sky, the fog and the clouds,
// so the horizon, distant terrain and clouds always agree.

#include "/lib/time_of_day.glsl"

// Sunset palette (sRGB), after MakeUp's "New Shoka" scheme: a narrow peach-orange band at the
// horizon under a deep, dusty blue sky, plus a gold glow low on the sun's side. Warm against cool,
// no lilac or pink.
const vec3 SUNSET_ZENITH  = vec3(0.14, 0.24, 0.36);
const vec3 SUNSET_HORIZON = vec3(1.00, 0.65, 0.38);
const vec3 SUNSET_SUNSIDE = vec3(1.00, 0.55, 0.28);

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
    // pow(y, 1/3): the warm band hugs the horizon and the sky turns blue quickly above it.
    float up = (dir.y > 0.0) ? smoothstep(0.0, 1.0, pow(min(dir.y, 1.0), 0.333)) : 0.0;
    vec2 flatDir = dir.xz / max(length(dir.xz), 0.001);
    vec2 flatSun = sunDir.xz / max(length(sunDir.xz), 0.001);
    float toSun = dot(flatDir, flatSun) * 0.5 + 0.5;

    vec3 grad = mix(SUNSET_HORIZON, SUNSET_ZENITH, up);
    grad = mix(grad, SUNSET_SUNSIDE * 1.1, (1.0 - up) * toSun * toSun * 0.6);

    // Follow vanilla's brightness (the sky darkens on its own as the sun goes down), relative to
    // a typical clear-day sky.
    float bright = clamp(dot(col, W) / 0.6, 0.25, 1.2);
    return mix(col, grad * bright, s * 0.9);
}
