extends Node3D
## One planar sun shadow (baked shadow mode, shaders/planar_shadow.gdshader): a RenderingServer instance of `mesh` that
## follows this node's transform and visibility. Deliberately NOT a MeshInstance3D, so code that walks a model's
## MeshInstance3Ds (hit flashes, tints, ghosts, status skins) never touches the shadow. Added by scripts/glb.gd to unit /
## summon prototypes; duplicates carry the exported mesh.

const SHADER := preload("res://shaders/planar_shadow.gdshader")
static var _mat: ShaderMaterial
static var _wind := {}

@export var mesh: Mesh
@export var road_actor := false
var _inst := RID()


## The one shared material; its `strength` is 0 while the real-time shadow map is on, so nothing doubles up.
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("strength", 0.0)
	return _mat


## One shared next pass per bend amplitude. Reuses the terrain draw's
## MultiMesh, including transform, culling, fog and removal on construction.
static func wind_material(sway: float) -> ShaderMaterial:
	if not _wind.has(sway):
		var mat: ShaderMaterial = material().duplicate()
		mat.set_shader_parameter("sway", sway)
		_wind[sway] = mat
	return _wind[sway]


static func sync_wind() -> void:
	for mat: ShaderMaterial in _wind.values():
		for param in ["sun_dir", "strength"]:
			mat.set_shader_parameter(param, material().get_shader_parameter(param))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_WORLD:
			if mesh == null:
				return
			_inst = RenderingServer.instance_create2(mesh.get_rid(), get_world_3d().scenario)
			RenderingServer.instance_geometry_set_material_override(_inst, material().get_rid())
			if road_actor:
				RenderingServer.instance_geometry_set_shader_parameter(_inst, "ground_y", 0.0)
			RenderingServer.instance_geometry_set_cast_shadows_setting(_inst, RenderingServer.SHADOW_CASTING_SETTING_OFF)
			RenderingServer.instance_set_transform(_inst, global_transform)
			RenderingServer.instance_set_visible(_inst, is_visible_in_tree())
			set_notify_transform(true)
		NOTIFICATION_TRANSFORM_CHANGED:
			if _inst.is_valid():
				RenderingServer.instance_set_transform(_inst, global_transform)
		NOTIFICATION_VISIBILITY_CHANGED:
			if _inst.is_valid():
				RenderingServer.instance_set_visible(_inst, is_visible_in_tree())
		NOTIFICATION_EXIT_WORLD:
			if _inst.is_valid():
				RenderingServer.free_rid(_inst)
				_inst = RID()
