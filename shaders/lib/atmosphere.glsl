// Cactus: fog and distance haze for the forward gbuffers pass.

// dist: distance to the camera in blocks. farDist: render distance in blocks.
// skyAtEye: 0-1 sky light at the camera, so caves get no blue haze.
// fogCol: fog color with the sunset tint, linear. hazeMul: extra haze (more at sunset).
vec3 applyAtmosphere(vec3 col, float dist, float farDist, float skyAtEye, vec3 fogCol, float hazeMul)
{
    // Vanilla fog, eased.
    float fog = clamp((dist - gl_Fog.start) * gl_Fog.scale, 0.0, 1.0);
#ifdef SMOOTH_FOG
    fog = fog * fog * (3.0 - 2.0 * fog);
#endif

    // Haze grows with the cube of distance: the middle distance stays crisp (3% at a third of the
    // render distance), the far end still fades into the sky.
    float x = dist / farDist;
    float haze = min(HAZE_STRENGTH * hazeMul, 1.0) * skyAtEye * (1.0 - exp(-4.0 * x * x * x));

    float total = 1.0 - (1.0 - fog) * (1.0 - haze);
    return mix(col, fogCol, total);
}
