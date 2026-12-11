extends Node3D
## Scout wisp: a small flying rune spirit the player sends anywhere on the map (right-click on the ground when
## nothing is selected and the build mode is off). It flies in a straight line — over water, plateaus and
## forests — and explores the cells around it permanently. Moving the camera never explores anything.
## Position is in cell space (Vector2, y = north). `sight_radius` is the hook for light runes later.

var game
var pos := Vector2.ZERO               # cell space
var target := Vector2.ZERO
var speed := 5.0                       # tiles / s (simulation time: follows game speed and pause)
var sight_radius := 3.5
var height := 1.9
var mana_per_tile: float = 0.0
var mana_spent: float = 0.0
var tiles_flown: float = 0.0
const T = preload("res://ui/i18n.gd")
const GridCoords := preload("res://scripts/world/grid_coords.gd")
var _since_reveal := 0.0
var _step := 0.5
var _core: MeshInstance3D
var _halo: MeshInstance3D
var _marker: MeshInstance3D
var _t := 0.0


func setup(g, start: Vector2, cfg: Dictionary) -> void:
	game = g
	pos = start
	target = start
	speed = float(cfg.get("speed_tiles_s", speed))
	sight_radius = float(cfg.get("sight_radius", sight_radius))
	height = float(cfg.get("height", height))
	_step = float(cfg.get("reveal_step_tiles", _step))
	mana_per_tile = maxf(0.0, float(cfg.get("mana_per_tile", 0.0)))
	_core = _cube(0.34, Color("#BFF4FF"), 3.2)
	_halo = _cube(0.62, Color("#7FD3FF"), 1.2, 0.28)
	var light := OmniLight3D.new()
	light.light_color = Color("#9FE6FF")
	light.light_energy = 0.9
	light.omni_range = 3.2
	light.shadow_enabled = false
	add_child(light)
	_marker = MeshInstance3D.new()
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := BoxMesh.new()
	q.size = Vector3(0.9, 0.04, 0.9)
	_marker.mesh = q
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(0.55, 0.9, 1.0, 0.55)
	mm.no_depth_test = true
	_marker.material_override = mm
	_marker.top_level = true
	_marker.visible = false
	add_child(_marker)
	_place()


func _cube(s: float, c: Color, glow: float, alpha := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * s
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alpha)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = glow
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Order the wisp to fly to a cell (clamped to the map).
func command(c: Vector2i) -> void:
	var sz: Vector2i = game.map.size
	target = Vector2(clampi(c.x, 0, sz.x - 1), clampi(c.y, 0, sz.y - 1))
	_update_marker(true)


func _update_marker(show_price: bool) -> void:
	_marker.visible = target.distance_to(pos) > 0.05
	_marker.global_position = game.cell_world(Vector2i(target)) + Vector3(0, 0.06, 0)
	if _marker.visible and show_price:
		game.vfx.float_text(_marker.global_position + Vector3(0, 0.5, 0), "−%d" % ceili(trip_cost()), Color("#7FD3FF"), 28)


func trip_cost() -> float:
	return pos.distance_to(target) * mana_per_tile


func moving() -> bool:
	return pos.distance_to(target) > 0.001


## Advance by dt (simulation seconds). Returns the newly explored cells (nearest first).
func step(dt: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if moving() and dt > 0.0:
		var d := pos.distance_to(target)
		var mv := minf(d, speed * dt)
		var affordable: float = maxf(0.0, game.mana) / mana_per_tile if mana_per_tile > 0.0 else INF
		var stopped: bool = affordable < mv
		mv = minf(mv, affordable)
		pos = pos.move_toward(target, mv)
		var cost: float = mv * mana_per_tile
		game.mana = maxf(0.0, game.mana - cost)
		mana_spent += cost
		tiles_flown += mv
		if stopped:
			target = pos
			game.notify_key("probe_no_mana", T.t("probe_no_mana"))
		_since_reveal += mv
		if _since_reveal >= _step or not moving():
			_since_reveal = 0.0
			out = game.world_rt.vis.reveal_disk(pos, sight_radius)
		if not moving():
			_marker.visible = false
	return out


func _process(real_dt: float) -> void:
	_t += real_dt
	_place()
	_core.rotation = Vector3(_t * 0.9, _t * 1.4, 0.0)
	_halo.rotation = Vector3(-_t * 0.5, -_t * 0.8, _t * 0.3)
	var pulse := 1.0 + sin(_t * 3.0) * 0.08
	_halo.scale = Vector3.ONE * pulse
	if _marker.visible:
		_marker.rotation.y = _t * 1.5


func _place() -> void:
	var w: Vector3 = Vector3(pos.x * GridCoords.TILE, 0.0, -pos.y * GridCoords.TILE)
	var lvl: float = float(game.cell_level(Vector2i(roundi(pos.x), roundi(pos.y)))) * GridCoords.LEVEL_H if game else 0.0
	position = w + Vector3(0, lvl + height + sin(_t * 2.2) * 0.12, 0)


func serialize() -> Dictionary:
	return {"pos": [pos.x, pos.y], "target": [target.x, target.y], "mana_spent": mana_spent, "tiles_flown": tiles_flown}


func restore(d: Variant) -> void:
	if d is Dictionary and d.get("pos") is Array and d.pos.size() == 2:
		var sz: Vector2i = game.map.size
		pos = Vector2(clampf(float(d.pos[0]), 0, sz.x - 1), clampf(float(d.pos[1]), 0, sz.y - 1))
		target = pos
		mana_spent = maxf(0.0, float(d.get("mana_spent", 0.0)))
		tiles_flown = maxf(0.0, float(d.get("tiles_flown", 0.0)))
		if d.get("target") is Array and d.target.size() == 2:
			target = Vector2(clampf(float(d.target[0]), 0, sz.x - 1), clampf(float(d.target[1]), 0, sz.y - 1))
		_update_marker(false)
