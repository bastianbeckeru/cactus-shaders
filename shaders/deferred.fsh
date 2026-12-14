#version 120
// Pixel: copies the opaque scene (terrain, entities, sky) to colortex4 before water is drawn.
// Water reads it to show what is below the surface (with refraction and depth absorption) and
// to reflect the shore. One texture read per pixel.

/*
const int colortex4Format = R11F_G11F_B10F;
*/

uniform sampler2D colortex0;

varying vec2 texcoord;

/* DRAWBUFFERS:4 */
void main()
{
    gl_FragData[0] = vec4(texture2D(colortex0, texcoord).rgb, 1.0);
}
