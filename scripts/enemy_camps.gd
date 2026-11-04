extends RefCounted
## Stable camps at the existing stage entries. Each wave is partitioned, never duplicated.
## Near-castle camp sends first; unlocked rear camps wait until its reserve is empty.
const Rules := preload("res://scripts/world/world_rules.gd")
const GLB := preload("res://scripts/glb.gd")
const T := preload("res://ui/i18n.gd")
var game
var camps: Array = []
var nodes: Array = []
var current_wave := 0
var active := -1

func _init(g) -> void:
	game = g
	var entries := [{"s": game.wb.curve.get_closest_offset(game.cell_world(game.map.spawn)) * 0.5, "unlock": 1}]
	if game.world_rt != null:
		entries.clear()
		for stage in game.world_rt.cfg.entry.stages:
			var s := float(Rules.entry_index(game.world_rt.cfg, game.map.path.size(), int(stage[0])))
			if entries.is_empty() or not is_equal_approx(s, float(entries.back().s)):
				entries.append({"s": s, "unlock": int(stage[0])})
	for e in entries:
		var idx := camps.size()
		var p: Vector3 = game.path_point(e.s)
		var c := Vector2i(roundi(p.x * 0.5), roundi(-p.z * 0.5))
		camps.append({"id": idx, "s": e.s, "cell": c, "unlock": e.unlock, "troops": [], "status": "waiting"})
		var n := Node3D.new()
		n.name = "EnemyCamp%d" % (idx + 1)
		n.position = p
		game.add_child(n)
		# Existing editable props only. Put small stores on either shoulder, leaving lanes clear.
		for side in [-1, 1]:
			var prop := GLB.instance("props/deco_crate.glb" if side == -1 else "props/deco_wood_marker.glb")
			prop.scale = Vector3.ONE * 0.45
			var shoulder: Vector3 = game.lanes.position_at(float(e.s), side * 0.425) - game.path_point(float(e.s))
			prop.position = shoulder
			n.add_child(prop)
		nodes.append(n)
	preview(1)

func plan(n: int) -> Array:
	var rows: Array = []
	for c in camps:
		if n >= int(c.unlock):
			rows.append(c.id)
	return rows

func prepare(n: int, troops: Array, sending: bool) -> void:
	current_wave = n
	var ids := plan(n)
	active = int(ids[0]) if sending and not ids.is_empty() else -1
	for c in camps:
		c.troops = []
		c.status = "waiting"
	# Contiguous slices preserve the authored kind order and the final boss.
	for i in troops.size():
		var bucket := mini(ids.size() - 1, i * ids.size() / maxi(1, troops.size()))
		camps[int(ids[bucket])].troops.append(troops[i])
	_activate_nonempty()

func preview(n: int) -> void:
	prepare(n, game.wave_plan(n), false)
	update_visibility()

func update_visibility() -> void:
	for i in camps.size():
		nodes[i].visible = game.world_rt == null or game.world_rt.cell_visible(camps[i].cell)

func at_cell(c: Vector2i) -> int:
	for row in camps:
		if row.cell == c and nodes[int(row.id)].visible:
			return int(row.id)
	return -1

func spawn_s() -> float:
	return float(camps[active].s) if active >= 0 else (game.world_rt.entry_s(game.wave) if game.world_rt != null else 0.0)

func _activate_nonempty() -> void:
	var ids := plan(current_wave)
	while active >= 0 and camps[active].troops.is_empty():
		camps[active].status = "exhausted"
		var next := ids.find(active) + 1
		active = int(ids[next]) if next < ids.size() else -1
	if active >= 0: camps[active].status = "sending"

func sent() -> void:
	if active < 0: return
	camps[active].troops.pop_front()
	_activate_nonempty()

func inspect(id: int) -> Dictionary:
	if id < 0 or id >= camps.size():
		return {}
	var c: Dictionary = camps[id]
	var counts := {"normal": 0, "fast": 0, "brute": 0, "boss": 0}
	for kind in c.troops:
		counts[kind] += 1
	var ids := plan(current_wave)
	var next: int = ids.find(id) + 1 if ids.has(id) else -1
	return {"name": T.t("camp_name", {"n": id + 1}), "wave": current_wave,
		"counts": counts, "total": c.troops.size(), "status": c.status,
		"next": T.t("camp_name", {"n": int(ids[next]) + 1}) if next >= 0 and next < ids.size() else T.t("camp_none")}

## Saves remain between waves. This is the deterministic next-wave reserve, including for interrupted snapshots.
func serialize(completed_wave: int) -> Dictionary:
	return {"completed_wave": completed_wave, "next_wave": completed_wave + 1}

func restore(_blob: Dictionary, completed_wave: int) -> void:
	# Older saves have no camp field; generate the exact next wave from their completed wave.
	preview(completed_wave + 1)
