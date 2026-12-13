// Pixel: sun shadow lookup for the forward gbuffers pass (no extra fullscreen passes).

#include "/lib/shadow_space.glsl"

uniform sampler2DShadow shadowtex0;

// shadowClip: undistorted shadow clip-space position, interpolated per vertex.
// nDotL: surface normal against the light direction.
// Returns 1 in direct light, 0 in shadow.
float shadowVisibility(vec3 shadowClip, float nDotL)
{
    // Faces turned away from the light are shadowed by the block itself.
    float facing = smoothstep(0.0, 0.08, nDotL);
    if (facing <= 0.0) return 0.0;

    // Fade shadows out near the edge of the shadow map instead of cutting them.
    float edge = max(abs(shadowClip.x), abs(shadowClip.y));
    float fade = smoothstep(0.8, 1.0, edge);
    if (fade >= 1.0) return facing;

    vec3 p = distortShadow(shadowClip) * 0.5 + 0.5;
    p.z -= 0.0001;

#if SHADOW_FILTER == 1
    float vis = shadow2D(shadowtex0, p).r;
#else
    // Four bilinear-filtered taps: a 4x4 texel soft edge for the price of four reads.
    float t = 1.0 / float(shadowMapResolution);
    float vis = 0.25 * (
        shadow2D(shadowtex0, p + vec3(-t, -t, 0.0)).r +
        shadow2D(shadowtex0, p + vec3( t, -t, 0.0)).r +
        shadow2D(shadowtex0, p + vec3(-t,  t, 0.0)).r +
        shadow2D(shadowtex0, p + vec3( t,  t, 0.0)).r);
#endif

    return mix(vis, 1.0, fade) * facing;
}
