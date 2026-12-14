// Cactus: what the camera sees from inside water. Applied once in the final pass, by the distance to
// the first surface on screen (the water surface included). So things above the water, seen from
// below through the surface, only fade by the water in between, as in MakeUp. Light is absorbed per
// block, red first, and replaced by light scattered by the water itself: dark teal.
// Requires color_space.glsl and settings.glsl.

#ifndef CACTUS_UNDERWATER
#define CACTUS_UNDERWATER

// Scattered light at full daylight near the surface: grayish blue-teal (linear; about sRGB
// 0.20, 0.29, 0.32), as in MakeUp.
const vec3 UNDERWATER_COLOR = vec3(0.032, 0.068, 0.084);
// Absorption per block, relative to WATER_DENSITY: red goes first, blue last. At the default
// density, about a third of the color is gone at 10 blocks and half at 17.
const vec3 UNDERWATER_ABSORB = vec3(0.120, 0.075, 0.068);

// Fog color (linear). skyCol: vanilla sky color (sRGB), which follows the time of day and rain.
// eyeSky: 0-1 sky light at the camera, lower deep down.
vec3 underwaterColor(vec3 skyCol, float eyeSky)
{
    float day = dot(toLinear(skyCol), vec3(0.2126, 0.7152, 0.0722)) / 0.39;
    return UNDERWATER_COLOR * max(day, 0.04) * (0.25 + 0.75 * eyeSky);
}

// col (linear) seen through dist blocks of water. Nothing shows beyond about 160 blocks.
vec3 underwaterFog(vec3 col, float dist, vec3 fogCol)
{
    vec3 T = exp(-dist * WATER_DENSITY * UNDERWATER_ABSORB) * (1.0 - smoothstep(96.0, 160.0, dist));
    return col * T + fogCol * (1.0 - T);
}

#endif
