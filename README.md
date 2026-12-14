# Pixel

A lightweight Minecraft Java shaderpack for Iris that keeps the vanilla look (sky, clouds, sun, moon and textures stay as they are) and only makes the game feel warmer and nicer.

## Features

- **Lighting v2**: direct sunlight (warm, follows the real sun direction, shadowed) plus cool sky light that fills shadows plus warm block light, computed in linear HDR and compressed with a soft tonemap in the final pass. Vanilla's lightmap still drives block light, so the brightness setting, night vision, the darkness effect and Nether/End ambient keep working.
- **Soft sun shadows**: a small distorted shadow map (2048, 80 blocks by default) with an 8-tap filter, applied in the same pass as the lighting. Leaves cast solid shadows. Shadows fade out at night, in rain and near the edge of the map.
- **Sky and sun**: as the sun goes down the whole sky takes a lilac-to-pink gradient, gold on the sun's side; sunlight turns gold and weaker, shadows fill with pinkish light and clouds turn pink. The sunrise is half as strong by default. Fog and clouds share the same colors so the horizon stays seamless. The vanilla square sun keeps its shape, tinted warm, with a small halo; looking at an unblocked sun dazzles slightly.
- **Atmosphere**: vanilla fog eased with a smooth curve, plus a light distance haze toward the sky color (none in caves); at sunrise and sunset the fog warms toward the sun.
- **Water**: a tiny deferred pass copies the opaque scene (one texture read), so water is drawn opaque and computes what shows through it: the bottom, refracted by the ripples and absorbed with depth (clear at the shore, dark teal in deep water), plus a reflection of the shore and sky from that copy (one sample, "flipped image") with a zenith-weighted sky fallback, a sun and moon highlight, and ripples from a tileable slope texture (`tools/gen_water_noise.py`) that flatten at grazing angles. Glass, ice and other translucents are untouched.
- **Color grade**: exposure, soft tonemap, gentle contrast, vibrance, warm white balance and a subtle vignette, in the existing final pass.
- **Cheap**: one extra fullscreen pass, a plain copy for the water. Turning shadows off skips the shadow pass entirely.

Sky, clouds, sun and moon keep their vanilla shapes and textures. Every effect has a slider in the shader options screen.

## Install for development

Symlink this folder into `~/.minecraft/shaderpacks/` and select it in Iris.

## Credits

Based on the [Iris Example Shaderpack](https://github.com/IrisShaders/Iris-Example-Shaderpack), itself based on XorDev's Default Shaderpack (free to use; credit appreciated). `shaders/lib/iris_required.glsl` was made by Balint for Iris and keeps its notice. See [LICENSE](LICENSE).
