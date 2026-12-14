#version 120

#if defined IRIS_FEATURE_ENTITY_TRANSLUCENT && !defined IS_IRIS
#define OLD
#include "/lib/iris_required.glsl"
#elif !defined IS_IRIS
#include "/lib/iris_required.glsl"
#else
#include "/lib/settings.glsl"
#include "/lib/color_grade.glsl"

uniform sampler2D texture;

varying vec4 color;
varying vec2 coord0;

void main()
{
    vec4 col = color * texture2D(texture,coord0);
    //Pixel: color grade before the GUI is drawn.
    col.rgb = colorGrade(col.rgb, coord0);
    gl_FragData[0] = col;
}
#endif
