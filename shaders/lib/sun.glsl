// Pixel: sun color and halo shared by the sky and the final pass.

const vec3 SUN_HALO_DAY    = vec3(1.00, 0.92, 0.75);
const vec3 SUN_HALO_GOLDEN = vec3(1.00, 0.62, 0.30);

// sunHeight: world-space y of the sun direction (1 at noon, 0 at the horizon).
// Returns the halo color, already faded out at night and in rain.
vec3 sunHaloColor(float sunHeight, float rain)
{
    float day = smoothstep(-0.05, 0.10, sunHeight);
    float golden = 1.0 - smoothstep(0.05, 0.40, sunHeight);
    return mix(SUN_HALO_DAY, SUN_HALO_GOLDEN, golden) * day * (1.0 - rain);
}

// cosAngle: cosine of the angle between a view ray and the sun direction.
// A wide faint glow plus a tighter bright one: reads as light scattering around the sun.
float sunHalo(float cosAngle)
{
    float c = max(cosAngle, 0.0);
    float c2 = c * c;
    float c8 = c2 * c2 * c2 * c2;
    float c64 = c8 * c8 * c8 * c8 * c8 * c8 * c8 * c8;
    return 0.25 * c8 + 0.6 * c64;
}
