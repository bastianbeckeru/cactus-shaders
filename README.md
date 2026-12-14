# Pixel

A lightweight Minecraft Java shaderpack for Iris that keeps the vanilla look (sky, clouds, sun, moon and textures stay as they are) and only makes the game feel warmer and nicer.

## Features

- **Lighting v2**: direct sunlight (warm, follows the real sun direction, shadowed) plus cool sky light that fills shadows plus warm block light, computed in linear HDR and compressed with a soft tonemap in the final pass. Vanilla's lightmap still drives block light, so the brightness setting, night vision, the darkness effect and Nether/End ambient keep working.
- **Handheld light**: holding a torch, lantern or any light source lights the surroundings like a placed block of the same light, through the vanilla light curve and the warm torch tint.
- **Soft sun shadows**: a small distorted shadow map (2048, 80 blocks by default) with an 8-tap filter, applied in the same pass as the lighting. Leaves cast solid shadows. Shadows fade out at night, in rain and near the edge of the map.
- **Sky and sun**: a sunset after MakeUp's: a long gradient from a pale peach-cream horizon through dusty mauve to a deep, muted blue overhead, with an orange glow low on the sun's side and a wide warm glow around the sun. Sunlight turns gold while shadows fill with cool blue sky light (warm against cool), distance haze thickens into a peach-cream, and clouds turn peach where the low sun reaches them, dusty blue on sides facing away, and brighter near the sun (shape untouched). The sunrise is 75% as strong by default. The vanilla square sun keeps its shape, tinted warm, with a small halo; looking at an unblocked sun dazzles slightly.
- **Atmosphere**: vanilla fog eased with a smooth curve, plus a light distance haze toward the sky color (none in caves); at sunrise and sunset the fog warms toward the sun.
- **Water**: a tiny deferred pass copies the opaque scene (one texture read), so water is drawn opaque and computes what shows through it: the bottom, refracted by the ripples and absorbed with depth (clear at the shore, dark teal in deep water), plus a reflection of the shore and sky from that copy (one sample, "flipped image") with a zenith-weighted sky fallback, a sun and moon highlight, and ripples from a tileable slope texture (`tools/gen_water_noise.py`) that flatten at grazing angles. Glass, ice and other translucents are untouched.
- **Color grade**: exposure, soft tonemap, gentle contrast, vibrance, warm white balance and a subtle vignette, in the existing final pass.
- **Cheap**: one extra fullscreen pass, a plain copy for the water. Scene buffers use a compact 4-byte HDR format, shadows use an adaptive filter (eight taps only in penumbras), the shadow pass writes depth only, and per-frame sun values are computed once on the CPU. Turning shadows off skips the shadow pass entirely.

Sky, clouds, sun and moon keep their vanilla shapes and textures. Every effect has a slider in the shader options screen.

## Install for development

Symlink this folder into `~/.minecraft/shaderpacks/` and select it in Iris.

## Credits

Based on the [Iris Example Shaderpack](https://github.com/IrisShaders/Iris-Example-Shaderpack), itself based on XorDev's Default Shaderpack (free to use; credit appreciated). `shaders/lib/iris_required.glsl` was made by Balint for Iris and keeps its notice. See [LICENSE](LICENSE).
