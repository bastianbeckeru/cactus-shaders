// Cactus: beacon beam. Full bright like in vanilla (instead of dimming at night), with vanilla fog.
#version 120

#include "/lib/color_space.glsl"

uniform sampler2D texture;
uniform float blindness;

varying vec4 color;
varying vec2 coord0;

void main()
{
    vec4 c = color * texture2D(texture, coord0);
    float fog = clamp((gl_FogFragCoord - gl_Fog.start) * gl_Fog.scale, 0.0, 1.0);
    c.rgb = mix(c.rgb, gl_Fog.color.rgb, fog);
    //Linear output; the final pass converts back to sRGB.
    gl_FragData[0] = vec4(toLinear(c.rgb) * (1.0 - blindness), c.a);
}
