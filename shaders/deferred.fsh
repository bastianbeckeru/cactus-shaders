#version 120
// Pixel: fullscreen pass after opaque geometry, before water and other translucents.
//  1. Ambient occlusion (SSAO): soft contact shadows in creases, under overhangs and at the foot
//     of walls, from the depth of nearby pixels. Vanilla's smooth lighting already darkens block
//     corners; this adds the larger, softer shading it cannot.
//  2. Copies the result to colortex4: water reads it to show what is below the surface and to
//     reflect the shore.

#include "/lib/settings.glsl"

/*
const int colortex4Format = R11F_G11F_B10F;
*/

uniform sampler2D colortex0;
#ifdef SSAO
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;

//Distance along the view axis for a depth buffer value.
float linearDepth(float depth)
{
    return gbufferProjection[3][2] / (gbufferProjection[2][2] + 2.0 * depth - 1.0);
}

//0 (fully occluded) to 1 (open). Three pairs of samples on opposite sides of the pixel, about a
//block around it in the world. On a flat surface one side of a pair is nearer and the other
//farther, so they cancel; in a crease both are nearer and the pixel darkens. Samples much nearer
//than the pixel (an object in front) are ignored, so there are no dark halos around silhouettes.
float ambientOcclusion(vec2 uv, float z)
{
    const float RADIUS = 1.0;
    //Screen size of RADIUS blocks at this depth.
    vec2 scale = vec2(gbufferProjection[0][0], gbufferProjection[1][1]) * (0.5 * RADIUS / z);
    //Per-pixel rotation (interleaved gradient noise): six samples cover all directions together
    //with the neighboring pixels.
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));

    float occ = 0.0;
    for (int i = 0; i < 3; i++)
    {
        float a = (float(i) + noise) * 1.04719755;
        float r = (float(i) + 0.5 + 0.5 * noise) / 3.0;
        vec2 off = vec2(cos(a), sin(a)) * scale * r;
        float d1 = z - linearDepth(texture2D(depthtex0, uv + off).r);
        float d2 = z - linearDepth(texture2D(depthtex0, uv - off).r);
        float range = RADIUS * r;
        float o = clamp((d1 + d2) / range, 0.0, 1.0);
        o *= 1.0 - smoothstep(range, 2.0 * range, max(d1, d2));
        occ += o;
    }
    return 1.0 - occ / 3.0 * AO_STRENGTH;
}
#endif

varying vec2 texcoord;

/* DRAWBUFFERS:04 */
void main()
{
    vec3 col = texture2D(colortex0, texcoord).rgb;
#ifdef SSAO
    float d = texture2D(depthtex0, texcoord).r;
    //Skip the sky and the hand (Iris draws the hand with depth below 0.56).
    if (d < 1.0 && d > 0.56)
    {
        float z = linearDepth(d);
        //Fades out from 32 to 48 blocks, where it would only add noise.
        if (z < 48.0)
            col *= mix(ambientOcclusion(texcoord, z), 1.0, smoothstep(32.0, 48.0, z));
    }
#endif
    gl_FragData[0] = vec4(col, 1.0);
    gl_FragData[1] = vec4(col, 1.0);
}
