# Cactus

A lightweight Minecraft Java shaderpack for Iris that keeps the vanilla look (textures, the square sun and moon, the vanilla cloud layout) and only makes the game feel warmer and nicer. Like a cactus, it needs very little to thrive: it is built to hold 60 fps on integrated GPUs.

![Sunset over a river](docs/sunset.jpg)

| Shore | Underwater | Night |
|---|---|---|
| ![Clear water at the shore](docs/shore.jpg) | ![Looking up from underwater](docs/underwater.jpg) | ![Moonlight on the water](docs/night.jpg) |

## Requirements

- Minecraft Java with [Iris](https://irisshaders.dev) 1.12 or newer (Sodium comes with it).
- Developed and tested on Minecraft 26.4, Iris 1.12.4 and Sodium 0.9.4, on an AMD Ryzen 5 5500U (Vega 7 integrated graphics). Other GPUs should work; please report anything odd in [Issues](https://github.com/bastianbeckeru/cactus-shaders/issues).

## Features

- **Lighting**: direct sunlight (warm, follows the real sun direction, shadowed) plus cool sky light that fills shadows plus warm block light, computed in linear HDR and compressed with a soft tonemap in the final pass. Vanilla's lightmap still drives block light, so the brightness setting, night vision, the darkness effect and Nether/End ambient keep working.
- **Light sources**: torches, lanterns, glowstone, sea lanterns, froglights, lamps and campfires glow on their bright pixels (flame, glass), and block light gets a warm hot spot within about two blocks of its source; the rest of the light curve stays vanilla's (flicker, brightness setting, night vision).
- **Ambient occlusion**: soft contact shadows in creases, under overhangs, at the foot of walls and under mobs, from three pairs of depth samples in the existing deferred pass (paired so flat surfaces never darken, no halos around silhouettes), within 48 blocks.
- **Handheld light**: holding a torch, lantern or any light source lights the surroundings like a placed block of the same light, through the vanilla light curve and the warm torch tint.
- **Soft sun shadows**: a small distorted shadow map (2048, 80 blocks by default), applied in the same pass as the lighting, with contact hardening: sharp where a shadow meets its caster, softer the farther the caster is (a fence post against a tree canopy). Leaves cast solid shadows and shade their own undersides; water, stained glass and ice cast none. Shadows fade out at night, in rain and near the edge of the map.
- **Sky and sun**: a sunset after MakeUp's: a long gradient from a pale peach-cream horizon through a dusty peach to a deep, muted blue overhead, with an orange glow low on the sun's side and a wide warm glow around the sun. Sunlight turns gold while shadows fill with cool blue sky light (warm against cool), distance haze thickens into a peach-cream, and clouds turn peach where the low sun reaches them, dusty blue on sides facing away, and brighter near the sun (shape untouched). The sunrise is 75% as strong by default. The vanilla square sun keeps its shape, tinted warm, with a small halo; looking at an unblocked sun dazzles slightly.
- **Clouds**: drawn over the visible sky in the deferred pass (no cost where terrain hides the sky) from Minecraft's own `clouds.png` (or the resource pack's), so the layout, height and drift match vanilla. They get smooth rounded edges, a coverage slider (smaller clouds, fewer specks; vanilla outline available), a clean white in fair weather that turns gray with darker, thicker cores in rain, sunset colors and a fade from 200 to 800 blocks that keeps the horizon clear, and they show in water reflections and through the surface from underwater. The sun, moon, stars and sun glare go behind them. About 4 reads of a tiny texture per visible sky pixel (8 in rain or at sunset); vanilla cloud geometry is turned off. Can be switched back to vanilla clouds.
- **Underwater**: fog applied in the final pass by the distance to the first surface, so the world above stays visible through the water; light is absorbed red first and fades to a grayish teal. From below the surface refracts the world above and turns into a soft mirror of the water at grazing angles; lake beds get sunlight and shadows from the shadow map.
- **Wind**: grass, flowers, crops and tall plants sway from their base and leaves move slightly, with rolling gusts that grow stronger in rain; the shadows sway with them. Vertex-only, so it costs almost nothing.
- **Rain**: the sky, fog and reflections turn an overcast gray, the distance becomes a gray mist, and rain and snow are drawn as light, translucent gray-white streaks lit by the vanilla lightmap.
- **Atmosphere**: vanilla fog eased with a smooth curve, plus a light distance haze toward the sky color (none in caves); at sunrise and sunset the fog warms toward the sun.
- **Water**: a tiny deferred pass copies the opaque scene (one texture read), so water is drawn opaque and computes what shows through it: the bottom, refracted by the ripples and absorbed with depth (clear at the shore, dark teal in deep water), plus a reflection of the shore and sky from that copy (one sample, "flipped image", softened by the copy's mipmaps), which skips things that are not really on the reflected ray and falls back to the sky or a dim shore tone, a sun and moon highlight, and ripples from a tileable slope texture (`tools/gen_water_noise.py`) that flatten at grazing angles. Ice reflects the sky, clouds and shore like still water, with a sun glint; glass and other translucents are untouched.
- **Color grade**: exposure, soft tonemap, gentle contrast, vibrance, warm white balance and a subtle vignette, in the existing final pass.
- **Cheap**: one extra fullscreen pass, for ambient occlusion and the copy the water reads (plus an empty one that only builds the copy's mipmaps when the soft reflection is on). Scene buffers use a compact 4-byte HDR format, shadows use an adaptive filter (the soft taps only on shadow edges), the shadow pass writes depth only (solid terrain without even a texture read), and the sun, moon and sky light are computed once per frame on the CPU instead of per vertex. Turning shadows off skips the shadow pass entirely; in the Nether and the End nothing is drawn into it.

The sky, sun and moon keep their vanilla shapes and textures, and clouds keep the vanilla layout. The options screen opens with Low, Medium and High profiles and the main settings (shadows, ambient occlusion, cloud style, shore reflection, handheld light, waving plants); every effect has its own setting under Advanced Options.

## Performance

Measured on the same forest spot with each pack, on an AMD Ryzen 5 5500U laptop (Vega 7 integrated graphics) running Minecraft 26.4 with Iris 1.12.4 and Sodium 0.9.4 on **Vulkan** (RADV, Mesa 26.2.8). The game ran at 1920×1010 with a render distance of 16 chunks. FPS figures come from the F3 screen: median frame rate, and the rate of the slowest 0.5% of frames.

| Pack | Preset | Shadows | Median FPS | Slowest 0.5% | Share of vanilla |
|---|---|---|---|---|---|
| No shaders | | | 204 | 135 | 100% |
| **Cactus v1.1.0** | Medium (default) | Yes | **63** | **49** | **31%** |
| MakeUp Ultra Fast 9.6 | Custom (2 options changed) | Yes | 44 | 37 | 22% |
| Complementary Reimagined r5.9.3 | Potato | No | 38 | 36 | 19% |
| Sildur's Vibrant v2.02 | Extreme | Yes | 19 | 11 | 9% |

These are single readings on one machine. Other GPUs, and especially other drivers, may rank differently.

## Install

Download `Cactus-vX.Y.Z.zip` from [Releases](https://github.com/bastianbeckeru/cactus-shaders/releases), drop it into `.minecraft/shaderpacks/` without unzipping it, and select it in Video Settings → Shader Packs. (GitHub's "Download ZIP" button does not work: it nests the pack inside an extra folder.)

For development, symlink this folder into `~/.minecraft/shaderpacks/` instead.

## Credits

- The sunset palette, the rain look and the underwater look were tuned against [MakeUp Ultra Fast](https://modrinth.com/shader/makeup-ultra-fast-shaders) by XavierFST, used as a visual reference (no code was copied).
- Based on the [Iris Example Shaderpack](https://github.com/IrisShaders/Iris-Example-Shaderpack), itself based on XorDev's Default Shaderpack (free to use; credit appreciated).

## License

MIT. Third-party credits are listed in [LICENSE](LICENSE).
