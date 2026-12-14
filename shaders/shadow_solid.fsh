// Cactus: shadow pass for solid terrain. Depth only, with no texture read and no discard, so the
// GPU can test and write depth before running the fragment shader (early depth test). Cutout
// blocks (leaves, grass, glass panes) and entities still use shadow.fsh, which cuts them out.
#version 120

/* DRAWBUFFERS: */
void main()
{
}
