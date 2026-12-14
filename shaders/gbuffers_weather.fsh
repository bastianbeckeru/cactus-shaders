// Cactus: rain and snow as light, translucent gray-white streaks (MakeUp-like) instead of saturated
// blue ones. Lit by vanilla's lightmap, so they still darken at night and under cover.
#version 120

#include "/lib/color_space.glsl"

uniform sampler2D texture;
uniform sampler2D lightmap;
uniform float blindness;

varying vec4 color;
varying vec2 coord0;
varying vec2 coord1;

void main()
{
    vec4 c = color * texture2D(texture, coord0);
    float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
    c.rgb = mix(vec3(l), c.rgb, 0.35) * 1.15 * texture2D(lightmap, coord1).rgb;
    c.a *= 0.6;

    //Linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(c.rgb) * (1.0 - blindness), c.a);
}
