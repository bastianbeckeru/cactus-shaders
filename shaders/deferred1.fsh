#version 120
// Cactus: empty pass. Its only job is the directive below: before running it, Iris builds the
// mipmaps of colortex4 (the scene copy written by deferred), so water can read a blurred shore
// reflection with a single texture read. Building them is one downsample chain per frame.
// Every pixel is discarded and colortex0 does not flip (shaders.properties).

/*
const bool colortex4MipmapEnabled = true;
*/

/* DRAWBUFFERS:0 */

void main()
{
    discard;
}
