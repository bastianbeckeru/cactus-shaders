// Cactus: lightning bolts. Unlit and bright (HDR: the final pass tonemaps it), so the bolt is a
// flash of light instead of a shaded, fogged shape.
#version 120

#include "/lib/color_space.glsl"

uniform float blindness;

varying vec4 color;

void main()
{
    //Linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(color.rgb) * 2.0 * (1.0 - blindness), color.a);
}
