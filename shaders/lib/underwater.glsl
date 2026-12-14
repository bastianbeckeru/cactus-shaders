// Pixel: what the camera sees from inside water. Replaces the flat, saturated vanilla fog with the
// same model as the water seen from above: light is absorbed per block, red first, and replaced by
// light scattered by the water itself. Near things keep their color, far ones fade to dark teal.
// Requires color_space.glsl and settings.glsl.

#ifndef PIXEL_UNDERWATER
#define PIXEL_UNDERWATER

// Hue of the water's scattered light (WATER_SCATTER in water.glsl, slightly desaturated), luma 1.
const vec3 UNDERWATER_HUE = vec3(0.45, 1.13, 1.34);
// Absorption per block, relative to WATER_DENSITY. Same ratios as WATER_ABSORB.
const vec3 UNDERWATER_ABSORB = vec3(1.00, 0.45, 0.35) * 0.12;

// Fog color (linear). Brightness comes from the vanilla underwater fog color (sRGB), which already
// follows the time of day and the sky light at the camera; its biome hue adds a touch of tint.
vec3 underwaterColor(vec3 vanillaFog)
{
    const vec3 W = vec3(0.2126, 0.7152, 0.0722);
    vec3 v = toLinear(vanillaFog);
    float l = dot(v, W);
    vec3 hue = mix(UNDERWATER_HUE, v / max(l, 0.001), WATER_TINT * 0.5);
    return hue / dot(hue, W) * l * 0.9;
}

// Fraction of light (per channel) that crosses dist blocks of water. Nothing beyond ~112 blocks.
vec3 underwaterTransmit(float dist)
{
    return exp(-dist * WATER_DENSITY * UNDERWATER_ABSORB) * (1.0 - smoothstep(64.0, 112.0, dist));
}

// col (linear) seen through dist blocks of water.
vec3 underwaterFog(vec3 col, float dist, vec3 fogCol)
{
    vec3 T = underwaterTransmit(dist);
    return col * T + fogCol * (1.0 - T);
}

#endif
