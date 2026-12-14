// Cactus: how much "golden hour" there is right now. Shared by the sky, the lighting and the clouds,
// so all of them turn warm at the same time.

#ifndef CACTUS_TIME_OF_DAY
#define CACTUS_TIME_OF_DAY

// Computed once per frame in shaders.properties.
uniform float pxSunset;
uniform float pxEvening;

// 0 with the sun high; rises from around time 8700 to 1 as the sun reaches the horizon; 0 at night
// and in rain. The sunrise uses SUNRISE_STRENGTH of it. The arguments are kept for readability at
// the call sites; the value is the same for the whole frame.
float sunsetAmount(vec3 sunDir, float rain)
{
    return pxSunset * SKY_SUNSET * mix(SUNRISE_STRENGTH, 1.0, pxEvening);
}

#endif
