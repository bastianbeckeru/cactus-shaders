// Pixel: shadow pass. Only depth matters. Transparent texels (flowers, grass, glass panes) are cut out,
// except on leaves, which cast a solid shadow like a full block.
#version 120

#include "/lib/settings.glsl"

uniform sampler2D texture;

varying vec4 color;
varying vec2 coord0;
varying float solid;

void main()
{
    vec4 col = color * texture2D(texture, coord0);
    if (col.a < 0.1 && solid < 0.5) discard;
    gl_FragData[0] = col;
}
