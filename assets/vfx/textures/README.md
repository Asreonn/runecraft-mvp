# VFX Texture & Ramp Kit

Generated procedurally by `tools/vfx/texture_kit.py` (`runecraft-texture-kit-v1`).
100% original procedural textures and colour ramps sourced from `data/vfx_styles_v1.json` palettes.
No external or third-party textures were copied or converted.

Totals: 36 files (15 noises/masks/shapes + 21 1D colour ramps).

| File | Seed / Source | Size | Description | SHA-256 (prefix) |
|---|---|---|---|---|
| `noise_cellular.png` | `101` | 256x256 | Tileable 2-octave inverted Worley cellular noise (256x256) | `0cc6df440cd97b4d` |
| `noise_perlin.png` | `102` | 256x256 | Tileable 4-octave periodic Perlin FBM noise (256x256) | `5a8821e64cd9bb50` |
| `noise_smooth.png` | `103` | 256x256 | Tileable 3-octave smooth value noise (256x256) | `afbf4bee8ed8d273` |
| `noise_contrasted.png` | `104` | 256x256 | Tileable high-contrast toon dissolve noise (256x256) | `fc67b3f2f56ac620` |
| `noise_packed.png` | `101-104` | 256x256 | RGBA channel pack: R=perlin, G=cellular, B=smooth, A=contrasted | `10b8eb6de1d2ca34` |
| `mask_radial.png` | `201` | 256x256 | Smooth radial disc mask | `b42324d66f76b24d` |
| `mask_edge.png` | `202` | 256x256 | Crisp annular ring/edge mask | `e17de923e831d26f` |
| `mask_ring_soft.png` | `203` | 256x256 | Horizontal shock-band strip mask | `81c0aca5de5b54ed` |
| `mask_slash_arc.png` | `204` | 256x256 | Curved tapered crescent slash mask | `72707aae70a7ebe7` |
| `mask_trail.png` | `205` | 256x256 | Longitudinal tapered trail strip mask | `bee20a8279d2dad9` |
| `ember_stretched.png` | `301` | 128x128 | Stretched directional ember spark | `6e060cd393013a85` |
| `glow_dot.png` | `302` | 128x128 | Hot-core radial glow dot | `3d641b66802853df` |
| `star_core.png` | `303` | 128x128 | Crisp 4-point crit/impact star core | `50abdd5f9dcb5b99` |
| `flipbook_sparks_2x2.png` | `304` | 256x256 | 2x2 procedural spark burst flipbook | `827a11a45bce8a2c` |
| `flipbook_lightning_4x4.png` | `305` | 512x512 | 4x4 procedural jagged lightning bolt flipbook (UBER_FB) | `7550ba0b3251f499` |
| `ramps/ramp_fire.png` | `palette:fire` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.fire.palette | `2e70ef862a80275d` |
| `ramps/ramp_ice.png` | `palette:ice` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.ice.palette | `0822d4a84e66b89f` |
| `ramps/ramp_electric.png` | `palette:electric` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.electric.palette | `321a99d419f59c53` |
| `ramps/ramp_poison.png` | `palette:poison` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.poison.palette | `f45d6664a9c9816f` |
| `ramps/ramp_water.png` | `palette:water` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.water.palette | `7e6de6498e676dc4` |
| `ramps/ramp_physical.png` | `palette:physical` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.physical.palette | `db36cde0907c0ba1` |
| `ramps/ramp_light.png` | `palette:light` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.light.palette | `c3f3feefb0bbf69f` |
| `ramps/ramp_blood.png` | `palette:blood` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.blood.palette | `a6dc603ec03922ae` |
| `ramps/ramp_arcane.png` | `palette:arcane` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.arcane.palette | `0a4df98de19af61c` |
| `ramps/ramp_impact.png` | `palette:impact` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.impact.palette | `664981cdae5c0e75` |
| `ramps/ramp_lava.png` | `palette:lava` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.lava.palette | `1d7d137282bb67c0` |
| `ramps/ramp_shield.png` | `palette:shield` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.shield.palette | `c0eedbf6c82f9046` |
| `ramps/ramp_wind.png` | `palette:wind` | 256x4 | 1D element colour ramp from vfx_styles_v1.json elements.wind.palette | `f73c1c6ac042cbcc` |
| `ramps/ramp_stone.png` | `palette:physical` | 256x4 | 1D rune-family ramp (stone -> elements.physical.palette) | `db36cde0907c0ba1` |
| `ramps/ramp_meteor.png` | `palette:impact` | 256x4 | 1D rune-family ramp (meteor -> elements.impact.palette) | `664981cdae5c0e75` |
| `ramps/ramp_volcano.png` | `palette:lava` | 256x4 | 1D rune-family ramp (volcano -> elements.lava.palette) | `1d7d137282bb67c0` |
| `ramps/ramp_golem.png` | `palette:physical` | 256x4 | 1D rune-family ramp (golem -> elements.physical.palette) | `db36cde0907c0ba1` |
| `ramps/ramp_hive.png` | `palette:physical` | 256x4 | 1D rune-family ramp (hive -> elements.physical.palette) | `db36cde0907c0ba1` |
| `ramps/ramp_mana.png` | `palette:arcane` | 256x4 | 1D rune-family ramp (mana -> elements.arcane.palette) | `0a4df98de19af61c` |
| `ramps/ramp_crit.png` | `palette:crit` | 256x4 | 1D neutral white-gold critical hit core ramp | `0af46eed96f17057` |
| `ramps/ramp_luminance.png` | `palette:luminance` | 256x4 | 1D neutral luminance ramp for vertex-coloured GPU ember batch | `81a2b67472d392f7` |
