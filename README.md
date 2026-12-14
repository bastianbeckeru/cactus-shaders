# Pixel

A lightweight Minecraft Java shaderpack for Iris that keeps the vanilla look (sky, clouds, sun, moon and textures stay as they are) and only makes the game feel warmer and nicer.

## Features

- **Lighting v2**: direct sunlight (warm, follows the real sun direction, shadowed) plus cool sky light that fills shadows plus warm block light, computed in linear HDR and compressed with a soft tonemap in the final pass. Vanilla's lightmap still drives block light, so the brightness setting, night vision, the darkness effect and Nether/End ambient keep working.
- **Soft sun shadows**: a small distorted shadow map (2048, 80 blocks by default) with an 8-tap filter, applied in the same pass as the lighting. Leaves cast solid shadows. Shadows fade out at night, in rain and near the edge of the map.
- **Sun**: a warm halo in the sky around the vanilla square sun, golden at sunrise and sunset. Looking at an unblocked sun dazzles: the image darkens and a soft glare spreads around it.
- **Atmosphere**: vanilla fog eased with a smooth curve, plus a light distance haze toward the sky color (none in caves); at sunrise and sunset the fog warms toward the sun.
- **Color grade**: exposure, soft tonemap, gentle contrast, vibrance, warm white balance and a subtle vignette, in the existing final pass.
- **Cheap**: no extra fullscreen passes. Turning shadows off skips the shadow pass entirely.

Sky, clouds, sun and moon keep their vanilla shapes and textures. Every effect has a slider in the shader options screen.

## Install for development

Symlink this folder into `~/.minecraft/shaderpacks/` and select it in Iris.

## Credits

Based on the [Iris Example Shaderpack](https://github.com/IrisShaders/Iris-Example-Shaderpack), itself based on XorDev's Default Shaderpack (free to use; credit appreciated). `shaders/lib/iris_required.glsl` was made by Balint for Iris and keeps its notice. See [LICENSE](LICENSE).
