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
