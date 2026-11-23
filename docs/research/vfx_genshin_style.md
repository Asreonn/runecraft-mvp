# VFX: "Genshin Impact" stylized look — research and rules for RuneCraft (2026-11-22)

User (22 Nov): "VFX look very ugly, definitely not Genshin-Impact style; research Genshin's VFX better."

## What the sources say (community breakdowns, no official HoYoverse talk found)
- Hard-edged, high-contrast vector-style masks instead of soft, realistic smoke gradients; graphic hand-painted textures
  and geometric shapes, not fluid sims. Elements separated by strict high-contrast colour. Radial camera-locked
  "manga action lines" and sharp impact stars on flat planes. — VFX Apprentice, *Genshin Impact VFX Breakdown*
  (https://www.vfxapprentice.com/blog/genshin-impact-stylized-vfx-breakdown)
- Cel ramp: the light→shadow transition is the key; Genshin's is not razor-hard (a narrow soft band) plus a second,
  harder, tinted offset band. — Adrian Mendez, *Genshin Impact Character Shader Breakdown*
  (https://www.artstation.com/artwork/wJZ4Gg); bjayers, *Recreating the Genshin Impact shader*
  (https://bjayers.com/blog/9oOD/blender-npr-recreating-the-genshin-impact-shader)
- Natlan VFX moved to a sharper "graffiti" look inspired by *Spider-Verse*. — zenn.dev/kurie (https://zenn.dev/kurie/articles/c06bdd7728db12)
- Stylized effects are silhouette driven: exaggerated shapes, explosive timing (snappy expansion, long dissipation).
  — 80.lv WoW VFX overview (https://80.lv/articles/world-of-warcraft-vfx-overview-from-luis-aguas/);
  Game Developer, *VFX as game design tools* (https://gamedeveloper.com/design/vfx-as-game-design-tools-the-ludology-of-vfx-in-god-of-war-ragnarok-and-halo-infinite)
- Toon dissolve: shapes break up by a rising threshold over a noise / gradient mask (hard edge) instead of fading
  alpha. — UE community toon explosion tutorials; *2D toon shading for VFX flipbooks* (https://mitjmcc.github.io/2D-toon-shading-for-vfx-flipbooks/)

## Why ours looks cheap (measured on tests/artifacts/claude_c9b, claude_c9)
1. Almost every mask is a Gaussian (`exp(-d*d*k)`) drawn additive with HDR 2–3 → blurry glow blobs that wash to white.
2. Fading is alpha fade, so shapes go mushy instead of breaking up.
3. Element identity is colour only; white-hot cores make electric / ice / light read the same.

## Rules (decision for the engine; data-driven, no per-combination work)
1. **Toon masks everywhere** (`shaders/vfx/vfx_common.gdshaderinc` `vfx_toon`): every crisp particle, energy mesh and
   ground decal mask passes a narrow-band step (anti-aliased with `fwidth`). Soft glow (particle shape 0) and smoke
   keep a soft falloff but get a 2-tone band.
2. **Erode, don't fade:** the step threshold rises with life (`k`), so a shape shrinks / breaks along its noise and
   vanishes crisply; brightness falls only a little.
3. **Two flat bands:** body = element `mid/body` colour, core = element `core` (never pure white except a tiny hot
   centre on hit frames). HDR additive intensity lowered because flat shapes cover more pixels.
4. **Shape language per element** (existing particle shapes + Blender cards): fire = flame tongues + embers + crown,
   electric = crackle filaments + jagged bolts + sharp 4-point stars, ice = shards + snow crystals + hex sigil,
   poison/blood = drops / bubbles, light = glyph rings + stars, impact/earth = rocks + crack decals + crown.
5. **Timing:** anticipation ≤ 0.05 s, snap expansion (ease-out-back), hold 1–2 frames, long eroding tail.
6. **Manga action lines + impact stars** on hits and bursts (families `hit`/`burst`: `dashes`, `impact`, `slash`).

## Status
- [x] Rules 1–3 in the shaders (this pass), A/B switch `VFX_TOON` define in `vfx_common.gdshaderinc`.
- [x] Rule 4 (first pass): user-supplied packs (Vefects Flipbook Lite, BinbunVFX, TinyLantern Glow; raw in
  `production/vfx/packs/raw/`) → 23 toon flipbooks (`tools/vfx_packs/build_flipbooks.py`, `assets/vfx/flipbooks/`,
  `data/vfx_flipbooks_v1.json`), `flip` layer (`scripts/vfx/vfx_kit.gd`, `shaders/vfx/vfx_flipbook*.gdshader`),
  per-element table `families.element_flip` (hit / area / burst rows; colour from the element palette, `tone: smoke`
  for dust). Binbun four-point star → particle `star`; Binbun beam → ribbon mode 9 (bold 3-band beam).
- [ ] Rule 5 timing pass; projectiles / statuses / deaths with flipbooks; per-element audit with the user.
