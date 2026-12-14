// Pixel: how much "golden hour" there is right now. Shared by the sky, the lighting and the clouds,
// so all of them turn warm at the same time.

#ifndef PIXEL_TIME_OF_DAY
#define PIXEL_TIME_OF_DAY

// 0 with the sun high; rises through the afternoon to 1 just above the horizon; 0 at night and in rain.
// The sunrise uses SUNRISE_STRENGTH of it. sunDir: normalized world sun direction.
float sunsetAmount(vec3 sunDir, float rain)
{
    float aboveHorizon = smoothstep(-0.12, 0.02, sunDir.y);
    // Starts around time 8700 (sun at ~45 degrees) and peaks as the sun reaches the horizon.
    float low = 1.0 - smoothstep(0.1, 0.75, sunDir.y);
    // The sun rises in the east (+X) and sets in the west (-X).
    float evening = smoothstep(-0.15, 0.15, -sunDir.x);
    return low * aboveHorizon * (1.0 - rain) * SKY_SUNSET * mix(SUNRISE_STRENGTH, 1.0, evening);
}

#endif
