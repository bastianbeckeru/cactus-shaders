// Cactus: block breaking cracks. Vanilla multiplies them into the block below (2 x crack x block,
// so mid gray leaves it unchanged): output the raw texture, unlit, or the lit and linear value
// would darken the whole block.
#version 120

uniform sampler2D texture;

varying vec4 color;
varying vec2 coord0;

void main()
{
    gl_FragData[0] = color * texture2D(texture, coord0);
}
