// Pixel: afternoon and sunset sky colors, shared by the sky, the fog and the clouds,
// so the horizon, distant terrain and clouds always agree.

const vec3 SUNSET_HORIZON = vec3(1.00, 0.56, 0.32);
const vec3 SUNSET_WASH    = vec3(1.10, 0.92, 0.95);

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

// 0 with the sun high, rising through the afternoon to 1 at sunset; 0 at night and in rain.
float sunsetAmount(vec3 sunDir, float rain)
{
    float aboveHorizon = smoothstep(-0.12, 0.02, sunDir.y);
    float low = 1.0 - smoothstep(0.0, 0.55, sunDir.y);
    return low * low * aboveHorizon * (1.0 - rain) * SKY_SUNSET;
}

// col: vanilla sky or fog color (sRGB). dir: normalized world view direction. sunDir: world sun direction.
vec3 sunsetSky(vec3 col, vec3 dir, vec3 sunDir, float rain)
{
    float s = sunsetAmount(sunDir, rain);
    if (s <= 0.0) return col;

    // The whole sky warms slightly toward pink and gold.
    col = mix(col, col * SUNSET_WASH, s);

    // Near the horizon, and most of all on the sun's side, it turns orange.
    float horizon = 1.0 - smoothstep(0.0, 0.4, max(dir.y, 0.0));
    vec2 flatDir = dir.xz / max(length(dir.xz), 0.001);
    vec2 flatSun = sunDir.xz / max(length(sunDir.xz), 0.001);
    float toSun = dot(flatDir, flatSun) * 0.5 + 0.5;
    float glow = s * horizon * (0.3 + 0.7 * toSun * toSun);

    float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
    return mix(col, SUNSET_HORIZON * max(l * 1.2, 0.4), glow * 0.75);
}
