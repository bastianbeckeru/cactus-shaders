// Pixel: water surface. Sky reflection with Fresnel, noise ripples (normal only, the geometry does
// not move) and a sun highlight. All per pixel, no extra passes.

uniform sampler2D noisetex;

// Iris' default noise texture: 256x256 white noise, linear filtering, repeat.
const float NOISE_RES = 256.0;

// Random surface slope at p, smooth because the noise is filtered bilinearly. Two layers scroll in
// different directions, so the ripples keep changing shape instead of sliding as a fixed pattern.
// p: absolute world xz. t: seconds. Returns the world normal of the water surface.
vec3 waterNormal(vec2 p, float t, float strength)
{
    vec2 a = texture2D(noisetex, (p + t * vec2(0.55, 0.30)) / (2.2 * NOISE_RES)).rg;
    vec2 b = texture2D(noisetex, (p + t * vec2(-0.35, 0.60)) / (0.8 * NOISE_RES)).rg;
    vec2 g = (a - 0.5) * 0.20 + (b - 0.5) * 0.10;
    return normalize(vec3(-g.x * strength, 1.0, -g.y * strength));
}

// Schlick Fresnel for water (F0 = 0.02).
float waterFresnel(float cosTheta)
{
    float x = 1.0 - clamp(cosTheta, 0.0, 1.0);
    float x2 = x * x;
    return 0.02 + 0.98 * x2 * x2 * x;
}

// Sky color seen along r (world direction), linear. zenith, horizon: vanilla sky and fog colors (sRGB).
vec3 waterSkyReflection(vec3 r, vec3 zenith, vec3 horizon, vec3 sunDir, float rain)
{
    float y = max(r.y, 0.0);
    vec3 c = mix(horizon, zenith, smoothstep(0.0, 0.45, y));
    c = hazySky(c, y);
    c = sunsetSky(c, r, sunDir, rain);
    return toLinear(c);
}
