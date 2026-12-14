// Cactus: shadow pass. Only depth matters. Transparent texels (flowers, grass, glass panes) are cut out,
// except on leaves, which cast a solid shadow like a full block.
#version 120

#include "/lib/settings.glsl"

uniform sampler2D texture;

varying vec4 color;
varying vec2 coord0;
varying float solid;

//No color targets: the pass writes depth only, so no shadowcolor buffer is written every frame.
/* DRAWBUFFERS: */
void main()
{
    if (solid < 0.5 && color.a * texture2D(texture, coord0).a < 0.1) discard;
}
