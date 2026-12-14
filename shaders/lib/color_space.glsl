// Cactus: conversions between the sRGB colors Minecraft stores and the linear values light adds up in.
// Every gbuffers program writes linear color into colortex0 (RGBA16F); the final pass converts back.

vec3 toLinear(vec3 c)
{
    return pow(c, vec3(2.2));
}

vec3 toSRGB(vec3 c)
{
    return pow(max(c, 0.0), vec3(1.0 / 2.2));
}
