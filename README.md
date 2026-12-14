# Pixel

A lightweight Minecraft Java shaderpack for Iris that keeps the vanilla look (sky, clouds, sun, moon and textures stay as they are) and only makes the game feel warmer and nicer.

## Features

- **Warm lighting**: torches and other block light pull toward warm orange; daylight toward soft warm white, golden at sunrise and sunset; moonlight slightly cool so torches stand out. Faces turned toward the sun are a bit brighter.
- **Soft sun shadows**: a small distorted shadow map (2048, 80 blocks by default) applied in the same pass as the lighting. Shadowed ground reads the vanilla lightmap at a dimmer sky level and takes a cool tint, so sunlit areas feel warmer. Shadows fade out at night, in rain and near the edge of the map.
- **Atmosphere**: vanilla fog eased with a smooth curve, plus a light distance haze toward the sky color (none in caves); at sunrise and sunset the fog warms toward the sun.
- **Sun**: a warm halo in the sky around the vanilla square sun, golden at sunrise and sunset. Looking at an unblocked sun dazzles: the image darkens and a soft glare spreads around it (sun visibility comes from 5 depth reads per screen corner, not per pixel).
- **Color grade**: warm white balance, vibrance, gentle S-curve contrast and a subtle vignette, in the existing final pass.
- **Cheap**: no extra fullscreen passes. Turning shadows off skips the shadow pass entirely.

Every effect has a slider in the shader options screen; 0 means vanilla.

## Install for development

Symlink this folder into `~/.minecraft/shaderpacks/` and select it in Iris.

## Credits

Based on the [Iris Example Shaderpack](https://github.com/IrisShaders/Iris-Example-Shaderpack), itself based on XorDev's Default Shaderpack (free to use; credit appreciated). `shaders/lib/iris_required.glsl` was made by Balint for Iris and keeps its notice. See [LICENSE](LICENSE).
