extends RefCounted
## Enemy VFX facade backend. Persistent visuals borrow pooled VFXKit meshes and cached materials;
## transient layers are read from data/vfx_styles_v1.json and played by the existing GPU batches.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")

const AURA_KINDS := ["blessed", "marching"]
const MARCH_BEAT := 0.6
const BLESSED_BREATH := 2.4
const DEADLINE_EPSILON := 0.00001
const WORLD_PER_TILE := 2.0
const SHOCK_RING_RADIUS := 0.9326

var vfx
var kit: Kit
var game
var _defs: Dictionary = {}
var _clock := 0.0
var _deadline := INF
var _next_march := INF
var _next_blessed := INF
var _next_sweep := INF
var _next_portal_id := 1
var _auras: Dictionary = {}       # enemy instance id -> {enemy, kind, radius, band, decal}
var _marks: Dictionary = {}       # "enemy id|status" -> enemy
var _portals: Dictionary = {}     # public id -> timed record key
var _tower_stops: Dictionary = {} # tower instance id -> timed record key
var _tower_slows: Dictionary = {} # tower instance id -> {tower, nodes}
var _casts: Dictionary = {}       # enemy instance id -> timed record key
var _timed: Dictionary = {}       # key -> {kind, end, nodes, anchor, ...}


func setup(owner_vfx, owner_kit: Kit, owner_game) -> void:
	vfx = owner_vfx
	kit = owner_kit
	game = owner_game
	var raw = Styles.data().get("enemy_fx", {})
	_defs = raw if raw is Dictionary else {}
	kit.uber_mesh("shock_ring_band")
	kit.uber_mesh("thin_ring")


func enemy_aura(enemy: Node3D, status: String, radius_tiles: float = -1.0) -> bool:
	if not _valid(enemy) or not AURA_KINDS.has(status) or not kit.cosmetics:
		return false
	var id := int(enemy.get_instance_id())
	var radius := _aura_radius(enemy, radius_tiles)
	var current: Dictionary = _auras.get(id, {})
	if not current.is_empty() and str(current.get("kind", "")) == status:
		if not is_equal_approx(float(current.get("radius", -1.0)), radius):
			current.radius = radius
			_resize_aura(current, radius)
		return true
	if not current.is_empty():
		_drop_aura(id)
	var el := "light" if status == "blessed" else "fire"
	var loops: Dictionary = _defs.get("loops", {})
	var row: Dictionary = loops.get(status, {})
	var layer: Dictionary = row.get("recipe", {})
	if layer.is_empty():
		return false
	var band: MeshInstance3D = kit.take("mk_shock_ring_band", kit.uber_mat(el, layer))
	kit.remove_child(band)
	enemy.add_child(band)
	band.position = Vector3(0.0, 0.035, 0.0)
	band.scale = Vector3(radius / SHOCK_RING_RADIUS, 0.10, radius / SHOCK_RING_RADIUS)
	band.set_instance_shader_parameter("fade", 0.52)
	var color := _color(status)
	var decal: MeshInstance3D = kit.take("plane", kit.aura_mat(color, 0.13, 48.0, 0.012))
	kit.remove_child(decal)
	enemy.add_child(decal)
	decal.position = Vector3(0.0, 0.018, 0.0)
	decal.scale = Vector3.ONE * (radius * 2.0 / 0.95)
	decal.set_instance_shader_parameter("fade", 0.8)
	_auras[id] = {"enemy": enemy, "kind": status, "radius": radius, "band": band, "decal": decal}
	if status == "marching" and _next_march == INF:
		_next_march = _clock + MARCH_BEAT
	if status == "blessed" and _next_blessed == INF:
		_next_blessed = _clock + BLESSED_BREATH
	_refresh_deadline()
	return true


func enemy_aura_stop(enemy: Node3D) -> void:
	if not _valid(enemy):
		return
	_drop_aura(int(enemy.get_instance_id()))
	for mark_key in _marks.keys():
		if str(mark_key).begins_with("%d|" % int(enemy.get_instance_id())):
			_marks.erase(mark_key)
	_refresh_deadline()


func aura_mark(enemy: Node3D, status: String, on: bool) -> bool:
	if not _valid(enemy) or not AURA_KINDS.has(status):
		return false
	var key := "%d|%s" % [int(enemy.get_instance_id()), status]
	if not on:
		_marks.erase(key)
		_refresh_deadline()
		return true
	if not kit.cosmetics or _marks.has(key):
		return true
	_marks[key] = enemy
	if status == "blessed":
		var at: Vector3 = vfx.hit_point(enemy) + Vector3(0.0, 0.35, 0.0)
		kit.mote(at, Vector3(0.0, 0.72, 0.0), Vector3(0.0, -0.18, 0.0), 0.58, 0.12,
			"glow", _color("blessed"), 1.25, false, 1.8, 0.08, 0.3)
	else:
		var at: Vector3 = _ground(enemy.global_position) + Vector3(0.0, 0.018, 0.0)
		var cue_color := _color("marching")
		cue_color.a = 0.9
		kit.ground.decal(kit.time, at, 0.0, 0.52, 0.28, int(Kit.GROUND_ADD.dashes),
			kit.rng.randf(), cue_color, 0.65)
	_refresh_deadline()
	return true


func zone(at: Vector3, zone_type: String, radius_tiles: float, dur: float) -> bool:
	if zone_type != "oil" or radius_tiles <= 0.0 or dur <= 0.0 or not kit.cosmetics:
		return false
	var pos := _ground(at)
	return _play("oil", pos, {"mode": "area", "R": radius_tiles * WORLD_PER_TILE}, dur)


func portal_pair(a: Vector3, b: Vector3, dur: float) -> int:
	if dur <= 0.0 or not kit.cosmetics:
		return -1
	var id := _next_portal_id
	_next_portal_id += 1
	var tangent := b - a
	tangent.y = 0.0
	if tangent.length_squared() < 0.0001:
		tangent = Vector3.FORWARD
	var nodes: Array[MeshInstance3D] = []
	nodes.append_array(_make_portal(a, tangent.normalized(), false))
	nodes.append_array(_make_portal(b, tangent.normalized(), true))
	_play("portal_in", _ground(a), {"mode": "world", "dir": tangent.normalized()})
	_play("portal_out", _ground(b), {"mode": "world", "dir": tangent.normalized()})
	var key := "portal:%d" % id
	_timed[key] = {"kind": "portal", "end": _clock + dur, "nodes": nodes, "anchor": null, "id": id}
	_portals[id] = key
	_refresh_deadline()
	return id


func portal_close(id: int) -> void:
	var key: String = str(_portals.get(id, ""))
	if key != "":
		_release_timed(key, false)
	_refresh_deadline()


func portal_jump(_enemy: Node3D, a: Vector3, b: Vector3) -> void:
	if not kit.cosmetics:
		return
	var direction := b - a
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = Vector3.FORWARD
	_play("portal_jump_in", _ground(a), {"mode": "world", "dir": direction.normalized()})
	_play("portal_jump_out", _ground(b), {"mode": "world", "dir": direction.normalized()})


func tower_stop(tower: Node3D, dur: float) -> bool:
	if not _valid(tower) or dur <= 0.0 or not kit.cosmetics:
		return false
	var id := int(tower.get_instance_id())
	var key: String = str(_tower_stops.get(id, ""))
	if key != "" and _timed.has(key):
		_timed[key].end = _clock + dur
		_refresh_deadline()
		return true
	var nodes: Array[MeshInstance3D] = _make_clock(tower)
	_play("clock_snap", _ground(tower.global_position), {"mode": "world"})
	key = "tower_stop:%d" % id
	_timed[key] = {"kind": "tower_stop", "end": _clock + dur, "nodes": nodes, "anchor": tower, "pos": tower.global_position}
	_tower_stops[id] = key
	_refresh_deadline()
	return true


func tower_slow(tower: Node3D, on: bool) -> bool:
	if not _valid(tower):
		return false
	var id := int(tower.get_instance_id())
	if not on:
		_drop_tower_slow(id)
		_refresh_deadline()
		return true
	if not kit.cosmetics:
		return false
	if _tower_slows.has(id):
		return true
	var persistent: Dictionary = _defs.get("persistent", {})
	var layer: Dictionary = persistent.get("slow_wisp", {})
	if layer.is_empty():
		return false
	var material: ShaderMaterial = kit.uber_mat("arcane", layer)
	var nodes: Array[MeshInstance3D] = []
	for i in 2:
		var wisp: MeshInstance3D = kit.take("swirl", material)
		kit.remove_child(wisp)
		tower.add_child(wisp)
		var side := -1.0 if i == 0 else 1.0
		wisp.position = Vector3(side * 0.42, 0.7 + float(i) * 0.32, 0.0)
		wisp.rotation = Vector3(0.0, float(i) * PI, side * 0.14)
		wisp.scale = Vector3(0.28, 0.42, 0.28)
		wisp.set_instance_shader_parameter("progress", 0.0)
		wisp.set_instance_shader_parameter("fade", 0.58)
		nodes.append(wisp)
	_tower_slows[id] = {"tower": tower, "nodes": nodes}
	_refresh_deadline()
	return true


func cast_pose(enemy: Node3D, dur: float) -> bool:
	if not _valid(enemy) or dur <= 0.0 or not kit.cosmetics:
		return false
	var id := int(enemy.get_instance_id())
	var previous: String = str(_casts.get(id, ""))
	if previous != "" and _timed.has(previous):
		_timed[previous].end = _clock + dur
		_refresh_deadline()
		return true
	var color := _color("cast")
	var ring: MeshInstance3D = kit.take("plane", kit.aura_mat(color, 0.25, 36.0, 0.025))
	kit.remove_child(ring)
	enemy.add_child(ring)
	ring.position = Vector3(0.0, 0.024, 0.0)
	ring.scale = Vector3.ONE * (0.92 / 0.95)
	ring.set_instance_shader_parameter("fade", 0.85)
	var sigil: MeshInstance3D = kit.take("mk_thin_ring", kit.uber_mat("arcane", _persistent_layer("cast_sigil")))
	kit.remove_child(sigil)
	enemy.add_child(sigil)
	sigil.position = Vector3(0.0, 0.032, 0.0)
	sigil.scale = Vector3.ONE * 0.78
	sigil.set_instance_shader_parameter("fade", 0.9)
	_play("cast_start", _ground(enemy.global_position), {"mode": "world"})
	var key := "cast:%d" % id
	_timed[key] = {"kind": "cast", "end": _clock + dur, "nodes": [ring, sigil], "anchor": enemy,
		"next_dust": _clock + 0.22}
	_casts[id] = key
	_refresh_deadline()
	return true


func raise_at(at: Vector3) -> void:
	if kit.cosmetics:
		_play("raise", _ground(at), {"mode": "world"})


func split_burst(at: Vector3, size: float) -> void:
	if not kit.cosmetics:
		return
	var allowed: Array[float] = [1.0, 0.6, 0.35]
	var chosen: float = allowed[0]
	for value in allowed:
		if absf(value - size) < absf(chosen - size):
			chosen = value
	var pos := _ground(at)
	_play_scaled("split", pos, chosen)


func first_hit_curl(enemy: Node3D) -> void:
	if not _valid(enemy) or not kit.cosmetics:
		return
	var direction: Vector3 = enemy.global_basis.x
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = Vector3.FORWARD
	_play("first_hit_curl", _ground(enemy.global_position), {"mode": "world", "dir": direction.normalized()})


func step(dt: float) -> void:
	if dt <= 0.0 or not kit.cosmetics:
		return
	_clock += dt
	if _clock + DEADLINE_EPSILON < _deadline:
		return
	if _clock + DEADLINE_EPSILON >= _next_march:
		_pulse_auras("marching", "marching_pulse")
		_next_march = _clock + MARCH_BEAT if _has_aura("marching") else INF
	if _clock + DEADLINE_EPSILON >= _next_blessed:
		_pulse_auras("blessed", "blessed_breath")
		_next_blessed = _clock + BLESSED_BREATH if _has_aura("blessed") else INF
	if _clock + DEADLINE_EPSILON >= _next_sweep:
		_sweep_dead_anchors()
		_next_sweep = _clock + 1.0 if _has_loops() else INF
	for key in _timed.keys():
		if not _timed.has(key):
			continue
		var rec: Dictionary = _timed[key]
		if str(rec.kind) == "cast" and float(rec.next_dust) <= _clock and float(rec.end) > _clock:
			var caster = rec.anchor
			if _valid(caster):
				_grave_dust(caster)
			rec.next_dust = _clock + 0.36
		if float(rec.end) <= _clock:
			_release_timed(str(key), str(rec.kind) == "tower_stop")
	_refresh_deadline()


func busy() -> bool:
	return not _auras.is_empty() or not _marks.is_empty() or not _tower_slows.is_empty() or not _timed.is_empty()


func stats() -> Dictionary:
	return {"auras": _auras.size(), "marks": _marks.size(), "portals": _portals.size(),
		"tower_stops": _tower_stops.size(), "tower_slows": _tower_slows.size(), "casts": _casts.size(),
		"timed": _timed.size()}


func clear() -> void:
	for id in _auras.keys():
		_drop_aura(int(id))
	for id in _tower_slows.keys():
		_drop_tower_slow(int(id))
	for key in _timed.keys().duplicate():
		_release_timed(str(key), false)
	_marks.clear()
	_portals.clear()
	_tower_stops.clear()
	_casts.clear()
	_next_march = INF
	_next_blessed = INF
	_next_sweep = INF
	_deadline = INF


func _color(name: String) -> Color:
	var palette: Dictionary = _defs.get("palette", {})
	return Color(str(palette.get(name, "#FFFFFF")))


func _valid(anchor: Variant) -> bool:
	return is_instance_valid(anchor) and anchor is Node3D and not anchor.is_queued_for_deletion()


func _aura_radius(enemy: Node3D, passed_tiles: float) -> float:
	var tiles := passed_tiles
	if tiles <= 0.0:
		var aura = enemy.get("aura")
		if aura is Dictionary:
			tiles = float(aura.get("radius", 2.0))
		else:
			tiles = 2.0
	return maxf(0.25, tiles) * WORLD_PER_TILE


func _resize_aura(rec: Dictionary, radius: float) -> void:
	var band = rec.get("band")
	if is_instance_valid(band):
		(band as MeshInstance3D).scale = Vector3(radius / SHOCK_RING_RADIUS, 0.10, radius / SHOCK_RING_RADIUS)
	var decal = rec.get("decal")
	if is_instance_valid(decal):
		(decal as MeshInstance3D).scale = Vector3.ONE * (radius * 2.0 / 0.95)


func _drop_aura(id: int) -> void:
	var rec = _auras.get(id)
	if rec == null:
		return
	_auras.erase(id)
	_release_node(rec.get("band"))
	_release_node(rec.get("decal"))
	if not _has_aura("marching"):
		_next_march = INF
	if not _has_aura("blessed"):
		_next_blessed = INF


func _drop_tower_slow(id: int) -> void:
	var rec = _tower_slows.get(id)
	if rec == null:
		return
	_tower_slows.erase(id)
	_release_nodes(rec.get("nodes", []))


func _make_portal(at: Vector3, tangent: Vector3, outgoing: bool) -> Array[MeshInstance3D]:
	var portal_color := _color("portal")
	var yaw := atan2(tangent.x, tangent.z)
	var upright := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	var center := _ground(at) + Vector3(0.0, 0.85, 0.0)
	var ring: MeshInstance3D = kit.take("mk_thin_ring", kit.aura_mat(portal_color, 0.62, 32.0, 0.015))
	ring.global_transform = Transform3D(upright.scaled(Vector3.ONE * 0.88), center)
	ring.set_instance_shader_parameter("fade", 0.95)
	var swirl_layer := _persistent_layer("portal_swirl")
	var swirl: MeshInstance3D = kit.take("swirl", kit.uber_mat("water", swirl_layer))
	swirl.global_transform = Transform3D(upright.scaled(Vector3(-0.62 if outgoing else 0.62, 0.72, 0.62)), center)
	swirl.set_instance_shader_parameter("progress", 0.0)
	swirl.set_instance_shader_parameter("fade", 0.84)
	return [ring, swirl]


func _make_clock(tower: Node3D) -> Array[MeshInstance3D]:
	var center := _ground(tower.global_position) + Vector3(0.0, 0.035, 0.0)
	var ring_color := _color("clock")
	var ring: MeshInstance3D = kit.take("plane", kit.aura_mat(ring_color, 0.28, 12.0, 0.012))
	kit.remove_child(ring)
	tower.add_child(ring)
	ring.position = Vector3(0.0, 0.035, 0.0)
	ring.scale = Vector3.ONE * (1.26 / 0.95)
	ring.set_instance_shader_parameter("fade", 0.9)
	var hand_layer := _persistent_layer("clock_hand")
	var hand_mat: ShaderMaterial = kit.uber_mat("light", hand_layer)
	var hands: Array[MeshInstance3D] = []
	for i in 2:
		var hand: MeshInstance3D = kit.take("box", hand_mat)
		kit.remove_child(hand)
		tower.add_child(hand)
		hand.position = Vector3(0.0, 0.095 + float(i) * 0.012, 0.0)
		hand.rotation.y = 0.0 if i == 0 else 2.22
		hand.scale = Vector3(0.075, 0.048, 0.78 if i == 0 else 0.52)
		hand.set_instance_shader_parameter("fade", 0.92)
		hands.append(hand)
	var hub: MeshInstance3D = kit.take("sphere", hand_mat)
	kit.remove_child(hub)
	tower.add_child(hub)
	hub.position = Vector3(0.0, 0.13, 0.0)
	hub.scale = Vector3.ONE * 0.12
	hub.set_instance_shader_parameter("fade", 1.0)
	return [ring, hands[0], hands[1], hub]


func _persistent_layer(name: String) -> Dictionary:
	var persistent: Dictionary = _defs.get("persistent", {})
	var raw = persistent.get(name, {})
	return raw if raw is Dictionary else {}


func _pulse_auras(kind: String, style: String) -> void:
	for id in _auras.keys():
		var rec: Dictionary = _auras[id]
		if str(rec.get("kind", "")) != kind:
			continue
		var enemy = rec.get("enemy")
		if not _valid(enemy):
			_drop_aura(int(id))
			continue
		if not enemy.is_inside_tree() or not enemy.visible:
			continue
		var pos := _ground(enemy.global_position)
		_play(style, pos, {"mode": "area", "R": float(rec.get("radius", 4.0))})
		if kind == "blessed":
			_blessed_motes(enemy, float(rec.get("radius", 4.0)))


func _blessed_motes(enemy: Node3D, radius: float) -> void:
	var tint := _color("blessed")
	for i in 3:
		var angle := TAU * float(i) / 3.0 + kit.rng.randf_range(-0.18, 0.18)
		var spread := radius * kit.rng.randf_range(0.42, 0.78)
		var pos := enemy.global_position + Vector3(cos(angle) * spread, 0.16, sin(angle) * spread)
		var rise := 0.48 + kit.rng.randf_range(0.0, 0.14)
		kit.mote(pos, Vector3(0.0, rise, 0.0), Vector3(0.0, 0.06, 0.0), 0.82, 0.11,
			"glow", tint, 1.3, false, 0.8, 0.16, 0.16)


func _has_aura(kind: String) -> bool:
	for rec in _auras.values():
		if str(rec.get("kind", "")) == kind:
			return true
	return false


func _has_loops() -> bool:
	return not _auras.is_empty() or not _marks.is_empty() or not _tower_slows.is_empty()


func _sweep_dead_anchors() -> void:
	for id in _auras.keys():
		if not _valid(_auras[id].get("enemy")):
			_drop_aura(int(id))
	for id in _tower_slows.keys():
		if not _valid(_tower_slows[id].get("tower")):
			_drop_tower_slow(int(id))
	for mark_key in _marks.keys():
		if not _valid(_marks[mark_key]):
			_marks.erase(mark_key)


func _refresh_deadline() -> void:
	var next := INF
	for rec in _timed.values():
		next = minf(next, float(rec.get("end", INF)))
		if str(rec.get("kind", "")) == "cast":
			next = minf(next, float(rec.get("next_dust", INF)))
	if _has_aura("marching"):
		next = minf(next, _next_march)
	if _has_aura("blessed"):
		next = minf(next, _next_blessed)
	if _has_loops():
		if _next_sweep == INF:
			_next_sweep = _clock + 1.0
		next = minf(next, _next_sweep)
	else:
		_next_sweep = INF
	_deadline = next


func _release_timed(key: String, release_flash: bool) -> void:
	var rec = _timed.get(key)
	if rec == null:
		return
	_timed.erase(key)
	_release_nodes(rec.get("nodes", []))
	var kind := str(rec.get("kind", ""))
	if kind == "portal":
		_portals.erase(int(rec.get("id", -1)))
	elif kind == "tower_stop":
		var anchor = rec.get("anchor")
		if _valid(anchor):
			_tower_stops.erase(int(anchor.get_instance_id()))
			if release_flash and kit.cosmetics:
				_play("clock_release", _ground(anchor.global_position), {"mode": "world"})
		else:
			for id in _tower_stops.keys():
				if str(_tower_stops[id]) == key:
					_tower_stops.erase(id)
	elif kind == "cast":
		var caster = rec.get("anchor")
		if _valid(caster):
			_casts.erase(int(caster.get_instance_id()))
		else:
			for id in _casts.keys():
				if str(_casts[id]) == key:
					_casts.erase(id)


func _grave_dust(enemy: Node3D) -> void:
	var pos: Vector3 = vfx.hit_point(enemy) * 0.72 + enemy.global_position * 0.28
	var tint := _color("cast")
	kit.mote(pos, Vector3(0.0, 0.38, 0.0), Vector3(0.0, 0.15, 0.0), 0.62, 0.12,
		"dust", tint, 0.85, true, 1.5, 0.12, 0.45)


func _play(style: String, at: Vector3, options: Dictionary = {}, life_override: float = -1.0) -> bool:
	var row = _defs.get(style, {})
	if not (row is Dictionary):
		return false
	var source = row.get("layers", [])
	if not (source is Array) or source.is_empty():
		return false
	var layers: Array = source.duplicate(true)
	for layer in layers:
		if not (layer is Dictionary):
			continue
		if bool(layer.get("life_from_call", false)) and life_override > 0.0:
			layer["life"] = maxf(0.05, life_override)
		layer.erase("life_from_call")
	var el := str(row.get("element", "physical"))
	kit.play(layers, at, el, options)
	return true


func _play_scaled(style: String, at: Vector3, scale: float) -> bool:
	var row = _defs.get(style, {})
	if not (row is Dictionary):
		return false
	var source = row.get("layers", [])
	if not (source is Array) or source.is_empty():
		return false
	var layers: Array = source.duplicate(true)
	const SCALE_KEYS := ["size", "height", "end_height", "scale_z", "lift", "ring_r", "scatter", "strip_len",
		"arc_r", "arc_h", "converge_r", "converge_h", "orbit_r", "travel_len", "fall_h", "fall_offset"]
	for layer in layers:
		if not (layer is Dictionary):
			continue
		for key in SCALE_KEYS:
			if layer.has(key):
				layer[key] = float(layer[key]) * scale
	var el := str(row.get("element", "physical"))
	kit.play(layers, at, el, {"mode": "world"})
	return true


func _ground(at: Vector3) -> Vector3:
	return Vector3(at.x, kit.ground_y(at), at.z)


func _release_node(node) -> void:
	if node != null and is_instance_valid(node):
		kit.release(node)


func _release_nodes(nodes) -> void:
	if not (nodes is Array):
		return
	for node in nodes:
		_release_node(node)
