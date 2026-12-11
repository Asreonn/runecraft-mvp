extends Node3D
## Calm live 3D voxel map backdrop for Main Menu, Account & Profile, and Faith Tree (D11 / H20).
## Generates a Run v3 strip map with a time-based random seed and random biome (all 5 biomes),
## using the current biome tile sets, biome plinths, castle5, and v3 camp models, viewed at the
## approved fixed 45° pitch, 45° diagonal yaw orthographic angle with slow horizontal drift.
## Safely skips 3D build in headless tests or when a 3D game world is already mounted in the viewport.

const WorldGen := preload("res://scripts/world/world_gen.gd")
const WorldBuilder := preload("res://scripts/world_builder.gd")
const WorldRules := preload("res://scripts/world/world_rules.gd")
const Visibility := preload("res://scripts/world/visibility.gd")
const FogView := preload("res://scripts/world/fog_view.gd")
const CampDressing := preload("res://scripts/camp_dressing.gd")
const RunV3 := preload("res://scripts/run_v3.gd")

var force_seed := -1
var force_biome := ""
var current_seed := 0
var current_biome := "meadow"

var _cam: Camera3D
var _base_pos := Vector3.ZERO
var _drift_axis := Vector3(1.0, 0.0, 0.0)
var _drift_amp := 4.0
var _time := 0.0
var _wb
var _vis
var _fog
var _content_root: Node3D


class _CampHost extends RefCounted:
	var map: Dictionary
	var seed_value: int
	var wb
	var campaign: Dictionary
	var world_rt: Dictionary

	func cell_world(c: Vector2i) -> Vector3:
		var p: Vector3 = WorldBuilder.cell_to_world(c)
		p.y = float(wb.level_of(c)) * WorldBuilder.LEVEL_H
		return p


func _ready() -> void:
	name = "MetaBackdrop"
	if DisplayServer.get_name() == "headless":
		return
	# If a 3D game scene is already active in this viewport (e.g. run_ui.gd overlay test), reuse its live 3D world
	if get_viewport() != null and get_viewport().get_camera_3d() != null:
		return
	_build_world()


func rebuild(seed_val := -1, biome_val := "") -> void:
	force_seed = seed_val
	force_biome = biome_val
	if _content_root != null and is_instance_valid(_content_root):
		remove_child(_content_root)
		_content_root.queue_free()
	_content_root = null
	_cam = null
	_wb = null
	_vis = null
	_fog = null
	_time = 0.0
	_build_world()


func _pick_seed_and_biome() -> void:
	var raw := force_seed if force_seed >= 0 else int((Time.get_unix_time_from_system() * 1000.0) + float(Time.get_ticks_usec() % 1000000))
	current_seed = absi(raw) % 2147483647
	if current_seed == 0:
		current_seed = 1
	var clean_biome := force_biome.strip_edges().to_lower()
	if clean_biome != "" and RunV3.has_biome(clean_biome):
		current_biome = clean_biome
	else:
		var pool := RunV3.biome_ids()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([current_seed, Time.get_ticks_usec(), "meta_backdrop_biome"])
		current_biome = pool[rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else RunV3.default_biome()


func _build_world() -> void:
	_pick_seed_and_biome()
	_content_root = Node3D.new()
	_content_root.name = "BackdropWorld"
	add_child(_content_root)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0E1410")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#A8CCF0")
	env.ambient_light_energy = 0.46
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.02
	env.tonemap_white = 5.5
	env.glow_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	we.environment = env
	_content_root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.83)
	sun.light_energy = 0.94
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 86.0
	sun.rotation_degrees = Vector3(-49.0, 64.0, 0.0)
	_content_root.add_child(sun)

	var cfg := WorldRules.config()
	var sz := int(cfg.get("size", 64))
	var apron := int(cfg.get("apron", 6))
	var mods := {
		"run_v3": true,
		"roads_v1": true,
		"structure_spread_v1": true,
		"layout_v4": true,
		"v3_map": {
			"kind": "normal",
			"index": 1,
			"camps": (RunV3.map_info(1).get("camps", []) as Array).duplicate(),
			"biome": current_biome,
			"elements_open": ["rune_spring", "mana_crystal", "old_foundation", "rock_ridge", "gate"],
			"seal_mods": [],
		},
	}
	var map_data: Dictionary = WorldGen.generate(current_seed, sz, sz, apron, true, mods, 1)
	var map_sz := int(map_data.size.x)
	_vis = Visibility.new()
	_vis.setup(Rect2i(-apron, -apron, map_sz + 2 * apron, map_sz + 2 * apron))
	var strip: Rect2i = map_data.get("v3", {}).get("strip_rect", Rect2i(16, 16, 32, 24))
	var reveal_r: Rect2i = strip.grow(6)
	for y in range(reveal_r.position.y, reveal_r.end.y):
		for x in range(reveal_r.position.x, reveal_r.end.x):
			var c := Vector2i(x, y)
			if _vis.has_cell(c):
				_vis.explore(c)

	_wb = WorldBuilder.new()
	_wb.build(map_data, _content_root, _vis)
	if _wb.terrain != null:
		_wb.terrain.flush_rebuilds()

	_fog = FogView.new()
	_fog.name = "Fog"
	_content_root.add_child(_fog)
	_fog.setup(_vis, func(c: Vector2i) -> int: return _wb.level_of(c))

	# Place v3 camp models along the strip (display only, no enemies)
	var camps_list: Array = map_data.get("road_net", {}).get("camps", [])
	if not camps_list.is_empty():
		var host := _CampHost.new()
		host.map = map_data
		host.seed_value = current_seed
		host.wb = _wb
		host.campaign = {"run": {"modifiers": mods}}
		host.world_rt = {"cfg": cfg}
		var camps_root := Node3D.new()
		camps_root.name = "BackdropCamps"
		_content_root.add_child(camps_root)
		for camp: Dictionary in camps_list:
			var cn := Node3D.new()
			cn.name = "EnemyCamp_%d" % int(camp.get("id", 0))
			cn.position = host.cell_world(Vector2i(camp.cell))
			camps_root.add_child(cn)
			CampDressing.build(host, cn, 0.0, Vector2i(camp.cell), int(camp.get("id", 0)), camp)

	# Focus the approved fixed 45° pitch, 45° diagonal yaw orthographic camera across castle & strip
	var castle_cell: Vector2i = map_data.get("castle", Vector2i(map_sz / 2, map_sz / 2))
	var focus_world: Vector3 = WorldBuilder.cell_to_world(castle_cell)
	var strip_center := Vector2(strip.position) + Vector2(strip.size) * 0.5
	var center_world: Vector3 = WorldBuilder.cell_to_world(Vector2i(roundi(strip_center.x), roundi(strip_center.y)))
	var target: Vector3 = focus_world.lerp(center_world, 0.45) + Vector3(0.0, 0.4, 0.0)
	var span := center_world - focus_world
	span.y = 0.0
	if span.length() > 1.0:
		_drift_axis = span.normalized()
		_drift_amp = clampf(span.length() * 0.45, 2.5, 7.0)
	else:
		_drift_axis = Vector3(1.0, 0.0, 0.0)
		_drift_amp = 3.0

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 24.0
	_cam.near = 0.1
	_cam.far = 220.0
	_content_root.add_child(_cam)
	var yaw := deg_to_rad(45.0)
	var pitch := deg_to_rad(45.0)
	var dist := 48.0
	var offset := Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw)) * dist
	_base_pos = target + offset
	_cam.position = _base_pos
	_cam.look_at(target, Vector3.UP)
	_cam.current = true
	if _wb.terrain != null:
		_wb.terrain.set_zoom(_cam.size)
		_wb.terrain.update_culling(_cam)
	if _fog != null:
		_fog.update_culling(_cam)


func _process(dt: float) -> void:
	if _cam == null or not is_inside_tree():
		return
	_time += dt
	# Slow smooth pan along the strip while keeping the exact fixed 45° pitch and 45° diagonal yaw
	_cam.position = _base_pos + _drift_axis * (sin(_time * 0.11) * _drift_amp)
	if _fog != null:
		_fog.process_fog(dt)
		_fog.update_culling(_cam)
	if _wb != null and _wb.terrain != null:
		_wb.terrain.process_terrain()
		_wb.terrain.set_zoom(_cam.size)
		_wb.terrain.update_culling(_cam)
