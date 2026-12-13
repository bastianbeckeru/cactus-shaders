// Pixel: shadow pass. Only depth matters; transparent texels (leaves, glass panes) are cut out.
#version 120

#include "/lib/settings.glsl"

uniform sampler2D texture;

varying vec4 color;
varying vec2 coord0;

void main()
{
    vec4 col = color * texture2D(texture, coord0);
    if (col.a < 0.1) discard;
    gl_FragData[0] = col;
}
