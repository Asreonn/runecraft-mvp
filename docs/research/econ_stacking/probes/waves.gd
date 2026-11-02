extends SceneTree
var g: Variant
var cfg: Dictionary
var out: Dictionary
var snapshots: Array = []
var last: Dictionary = {"mana": 0.0, "rune": 0.0, "damage": 0.0, "time": 0.0, "kills": 0, "tower_income": {}}

func _initialize() -> void:
	run.call_deferred()

func cell_array(c: Vector2i) -> Array:
	return [c.x, c.y]

func run() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	seed(int(cfg.seed))
	g = load(get_script().resource_path.get_base_dir().path_join("observed_game.gd")).new()
	root.add_child(g)
	current_scene = g
	# _ready sees --seed supplied by the orchestrator. No --econ/--auto coroutine is started.
	assert(g.seed_value == int(cfg.seed))
	g.economy = load(get_script().resource_path.get_base_dir().path_join("observed_economy.gd")).new(g)
	g.mana = 0.0
	g.stones = 999
	var spots: Array = []
	for c: Vector2i in g.map.buildable:
		var best: float = 1e9
		var idx: int = -1
		for i: int in g.map.path.size():
			var d: float = Vector2(g.map.path[i] - c).length()
			if d < best:
				best = d
				idx = i
		if best <= sqrt(2.0) + 0.001:
			spots.append({"cell": c, "idx": idx, "distance": best})
	spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.idx < b.idx if a.idx != b.idx else (a.cell.x < b.cell.x if a.cell.x != b.cell.x else a.cell.y < b.cell.y))
	var used: Array = []
	var placements: Array = []
	# Identical support positions for every variant and placement on a given seed.
	for i: int in 3:
		var sp: Dictionary = choose(spots, used, [0.30, 0.55, 0.80][i])
		used.append(sp.cell)
		var t: Variant = g.place_tower(sp.cell, 0)
		t.set_rune(g.rl.parse(["fire3", "ice3", "electric3"][i]))
		placements.append(describe(t, sp, "support"))
	var frac: float = {"front": 0.08, "middle": 0.50, "back": 0.92}[cfg.placement]
	var anchor: Dictionary = choose(spots, used, frac)
	var cluster: Array = spots.duplicate()
	cluster.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: float = Vector2(a.cell - anchor.cell).length_squared()
		var db: float = Vector2(b.cell - anchor.cell).length_squared()
		return da < db if da != db else a.idx < b.idx)
	for i: int in int(cfg.count):
		var sp: Dictionary = {}
		for candidate: Dictionary in cluster:
			if candidate.cell not in used:
				sp = candidate
				break
		assert(not sp.is_empty())
		used.append(sp.cell)
		var t: Variant = g.place_tower(sp.cell, 0)
		if cfg.recipe != "none":
			var recipe: Dictionary = g.rl.parse(cfg.recipe)
			assert(not recipe.has("error"), str(recipe))
			t.set_rune(recipe)
		placements.append(describe(t, sp, "variant"))
	g.set_speed(3.0)
	out = {"config": cfg, "engine": Engine.get_version_info().string, "placements": placements,
		"path_cells": g.map.path.size(), "path_length_tiles": g.wb.curve.get_baked_length() / 2.0,
		"waves": snapshots, "mode": "full production game + VFX + wave loop; observation-only subclasses"}
	g.start_wave()
	var frames: int = 0
	while frames < 120000:
		await process_frame
		frames += 1
		if g.wave_state == "lost":
			capture(false)
			break
		if g.wave_state == "build":
			capture(true)
			if g.wave >= int(cfg.waves):
				break
			g.start_wave()
	out["final"] = {"wave": g.wave, "state": g.wave_state, "hp": g.castle_hp, "rune_mana": g.economy.total_rune_income,
		"total_mana": g.mana, "damage_real": g.combat.damage_real, "damage_nominal": g.combat.damage_total,
		"damage_by_tower": g.observed_damage, "income_by_tower": g.economy.observed_by_tower,
		"income_by_source": g.economy.observed_by_source, "requested_by_source": g.economy.observed_requested,
		"income_by_reason": g.economy.observed_by_reason, "mana_by_reason": g.observed_mana,
		"stones_gained": g.observed_stones, "kills": g.observed_kills, "time": g.now, "frames": frames}
	var f: FileAccess = FileAccess.open(cfg.output, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	print("PROBE_DONE ", cfg.id, " ", JSON.stringify(out.final))
	g.queue_free()
	await process_frame
	quit()

func choose(spots: Array, used: Array, frac: float) -> Dictionary:
	var target_idx: float = (g.map.path.size() - 1) * frac
	var best: Dictionary = {}
	var score: float = 1e9
	for sp: Dictionary in spots:
		if sp.cell in used:
			continue
		var s: float = absf(float(sp.idx) - target_idx) * 10.0 + sp.distance
		if s < score:
			best = sp
			score = s
	return best

func describe(t: Variant, sp: Dictionary, role: String) -> Dictionary:
	return {"tid": t.tid, "cell": cell_array(sp.cell), "path_index": sp.idx, "path_fraction": float(sp.idx) / (g.map.path.size() - 1),
		"distance_to_path": sp.distance, "level": g.cell_level(sp.cell), "range": t.range_tiles(),
		"role": role, "recipe": "none" if t.rune == null else g.rl.canonical(t.rune), "compiled": t.compiled}

func capture(cleared: bool) -> void:
	var inc: float = g.economy.total_rune_income
	var by_tower: Dictionary = {}
	for tid: String in g.economy.observed_by_tower:
		by_tower[tid] = float(g.economy.observed_by_tower[tid]) - float(last.tower_income.get(tid, 0.0))
	snapshots.append({"wave": g.wave, "cleared": cleared, "rune_mana": inc - float(last.rune),
		"total_mana": g.mana - float(last.mana), "damage_real": g.combat.damage_real - float(last.damage),
		"duration": g.now - float(last.time), "income_by_tower": by_tower,
		"kills": g.observed_kills - int(last.kills), "hp": g.castle_hp})
	last = {"mana": g.mana, "rune": inc, "damage": g.combat.damage_real, "time": g.now,
		"kills": g.observed_kills, "tower_income": g.economy.observed_by_tower.duplicate()}
