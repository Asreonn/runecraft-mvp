extends RefCounted
## Graphics presets (user, 2026-11-08: "a PC game: push visual quality to the top while keeping the frame rate").
## The project renders with Forward+ (Vulkan). Presets only switch screen-space and anti-aliasing features on the
## game's own Environment / sun / viewport; colours, lights and camera stay as game.gd sets them. Under the GL
## Compatibility renderer (mobile export, or `--rendering-method gl_compatibility`) the screen-space switches are
## simply unsupported and ignored by the engine.
## Measured on the host RTX 4060 Laptop at 1920×1080 (tools/lookdev.gd): the whole scene costs ~2–4 ms GPU;
## SSAO adds ~0.5 ms, SSIL ~0.8 ms.
## Re-measured 2026-11-26 at 2560×1440 (tools/gpu_cost_probe.gd, user: "ekran kartım fanları bağırıyor"): high 5.2 ms,
## of which full-size SSAO ~1.6 ms, SSIL ~0.6, MSAA 4× ~1.1; half-size SSAO saves ~22 % of the frame with no visible
## difference on the voxel scene (mean pixel delta 1.6/255), so high and ultra use it too. The fps cap
## (scripts/frame_pacing.gd) matters more than any preset.

const PRESETS := ["low", "medium", "high", "ultra"]
const DEFAULT := "high"

const TABLE := {
	"low":    {"ssao": false, "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_DISABLED, "shadow_splits": 2, "shadow_blur": 1.0, "shadow_q": 2, "shadow_atlas": 2048, "shadow": "baked", "weather": 0.0, "fx": 0.0},
	"medium": {"ssao": true,  "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_2X,      "shadow_splits": 2, "shadow_blur": 1.5, "shadow_q": 3, "shadow_atlas": 2048, "shadow": "baked", "weather": 0.5, "fx": 1.0},
	"high":   {"ssao": true,  "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_2X,      "shadow_splits": 2, "shadow_blur": 2.2, "shadow_q": 4, "shadow_atlas": 4096, "shadow": "baked", "weather": 1.0, "fx": 1.0},
	"ultra":  {"ssao": true,  "ssao_half": true,  "ssil": true,  "msaa": Viewport.MSAA_4X,      "shadow_splits": 4, "shadow_blur": 2.2, "shadow_q": 5, "shadow_atlas": 4096, "shadow": "realtime", "weather": 1.0, "fx": 1.0},
}

## Biome atmosphere (scripts/world/biome_atmos.gd, 2026-12-18): `weather` scales the particle layers (snow, dust,
## embers…; 0 = none), `fx` = 0 turns off the ground shader's cloud shadows, water glints, lava crust and lava light.
static var weather_amount := 1.0


## Baked shadow mode (user 2026-12-03: "the sun, light and objects are fixed — render the shadows once and play them
## instead of computing them"): static casters are baked into a ground mask once (scripts/world/baked_shadows.gd),
## moving things draw a flattened planar shadow (scripts/planar_shadow_node.gd) and the sun's real-time shadow map —
## ~1.0–1.3 ms of a ~5 ms frame on the host (docs/research/static_world_perf_2026-12-03.md) — is off. Ultra keeps
## real-time shadows (objects shading each other).
static var baked := false
## User 3 Dec ("apply 6 and 7"): the default high preset drops SSIL (~0.65 ms) and uses MSAA 2× instead of 4× (~0.45 ms);
## ultra keeps both.


static func normalized(name) -> String:
	var s := str(name)
	return s if TABLE.has(s) else DEFAULT


## Applies preset `name` to the environment, the sun and the viewport. Safe to call repeatedly (settings menu).
static func apply(name, env: Environment, sun: DirectionalLight3D, viewport: Viewport) -> void:
	var p: Dictionary = TABLE[normalized(name)]
	if env != null:
		# Crisp miniature-diorama contact shadow at voxel bases without blackening cliffs or dense foliage.
		env.ssao_enabled = p.ssao
		env.ssao_radius = 0.85
		env.ssao_intensity = 2.6
		env.ssao_power = 1.75
		env.ssao_detail = 0.65
		env.ssao_horizon = 0.08
		env.ssao_sharpness = 0.96
		env.ssao_light_affect = 0.15
		env.ssao_ao_channel_affect = 0.0
		# Subtle indirect bounce light: sunlit meadow and warm stone tint neighboring voxel walls.
		env.ssil_enabled = p.ssil
		env.ssil_radius = 2.8
		env.ssil_intensity = 0.72
		env.ssil_sharpness = 0.96
		env.ssil_normal_rejection = 1.0
	if viewport != null:
		viewport.msaa_3d = p.msaa
		RenderingServer.environment_set_ssao_quality(
			RenderingServer.ENV_SSAO_QUALITY_MEDIUM if p.ssao_half else RenderingServer.ENV_SSAO_QUALITY_HIGH,
			p.ssao_half, 0.5, 2, 50.0, 300.0)
	# Soft-shadow filter quality (0 hard … 5 ultra) + orthographic-fit shadow atlas (4096 gives ~4 texels/voxel).
	RenderingServer.directional_shadow_atlas_set_size(int(p.shadow_atlas), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(p.shadow_q)
	baked = str(p.get("shadow", "realtime")) == "baked"
	weather_amount = float(p.get("weather", 1.0))
	RenderingServer.global_shader_parameter_set("rc_fx_detail", float(p.get("fx", 1.0)))
	var planar: ShaderMaterial = preload("res://scripts/planar_shadow_node.gd").material()
	planar.set_shader_parameter("strength", 0.5 if baked else 0.0)
	preload("res://scripts/world/footprints.gd").set_strength(0.5 if baked else 0.0)
	if sun != null:
		planar.set_shader_parameter("sun_dir", (-sun.global_transform.basis.z).normalized() if sun.is_inside_tree() else (-sun.transform.basis.z).normalized())
		sun.shadow_enabled = not baked
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if p.shadow_splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.shadow_blur = p.shadow_blur
	preload("res://scripts/planar_shadow_node.gd").sync_wind()


## Upscaling (user 3 Dec: "add FSR — 2K 120 FPS average is my target"). The 3D scene renders at `scale` of the window and
## AMD FidelityFX Super Resolution brings it back up; the UI stays native. FSR 2 is temporal and does its own
## anti-aliasing, so MSAA is off with it. GL Compatibility has no FSR: the engine falls back to bilinear scaling.
const UPSCALE := ["off", "fsr1", "fsr2_quality", "fsr2_balanced", "fsr2_performance"]
const UPSCALE_TABLE := {
	"off": [Viewport.SCALING_3D_MODE_BILINEAR, 1.0],
	"fsr1": [Viewport.SCALING_3D_MODE_FSR, 0.77],
	"fsr2_quality": [Viewport.SCALING_3D_MODE_FSR2, 0.67],
	"fsr2_balanced": [Viewport.SCALING_3D_MODE_FSR2, 0.59],
	"fsr2_performance": [Viewport.SCALING_3D_MODE_FSR2, 0.5],
}


static func apply_upscale(mode, preset, viewport: Viewport) -> void:
	if viewport == null:
		return
	var key := str(mode) if UPSCALE_TABLE.has(str(mode)) else "off"
	var row: Array = UPSCALE_TABLE[key]
	viewport.scaling_3d_mode = row[0]
	viewport.scaling_3d_scale = row[1]
	viewport.fsr_sharpness = 0.2
	if row[0] == Viewport.SCALING_3D_MODE_FSR2:
		viewport.msaa_3d = Viewport.MSAA_DISABLED
	else:
		viewport.msaa_3d = TABLE[normalized(preset)].msaa
