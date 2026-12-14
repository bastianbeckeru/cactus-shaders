// Cactus: plants and leaves sway in the wind. Vertex-only (a few sines per vertex, no texture
// reads); the same math runs in the shadow pass so the shadows follow. Requires settings.glsl and
// the rainStrength uniform.
// Block IDs (block.properties): 3 = leaves, 5 = plants, 6/7 = lower/upper half of tall plants.

#ifndef CACTUS_WAVING
#define CACTUS_WAVING

attribute vec2 mc_midTexCoord;
uniform float frameTimeCounter;

// World-space offset of a vertex at absolute world position p. No offset for blocks that do not
// sway. Inputs depend only on the vertex position and the time, so corners shared by neighboring
// blocks (a canopy of leaves) move together and no gaps open.
vec3 windOffset(vec3 p, float id)
{
    //How far this vertex sways: plants are pinned at the base (the top of the sprite has the
    //smaller texture v); tall plants bend over both halves; leaves move a little everywhere.
    float top = (gl_MultiTexCoord0.y < mc_midTexCoord.y) ? 1.0 : 0.0;
    float amount = 0.0;
    if (id == 5.0) amount = top;
    else if (id == 6.0) amount = 0.5 * top;
    else if (id == 7.0) amount = 0.5 + 0.5 * top;
    else if (id == 3.0) amount = 0.25;
    if (amount <= 0.0) return vec3(0.0);

    //Every frequency makes a whole number of cycles per hour (multiples of 2pi/3600), so the hourly
    //wrap of frameTimeCounter does not make the plants jump.
    float t = frameTimeCounter;
    //Slow gusts roll across the land; the sway itself is two waves so it never looks like a loop.
    float gust = 0.55 + 0.45 * sin(t * 0.699877 + (p.x + p.z) * 0.08);
    float sx = sin(t * 2.099631 + p.x * 0.35 + p.z * 0.25 + p.y * 0.3) + 0.35 * sin(t * 3.700107 + p.x * 0.2 - p.z * 0.4);
    float sz = 0.5 * sin(t * 1.699951 + 1.3 + p.z * 0.3 + p.y * 0.2);
    //Leaves also bob up and down a little.
    float sy = (id == 3.0) ? 0.5 * sz : 0.0;
    //Stronger in rain and storms.
    return vec3(sx, sy, sz) * (0.08 * WAVING_STRENGTH * gust * (1.0 + rainStrength) * amount);
}

#endif
