extends Node3D
## Calm live 3D voxel map backdrop for Main Menu, Account & Profile, Grace Tree, and Specialization Web
## (summary_r8_4..6, 9, 10). Renders a real RuneCraft voxel world directly on the main 3D viewport at the
## approved 45° pitch, 45° diagonal yaw orthographic view with zero combat or enemies.
## Safely skips 3D build in headless tests or when a 3D game world is already mounted in the viewport.

const MapGen := preload("res://scripts/map_gen.gd")
const WorldBuilder := preload("res://scripts/world_builder.gd")

var _cam: Camera3D
var _base_pos := Vector3.ZERO
var _time := 0.0
var _wb


func _ready() -> void:
	name = "MetaBackdrop"
	if DisplayServer.get_name() == "headless":
		return
	# If a 3D game scene is already active in this viewport (e.g. run_ui.gd overlay test), reuse its live 3D world
	if get_viewport() != null and get_viewport().get_camera_3d() != null:
		return
	_build_world()


func _build_world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#7A8490")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#BFD6F2")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#FFF4DE")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50.0, 32.0, 0.0)
	add_child(sun)

	var map_data: Dictionary = MapGen.generate(42, 22, 14, 8)
	_wb = WorldBuilder.new()
	_wb.build(map_data, self)

	# Focus the approved 45° pitch, 45° diagonal yaw orthographic camera over the castle, road, forest & river
	var castle_cell: Vector2i = map_data.get("castle", Vector2i(10, 7))
	var target: Vector3 = WorldBuilder.cell_to_world(castle_cell) + Vector3(-2.0, 0.4, 2.0)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 24.0
	_cam.near = 0.1
	_cam.far = 220.0
	add_child(_cam)
	var yaw := deg_to_rad(45.0)
	var pitch := deg_to_rad(45.0)
	var dist := 48.0
	var offset := Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw)) * dist
	_base_pos = target + offset
	_cam.position = _base_pos
	_cam.look_at(target, Vector3.UP)
	_cam.current = true


func _process(dt: float) -> void:
	if _cam == null or not is_inside_tree():
		return
	_time += dt
	# Very gentle calm breathing drift over the castle and river
	_cam.position = _base_pos + Vector3(sin(_time * 0.14) * 0.45, 0.0, cos(_time * 0.11) * 0.35)
