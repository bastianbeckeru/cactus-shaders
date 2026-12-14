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

uniform sampler2D texture;

varying vec4 color;
varying vec2 coord0;
varying vec2 sunUV;
varying float glare;
varying float sunHeight;

uniform float aspectRatio;
uniform float rainStrength;

void main()
{
    vec4 col = color * texture2D(texture,coord0);
    //Pixel: dazzle. The eye adjusts to the sun: everything darkens and a soft glare spreads around it.
    if (glare > 0.0)
    {
        vec2 d = (coord0 - sunUV) * vec2(aspectRatio, 1.0);
        float r2 = dot(d, d);
        float bloom = 0.5 * exp(-r2 * 12.0) + 0.5 * exp(-r2 * 80.0);
        col.rgb *= 1.0 - 0.45 * glare;
        col.rgb += sunHaloColor(sunHeight, rainStrength) * bloom * glare;
    }

    //Pixel: color grade before the GUI is drawn.
    col.rgb = colorGrade(col.rgb, coord0);
    gl_FragData[0] = col;
}
#endif
