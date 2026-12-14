// Pixel: water surface. Sky reflection with Fresnel, small procedural waves (normal only, the
// geometry does not move) and a sun highlight. All per pixel, no extra passes.

// One directional sine wave; returns its height gradient. d: direction, len: wavelength in blocks,
// amp: height in blocks, speed: phase speed factor.
vec2 waveGrad(vec2 p, vec2 d, float len, float amp, float speed, float t)
{
    float k = 6.2831853 / len;
    d = normalize(d);
    return d * (amp * k * cos(k * dot(d, p) + speed * sqrt(9.8 * k) * t));
}

// p: absolute world xz. t: seconds. Returns the world normal of the water surface.
vec3 waterNormal(vec2 p, float t, float strength)
{
    // A slow domain warp breaks the regular sine pattern.
    p += 0.35 * sin(p.yx * 0.45 + t * 0.35);
    vec2 g = waveGrad(p, vec2( 1.0,  0.35), 3.1, 0.040,  0.35, t)
           + waveGrad(p, vec2(-0.6,  1.0 ), 1.7, 0.020,  0.35, t)
           + waveGrad(p, vec2( 0.8, -0.9 ), 1.0, 0.010,  0.35, t)
           + waveGrad(p, vec2(-1.0, -0.2 ), 0.55, 0.005, 0.35, t);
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
