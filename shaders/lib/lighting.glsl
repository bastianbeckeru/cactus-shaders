// Cactus lighting: direct sun (warm, directional, shadowed) + sky ambient (cool, fills shadows)
// + block light (warm), all in linear HDR. All of it is computed per vertex, like vanilla's
// lightmap; per pixel only the sun is shadowed (and the held light added, when there is one).

#include "/lib/color_space.glsl"
#include "/lib/time_of_day.glsl"

// Lightmap coordinate of light level 0 (texel center of a 16x16 lightmap).
const float LM_MIN = 0.5 / 16.0;

const vec3 TORCH_TINT = vec3(1.30, 0.95, 0.58);
// Sunlight passing through leaves comes out warm yellow-green.
const vec3 LEAF_TRANSMIT = vec3(1.00, 0.95, 0.55);

// Per frame (shaders.properties): sun and moon light at full strength on a face turned to them,
// and sky light before the per-face factor. Linear; dimmed for rain, night and sunset there.
uniform vec3 pxSunLight;
uniform vec3 pxMoonLight;
uniform vec3 pxSkyLight;
// The End away from block light: darker (END_LIGHT) and a little violet, for a gloomier void.
const vec3 END_TINT = vec3(0.95, 0.88, 1.15);

// Softened Lambert: same at 0 and 1, brighter in between, so faces still read as sunlit
// when the sun is low (a top face with the sun at 28 degrees gets 72% instead of 47%).
float softLambert(float nDotL)
{
    float x = clamp(nDotL, 0.0, 1.0);
    return 1.0 - (1.0 - x) * (1.0 - x);
}

// Per vertex. n: world normal. sunDir: world sun direction. foliage: 1 for leaves.
// direct: sun or moon light reaching this face before shadows. ambient: sky light on this face.
// Only the parts that depend on the face are computed here; the rest is per frame.
void skyLight(vec3 n, vec3 sunDir, float foliage, out vec3 direct, out vec3 ambient)
{
    float nDotSun = dot(n, sunDir);
    float sunLambert = softLambert(nDotSun);
    // Leaves: light also passes through from behind, warm and softer. Only through the sides: the
    // underside of a canopy has the whole canopy above it, so it gets none.
    float back = clamp(-nDotSun, 0.0, 1.0);
    float transmit = 0.45 * back * (1.0 - max(-n.y, 0.0));
    sunLambert = mix(sunLambert, max(sunLambert, transmit), foliage);
    vec3 sunTint = mix(vec3(1.0), LEAF_TRANSMIT, foliage * back);

    // Moon: from the opposite side of the sky, so -nDotSun is the face against the moon.
    direct = pxSunLight * sunTint * sunLambert + pxMoonLight * back;

    // Faces looking up see more of the sky. Leaves are a little brighter on the sides (light
    // scatters through them), but their underside still sits in the canopy's shade.
    ambient = pxSkyLight * (mix(0.8, 0.75, foliage) + 0.2 * n.y);
}

// Block light from vanilla's lightmap column with no sky light: keeps the player's brightness
// setting, night vision, the darkness effect and the Nether/End ambient light. Linear.
// lmX: lightmap x coordinate (block light). Per vertex, as vanilla samples its lightmap; per pixel
// only for the light held in the hand.
vec3 blockLight(sampler2D lightmapTex, float lmX)
{
    float blockLevel = clamp((lmX - LM_MIN) * 16.0 / 15.0, 0.0, 1.0);
    vec3 block = toLinear(texture2D(lightmapTex, vec2(lmX, LM_MIN)).rgb);
    block *= mix(vec3(1.0), TORCH_TINT, TORCH_WARMTH * smoothstep(0.1, 0.7, blockLevel)) * BLOCK_LIGHT;
    // Warm core: within about two blocks of a light (levels 13-15) it gets brighter, so each torch
    // has a hot spot instead of vanilla's even spread. The rest of the curve is vanilla's.
    float core = smoothstep(0.8, 1.0, blockLevel);
    block *= 1.0 + BLOCK_LIGHT_CORE * 0.8 * core * core;
    // The End: its even ambient light dims; torches and other lights keep their strength.
    if (pxEnd > 0.5) block *= mix(END_TINT * END_LIGHT, vec3(1.0), smoothstep(0.0, 0.6, blockLevel));
    return block;
}

// Per vertex. How much sky light (x) and direct sun or moon light (y) reach a face, from its sky
// light level. lmY: lightmap y coordinate.
// wet: 1 with the camera in water. Water dims vanilla sky light one level per block, which would
// leave a lake bed in the dark; underwater the shadow map decides where the sun reaches instead.
vec2 skyMasks(float lmY, float wet)
{
    float skyLevel = clamp((lmY - LM_MIN) * 16.0 / 15.0, 0.0, 1.0);
    // Sky light falls off quickly under cover; direct light needs an almost open sky
    // (guards against light leaking into caves where the shadow map does not reach).
    float skyAmount = mix(skyLevel * skyLevel, skyLevel, wet);
    float directMask = mix(smoothstep(0.5, 0.95, skyLevel), smoothstep(0.03, 0.25, skyLevel), wet);
    return vec2(skyAmount, directMask);
}
