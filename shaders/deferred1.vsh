#version 120
// Cactus: see deferred1.fsh. Iris builds the mipmaps before this pass runs, so no pixel needs to
// be shaded: the quad is placed outside the screen and clipped away.

void main()
{
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
}
