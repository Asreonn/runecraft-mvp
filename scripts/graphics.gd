extends RefCounted
## Graphics presets (user, 2026-11-08: "a PC game: push visual quality to the top while keeping the frame rate").
## The project renders with Forward+ (Vulkan). Presets only switch screen-space and anti-aliasing features on the
## game's own Environment / sun / viewport; colours, lights and camera stay as game.gd sets them. Under the GL
## Compatibility renderer (mobile export, or `--rendering-method gl_compatibility`) the screen-space switches are
## simply unsupported and ignored by the engine.
## Measured on the host RTX 4060 Laptop at 1920×1080 (tools/lookdev.gd): the whole scene costs ~2–4 ms GPU;
## SSAO adds ~0.5 ms, SSIL ~0.8 ms.

const PRESETS := ["low", "medium", "high", "ultra"]
const DEFAULT := "high"

const TABLE := {
	"low":    {"ssao": false, "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_DISABLED, "shadow_splits": 2, "shadow_blur": 1.0, "shadow_q": 2},
	"medium": {"ssao": true,  "ssao_half": true,  "ssil": false, "msaa": Viewport.MSAA_2X,      "shadow_splits": 2, "shadow_blur": 1.5, "shadow_q": 3},
	"high":   {"ssao": true,  "ssao_half": false, "ssil": false, "msaa": Viewport.MSAA_4X,      "shadow_splits": 2, "shadow_blur": 2.0, "shadow_q": 5},
	"ultra":  {"ssao": true,  "ssao_half": false, "ssil": true,  "msaa": Viewport.MSAA_4X,      "shadow_splits": 4, "shadow_blur": 2.0, "shadow_q": 5},
}


static func normalized(name) -> String:
	var s := str(name)
	return s if TABLE.has(s) else DEFAULT


## Applies preset `name` to the environment, the sun and the viewport. Safe to call repeatedly (settings menu).
static func apply(name, env: Environment, sun: DirectionalLight3D, viewport: Viewport) -> void:
	var p: Dictionary = TABLE[normalized(name)]
	if env != null:
		# Contact shadow in every crease of the voxel models (the biggest single lift for voxel art).
		env.ssao_enabled = p.ssao
		env.ssao_radius = 1.0        # VN2 (2026-11-18): deeper contact AO at block bases (was 1.1 / 3.2 / 1.8)
		env.ssao_intensity = 4.0
		env.ssao_power = 2.0
		env.ssao_detail = 0.8
		env.ssao_horizon = 0.06
		env.ssao_sharpness = 0.98
		env.ssao_light_affect = 0.12
		env.ssao_ao_channel_affect = 0.0
		# Bounce light: the warm path and grass tint the walls a little.
		env.ssil_enabled = p.ssil
		env.ssil_radius = 3.0
		env.ssil_intensity = 0.9
		env.ssil_sharpness = 0.98
		env.ssil_normal_rejection = 1.0
	if viewport != null:
		viewport.msaa_3d = p.msaa
		RenderingServer.environment_set_ssao_quality(
			RenderingServer.ENV_SSAO_QUALITY_MEDIUM if p.ssao_half else RenderingServer.ENV_SSAO_QUALITY_HIGH,
			p.ssao_half, 0.5, 2, 50.0, 300.0)
	# Soft-shadow filter quality (0 hard … 5 ultra): soft, grain-free penumbra on voxel edges; ultra ≈ +0.5 ms at 1080p.
	RenderingServer.directional_soft_shadow_filter_set_quality(p.shadow_q)
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if p.shadow_splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.shadow_blur = p.shadow_blur
