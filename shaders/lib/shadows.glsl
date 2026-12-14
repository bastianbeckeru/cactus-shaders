// Cactus: sun shadow lookup for the forward gbuffers pass (no extra fullscreen passes).

#include "/lib/shadow_space.glsl"

uniform sampler2DShadow shadowtex0;
#if SHADOW_FILTER == 3
// The same depth as shadowtex0, read raw (no comparison) to measure how far above the caster is.
uniform sampler2D shadowtex1;
uniform mat4 shadowProjection;
#endif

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
    // Contact hardening. A shadow is sharp where it meets its caster (a fence post on the ground)
    // and blurs the farther the caster is (a canopy several blocks up), as with the real sun.
    // Five raw depth reads first, the center and a ring as wide as the widest penumbra (spaced
    // closely enough not to step over a fence post): if none finds a caster above this point, or all
    // do, the pixel is fully lit or fully shadowed (most pixels) and stops there, at the same cost
    // as before. Only penumbra pixels estimate the caster distance and take eight filtered taps.
    float texel = 1.0 / float(shadowMapResolution);
    float rMax = 1.5 * SHADOW_SOFTNESS * texel;
    vec4 d = vec4(texture2D(shadowtex1, p.xy + vec2( 0.92,  0.38) * rMax).r,
                  texture2D(shadowtex1, p.xy + vec2(-0.38,  0.92) * rMax).r,
                  texture2D(shadowtex1, p.xy + vec2(-0.92, -0.38) * rMax).r,
                  texture2D(shadowtex1, p.xy + vec2( 0.38, -0.92) * rMax).r);
    // Shadow depth units per block. A small tolerance keeps the surface itself, sloped across the
    // wide ring, from counting as its own caster.
    float perBlock = abs(shadowProjection[2][2]) * SHADOW_DEPTH_SCALE * 0.5;
    float limit = p.z - 0.1 * perBlock;
    vec4 blocked = step(d, vec4(limit));
    float d0 = texture2D(shadowtex1, p.xy).r;
    float b0 = step(d0, limit);
    float nBlocked = dot(blocked, vec4(1.0)) + b0;
    float vis;
    if (nBlocked < 0.5) vis = 1.0;
    else if (nBlocked > 4.5) vis = 0.0;
    else
    {
        // Mean caster depth, then its height above this point in blocks.
        float caster = (dot(d, blocked) + d0 * b0) / nBlocked;
        float blocks = (p.z - caster) / perBlock;
        // About 1 texel at contact, SHADOW_SOFTNESS texels 4 blocks up, 1.5 times that from 6 up.
        float r = clamp(blocks * 0.25 * SHADOW_SOFTNESS, 1.0, 1.5 * SHADOW_SOFTNESS) * texel;
        vis = 0.125 * (
            shadow2D(shadowtex0, p + vec3(vec2( 0.92,  0.38) * r, 0.0)).r +
            shadow2D(shadowtex0, p + vec3(vec2(-0.38,  0.92) * r, 0.0)).r +
            shadow2D(shadowtex0, p + vec3(vec2(-0.92, -0.38) * r, 0.0)).r +
            shadow2D(shadowtex0, p + vec3(vec2( 0.38, -0.92) * r, 0.0)).r +
            shadow2D(shadowtex0, p + vec3(vec2( 0.35,  0.35) * r, 0.0)).r +
            shadow2D(shadowtex0, p + vec3(vec2(-0.35,  0.35) * r, 0.0)).r +
            shadow2D(shadowtex0, p + vec3(vec2( 0.35, -0.35) * r, 0.0)).r +
            shadow2D(shadowtex0, p + vec3(vec2(-0.35, -0.35) * r, 0.0)).r);
        // Ease the ramp so the penumbra fades in gently instead of linearly.
        vis = vis * vis * (3.0 - 2.0 * vis);
    }
#endif

    return mix(vis, 1.0, fade) * facing;
}
