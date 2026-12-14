// Cactus: sun shadow lookup for the forward gbuffers pass (no extra fullscreen passes).

#include "/lib/shadow_space.glsl"

uniform sampler2DShadow shadowtex0;

// shadowClip: undistorted shadow clip-space position, interpolated per vertex.
// nDotL: surface normal against the light direction.
// Returns 1 in direct light, 0 in shadow.
float shadowVisibility(vec3 shadowClip, float nDotL, float foliage)
{
    // Faces turned away from the light are shadowed by the block itself (except leaves,
    // which let light through).
    float facing = max(smoothstep(0.0, 0.08, nDotL), foliage);
    if (facing <= 0.0) return 0.0;

    // Fade shadows out near the edge of the shadow map instead of cutting them.
    float edge = max(abs(shadowClip.x), abs(shadowClip.y));
    float fade = smoothstep(0.8, 1.0, edge);
    if (fade >= 1.0) return facing;

    vec3 p = distortShadow(shadowClip) * 0.5 + 0.5;
    p.z -= 0.0001;

#if SHADOW_FILTER == 1
    float vis = shadow2D(shadowtex0, p).r;
#elif SHADOW_FILTER == 2
    // Four bilinear-filtered taps on a square.
    float t = SHADOW_SOFTNESS * 0.5 / float(shadowMapResolution);
    float vis = 0.25 * (
        shadow2D(shadowtex0, p + vec3(-t, -t, 0.0)).r +
        shadow2D(shadowtex0, p + vec3( t, -t, 0.0)).r +
        shadow2D(shadowtex0, p + vec3(-t,  t, 0.0)).r +
        shadow2D(shadowtex0, p + vec3( t,  t, 0.0)).r);
#else
    // Eight bilinear-filtered taps on two rotated rings: a soft penumbra with no visible pattern.
    // Adaptive: the outer four first, since they span the whole kernel. If they all agree (fully
    // lit or fully shadowed, which is most pixels), the inner four would too, so they are skipped.
    // Only penumbra pixels pay for eight.
    float t = SHADOW_SOFTNESS / float(shadowMapResolution);
    float outer = shadow2D(shadowtex0, p + vec3(vec2( 0.92,  0.38) * t, 0.0)).r
                + shadow2D(shadowtex0, p + vec3(vec2(-0.38,  0.92) * t, 0.0)).r
                + shadow2D(shadowtex0, p + vec3(vec2(-0.92, -0.38) * t, 0.0)).r
                + shadow2D(shadowtex0, p + vec3(vec2( 0.38, -0.92) * t, 0.0)).r;
    float vis;
    if (outer < 0.001 || outer > 3.999)
        vis = outer * 0.25;
    else
    {
        float inner = shadow2D(shadowtex0, p + vec3(vec2( 0.35,  0.35) * t, 0.0)).r
                    + shadow2D(shadowtex0, p + vec3(vec2(-0.35,  0.35) * t, 0.0)).r
                    + shadow2D(shadowtex0, p + vec3(vec2( 0.35, -0.35) * t, 0.0)).r
                    + shadow2D(shadowtex0, p + vec3(vec2(-0.35, -0.35) * t, 0.0)).r;
        vis = (inner + outer) * 0.125;
    }
    // Ease the ramp so the penumbra fades in gently instead of linearly.
    vis = vis * vis * (3.0 - 2.0 * vis);
#endif

    return mix(vis, 1.0, fade) * facing;
}
