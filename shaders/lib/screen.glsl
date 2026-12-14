// Cactus: depth buffer and per-pixel noise helpers shared by the fullscreen passes and water.

#ifndef CACTUS_SCREEN
#define CACTUS_SCREEN

uniform mat4 gbufferProjection;

// Distance along the view axis for a depth buffer value (no matrix inverse needed).
float linearDepth(float depth)
{
    return gbufferProjection[3][2] / (gbufferProjection[2][2] + 2.0 * depth - 1.0);
}

// Interleaved gradient noise: 0-1, different on every pixel and free of visible patterns.
float pixelNoise()
{
    return fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
}

#endif
