// Pixel: water surface. Drawn opaque: it reads the opaque scene copied by the deferred pass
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
    vec2 g = (texture2D(noisetex, p * 0.05    + vec2(s, s)).rg - 0.5)
           + (texture2D(noisetex, p * 0.03125 - vec2(s, s)).rg - 0.5)
           + (texture2D(noisetex, p * 0.125   + vec2(s, -s)).rg - 0.5) * 0.66;
    return normalize(vec3(-g.x * strength, 1.0, -g.y * strength));
}

// Reflectance: a softer curve than Schlick's fifth power, so the reflection reads at the usual
// viewing angles (about 30% at 20 degrees above the surface).
float waterFresnel(float cosTheta)
{
    float x = 1.0 - clamp(cosTheta, 0.0, 1.0);
    return 0.02 + 0.98 * x * x * x;
}

// Sky color seen along r (world direction), linear. zenith, horizon: vanilla sky and fog colors
// (sRGB). The gradient is pushed toward the zenith, so water reflects the deeper sky color
// rather than the bright horizon (which made it look milky).
vec3 waterSkyReflection(vec3 r, vec3 zenith, vec3 horizon, vec3 sunDir, float rain)
{
    float y = pow(clamp(r.y, 0.0001, 1.0), 0.333);
    vec3 c = mix(horizon, zenith, smoothstep(0.0, 1.0, y));
    c = sunsetSky(c, normalize(vec3(r.x, y, r.z)), sunDir, rain);
    return toLinear(c);
}
