// Cactus v2 lighting: direct sun (warm, directional, shadowed) + sky ambient (cool, fills shadows)
// + block light (warm), all in linear HDR. Sun and sky are computed per vertex; the per-pixel
// work is two lightmap reads and a few multiplies.

#include "/lib/color_space.glsl"
#include "/lib/time_of_day.glsl"

// Lightmap coordinate of light level 0 (texel center of a 16x16 lightmap).
const float LM_MIN = 0.5 / 16.0;

const vec3 SUN_NOON   = vec3(1.00, 0.92, 0.80);
const vec3 SUN_GOLDEN = vec3(1.00, 0.62, 0.32);
// Sky light is nearly neutral: a strongly blue fill turns green foliage gray and muddy.
const vec3 SKY_DAY    = vec3(0.92, 0.96, 1.00);
const vec3 SKY_RAIN   = vec3(0.85, 0.87, 0.90);
const vec3 SKY_NIGHT  = vec3(0.045, 0.060, 0.110);
// Sky light at sunset: the blue of the sky overhead, so shadows turn cool against the orange sun.
const vec3 SKY_DUSK   = vec3(0.70, 0.84, 1.10);
const vec3 MOON_COLOR = vec3(0.55, 0.65, 1.00);
const vec3 TORCH_TINT = vec3(1.30, 0.95, 0.58);
// Sunlight passing through leaves comes out warm yellow-green.
const vec3 LEAF_TRANSMIT = vec3(1.00, 0.95, 0.55);

float luma(vec3 c)
{
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// 1 by day, 0 by night, with a short fade around the horizon; 0 when it rains.
float daylight(vec3 sunDirWorld, float rain)
{
    return smoothstep(-0.05, 0.15, sunDirWorld.y) * (1.0 - rain);
}

// Softened Lambert: same at 0 and 1, brighter in between, so faces still read as sunlit
// when the sun is low (a top face with the sun at 28 degrees gets 72% instead of 47%).
float softLambert(float nDotL)
{
    float x = clamp(nDotL, 0.0, 1.0);
    return 1.0 - (1.0 - x) * (1.0 - x);
}

// Per vertex. n: world normal. sunDir: world sun direction. rain: 0-1. foliage: 1 for leaves.
// direct: sun or moon light reaching this face before shadows. ambient: sky light on this face.
void skyLight(vec3 n, vec3 sunDir, float rain, float foliage, out vec3 direct, out vec3 ambient)
{
    float day = smoothstep(-0.05, 0.15, sunDir.y);
    float night = 1.0 - day;
    float sunset = sunsetAmount(sunDir, rain);
    float golden = max(1.0 - smoothstep(0.05, 0.45, sunDir.y), sunset);
    float clear = 1.0 - rain;

    // Sun: warm, gold near the horizon. Color is normalized to keep its brightness, and it only
    // dims right at the horizon, so a low morning sun still lights the world.
    vec3 sunCol = mix(vec3(1.0), mix(SUN_NOON, SUN_GOLDEN, golden), SUN_WARMTH);
    sunCol /= luma(sunCol);
    float sunStrength = SUN_INTENSITY * day * mix(0.12, 1.0, clear) * mix(0.75, 1.0, smoothstep(0.0, 0.2, sunDir.y));
    // At sunset the sun weakens a little and turns gold.
    sunStrength *= mix(1.0, 0.8, sunset);

    float nDotSun = dot(n, sunDir);
    float sunLambert = softLambert(nDotSun);
    // Leaves: light also passes through from behind, warm and softer.
    sunLambert = mix(sunLambert, max(sunLambert, 0.45 * clamp(-nDotSun, 0.0, 1.0)), foliage);
    vec3 sunTint = mix(vec3(1.0), LEAF_TRANSMIT, foliage * clamp(-nDotSun, 0.0, 1.0));

    // Moon: faint and cool, from the opposite side of the sky.
    vec3 moonDir = -sunDir;
    float moonStrength = 0.10 * night * mix(0.2, 1.0, clear) * smoothstep(0.0, 0.2, moonDir.y);
    float nDotMoon = max(dot(n, moonDir), 0.0);

    direct = sunCol * sunTint * sunStrength * sunLambert + MOON_COLOR * moonStrength * nDotMoon;

    // Sky: near-neutral by day, gray under rain, dark blue at night. Faces looking up see a bit
    // more of it; leaves are lit from all around.
    vec3 skyDay = mix(SKY_DAY, SKY_RAIN, rain) * AMBIENT_LIGHT;
    // At sunset shadows fill with a dimmer blue light: warm sun against cool shade.
    skyDay = mix(skyDay, SKY_DUSK / luma(SKY_DUSK) * luma(skyDay) * 0.85, sunset);
    vec3 skyNight = mix(vec3(luma(SKY_NIGHT)), SKY_NIGHT, MOON_COOL);
    float upness = mix(0.8 + 0.2 * n.y, 0.9, foliage);
    ambient = mix(skyNight, skyDay, day) * upness;
}

// Per pixel. Returns the linear light on a surface.
// lmCoord: lightmap coordinate (x = block light, y = sky light). sunVis: 1 lit, 0 in shadow.
// wet: 1 with the camera in water. Water dims vanilla sky light one level per block, which would
// leave a lake bed in the dark; underwater the shadow map decides where the sun reaches instead.
vec3 surfaceLight(sampler2D lightmapTex, vec2 lmCoord, vec3 direct, vec3 ambient, float sunVis, float wet)
{
    float blockLevel = clamp((lmCoord.x - LM_MIN) * 16.0 / 15.0, 0.0, 1.0);
    float skyLevel   = clamp((lmCoord.y - LM_MIN) * 16.0 / 15.0, 0.0, 1.0);

    // Block light from vanilla's lightmap column with no sky light: keeps the player's brightness
    // setting, night vision, the darkness effect and the Nether/End ambient light.
    vec3 block = toLinear(texture2D(lightmapTex, vec2(lmCoord.x, LM_MIN)).rgb);
    block *= mix(vec3(1.0), TORCH_TINT, TORCH_WARMTH * smoothstep(0.1, 0.7, blockLevel)) * BLOCK_LIGHT;
    // Warm core: within about two blocks of a light (levels 13-15) it gets brighter, so each torch
    // has a hot spot instead of vanilla's even spread. The rest of the curve is vanilla's.
    float core = smoothstep(0.8, 1.0, blockLevel);
    block *= 1.0 + BLOCK_LIGHT_CORE * 0.8 * core * core;

    // Sky light falls off quickly under cover; direct light needs an almost open sky
    // (guards against light leaking into caves where the shadow map does not reach).
    float skyAmount = mix(skyLevel * skyLevel, skyLevel, wet);
    float directMask = mix(smoothstep(0.5, 0.95, skyLevel), smoothstep(0.03, 0.25, skyLevel), wet);

    return block + ambient * skyAmount + direct * sunVis * directMask;
}
