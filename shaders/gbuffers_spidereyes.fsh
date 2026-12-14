// Cactus: spider, enderman and phantom eyes. Unlit, so they glow in the dark like in vanilla
// (Iris blends them additively).
#version 120

#include "/lib/color_space.glsl"

uniform sampler2D texture;
uniform float blindness;

varying vec4 color;
varying vec2 coord0;

void main()
{
    vec4 c = color * texture2D(texture, coord0);
    //Linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(c.rgb) * (1.0 - blindness), c.a);
}
