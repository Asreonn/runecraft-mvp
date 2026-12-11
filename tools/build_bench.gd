extends SceneTree
## Equal-cost build & enemy-profile benchmark harness for Gameplay V2 (Stage D1 / F).
##
## Runs curated builds + baseline builds + supporter-assisted pairs in the REAL live Godot
## combat engine (sandbox mode, deterministic seed) across all 6 enemy camp profiles + Boss,
## measuring real DPS, overkill %, kills, leaks, CC seconds, mana income, and DPS per 100 mana.
##
## Usage:
##   godot --headless --path . --script res://tools/build_bench.gd -- \
##     [--water | --water-grafts | --water-fronts] \
##     [--json tests/artifacts/build_bench/results.json] \
##     [--md docs/gameplay_v2/BUILD_BENCHMARK_RESULTS.md]

const Bodies := preload("res://scripts/bodies.gd")

var json_out := "tests/artifacts/build_bench/results.json"
var md_out := "docs/gameplay_v2/BUILD_BENCHMARK_RESULTS.md"
var water_only := false
var water_fronts := false
var water_grafts := false
var candidates_path := ""

const PROFILES := {
	"swarm":       {"kinds": ["normal", "fast", "normal", "fast"], "interval": 0.45, "hp": 55.0, "duration": 15.0},
	"raiders":     {"kinds": ["fast", "fast", "mage"], "interval": 0.55, "hp": 60.0, "duration": 15.0},
	"armored":     {"kinds": ["brute", "normal", "brute"], "interval": 0.85, "hp": 75.0, "duration": 16.0},
	"distributed": {"kinds": ["normal", "fast", "brute", "mage"], "interval": 0.65, "hp": 65.0, "duration": 15.0},
	"shielded":    {"kinds": ["shielded", "normal", "shielded"], "interval": 0.75, "hp": 65.0, "duration": 16.0},
	"healers":     {"kinds": ["support", "brute", "normal", "support"], "interval": 0.75, "hp": 70.0, "duration": 16.0},
	"boss":        {"kinds": ["boss"], "interval": 4.0, "hp": 80.0, "duration": 15.0},
}

const BENCH_BUILDS := [
	{"id": "bare_fire3",      "label": "Bare Fire G3",            "towers": [{"recipe": "fire3", "body": "hunter", "grade": 1}]},
	{"id": "bare_electric3",  "label": "Bare Electric G3",        "towers": [{"recipe": "electric3", "body": "hunter", "grade": 1}]},
	{"id": "bare_water3",     "label": "Bare Water G3 (current)", "towers": [{"recipe": "water3", "body": "hunter", "grade": 1}]},
	{"id": "cinder_blight",   "label": "Cinder Blight (Curated)", "towers": [{"recipe": "fire2{burn:[poison1:poison_tick]}", "body": "hunter", "grade": 1}]},
	{"id": "frost_arc",       "label": "Frost Arc (Curated)",     "towers": [{"recipe": "electric2{chain:[ice2:chill]}", "body": "hunter", "grade": 1}]},
	{"id": "gale_hemorrhage", "label": "Gale Hemorrhage (Curated)","towers": [{"recipe": "wind2{confluence:[blood1:bleed]}", "body": "hunter", "grade": 1}]},
	{"id": "shatter_beam",    "label": "Shatter Beam (Curated)",  "towers": [{"recipe": "light3{pierce:[stone2:armor_shred]}", "body": "hunter", "grade": 1}]},
	{"id": "tidal_conduit",   "label": "Tidal Conduit (Curated)", "towers": [{"recipe": "water2{wet:[electric2:chain]}", "body": "hunter", "grade": 1}]},
	{"id": "tithe_volley",    "label": "Tithe Volley (Economy)",  "towers": [{"recipe": "electric2{chain:[mana1:mana_siphon]}", "body": "hunter", "grade": 1}]},
	{"id": "venom_pyre",      "label": "Venom Pyre (Curated)",    "towers": [{"recipe": "poison2{toxic_stack:[fire2:burn]}", "body": "hunter", "grade": 1}]},
	{"id": "sup_frost_pair",  "label": "Fire G2 + Pulse Sup(Ice G2)", "towers": [
		{"recipe": "fire2", "body": "hunter", "grade": 1},
		{"recipe": "ice2", "body": "support_pulse", "grade": 1},
	]},
]

const WATER_BUILDS := [
	{"id": "bare_water4", "label": "Bare Water G4", "towers": [{"recipe": "water4", "body": "hunter", "grade": 1}]},
	{"id": "bare_water5", "label": "Bare Water G5", "towers": [{"recipe": "water5", "body": "hunter", "grade": 1}]},
]
# Legacy strings exercise exactly the same item trees on either side of migration.
const WATER_FRONTS := {"towers": [
	{"recipe": "water5", "body": "hunter", "grade": 1},
	{"recipe": "electric3{electric_hit:[water5:wave]}", "body": "hunter", "grade": 1},
	{"recipe": "water4", "body": "hunter", "grade": 1},
	{"recipe": "ice3{ice_hit:[water4:backflow{backflow:[wind2:confluence{confluence:[blood1:bleed]}]}]}", "body": "hunter", "grade": 1},
	{"recipe": "water3", "body": "hunter", "grade": 1},
	{"recipe": "wind3{wind_hit:[water5:push]}", "body": "hunter", "grade": 1},
]}
const DENSE_WATER := {"kinds": ["brute", "normal", "brute", "support"], "interval": 0.2, "hp": 180.0, "duration": 20.0, "dt": 1.0 / 60.0}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	water_only = "--water" in a
	water_fronts = "--water-fronts" in a
	water_grafts = "--water-grafts" in a
	if water_only or water_grafts or water_fronts:
		json_out = "tests/artifacts/build_bench/water.json"
		md_out = "tests/artifacts/build_bench/water.md"
	for i in a.size():
		if i + 1 >= a.size():
			continue
		match a[i]:
			"--json": json_out = a[i + 1]
			"--md": md_out = a[i + 1]
			"--candidates": candidates_path = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var GameScript = load("res://scripts/game.gd")
	GameScript.new_runs_roads = false
	GameScript.new_runs_layout_v2 = false
	GameScript.new_runs_layout_v3 = false
	GameScript.new_runs_layout_v4 = false
	GameScript.new_runs_all_unlocked = true
	GameScript.new_runs_supporters = true
	Bodies.instant = true

	if water_fronts or water_grafts:
		var report := {}
		if water_fronts:
			GameScript.new_runs_roads = true
			GameScript.new_runs_layout_v4 = true
			for repeat in 3:
				var config := DENSE_WATER.merged({"duration": 40.0}, true)
				report.get_or_add("fronts", []).append(await _run_case(WATER_FRONTS, "fronts", config))
		else:
			var roles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bench/water_roles.json"))
			for id: String in roles:
				var towers: Array = []
				for recipe: String in roles[id]:
					var body := "support_pulse" if id.begins_with("support_") and towers.size() == 2 else "hunter"
					towers.append({"recipe": recipe, "body": body, "grade": 1})
				report[id] = {}
				for profile in ["boss", "dense"]:
					var config: Dictionary = DENSE_WATER if profile == "dense" else PROFILES.boss.merged({"spawn_limit": 1})
					report[id][profile] = await _run_case({"towers": towers}, profile, config)
		DirAccess.make_dir_recursive_absolute(json_out.get_base_dir())
		var output_file := FileAccess.open(json_out, FileAccess.WRITE)
		if output_file == null:
			quit(1)
			return
		output_file.store_string(JSON.stringify(report, "  "))
		print("WATER_BENCH_DONE ", json_out)
		quit(0)
		return

	var results: Array[Dictionary] = []
	var builds: Array = BENCH_BUILDS
	if candidates_path != "":
		var raw = JSON.parse_string(FileAccess.get_file_as_string(candidates_path))
		if raw is Array:
			builds = raw
	elif water_only:
		builds = BENCH_BUILDS.filter(func(b): return b.id in ["bare_water3", "tidal_conduit"]) + WATER_BUILDS
	for b in builds:
		var prof_rows := {}
		var mana_cost := 0.0
		var dps_sum := 0.0
		var eff_sum := 0.0
		var kills_sum := 0
		var mana_inc_sum := 0.0
		for pid in PROFILES.keys():
			var row := await _run_case(b, str(pid), PROFILES[pid])
			prof_rows[pid] = row
			mana_cost = float(row.mana_cost)
			dps_sum += float(row.real_dps)
			eff_sum += float(row.dps_per_100m)
			kills_sum += int(row.kills)
			mana_inc_sum += float(row.mana_income)
		var n := float(PROFILES.size())
		results.append({
			"id": str(b.id),
			"label": str(b.label),
			"mana_cost": mana_cost,
			"mean_real_dps": snappedf(dps_sum / n, 0.1),
			"mean_dps_per_100m": snappedf(eff_sum / n, 0.2),
			"total_kills": kills_sum,
			"mean_mana_income": snappedf(mana_inc_sum / n, 0.1),
			"profiles": prof_rows,
		})
		print("BUILD_BENCH %-16s cost=%4.0f mean_dps=%5.1f eff/100m=%5.1f kills=%3d mana_inc=%5.1f" % [
			str(b.id), mana_cost, dps_sum / n, eff_sum / n, kills_sum, mana_inc_sum / n
		])

	var output := {"builds": results}
	if water_only:
		output["dense_water5"] = await _run_case(WATER_BUILDS[1], "dense", DENSE_WATER)
	DirAccess.make_dir_recursive_absolute(json_out.get_base_dir())
	var jf := FileAccess.open(json_out, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(output, "  "))
		jf.close()

	_write_markdown(results)
	print("BUILD_BENCH_DONE builds=%d profiles=%d" % [results.size(), PROFILES.size()])
	quit(0)


func _run_case(build: Dictionary, pid: String, cfg: Dictionary) -> Dictionary:
	seed(3)
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.set_physics_process(false)
	current_scene = scene
	await process_frame
	var g = scene
	g.sandbox = true
	g.mana = 1e9
	g.stones = 100000
	g.castle_hp = 99999
	g.castle_max = 99999
	g.paused = false

	# Reveal classic map fully so towers engage immediately
	if g.world_rt != null:
		var r: Rect2i = g.world_rt.rect()
		var cells: Array[Vector2i] = []
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if g.world_rt.vis.explore(Vector2i(x, y)):
					cells.append(Vector2i(x, y))
		if not cells.is_empty():
			g.world_rt._on_revealed(cells)

	# Find two clean buildable cells near mid-path (tile 6.0)
	var mid_pt: Vector3 = g.path_point(6.0)
	var mid_cell := Vector2i(roundi(mid_pt.x * 0.5), roundi(-mid_pt.z * 0.5))
	var bcells: Array = g.wb.buildable.keys()
	bcells.sort_custom(func(a, b): return (a - mid_cell).length_squared() < (b - mid_cell).length_squared())

	var fronts := {}
	if pid == "fronts":
		for camp in g.camps.camps:
			fronts.get_or_add(int(camp.road), camp)
		assert(fronts.size() == 3)
		g.wave_state = "travel"
	var mana_cost := 0.0
	var idx := 0
	for tspec in build.towers:
		if not fronts.is_empty():
			var camp: Dictionary = fronts.values()[idx >> 1]
			var point: Vector3 = g.path_point(4.0, g.camps.spawn_curve(int(camp.id)))
			var near_cell := Vector2i(roundi(point.x * 0.5), roundi(-point.z * 0.5))
			bcells.sort_custom(func(a, b): return (a - near_cell).length_squared() < (b - near_cell).length_squared())
		var cell: Vector2i = bcells.pop_front()
		idx += 1
		var t = g.place_tower(cell, 0)
		t.configure_body(str(tspec.body), int(tspec.grade))
		var node: Dictionary = g.rl.parse(str(tspec.recipe))
		t.set_rune(node)
		var kc: Dictionary = g.rl.cost(node)
		mana_cost += float(kc.get("total_mana", 40.0))

	g.damage_ledger.start_wave(1)
	var kinds: Array = cfg.kinds
	var interval: float = float(cfg.interval)
	var hp_base: float = float(cfg.hp)
	var duration: float = float(cfg.duration)
	var dt := float(cfg.get("dt", 0.05))
	var dense := pid in ["dense", "fronts"]
	var time_epsilon := 1e-9 if dense else 0.0
	var combat_us := 0
	var frames := 0
	var peak_enemies := 0
	var t_elapsed := 0.0
	var next_spawn := 0.0
	var spawn_i := 0
	var spawned := 0
	var spawn_limit := int(cfg.get("spawn_limit", 2 if pid == "boss" else 1000000))
	var leaks := 0

	while t_elapsed < duration - time_epsilon:
		if t_elapsed + time_epsilon >= next_spawn and spawned < spawn_limit:
			var k := str(kinds[spawn_i % kinds.size()])
			spawn_i += 1
			next_spawn += interval
			var camp_id := -1 if fronts.is_empty() else int(fronts.values()[spawned % fronts.size()].id)
			g._spawn(k, 0.0, 99, camp_id)
			var e = g.enemies.back()
			if e != null:
				e.max_hp = hp_base * float(e.DEFAULT_TYPES[k].hp)
				e.hp = e.max_hp
				if float(e.max_shield) > 0.0:
					e.max_shield = hp_base * float(e.DEFAULT_TYPES[k].get("shield", 0.0))
					e.shield = e.max_shield
			spawned += 1
		var leaks_before: int = int(g.combat.stats.get("leak", 0))
		if dense:
			peak_enemies = maxi(peak_enemies, g.enemies.size())
		var started := Time.get_ticks_usec() if dense else 0
		g._sim_step(dt)
		g._cleanup_dead()
		if dense:
			combat_us += Time.get_ticks_usec() - started
			frames += 1
		leaks += maxi(0, int(g.combat.stats.get("leak", 0)) - leaks_before)
		t_elapsed += dt

	var total_real := 0.0
	var total_overkill := 0.0
	var total_kills := 0
	var total_cc_s := 0.0
	for row in g.damage_ledger.wave.values():
		total_real += float(row.get("real", 0.0))
		total_overkill += float(row.get("overkill", 0.0))
		total_kills += int(row.get("kills", 0))
		for cdata in row.get("cc", {}).values():
			total_cc_s += float(cdata.get("seconds", 0.0))
	var mana_inc: float = float(g.economy.total_rune_income)
	var real_dps: float = total_real / maxf(1.0, duration)
	var overkill_pct: float = (total_overkill / maxf(1.0, total_real + total_overkill)) * 100.0
	var eff_100m: float = (real_dps / maxf(10.0, mana_cost)) * 100.0
	var decompressions := int(g.combat.stats.get("water.decompression", 0))
	var hits := int(g.combat.stats.get("body.hit", 0))
	var head_reads := int(g.combat.stats.get("water.head_amp", 0))
	var head_spread := int(g.combat.stats.get("water.pressure_wave_spread", 0))
	var first_tid := int(g.towers[0].tid)
	var first_real := float(g.damage_ledger.wave.get(first_tid, {}).get("real", 0.0))

	root.remove_child(scene)
	scene.free()
	await process_frame

	var result := {
		"profile": pid,
		"mana_cost": snappedf(mana_cost, 0.1),
		"real_dps": snappedf(real_dps, 0.1),
		"attacker_dps": snappedf(first_real / duration, 0.1),
		"head_reads": head_reads, "decompressions": decompressions, "head_spread": head_spread,
		"overkill_pct": snappedf(overkill_pct, 0.1),
		"dps_per_100m": snappedf(eff_100m, 0.2),
		"kills": total_kills,
		"leaks": leaks,
		"cc_seconds": snappedf(total_cc_s, 0.1),
		"mana_income": snappedf(mana_inc, 0.1),
	}
	if dense:
		result.merge({"spawned": spawned, "peak_enemies": peak_enemies, "sim_s": duration,
			"frames": frames, "combat_ms_per_frame": float(combat_us) / (1000.0 * frames),
			"direct_hits": hits, "combat_ms_per_500_hits": float(combat_us) * 0.5 / maxi(1, hits),
			"decompressions_per_s": decompressions / duration})
	return result


func _write_markdown(results: Array[Dictionary]) -> void:
	var lines: PackedStringArray = [
		"# Gameplay V2 — Equal-Cost Build & Enemy-Profile Benchmark (`BUILD_BENCHMARK_RESULTS.md`)",
		"",
		"Status: `[Measured — Live Godot Combat Engine Sandbox]`",
		"Generated by `tools/build_bench.gd` across 7 isolated enemy profiles (`swarm`, `raiders`, `armored`, `distributed`, `shielded`, `healers`, `boss`).",
		"",
		"## Summary Table (Mean Across All 7 Profiles)",
		"",
		"| Build | Mana Cost | Mean Real DPS | DPS / 100 Mana | Total Kills | Mean Mana Income |",
		"|---|---:|---:|---:|---:|---:|",
	]
	for r in results:
		lines.append("| %s | %.0f | %.1f | %.2f | %d | %.1f |" % [
			str(r.label), float(r.mana_cost), float(r.mean_real_dps), float(r.mean_dps_per_100m), int(r.total_kills), float(r.mean_mana_income)
		])
	lines.append("")
	lines.append("## Per-Profile Real DPS Breakdown")
	lines.append("")
	lines.append("| Build | Swarm | Raiders | Armored | Distributed | Shielded | Healers | Boss |")
	lines.append("|---|---:|---:|---:|---:|---:|---:|---:|")
	for r in results:
		var p: Dictionary = r.profiles
		lines.append("| %s | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f |" % [
			str(r.label),
			float(p.swarm.real_dps), float(p.raiders.real_dps), float(p.armored.real_dps),
			float(p.distributed.real_dps), float(p.shielded.real_dps), float(p.healers.real_dps), float(p.boss.real_dps)
		])
	var mf := FileAccess.open(md_out, FileAccess.WRITE)
	if mf != null:
		mf.store_string("\n".join(lines) + "\n")
		mf.close()
