// Cactus: water surface. Drawn opaque: it reads the opaque scene copied by the deferred pass
// (colortex4), so it computes by itself what shows through the water and what it reflects.
//   body:       scene below, refracted by the ripples and absorbed with depth (clear at the
//               shore, dark teal in deep water).
//   reflection: the shore and sky from the scene copy ("flipped image": one sample), falling
//               back to a sky gradient off screen.
// Ripples come from water_noise.png (bound as noisetex for gbuffers in shaders.properties).

uniform sampler2D noisetex;

// Light absorbed per block, relative to WATER_DENSITY: red goes first, so depth turns teal.
const vec3 WATER_ABSORB = vec3(1.00, 0.45, 0.35);
// Color of light scattered back by the water itself (linear), before lighting.
const vec3 WATER_SCATTER = vec3(0.012, 0.045, 0.055);

// Surface normal from three octaves of the ripple texture. p: absolute world xz, t: seconds.
// strength: slope scale; callers reduce it at grazing angles so distant water does not shimmer.
vec3 waterNormal(vec2 p, float t, float strength)
{
    float s = t * 0.025;
    //Small, crisp ripples (features of 1-4 blocks) rather than wide swells.
    vec2 g = (texture2D(noisetex, p * 0.07 + vec2(s, s)).rg - 0.5) * 0.7
           + (texture2D(noisetex, p * 0.13 - vec2(s, s)).rg - 0.5)
           + (texture2D(noisetex, p * 0.29 + vec2(s, -s)).rg - 0.5) * 0.5;
    return normalize(vec3(-g.x * strength, 1.0, -g.y * strength));
}

// Reflectance, between a cubic and Schlick's fifth power: near water stays dark and clear and the
// reflection takes over toward the horizon (about 19% at 20 degrees above the surface).
float waterFresnel(float cosTheta)
{
    float x = 1.0 - clamp(cosTheta, 0.0, 1.0);
    float x2 = x * x;
    return 0.02 + 0.98 * x2 * x2;
}

// Sky color seen along r (world direction), linear. zenith, horizon: vanilla sky and fog colors
// (sRGB). The gradient is pushed toward the zenith, so water reflects the deeper sky color
// rather than the bright horizon (which made it look milky).
vec3 waterSkyReflection(vec3 r, vec3 zenith, vec3 horizon, vec3 sunDir, float rain)
{
    float y = pow(clamp(r.y, 0.0001, 1.0), 0.333);
    vec3 c = mix(horizon, zenith, smoothstep(0.0, 1.0, y));
    c = rainySky(sunsetSky(c, r, sunDir, rain), rain);
    //A touch darker than the sky itself, so the surface does not look milky.
    return toLinear(c) * 0.85;
}
