// Cactus: conversions between the sRGB colors Minecraft stores and the linear values light adds up in.
// Every gbuffers program writes linear color into colortex0 (R11F_G11F_B10F, see final.fsh); the
// final pass converts back.

#ifndef CACTUS_COLOR_SPACE
#define CACTUS_COLOR_SPACE

vec3 toLinear(vec3 c)
{
    return pow(c, vec3(2.2));
}

vec3 toSRGB(vec3 c)
{
    return pow(max(c, 0.0), vec3(1.0 / 2.2));
}

// Relative luminance (Rec. 709 weights).
float luma(vec3 c)
{
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

#endif
