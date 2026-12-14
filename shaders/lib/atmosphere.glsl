// Pixel: fog and distance haze for the forward gbuffers pass.

// Fog color pulled toward this near the sun at sunrise and sunset.
const vec3 GOLDEN_FOG = vec3(1.25, 0.95, 0.70);

// dist: distance to the camera in blocks. farDist: render distance in blocks.
// skyAtEye: 0-1 sky light at the camera, so caves get no blue haze.
// fogCol: vanilla fog color, already tinted toward the sun by the vertex shader.
vec3 applyAtmosphere(vec3 col, float dist, float farDist, float skyAtEye, vec3 fogCol)
{
    // Vanilla fog, eased.
    float fog = clamp((dist - gl_Fog.start) * gl_Fog.scale, 0.0, 1.0);
#ifdef SMOOTH_FOG
    fog = fog * fog * (3.0 - 2.0 * fog);
#endif

    // Haze grows with the square of distance, so nearby blocks stay crisp.
    float x = dist / farDist;
    float haze = HAZE_STRENGTH * skyAtEye * (1.0 - exp(-4.0 * x * x));

    float total = 1.0 - (1.0 - fog) * (1.0 - haze);
    return mix(col, fogCol, total);
}
