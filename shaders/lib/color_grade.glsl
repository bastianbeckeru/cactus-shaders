// Cactus: final color grade. A few multiplies per pixel in the final pass.

#include "/lib/color_space.glsl"

vec3 colorGrade(vec3 c, vec2 uv)
{
    // Warm white balance.
    c *= mix(vec3(1.0), vec3(1.03, 1.0, 0.95), GRADE_WARMTH);

    // Vibrance: push saturation more where it is low.
    float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
    float l = luma(c);
    c = mix(vec3(l), c, 1.0 + VIBRANCE * (1.0 - sat));

    // Foliage warmth: where green dominates, lift red a little so greens lean yellow.
    c.r += FOLIAGE_WARMTH * 0.5 * max(c.g - max(c.r, c.b), 0.0);

    // Contrast: blend toward a smoothstep S-curve.
    c = clamp(c, 0.0, 1.0);
    c = mix(c, c * c * (3.0 - 2.0 * c), CONTRAST);

    // Vignette.
    vec2 d = uv - 0.5;
    c *= 1.0 - VIGNETTE * dot(d, d) * 2.0;

    return c;
}
