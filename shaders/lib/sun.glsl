// Cactus: sun halo shared by the sky and the final pass.

// Halo color (sRGB), already faded out at night, in rain and in the End. Per frame
// (shaders.properties).
uniform vec3 pxHaloColor;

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
