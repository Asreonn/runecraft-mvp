# C1-v2 orthographic RTS/TD camera

Standalone Godot 4.7.2 / GDScript 2.0 project, GL Compatibility, 1920×1080.
All deliverables and validation outputs live in this folder. No plugins or Input
Map actions are needed. Ground is y=0, east is +X, north is −Z.

From the main RuneCraft project directory:

```bash
/usr/bin/godot --path docs/research/camera_rig demo.tscn
```

To keep Godot's user data, configuration, caches and temporary runtime files in
this folder as well, use the supplied launcher (also accepts all Godot options):

```bash
bash docs/research/camera_rig/run_local.sh demo.tscn
bash docs/research/camera_rig/run_local.sh \
  --headless --debug --log-file validation-test.log --script test_camera_rig.gd
```

Controls: WASD / physical arrow keys pan; middle mouse grabs the ground; wheel
zooms at the cursor; Q/E rotate −90°/+90°. F smoothly returns to the map centre;
T cycles simulation time scale 0/1/3. The GUI panel also forwards captured mouse
events to the rig. The purple clear colour exposes any void outside the red map
border. There are 38×30 checkerboard tiles, each 2 units square and 0.16 deep,
covering `Rect2(-17, -43, 76, 60)` with their top faces at y=0.

## Integration

Copy `camera_rig.gd` into your game and update this example's preload path.
Create/setup the rig after its nodes enter the scene tree:

```gdscript
extends Node3D

const CameraRigScript = preload("res://camera_rig.gd")
var camera_rig: Node3D

func _ready() -> void:
    camera_rig = CameraRigScript.new()
    add_child(camera_rig)
    var camera := Camera3D.new()
    camera_rig.add_child(camera)
    camera_rig.setup(camera, Rect2(-17, -43, 76, 60), Vector3(21, 0, -13), 24.0)

# In a Control that captures mouse events, with a reference to this rig:
func _gui_input(event: InputEvent) -> void:
    if camera_rig.handle_input(event):
        accept_event()
```

The final function belongs on the capturing Control. Forward each captured event
once. The rig handles uncaptured events itself in `_unhandled_input`. Mouse
events use `global_position`, so a Control's local `position` does not displace
the cursor anchor. For transformed CanvasLayers or embedded viewports, provide
`global_position` in the camera viewport's pixel coordinates. Scripted calls to
`zoom_at` and `screen_to_ground` likewise use camera viewport pixels.

The camera may be a child or an existing Camera3D elsewhere in the same viewport.
Pass `null` to `setup` to create a child automatically. The rig owns the supplied
camera's transform, projection, aspect policy and clip planes; do not animate
those properties elsewhere. It sets `KEEP_HEIGHT`, near=1 and far=200. Use an
unscaled rig parent. Set the rig's process priority after any code that changes
the viewport or world if update order matters. The rig uses `PROCESS_MODE_ALWAYS`
so it keeps processing while `SceneTree.paused` is true.

## API

`camera_rig.gd` extends `Node3D` and deliberately has no `class_name`.

| Method | Behaviour |
| --- | --- |
| `setup(cam: Camera3D, bounds: Rect2, target: Vector3, size: float) -> void` | Immediately configures the camera. Bounds are a positive-area rectangle in world XZ. Target is the ground point at screen centre; target.y is ignored. Size is the vertical orthographic extent. |
| `handle_input(ev: InputEvent) -> bool` | Returns whether the event was consumed. Handles wheel presses, MMB press/motion/release and non-echo Q/E presses. |
| `rotate_step(dir: int) -> void` | Adds `dir` quarter turns, updates `yaw_index` immediately, restarts a cubic ease-out from the current visual yaw to the accumulated destination. Normal use is −1/+1. |
| `zoom_at(factor: float, screen_pos: Vector2) -> void` | Multiplies requested size; below 1 zooms in. Preserves the current ground hit under that pixel throughout smoothing when bounds permit. Ignores nonpositive/nonfinite factors. |
| `focus(point: Vector3, size: float = -1.0) -> void` | Smoothly moves to a ground point, optionally changing size. Uses pan_accel for position smoothing. Cancels grab, cursor anchor and inertia. |
| `snap_now() -> void` | Immediately applies focus, requested size and pending yaw, clears inertia, enforces bounds. |
| `screen_to_ground(screen_pos: Vector2, plane_y: float = 0.0) -> Variant` | Returns the ray's intersection with that horizontal plane, or null for an unavailable camera, parallel ray or intersection behind its origin. |

| Exported setting | Default | Units / purpose |
| --- | ---: | --- |
| `pitch_deg` | 45.0 | Fixed downward pitch, degrees; guarded to 1–89.9 for valid projection. |
| `min_size` | 7.0 | Normal minimum orthographic size; fit can override it on a small map. |
| `max_size` | 40.0 | Requested size upper limit. |
| `pan_speed` | 1.15 | Screen heights per real second at full input; includes ground-depth projection. |
| `pan_accel` | 9.0 | Exponential response rate with input; also focus response. |
| `pan_damp` | 7.0 | Exponential braking rate without input. |
| `zoom_step` | 1.15 | Multiplicative wheel factor. |
| `zoom_smooth` | 12.0 | Exponential size response rate. |
| `rotate_time` | 0.16 | Real seconds per turn animation; a new command restarts from the visual yaw. |
| `edge_margin` | 0.0 | Edge scrolling margin in viewport pixels; zero disables it. |
| `distance` | 60.0 | Camera offset along its local back vector. |

`yaw_index` is an integer in 0..3. At index 0, screen right is +X and screen up
projects toward −Z. Subsequent positive steps rotate around world +Y. Polling
physical keys makes WASD independent of the keyboard's character layout. Diagonal
input is limited to unit length before projecting into world space.

## Containment and input interactions

Every update reads the actual camera viewport dimensions. With aspect `a`, size
`S`, pitch `p` and **visual** yaw `θ`, ground half extents are:

```text
A = a*S/2                    B = S/(2*sin(p))
hx = A*abs(cos θ) + B*abs(sin θ)
hz = A*abs(sin θ) + B*abs(cos θ)
S_fit = min(width / (a*abs(cos θ) + abs(sin θ)/sin(p)),
            depth / (a*abs(sin θ) + abs(cos θ)/sin(p)))
```

The implementation subtracts a 0.0001-unit inward numerical guard per edge.
The applied size is `min(smoothed_requested_size, S_fit)`; the centre is clamped
using that footprint. Rotation therefore continuously narrows the view where
necessary, then restores the requested size as space permits. Fit takes priority
over `min_size`. Outward velocity components are killed on contact with a clamp.

Mouse grab updates the camera immediately inside `handle_input`, before the next
process tick. Grab cancels an in-flight focus/zoom and continues to compensate
for rotation or resizing while held. A saturated grab rebases to the current
ground hit so reversing the mouse responds immediately. A wheel command during
grab changes size while retaining the grab anchor. Keyboard pan cancels focus
and cursor zoom anchoring; rotation cancels cursor zoom anchoring so it can turn
around the current centre. Containment always takes priority over anchors at
the boundary. Window focus loss releases a grab and clears pan inertia.

Time uses `delta / Engine.time_scale` above zero. At zero it uses
`Performance.TIME_PROCESS` when positive, otherwise 1/60 second, as requested.
At zero this monitor describes the engine's frame processing time; it is not a
measurement of wall-clock spacing between frames. No scaled Tween is used.

## Verification

`test_camera_rig.gd` is a standalone `SceneTree` test. Seed `0xC1A2472` drives 4,800
randomized frames plus deterministic checks, for over 14,000 manually stepped
frames. Every ordinary frame casts actual Camera3D rays through all four corners
and all four edge midpoints. It also exercises:

- Physical WASD/arrows held into every world edge and release jitter.
- Wheel anchoring at all four headings, explicitly away from clamps.
- Immediate grab accuracy before and after processing.
- GUI-local versus viewport mouse coordinates and the unhandled input route.
- Rapid Q/E commands, wraparound and settled 45° pitch.
- Held zoom-out, intermediate rotation fit, portrait/square/ultrawide resizing.
- Time scales 0/1/3, equivalent 1×/3× travel, and a genuinely paused SceneTree.
- Focus while zooming, snap, a sibling camera, and fit below min_size on a tiny map.

The test prints `N/M checks passed` and exits 1 for any failed assertion. Saved
results are `validation-test.log` and `validation-project.json`; the demo load
check is `validation-demo.log`. `VALIDATION.md` records the final measured results.
Runtime storage goes under `runtime-data/`, `runtime-config/` and `runtime-cache/`
when using `run_local.sh`; default file logging also points into this folder.

Headless checks validate loading, transforms and ray geometry. This execution
environment has no display server, so rendered visual inspection and a subjective
assessment of camera feel remain unverified here.
