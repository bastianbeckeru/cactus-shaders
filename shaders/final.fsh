#version 120

#if defined IRIS_FEATURE_ENTITY_TRANSLUCENT && !defined IS_IRIS
#define OLD
#include "/lib/iris_required.glsl"
#elif !defined IS_IRIS
#include "/lib/iris_required.glsl"
#else
#include "/lib/settings.glsl"
#include "/lib/color_grade.glsl"
#include "/lib/sun.glsl"
#include "/lib/color_space.glsl"
#include "/lib/underwater.glsl"

/*
const int colortex0Format = R11F_G11F_B10F;
*/
//Scene color is HDR in a 4-byte float format (half the memory traffic of RGBA16F, which matters a
//lot on integrated GPUs). Alpha is not stored: blending only uses the source alpha.

uniform sampler2D texture;

varying vec4 color;
varying vec2 coord0;
varying vec2 sunUV;
varying float glare;
varying float sunHeight;

uniform float aspectRatio;
uniform float rainStrength;
//Underwater fog: depth of the first surface on screen, sky color and sky light at the camera.
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform int isEyeInWater;
uniform vec3 skyColor;
uniform ivec2 eyeBrightnessSmooth;

//Soft shoulder: linear below 0.75, then compresses smoothly toward 1. Keeps vanilla-range colors
//(sky, clouds) almost untouched while letting sunlit surfaces go brighter without clipping.
vec3 tonemap(vec3 x)
{
    const float knee = 0.75;
    vec3 over = max(x - knee, 0.0);
    return min(x, knee) + (1.0 - knee) * (1.0 - exp(-over / (1.0 - knee)));
}

void main()
{
    //Linear HDR color from the gbuffers programs.
    vec3 col = color.rgb * texture2D(texture, coord0).rgb;

    //From inside water: fog by the distance to the first surface on screen. Through the water
    //surface that is the distance to the surface, so the world above stays visible.
    if (isEyeInWater == 1)
    {
        float d = texture2D(depthtex0, coord0).r;
        //View-axis depth, then distance along the pixel's ray. The sky counts as very far.
        float z = gbufferProjection[3][2] / (gbufferProjection[2][2] + 2.0 * d - 1.0);
        vec2 ndc = coord0 * 2.0 - 1.0;
        vec2 ray = ndc / vec2(gbufferProjection[0][0], gbufferProjection[1][1]);
        float dist = (d >= 1.0) ? 1000.0 : z * sqrt(1.0 + dot(ray, ray));
        col = underwaterFog(col, dist, underwaterColor(skyColor, float(eyeBrightnessSmooth.y) / 240.0));
    }

    //Dazzle. The eye adjusts to the sun: everything darkens and a soft glare spreads around it.
    if (glare > 0.0)
    {
        vec2 d = (coord0 - sunUV) * vec2(aspectRatio, 1.0);
        float r2 = dot(d, d);
        float bloom = 0.3 * exp(-r2 * 30.0) + 0.7 * exp(-r2 * 250.0);
        col *= 1.0 - 0.3 * glare;
        col += toLinear(sunHaloColor(sunHeight, rainStrength)) * bloom * glare;
    }

    col = tonemap(col * EXPOSURE);
    col = toSRGB(col);

    //Color grade in sRGB, before the GUI is drawn.
    col = colorGrade(col, coord0);

    //Dither by +-half an 8-bit step (interleaved gradient noise): hides banding in sky gradients
    //from the 8-bit display and the compact scene format.
    float noise = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    col += (noise - 0.5) / 255.0;

    gl_FragData[0] = vec4(col, 1.0);
}
#endif
