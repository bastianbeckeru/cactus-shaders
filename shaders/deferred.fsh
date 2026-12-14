#version 120
// Cactus: fullscreen pass after opaque geometry, before water and other translucents.
//  1. Ambient occlusion (SSAO): soft contact shadows in creases, under overhangs and at the foot
//     of walls, from the depth of nearby pixels. Vanilla's smooth lighting already darkens block
//     corners; this adds the larger, softer shading it cannot.
//  2. Clouds (lib/clouds.glsl) over the sky. Iris draws the sky before the terrain, so clouds
//     computed in the sky pass would cost on every pixel above the horizon, even behind a hill or
//     a roof. Here the depth is known: only pixels where the sky is actually visible pay.
//  3. The sky of the Nether and the End: the scene is cleared to vanilla's fog color (sRGB), and
//     there the sky is that clear color (in the End it was measured: a flat sRGB #181318 read as
//     linear, a bright gray-violet). It is set to the fog color in linear here, vanilla's
//     near-black void.
//  4. Copies the result to colortex4: water reads it to show what is below the surface and to
//     reflect the shore.

#include "/lib/settings.glsl"

/*
const int colortex4Format = R11F_G11F_B10F;
//Every pixel is written below each frame, so clearing it first would be wasted bandwidth.
const bool colortex4Clear = false;
*/

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
#if defined SSAO || defined CACTUS_CLOUDS
#include "/lib/screen.glsl"
#endif
#include "/lib/color_space.glsl"
#include "/lib/time_of_day.glsl"
//Vanilla fog color (sRGB), the color the scene is cleared to.
uniform vec3 fogColor;

#ifdef CACTUS_CLOUDS
#include "/lib/clouds.glsl"
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform vec3 pxSunDir;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform int isEyeInWater;
#endif
uniform float blindness;

#ifdef SSAO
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
    float noise = pixelNoise();

    //Pair i points at (i + noise) * 60 degrees: the first direction from one sine and cosine, the
    //next ones by turning it 60 degrees each time (instead of a sine and cosine per pair).
    float a = noise * 1.04719755;
    vec2 dir = vec2(cos(a), sin(a));
    const mat2 TURN60 = mat2(0.5, 0.8660254, -0.8660254, 0.5);

    float occ = 0.0;
    for (int i = 0; i < 3; i++)
    {
        float r = (float(i) + 0.5 + 0.5 * noise) / 3.0;
        vec2 off = dir * scale * r;
        dir = TURN60 * dir;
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
    float d = texture2D(depthtex0, texcoord).r;
    if (d >= 1.0 && (!hasSkylight || pxEnd > 0.5)) col = toLinear(fogColor) * (1.0 - blindness);
#ifdef SSAO
    //Skip the sky and the hand (Iris draws the hand with depth below 0.56).
    if (d < 1.0 && d > 0.56)
    {
        float z = linearDepth(d);
        //Fades out from 32 to 48 blocks, where it would only add noise.
        if (z < 48.0)
            col *= mix(ambientOcclusion(texcoord, z), 1.0, smoothstep(32.0, 48.0, z));
    }
#endif
#ifdef CACTUS_CLOUDS
    //Sky pixels: the view ray from the projection, then to world space. Not in lava or powder
    //snow, where the sky is fogged out.
    if (d >= 1.0 && isEyeInWater <= 1)
    {
        vec2 ray = (texcoord * 2.0 - 1.0) / vec2(gbufferProjection[0][0], gbufferProjection[1][1]);
        vec3 dir = normalize(mat3(gbufferModelViewInverse) * vec3(ray, -1.0));
        vec4 cloud = cloudLayer(dir, cameraPosition, frameTimeCounter, pxSunDir, rainStrength, true);
        //Blended in sRGB like the sky gradient itself, so the edges look as before. Covers the
        //sun, moon and stars drawn behind.
        if (cloud.a > 0.0)
            col = toLinear(mix(toSRGB(col), cloud.rgb * (1.0 - blindness), cloud.a));
    }
#endif
    gl_FragData[0] = vec4(col, 1.0);
    gl_FragData[1] = vec4(col, 1.0);
}
