// Cactus: sun color and halo shared by the sky, the sun disc and the final pass.

const vec3 SUN_HALO_DAY    = vec3(1.00, 0.86, 0.62);
const vec3 SUN_HALO_GOLDEN = vec3(1.00, 0.58, 0.28);

// sunHeight: world-space y of the sun direction (1 at noon, 0 at the horizon).
// Returns the halo color, already faded out at night and in rain.
vec3 sunHaloColor(float sunHeight, float rain)
{
    float day = smoothstep(-0.05, 0.10, sunHeight);
    float golden = 1.0 - smoothstep(0.05, 0.40, sunHeight);
    return mix(SUN_HALO_DAY, SUN_HALO_GOLDEN, golden) * day * (1.0 - rain);
}

// cosAngle: cosine of the angle between a view ray and the sun direction.
// A faint glow reaching ~30 degrees plus a brighter ring just outside the sun disc (~10 degrees).
float sunHalo(float cosAngle)
{
    float c = max(cosAngle, 0.0);
    float c2 = c * c;
    float c4 = c2 * c2;
    float c16 = c4 * c4 * c4 * c4;
    float c64 = c16 * c16 * c16 * c16;
    return 0.12 * c16 + 0.45 * c64;
}
