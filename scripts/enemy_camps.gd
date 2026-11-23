extends RefCounted
## One camp owns five waves, nearest castle first. Its champion must die before destruction.
## Reserves are derived from the unchanged wave plan; exploration never changes ownership.
const WAVES_PER_CAMP := 5
const Rules := preload("res://scripts/world/world_rules.gd")
const GLB := preload("res://scripts/glb.gd")
const Dressing := preload("res://scripts/camp_dressing.gd")
const T := preload("res://ui/i18n.gd")
var game
var camps: Array = []
var nodes: Array = []
var current_wave := 0
var active := -1
var boss_dead: bool = false

func _init(g) -> void:
	game = g
	var entries := [{"s": game.wb.curve.get_closest_offset(game.cell_world(game.map.spawn)) * 0.5, "unlock": 1}]
	if game.world_rt != null:
		entries.clear()
		var indices := Rules.camp_indices(game.world_rt.cfg, game.map.path.size())
		for i in indices.size():
			var stage: Array = game.world_rt.cfg.entry.stages[i]
			var s := float(indices[i])
			if entries.is_empty() or not is_equal_approx(s, float(entries.back().s)):
				entries.append({"s": s, "unlock": i * WAVES_PER_CAMP + 1 if game.world_rt.cfg.entry.get("placement", "") == "equal_route" else int(stage[0])})
	# s increases toward the castle: sort by route distance, not spatial distance or exploration.
	entries.sort_custom(func(a, b): return float(a.s) > float(b.s))
	for e in entries:
		var idx := camps.size()
		var p: Vector3 = game.path_point(e.s)
		var c := Vector2i(roundi(p.x * 0.5), roundi(-p.z * 0.5))
		camps.append({"id": idx, "s": e.s, "cell": c, "unlock": e.unlock, "troops": [], "status": "waiting", "waves_left": 5, "end_wave": 5})
		var n := Node3D.new()
		n.name = "EnemyCamp%d" % (idx + 1)
		n.position = p
		game.add_child(n)
		camps[idx]["cells"] = _setup_props(n, float(e.s), c)
		nodes.append(n)
	preview(1)

## Camp art (AQ10): gate across the road, tents / fire / crates beside it (scripts/camp_dressing.gd). Returns the cells
## it took from `buildable`; reserve and victory logic have no model dependency.
func _setup_props(n: Node3D, s: float, c: Vector2i) -> Array:
	return Dressing.build(game, n, s, c)

## Saved towers take precedence over camp dressing when an old map is regenerated.
## Release only these decorative reservations; keep tower cell/rune/body/serial intact.
func preserve_tower_cells(towers: Array) -> void:
	for tower in towers:
		var cell := Vector2i(int(tower.cell[0]), int(tower.cell[1]))
		for row in camps:
			if cell not in row.cells: continue
			Dressing.release(game, [cell])
			row.cells.erase(cell)
			for prop in nodes[int(row.id)].get_children():
				if prop.has_meta("cell") and prop.get_meta("cell") == cell: prop.visible = false

func last_wave() -> int:
	return camps.size() * WAVES_PER_CAMP

func finish_wave() -> bool:
	var id: int = owner(current_wave)
	if current_wave % WAVES_PER_CAMP == 0:
		for e in game.enemies:
			if e.alive and not e.leaked: return false
		if not boss_dead: return false
		if not camps[id].troops.is_empty(): return false
		_destroy(id)
		if game.meta != null: game.meta.on_camp_boss(id)     # F3: hrp, once per run/map/camp (account claim)
		game.artifacts.on_boss_defeated(current_wave)
	return true

func champion_killed() -> void:
	if current_wave % WAVES_PER_CAMP == 0: boss_dead = true

func owner(n: int) -> int:
	return mini((maxi(1, n) - 1) / WAVES_PER_CAMP, camps.size() - 1)

func plan(n: int) -> Array:
	return [owner(n)]

func reserve_start(id: int, n: int) -> int:
	return id * WAVES_PER_CAMP + 1

func prepare(n: int, troops: Array, sending: bool) -> void:
	current_wave = maxi(1, n)
	boss_dead = false
	var selected := owner(current_wave)
	active = selected if sending else -1
	for c in camps:
		var id := int(c.id)
		var first := reserve_start(id, current_wave)
		c.end_wave = first + WAVES_PER_CAMP - 1
		c.troops = []
		c.waves_left = maxi(0, int(c.end_wave) - maxi(first, current_wave) + 1)
		for wave in range(maxi(first, current_wave), int(c.end_wave) + 1):
			c.troops.append_array(troops if wave == current_wave else game.wave_plan(wave))
		c.status = "destroyed" if id < selected or first < current_wave - WAVES_PER_CAMP + 1 else ("attacking" if sending and id == selected else "waiting")
		if c.status == "destroyed":
			c.waves_left = 0
			c.troops.clear()
		_sync_props(id)
	update_visibility()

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

func _sync_props(id: int) -> void:
	var n: Node3D = nodes[id]
	var tween = n.get_meta("collapse") if n.has_meta("collapse") else null
	if tween != null and tween.is_valid(): tween.kill()
	if n.has_meta("collapse"): n.remove_meta("collapse")
	var standing: bool = camps[id].status != "destroyed"
	n.scale = Vector3.ONE if standing else Vector3(1, 0.03, 1)
	for prop in n.get_children():
		prop.visible = standing and not (prop.has_meta("cell") and game.tower_at_cell(prop.get_meta("cell")) != null)
	if not standing and not camps[id].get("cells", []).is_empty():
		Dressing.release(game, camps[id].cells)
		camps[id].cells = []

func _destroy(id: int) -> void:
	camps[id].status = "destroyed"
	Dressing.release(game, camps[id].get("cells", []))
	camps[id].cells = []
	var n: Node3D = nodes[id]
	if n.visible:
		# Existing dust particles; hidden camps never disclose their destruction through fog.
		game.vfx.event("camp_cleared", n.position, "poison")                # reward beat: white flash + green pillar (poison palette = green)
		if not game.vfx.event("camp_collapse", n.position, "physical"):       # the camp caves in: dust + timber / stone chips
			game.vfx.particles(n.position + Vector3(0, 0.12, 0), Color(0.65, 0.58, 0.47), Color(0.3, 0.28, 0.25), 12, 0.65, 0.07, 0.55, -0.3, 70.0)
	var tw := n.create_tween()
	n.set_meta("collapse", tw)
	tw.tween_property(n, "scale", Vector3(1, 0.03, 1), 0.6)
	tw.tween_callback(func():
		for prop in n.get_children(): prop.visible = false
	)

func sent() -> void:
	if active < 0: return
	var c: Dictionary = camps[active]
	c.troops.pop_front()
	# The current wave is at the front of the reserve; future waves remain inside.
	var future := 0
	for n in range(current_wave + 1, int(c.end_wave) + 1): future += game.wave_plan_count(n)
	if c.troops.size() == future:
		c.waves_left -= 1
		var id := active
		active = -1
		c.status = "waiting"

func inspect(id: int) -> Dictionary:
	if id < 0 or id >= camps.size():
		return {}
	var c: Dictionary = camps[id]
	var counts := {"normal": 0, "fast": 0, "brute": 0, "boss": 0}
	for kind in c.troops:
		counts[kind] = int(counts.get(kind, 0)) + 1
	var next := mini(id + 1, camps.size() - 1)
	return {"name": T.t("camp_name", {"n": id + 1}), "wave": current_wave,
		"counts": counts, "total": c.troops.size(), "status": c.status, "waves_left": c.waves_left,
		"next": T.t("campaign_next_map") if id == camps.size() - 1 else T.t("camp_name", {"n": next + 1})}

## Saves remain between waves. This is the deterministic next-wave reserve, including for interrupted snapshots.
func serialize(completed_wave: int) -> Dictionary:
	return {"completed_wave": completed_wave, "next_wave": completed_wave + 1}

func restore(_blob: Dictionary, completed_wave: int) -> void:
	# Older saves have no camp field; generate the exact next wave from their completed wave.
	preview(completed_wave + 1)
