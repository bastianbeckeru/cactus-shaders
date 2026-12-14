// Pixel: user settings.
// Iris reads the "// [ ... ]" lists as the values shown in the shader options screen.

// How much torches, lanterns and other block light pull toward a warm orange (0 = vanilla).
#define TORCH_WARMTH 0.6 // [0.0 0.2 0.4 0.6 0.8 1.0]

// How much daylight pulls toward a soft warm white, and toward gold near sunrise and sunset (0 = vanilla).
#define SUN_WARMTH 0.5 // [0.0 0.25 0.5 0.75 1.0]

// Brightness difference between faces turned toward the sun and away from it (0 = vanilla).
#define SUN_SIDE_LIGHT 0.25 // [0.0 0.1 0.2 0.25 0.3 0.4 0.5]

// How much moonlight pulls toward cool blue, so torches read warmer at night (0 = vanilla).
#define MOON_COOL 0.5 // [0.0 0.25 0.5 0.75 1.0]

// Sun shadows. Turning them off also skips the shadow pass entirely (see shaders.properties).
#define SHADOWS
// Shadow edge filter: 1 = one filtered sample (hard, cheapest), 2 = four samples, 3 = eight samples (soft).
#define SHADOW_FILTER 3 // [1 2 3]
// Penumbra width in shadow map texels for filters 2 and 3. Wider is softer.
#define SHADOW_SOFTNESS 2.5 // [1.0 1.5 2.0 2.5 3.0 4.0]
// How dark shadowed ground gets compared to direct sun (0 = no visible shadow).
#define SHADOW_DARKNESS 0.3 // [0.15 0.2 0.25 0.3 0.35 0.4 0.5]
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
// Hardware depth comparison with bilinear filtering on shadowtex0.
const bool shadowHardwareFiltering = true;

// Distance haze: far terrain fades softly into the sky color before vanilla fog kicks in (0 = vanilla).
#define HAZE_STRENGTH 0.35 // [0.0 0.15 0.25 0.35 0.5 0.65]
// Vanilla fog edge eased with a smooth curve instead of a straight ramp.
#define SMOOTH_FOG

// Final color grade, applied in the existing final pass (no extra pass).
// S-curve contrast (0 = vanilla).
#define CONTRAST 0.25 // [0.0 0.1 0.2 0.25 0.3 0.4 0.5]
// Saturation boost that favors dull colors, so already vivid ones do not clip (0 = vanilla).
#define VIBRANCE 0.25 // [0.0 0.1 0.2 0.25 0.3 0.4 0.5]
// Slight warm white balance over the whole image (0 = vanilla).
#define GRADE_WARMTH 0.5 // [0.0 0.25 0.5 0.75 1.0]
// Darkens the screen corners (0 = off).
#define VIGNETTE 0.2 // [0.0 0.1 0.2 0.3 0.4]

// Warm halo painted into the sky around the sun; the sun keeps its vanilla square shape (0 = vanilla).
#define SUN_GLOW 0.6 // [0.0 0.2 0.4 0.6 0.8 1.0]
// Looking at an unblocked sun darkens the rest of the image and adds a soft glare around it (0 = off).
#define SUN_GLARE 0.5 // [0.0 0.25 0.5 0.75 1.0]
