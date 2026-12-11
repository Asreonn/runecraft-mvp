# Static world performance — measured (Claude, 2026-12-03)

User (3 Dec): "static objects — the castle, structures, trees, decorations — could run far more efficiently: the sun is
fixed, the light is fixed, the objects are fixed, the physics engine will not run on them."

Tool: `tools/perf_ablation.gd` (now with a scene census, per-mesh triangle table, the GPU's own render time
`viewport_get_measured_render_time_gpu` so the 60 fps cap does not hide costs, and static-world variants), run with
`tests/artifacts/static_opt/run_ablation.sh`. Host: RTX 4060 Laptop, 1920×1080, Forward+ (the desktop renderer;
`project.godot` uses gl_compatibility only for mobile), large map, everything explored, wave running then frozen.
Views: "start" = castle at zoom 24, "far" = max zoom out. Each row = median of 5 interleaved A/B pairs; run-to-run noise
is about ±0.2 ms, so only deltas above that mean something.

## Census [M]
- 0 collision objects, 0 areas, 0 physics-processing nodes, 17 processing nodes: **static objects already have no
  physics at all.**
- 36.8 k decor/ground instances drawn through ~1 370 MultiMeshes (16×16-cell chunks); 181 MeshInstances (castle town,
  structures, camps, towers). Render CPU < 1 ms.
- Triangles on the map: 3.19 M, of which trees 2.6 M (11.7 k instances, 130–314 each, casting shadows); ground tiles
  only 85 k (they never cast shadows); castle town ~93 k.

## GPU cost per frame [M] (base 4.3–5.4 ms)
| Item | start | far |
| --- | ---: | ---: |
| all shadows off | −0.95…−1.07 | −1.28…−1.33 |
| MSAA 4× → off | −0.84 | −0.91 |
| SSIL off | −0.73 | −0.62 |
| glow off | −0.69 | −0.65 |
| ground tiles hidden (shading cost) | −0.45…−0.56 | −0.94…−1.20 |
| castle town hidden | −0.53…−0.67 | −0.19…−0.25 |
| ground per-pixel noise skipped (upper bound of baking it) | −0.16 | −0.34 |
| static world casts no shadows | −0.07…−0.36 | −0.20…−0.50 |
| trees cast no shadows | ~0 | −0.10…−0.26 |
| castle town casts no shadows | −0.15 | ~0 |
| SSAO (half size) off | −0.27 | −0.09 |
| shadow distance 86 → 50 / 35 | ~0 | ~0 |

## Conclusions [J]
1. The user's premise holds in principle (everything static could be baked), but the static geometry itself is already
   cheap: no physics, batched, ground never casts. What the GPU pays every frame is the real-time lighting stack
   (shadows, SSIL, SSAO, glow, MSAA) — screen-wide, not per static object.
2. Baking what is static would save at most ~0.5 ms (≈10 % of a 5 ms frame): ground noise into a texture (≤0.34 ms) and
   static shadows into the ground (≤0.5 ms at far zoom). Worth doing only together with a lighting pass, not alone.
3. Rejected: runtime auto-LOD (`ImporterMesh.generate_lods`) — no measurable change; voxel meshes are flat-shaded
   (every face has its own vertices), so the simplifier has nothing to collapse.
4. **Bug found and fixed:** on GL Compatibility (Intel iGPU / Mesa) warm/cool trees rendered solid black or neon green —
   the tree tint was read from MultiMesh per-instance custom data, which that renderer returned as garbage. The tint is
   now a per-batch material uniform (`scripts/world/terrain_view.gd` splits tree batches by tint sign;
   `shaders/ground_tiles.gdshader` `tint`), identical on every renderer. Captures:
   `tests/artifacts/static_opt/compat/` (before), `compat_notint/`, `compat_fixed/` (after).
5. Cheapest real lever left is a preset decision, not static geometry: the high preset spends ~1.6 ms on MSAA 4× + SSIL.

## Follow-up — baked shadow mode (user: "render the shadows once along the light direction and play them") [M]
Implemented: `scripts/world/baked_shadows.gd` + `shaders/shadow_bake.gdshader` (static casters mirrored into a private
World3D and drawn ONCE by a top-down orthographic viewport, flattened along the sun onto their base plane; re-drawn
only when the static world changes), the ground shader reads the mask; moving things carry
`scripts/planar_shadow_node.gd` + `shaders/planar_shadow.gdshader` (their own mesh flattened along the sun, stencil
so overlapping parts do not darken twice; a RenderingServer instance, not a MeshInstance3D, so material-walking code
never touches it); the sun's real-time shadow map is off on the low / medium / high presets (ultra keeps it).
Same frame A/B (`tools/perf_ablation.gd` variant `realtime_shadows`, RTX 4060, 1080p):
| View | baked | real-time | saved |
| --- | ---: | ---: | ---: |
| start (zoom 24) | 4.10 ms | 5.24 ms | −1.14 ms (−22 %) |
| far (zoom 52) | 4.16 ms | 5.45 ms | −1.29 ms (−24 %) |
Look (captures `tests/artifacts/static_opt/baked1/`, `tests/artifacts/front_marker_shot/enemy_*.png`): ground shadows of
trees, walls and buildings match the real-time ones; unit shadows match in direction and length. Lost: objects shading
each other (a wall darkening a roof) — kept on ultra.
