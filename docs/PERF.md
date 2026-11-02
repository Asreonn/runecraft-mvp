# Performance pass (2026-11-01)

The user reported heavy lag. Measured on this machine's **Intel UHD (Raptor Lake) iGPU**, GL Compatibility,
1920×1080, `--demo --seed 3`, wave 1 running (`tools/perf_probe.gd`). The machine also has an RTX 4060; Godot's GL
renderer picks the iGPU unless PRIME offload is requested, so the iGPU is the realistic floor.

## Cause

The exporter wrote **one quad per voxel face**. A plain grass tile (a flat slab of two colours) had **11 600
triangles**; a rune 18 000; the castle 62 500. A 64×64 world draws thousands of tiles, so the classic map pushed
62 million primitives per frame.

## Fix: greedy re-mesh (`tools/optimize_meshes.gd`)

Every surface of these GLBs is one flat material colour with axis-aligned faces on a voxel grid. Coplanar faces
with the same normal merge into rectangles. Colours and lighting stay the same, and so does the silhouette: the
merged quads cover exactly the same cells.
- The untouched originals are kept in `production/mesh_originals/`. The tool reads them and writes
  `assets/{tiles,props,units,runes,summons}`.
- A surface that is not a clean voxel surface would be copied unchanged. Two bridge-post surfaces were.

**Triangles, all 165 runtime GLBs:** 1 737 312 → **116 900** (15×).

| Example | Before | After |
|---|---|---|
| Grass tile | 11 600 | 20 |
| G5 rune | 17 940 | 2 140 |
| Tower | 19 160 | 528 |
| Castle | 62 504 | 1 984 |

**Pixel check.** Before / after captures of the same scene: mean difference 0.02–0.5 / 255. Under 0.5 % of pixels
differ by more than 24 / 255, and those are moving parts: enemies, bobbing runes, the fog border. Captures:
`docs/perf/{before,after}/`, side by side `docs/perf/cmp_*.jpg`.

## Results

| Scene | Before | After |
|---|---|---|
| Classic map, close / zoomed out | 5.6 / 5.0 fps (62 M primitives) | **54 / 55 fps** (0.5 M) |
| Large world start | 23 fps (4.9 M) | **60 fps** (vsync cap; 74 k) |
| Large world, fully explored | 11 / 5.8 fps (20–35 M) | **57 / 51 fps** (0.3–0.5 M) |
| Late game: explored, 14 G5 towers with nested grafts, wave 14 at 3× (`tools/stress_probe.gd`) | — | **56.6 fps**, p95 18.3 ms; game logic alone 6.9 ms / frame (headless) |

The rows marked "After" are measured with the diagonal camera (decision 2). That camera shows a little more
geometry than the old axis-aligned one.

## Second pass: what each feature costs, and what was cut without a visual change

`tools/perf_ablation.gd` measures on the same scene: the whole large world explored, a wave walking in, the
simulation then frozen, vsync off. Each feature is compared with the baseline five times, alternating, and the
median is reported. The first plain measurements swung by ±2 ms between identical runs; this method does not.
Results are in `docs/perf/ablation_*.json`.

Measured cost of each feature (iGPU, close view / zoomed out):

| Feature | Cost | Kept? |
|---|---|---|
| Sun shadows (4 cascades) | 3.5 / 3.8 ms | **Kept.** The orthogonal shadow mode saves ~2 ms, but it slightly darkened the far ground: a visual change. |
| MSAA 2× | 2.8 / 3.5 ms | **Kept** (edge quality) |
| Glow | 1.1 / 0.9 ms | **Kept** |
| Screen grade + vignette | 0.8 / 0.8 ms | Kept, made cheaper (below) |
| Render scale 0.75 | −3.4 ms | Rejected (blurry) |

Applied, with no visual change:
- **One surface per mesh.** Every material in these GLBs is the same (roughness 0.9, no emission) except its
  colour, so all colour surfaces of a mesh now merge into one surface with sRGB vertex colours. `glb.gd` gives
  them one shared material.
  - A G5 rune went from 14 draw calls to 1, a tree from 3 to 1.
  - Draw calls: large world 808 → **346**, explored 1792 → **541**, zoomed out 3015 → **805**, classic map
    3589 → **1287**.
  - Frame time: 15–16 → **13–14 ms**.
  - Pixel check: static geometry is identical. Only the animated fog and the bobbing runes differ.
- **The screen grade no longer builds mipmaps every frame.** It read the screen through `filter_linear_mipmap` but
  only samples the full-size level; it now uses `filter_nearest`, the same pixels. Saves 0.1–1.4 ms.

**The biggest lever is the GPU.** This laptop has an RTX 4060, but Godot's GL renderer starts on the Intel iGPU.
With PRIME render offload the same scene takes **2.0 ms per frame (~500 fps) instead of 13–14 ms**.
`./run.sh` starts the game that way when an NVIDIA driver is installed. It was measured under gamescope.
On a plain Wayland desktop it uses the standard NVIDIA EGL vendor file.

## Also in this pass

- **A rune dropped onto a tower stayed invisible.** The drag preview hid the tower's rune and never showed it
  again, because the drop cleared `drop_tower` first.
  - Fixed in `game._drop_ghost` and `tower.set_rune`.
  - The drop now uses the drop position, not the OS pointer.
  - A UI check drags a rune onto a tower through the real input path. It fails without the fix.
- **The camera is fixed:** 45° pitch, diagonal, smooth Q/E corner turns (decision 2).
- **Towers are lighter stone** (user request): the tower's colours move 42 % toward a light stone grey. The
  approved model is unchanged; one lighter copy of the mesh is shared by all towers (`tower.gd _lighten`).

## Third pass: late-game baseline after mechanics v3 / economy v2 / perf v2 (2026-11-02)

Same scene as the late-game row above (`tools/stress_probe.gd`: large world explored, 14 G5 towers with nested
grafts, wave 14 at 3×), Intel UHD (RPL-S) iGPU, Mesa, 1920×1080 under gamescope. Raw JSON: `docs/perf/v2/`.

| When / how | Build | FPS | Notes |
|---|---|---|---|
| 08:50, `stress_probe` | merged | 36.2 / 37.6 | |
| 08:55, `stress_probe` | before this round's merges | 38.0 / 37.0 | same as merged: **no regression from the merges** |
| 09:40, `stress_probe` | merged | **69.1 / 66.6** | user's settings: unlimited FPS, vsync off |
| 09:30, `frame_budget_probe` vsync off | merged | 62–64 (3×), 61–69 (1×) | p50 14.3–15.1 ms, p95 16.2–18.7 ms |
| 09:35, `frame_budget_probe` vsync on | merged | 57–59 | p50 16.7 ms (vsync), p95 17.7 ms |

The 36–37 fps runs were not repeatable an hour later with the same files: both builds were equally slow at 08:50
and equally fast at 09:40, so the machine was in a slower state then (the user was away; the cause, e.g. an idle /
power state of the iGPU, is not proven by the system log). **Baseline: ~64–69 fps unlimited, ~58 fps with vsync;
36–37 fps is the measured worst case of a throttled machine.**

**Why the CPU work removed in perf v2 does not show up as FPS** (`tools/frame_budget_probe.gd`, per frame):
render CPU time 2.4–2.8 ms, main-viewport **GPU time p50 13.4–14.7 ms**, frame p50 14.3–15.1 ms. The frame is
GPU-bound: the GPU time is almost the whole frame, so the CPU savings (HUD −97 %, 14-tower stress CPU 5.9 → 5.2 ms)
only free CPU time that the frame was already waiting through. More FPS on the iGPU needs less GPU work (fill rate /
overdraw / vertex count), not more CPU work; this pass deliberately did not lower visual quality.

**Frame-time spikes:** every 8 s window has 3–8 frames over 33 ms and 1–4 over 50 ms (max 67–110 ms); the
standard deviation is 4–7 ms in combat and 1.5–6 ms paused. The spikes are on the **GPU** side (GPU time max equals
the frame max), they remain when the same combat window is measured a second time (so they are not only first-use
shader compilation) and they also appear in some paused windows. Next step: capture the frames around a spike
(RenderDoc / Mesa `INTEL_DEBUG`, or Godot's per-pass GPU timings) to find the pass; candidates are MultiMesh / fog
buffer uploads and transparent VFX overdraw.

### Frame-time spikes: where they come from (2026-11-02)

`tools/frame_budget_probe.gd` now also measures an **empty, paused** phase (explored world, no towers, no enemies)
and records, for every frame over 33 ms, what changed in it (node count delta, draw calls, VFX / field records,
enemies, video memory). Raw: `docs/perf/v2/frame_budget_{spikes,quiet_q1,quiet_q2,nvidia}.json`.

| Run | Phases with spikes | Worst frame | Notes |
|---|---|---|---|
| iGPU, 4 headless bot processes at 100 % CPU | all, incl. empty paused | 102–130 ms | GPU time during spikes only 14–39 ms: the wait was outside rendering |
| iGPU, quiet machine (run 1) | combat only | 94–99 ms | GPU time ≈ frame time |
| iGPU, quiet machine (run 2) | all, incl. paused | 115–187 ms | GPU time ≈ frame time; spikes in paused frames with no node changes |
| **NVIDIA RTX 4060** (PRIME, `run.sh`) | **none** | **13 ms** | 300–500 fps, p99 3.4–6.3 ms |

Conclusion: the spikes are **GPU-side stalls of the Intel iGPU**, not caused by game content: they appear in paused
frames where nothing changes, vary from run to run, and disappear completely on the NVIDIA GPU with the same
scene. The iGPU also composites the desktop (Hyprland) and the browser, and its clocks scale with load; when the
probe shares the machine with CPU-heavy processes the frame also waits outside rendering. What the game can do on
the iGPU is keep GPU work per frame lower (W2 / W4) so a stall costs less; the recommended way to play on this
laptop stays `./run.sh` (NVIDIA).
