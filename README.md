# Pixel

A lightweight Minecraft Java shaderpack for Iris that keeps the vanilla look (sky, clouds, sun, moon and textures stay as they are) and only makes the game feel warmer and nicer.

## Features

- **Warm lighting**: torches and other block light pull toward warm orange; daylight toward soft warm white, golden at sunrise and sunset; moonlight slightly cool so torches stand out. Faces turned toward the sun are a bit brighter.
- **Cheap**: no shadow pass and no extra fullscreen passes. The lighting costs a few multiplies per vertex and two extra lightmap reads per pixel.

Every effect has a slider in the shader options screen; 0 means vanilla.

## Install for development

Symlink this folder into `~/.minecraft/shaderpacks/` and select it in Iris.

## Credits

Based on the [Iris Example Shaderpack](https://github.com/IrisShaders/Iris-Example-Shaderpack), itself based on XorDev's Default Shaderpack (free to use; credit appreciated). `shaders/lib/iris_required.glsl` was made by Balint for Iris and keeps its notice. See [LICENSE](LICENSE).
