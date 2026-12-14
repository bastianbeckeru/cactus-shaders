// Cactus: how much "golden hour" there is right now. Shared by the sky, the lighting and the clouds,
// so all of them turn warm at the same time.

#ifndef CACTUS_TIME_OF_DAY
#define CACTUS_TIME_OF_DAY

// Computed once per frame in shaders.properties: 0 with the sun high; rises from around time 8700
// to 1 as the sun reaches the horizon; 0 at night and in rain. SKY_SUNSET scales it, and the
// sunrise gets SUNRISE_STRENGTH of it.
uniform float pxSunsetAmt;
// 1 in the End, 0 elsewhere: no sun, moon, sky light or clouds there (see shaders.properties).
uniform float pxEnd;
// False in the Nether (no sky light, no sun).
uniform bool hasSkylight;

#endif
