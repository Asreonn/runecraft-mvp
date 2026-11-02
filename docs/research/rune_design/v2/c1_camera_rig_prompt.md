# Task C1-v2 — arcade RTS/TD camera rig for an orthographic 45° camera (Godot 4.7.2, GDScript)

You are a worker. Write ONLY inside `docs/research/camera_rig/` (create it). Do not read, list or write
`production/tileset/` (owned by another agent) and do not touch any other project file.
Godot: `/usr/bin/godot` 4.7.2, GDScript 2.0. No plugins.

## World conventions
Ground plane y = 0, +X east, -Z north. The playable map and a decorative apron around it cover the rectangle
`bounds: Rect2` in XZ (`bounds.position = Vector2(min_x, min_z)`, `bounds.size = Vector2(size_x, size_z)`).
Anything outside `bounds` is empty void and must NEVER be visible.

## `camera_rig.gd` — `extends Node3D`, no class_name
Owns a child or given `Camera3D` (PROJECTION_ORTHOGONAL, fixed pitch 45° looking down, yaw in 90° steps).
API:
- `setup(cam: Camera3D, bounds: Rect2, target: Vector3, size: float) -> void` — `target` is the ground point at
  the screen centre, `size` the ortho size (Camera3D.size, vertical world extent).
- exported/plain vars: `pitch_deg := 45.0`, `min_size := 7.0`, `max_size := 40.0` (upper limit; the effective max
  is further limited by the bounds fit, see below), `pan_speed := 1.15` (screen heights per second at full input),
  `pan_accel := 9.0`, `pan_damp := 7.0`, `zoom_step := 1.15` (wheel factor), `zoom_smooth := 12.0`,
  `rotate_time := 0.16`, `edge_margin := 0.0` (screen-edge scrolling disabled when 0), `distance := 60.0`
  (camera offset along its back vector; near 1, far 200).
- `handle_input(ev: InputEvent) -> bool` — returns true if consumed. The game forwards GUI-captured mouse events
  here, so it must work when called from another node's `_gui_input`, and the rig also calls it from its own
  `_unhandled_input`. Handles:
  - mouse wheel up/down → zoom in/out by `zoom_step`, ANCHORED AT THE CURSOR: the ground point under the mouse stays
    under the mouse after the (smoothed) zoom completes;
  - middle mouse drag → grab-pan: the ground point grabbed stays under the cursor (1:1, no smoothing lag);
  - keys Q / E (pressed, not echo) → yaw −90° / +90° (snappy: ease-out cubic over `rotate_time`, around the
    current target). Keep an integer `yaw_index` (0..3) — `yaw_index` changes immediately, visual yaw animates.
- `_process(dt)` — MUST use real time, independent of `Engine.time_scale` (the game may speed up / pause its own
  simulation; the camera must keep the same feel): use `dt / Engine.time_scale` when time_scale > 0, else the
  frame time from `Performance.get_monitor(Performance.TIME_PROCESS)` or a fixed 1/60. Keyboard pan by polling
  W/A/S/D and arrow keys (physical keycodes), camera-relative (W = screen up projected on the ground), arcade
  feel: velocity accelerates toward input * speed (`pan_accel`), and glides to a stop (`pan_damp`); speed scales
  with the current ortho size.
- `rotate_step(dir: int)`, `zoom_at(factor: float, screen_pos: Vector2)`, `focus(point: Vector3, size := -1.0)`
  (smoothly move there) and `snap_now()` (apply targets instantly) for scripted use.
- `screen_to_ground(screen_pos: Vector2, plane_y := 0.0) -> Variant` (Vector3 or null) helper.

## The bounds rule (most important)
After every update the four screen-corner rays (and the edge midpoints) must hit the ground plane y = 0 inside
`bounds` (epsilon 0.05). Implement it analytically for an ortho camera: with aspect a = viewport w/h, ortho size S,
pitch p, the visible ground rectangle (in camera yaw frame) has half extents A = a*S/2 (across) and
B = S / (2*sin p) (depth). For visual yaw θ (also DURING the rotation animation) the world half extents are
hx = A|cosθ| + B|sinθ|, hz = A|sinθ| + B|cosθ|.
- Effective size: `S_eff = min(S_wanted, S_fit(θ))` where S_fit is the largest S whose hx, hz fit inside half of
  bounds. (During a rotation the view may briefly zoom in — that is intended and must look smooth.)
- Clamp the target: x ∈ [min_x + hx, max_x - hx], z ∈ [min_z + hz, max_z - hz] (centre if inverted).
- Kill pan velocity components that push into a clamp (no sticky jitter at the edges).
- Use the real viewport size every frame (window resizes).

## Deliverables (in docs/research/camera_rig/)
- `camera_rig.gd`, `project.godot` (config_version=5, GL Compatibility, viewport 1920×1080), `README.md` with the
  API and an integration snippet.
- `demo.tscn` + `demo.gd`: a checkerboard of 38 × 30 tiles (2 units each, from x=-17 to 59, z=17 to -43 —
  i.e. bounds Rect2(-17, -43, 76, 60)) with a red border so leaks are visible, the rig attached; runnable with
  `godot --path docs/research/camera_rig demo.tscn`.
- `test_camera_rig.gd` (`extends SceneTree`, runs headless with `--script`): creates the rig with those bounds and
  a 1920×1080 root viewport, then runs ≥ 3000 randomized frames (seeded) of: key pans held for random durations
  toward every edge, wheel zoom in/out at random cursor positions (incl. max zoom-out held), middle-drag pans,
  Q/E rotations (also several in quick succession), Engine.time_scale in {0, 1, 3}. After each frame check the
  bounds rule by actually casting `cam.project_ray_origin/normal` for the 4 corners + 4 edge midpoints. Also check:
  zoom-at-cursor keeps the ground point under the cursor within 0.1 units once settled (test with no clamping
  active, in the map centre), grab-pan keeps the grabbed point within 0.05, yaw_index wraps 0..3, the camera
  basis pitch is 45° ± 0.01 after rotations settle, and time_scale 0 does not freeze the camera.
  Print `N/M checks passed`, exit 1 on failure. Iterate until 100%.
Finish with a short summary.
