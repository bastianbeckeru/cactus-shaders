// Cactus: user settings.

// Pack version, shown on the main options screen (one value, nothing to change).
#define CACTUS_VERSION 0 // [0]
// Iris reads the "// [ ... ]" lists as the values shown in the shader options screen.

// ---- Light (sun + sky + block light, computed in linear HDR) ----

// Strength of direct sunlight.
#define SUN_INTENSITY 1.0 // [0.6 0.8 0.9 1.0 1.1 1.2 1.4]
// Sunlight color: 0 = neutral white, 1 = warm by day and deep gold at sunrise and sunset.
#define SUN_WARMTH 0.7 // [0.0 0.25 0.5 0.7 0.85 1.0]
// Sky light that fills shadows and faces turned away from the sun. Lower = darker, more contrasted shadows.
#define AMBIENT_LIGHT 0.5 // [0.3 0.4 0.5 0.6 0.7 0.8]
// Strength of torches, lanterns and other block light.
#define BLOCK_LIGHT 1.2 // [0.8 1.0 1.2 1.4 1.6]
// How much block light pulls toward a warm orange (0 = vanilla color).
#define TORCH_WARMTH 0.6 // [0.0 0.2 0.4 0.6 0.8 1.0]
// Extra brightness within about two blocks of a torch or lamp: a warm hot spot (0 = vanilla curve).
#define BLOCK_LIGHT_CORE 0.5 // [0.0 0.25 0.5 0.75 1.0]
// Glow of light sources themselves: flames, lamp glass, glowstone, sea lanterns (0 = vanilla).
#define EMISSIVE_STRENGTH 1.0 // [0.0 0.5 1.0 1.5 2.0]
// Ambient occlusion: soft contact shadows in creases, under overhangs and at the foot of walls,
// within 48 blocks. Six depth reads per pixel in the existing deferred pass.
#define SSAO
// How dark ambient occlusion gets.
#define AO_STRENGTH 0.5 // [0.25 0.5 0.75 1.0]
// Holding a torch, lantern or other light source lights up the surroundings, like a placed one.
#define HAND_LIGHT
// How far the held light reaches, relative to a placed block of the same light (1 = the same).
#define HAND_LIGHT_REACH 1.0 // [0.5 0.75 1.0 1.25 1.5]
// Night sky light color: 0 = neutral gray, 1 = cool blue, so torches read warmer.
#define MOON_COOL 0.6 // [0.0 0.25 0.5 0.6 0.75 1.0]

// ---- Shadows ----

// Sun shadows. Turning them off also skips the shadow pass entirely (see shaders.properties).
#define SHADOWS
// Shadow edge filter: 1 = one filtered sample (hard, cheapest), 2 = four samples, 3 = contact
// hardening: sharp where the shadow meets its caster, softer the farther the caster is.
#define SHADOW_FILTER 3 // [1 2 3]
// Penumbra width in shadow map texels for filter 2, and for filter 3 under a caster about 4
// blocks above (it widens to 1.5 times this farther away). Wider is softer.
#define SHADOW_SOFTNESS 2.5 // [1.0 1.5 2.0 2.5 3.0 4.0]
// Mobs, players and dropped items cast shadows.
#define SHADOW_ENTITIES
// Iris only lists an option in its menu (and passes it to shaders.properties) if a shader references it.
#ifdef SHADOW_ENTITIES
#endif

// Shadow map size in texels and how far shadows reach, in blocks. Read by Iris.
const int shadowMapResolution = 2048; // [1024 1536 2048 3072]
const float shadowDistance = 80.0; // [48.0 64.0 80.0 96.0 128.0]
// Only render shadow casters within shadowDistance: keeps the shadow pass cheap.
const float shadowDistanceRenderMul = 1.0;
// Hardware depth comparison with bilinear filtering on shadowtex0. shadowtex1 holds the same depth
// (translucents cast no shadow) and is read raw, to find how far above the shadow caster is.
const bool shadowHardwareFiltering0 = true;
const bool shadowHardwareFiltering1 = false;
const bool shadowtex1Nearest = true;

// ---- Atmosphere ----

// Distance haze: far terrain fades softly into the sky color before vanilla fog kicks in (0 = vanilla).
#define HAZE_STRENGTH 0.35 // [0.0 0.15 0.25 0.35 0.5 0.65]
// Vanilla fog edge eased with a smooth curve instead of a straight ramp.
#define SMOOTH_FOG
// Sunset strength: sky gradient, golden sunlight and peach clouds as the sun goes down (0 = vanilla).
#define SKY_SUNSET 1.0 // [0.0 0.25 0.5 0.75 1.0]
// Sunrise strength relative to the sunset (1 = as strong as the sunset).
#define SUNRISE_STRENGTH 0.75 // [0.0 0.25 0.5 0.75 1.0]
// Hazy horizon: the sky loses saturation toward the horizon, like humid air (0 = vanilla sky).
#define SKY_HAZE 0.5 // [0.0 0.25 0.5 0.75 1.0]
// Warm halo painted into the sky around the sun; the sun keeps its vanilla square shape (0 = vanilla).
#define SUN_GLOW 0.5 // [0.0 0.25 0.5 0.75 1.0]
// Cactus clouds: vanilla's cloud layout, drawn with soft edges, shading and sunset color. They also
// show in water reflections and from underwater. Off = vanilla clouds.
#define CACTUS_CLOUDS
// Shape of Cactus clouds: 0 = rounded cells, 1 = vanilla's square cells with square corners.
#define CLOUD_STYLE 0 // [0 1]
// How much of the sky Cactus clouds cover (1 = the vanilla outline; lower makes every cloud smaller).
#define CLOUD_AMOUNT 0.6 // [0.4 0.6 0.8 1.0]
// Edge softness of Cactus clouds (0 = crisp, rounded cells; 1 = soft and fluffy).
#define CLOUD_SOFTNESS 0.5 // [0.0 0.25 0.5 0.75 1.0]
// Looking at an unblocked sun darkens the rest of the image and adds a soft glare around it (0 = off).
#define SUN_GLARE 0.35 // [0.0 0.2 0.35 0.5 0.75 1.0]

// ---- The End ----

// Brightness of the End away from block light (1 = vanilla). Lower is gloomier.
#define END_LIGHT 0.6 // [0.3 0.45 0.6 0.8 1.0]

// ---- Wind ----

// Grass, flowers, crops and leaves sway in the wind (more in rain). Vertex-only, very cheap.
#define WAVING_PLANTS
// How far plants sway.
#define WAVING_STRENGTH 1.0 // [0.5 0.75 1.0 1.25 1.5 2.0]

// ---- Water ----

// Sky and shore reflection on water, stronger at grazing angles (0 = no reflection).
#define WATER_REFLECTION 1.0 // [0.0 0.25 0.5 0.75 1.0]
// Water reflects trees and terrain on screen, not only the sky (two or three extra texture reads).
#define WATER_SCENE_REFLECTION
// Soft shore reflection, from mipmaps of the scene copy built once per frame (deferred1).
#define WATER_REFLECTION_BLUR
// How soft (mipmap level). Sharper where things meet the water.
#define REFLECTION_BLUR 1.5 // [0.5 1.0 1.5 2.0 2.5 3.0]
// How murky the water is: higher makes deep water darker sooner. Shallow water stays clear.
#define WATER_DENSITY 0.5 // [0.2 0.3 0.4 0.5 0.7 1.0]
// Small animated ripples on the water surface (light only, the blocks do not move; 0 = flat).
#define WATER_WAVES 1.0 // [0.0 0.5 1.0 1.5 2.0]
// How much the ripples bend what is seen through the water (0 = none).
#define WATER_REFRACTION 1.0 // [0.0 0.5 1.0 1.5 2.0]
// How much the biome water color (blue in most biomes, green in swamps) tints deep water (0 = none).
#define WATER_TINT 0.35 // [0.0 0.2 0.35 0.5 0.75 1.0]
// Vanilla water texture pattern on deep water (0 = none).
#define WATER_TEXTURE 0.25 // [0.0 0.25 0.5 0.75 1.0]
// Sun and moon highlight on water (0 = off).
#define WATER_SPECULAR 1.0 // [0.0 0.5 1.0 1.5 2.0]

// ---- Color (final pass) ----

// Overall brightness before the tonemap.
#define EXPOSURE 1.2 // [0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.6]
// S-curve contrast (0 = none).
#define CONTRAST 0.15 // [0.0 0.1 0.15 0.2 0.25 0.3 0.4]
// Saturation boost that favors dull colors, so already vivid ones do not clip (0 = none, negative = more muted).
#define VIBRANCE 0.15 // [-0.2 -0.1 0.0 0.1 0.15 0.2 0.3 0.4]
// Slight warm white balance over the whole image (0 = none).
#define GRADE_WARMTH 0.3 // [0.0 0.15 0.3 0.5 0.75 1.0]
// Pushes greens slightly toward yellow, like sunlit foliage (0 = none).
#define FOLIAGE_WARMTH 0.35 // [0.0 0.15 0.25 0.35 0.5 0.75]
// Darkens the screen corners (0 = off).
#define VIGNETTE 0.2 // [0.0 0.1 0.2 0.3 0.4]
