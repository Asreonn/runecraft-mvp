extends SceneTree
## Rune Kit vNext balance simulations (prompt §B/§E): equal-investment builds × enemy archetypes and real campaign
## waves, run on the REAL game (classic map, sandbox castle) with reproducible seeds. Reports DPS, real damage,
## damage per target, control uptime, kills/leaks, rune mana income, mana stones and simulation frame cost.
##   godot --headless --path . --script res://tools/vnext/balance_sims.gd -- --out tests/artifacts/vnext/balance.json [--quick] [--only "a,b"] [--no-economy] [--builds extra.json]
## The markdown report is written by tools/vnext/balance_report.py from that JSON.

const V := preload("res://scripts/dev/vnext_validation.gd")

## [label, recipe] grouped by investment tier; every tier is compared within itself.
const BUILDS := [
	# tier A ≈ G3 investment
	["fire3", "fire3"], ["ice3", "ice3"], ["electric3", "electric3"], ["poison3", "poison3"], ["stone3", "stone3"],
	["meteor3", "meteor3"], ["volcano3", "volcano3"],
	["burn+toxic", "fire2{burn:[poison2:toxic_stack]}"], ["burn+contagion", "fire2{burn:[poison2:poison_tick]}"],
	["chain+frags", "electric2{chain:[meteor3:meteor_fragments]}"], ["burn+shower", "fire2{burn:[meteor2:meteor_area]}"],
	# tier B ≈ G4/G5 investment
	["fire5", "fire5"], ["electric5", "electric5"], ["poison5", "poison5"], ["golem5", "golem5"], ["hive5", "hive5"],
	["light5", "light5"], ["mana5", "mana5"],
	["burn+meteor shower", "fire3{burn:[meteor5:meteor_shower]}"], ["chain4+frags", "electric4{chain:[meteor3:meteor_fragments]}"],
	["deep volcano", "fire3{burn:[ice3:freeze{freeze:[electric3:chain{chain:[volcano3:lava_blob]}]}]}"],
	["burn stack+rupture", "fire4{burn:[poison4:toxic_stack{toxic_stack:[blood4:rupture]}]}"],
	["chain+volcano", "electric4{chain:[volcano3:lava_blob]}"], ["golem slam chain", "electric4{chain:[golem3:ground_slam,golem3:golem_punch]}"],
	["burn+intensity+contagion", "fire4{burn:[blood4:intensity,poison4:contagion]}"], ["mana chain", "mana4{mana_siphon:[mana2:harvest,mana4:mana_echo]}"],
]

## name -> [enemy kind, count, hp, armor, speed_mult, control_resist, heal]
const SCENARIOS := {
	"single_boss": ["boss", 1, 6000.0, 0.25, 1.0, 0.3, false],
	"three": ["normal", 3, 900.0, 0.1, 1.0, 0.0, false],
	"ten": ["normal", 10, 500.0, 0.1, 1.0, 0.0, false],
	"crowd25": ["normal", 25, 300.0, 0.1, 1.0, 0.0, false],
	"armored": ["brute", 8, 900.0, 0.45, 0.8, 0.2, false],
	"fast": ["fast", 12, 300.0, 0.05, 1.6, 0.0, false],
	"healers": ["support", 4, 600.0, 0.1, 1.0, 0.0, true],
	"control_resist": ["brute", 8, 800.0, 0.2, 1.0, 0.6, false],
	"wave_m1_w6": ["campaign", 1, 6, 0, 0, 0, false],
	"wave_m3_w12": ["campaign", 3, 12, 0, 0, 0, false],
}

const TOWER_S := 12.0

var game
var out_path := "res://tests/artifacts/vnext/balance.json"
var quick := false
var economy_only := false
var only: Array = []          # --only "label1,label2": run just these builds (tier labels keep their BUILDS index).
                              # Since VN3-8 every sim restores the world state (`_clear`), so a subset row equals the
                              # same row of the full run (checked by tools/vnext/determinism_check.sh).
var no_economy := false       # --no-economy: skip the economy arms
var extra: Array = []         # --builds FILE.json: [[label, recipe, "A"|"B"], ...] appended after BUILDS
## VN3-8 body mode (`--bodies RECIPE`): every tower body × G1/G3/G5 carrying the same rune, plus same-type (spam) vs
## mixed trios, over BODY_SCENARIOS; `cost` = the body's stone price (scripts/quality.gd price_single). Report:
## python3 tools/vn3/body_balance.py OUT.json
var body_recipe := ""
const BODY_GRADES := [1, 3, 5]
const BODY_SCENARIOS := ["single_boss", "ten", "crowd25", "armored", "fast", "wave_m3_w12"]
## [label, [[body, grade], ...]]: three G3 towers of one body vs three different bodies (damage + support bodies)
const TRIOS := [
	["spam hunter", [["hunter", 3], ["hunter", 3], ["hunter", 3]]],
	["spam sentinel", [["sentinel", 3], ["sentinel", 3], ["sentinel", 3]]],
	["spam ricochet", [["ricochet", 3], ["ricochet", 3], ["ricochet", 3]]],
	["mixed hunter+marker+resonance", [["hunter", 3], ["marker", 3], ["resonance", 3]]],
	["mixed sentinel+marker+disruptor", [["sentinel", 3], ["marker", 3], ["disruptor", 3]]],
	["mixed hunter+ricochet+prism", [["hunter", 3], ["ricochet", 3], ["prism", 3]]],
	["mixed sentinel+current+executioner", [["sentinel", 3], ["current", 3], ["executioner", 3]]],
]
## VN3-8 (2026-11-20) determinism: every sim starts from the same world state. Root cause of the VN2 "subset ≠ full run"
## drift: the campaign scenarios set game.wave / campaign.run.map_index (wave_m3_w12 → 12 / 3) and nothing restored
## them, so every later build's synthetic scenarios spawned wave-12 / map-3 enemies (speed, speed cap and shield scale
## with wave and map; the scenario only overrides hp/armor/control resist and multiplies speed). A one-build subset ran
## at wave 0 / map 1. `_clear` now restores these, the whole campaign.run, a fresh lane admission (enemy_lanes.gd
## serials / rank memberships decided which lane a new enemy took), drops in-flight bolts/meteors (their callbacks
## landed in the next sim), zeroes the enemy-aura refresh phase and the other carried clocks.
var base_wave := 0
var base_map := 1
var base_run: Dictionary = {}  # campaign.run at start (the campaign scenarios write seed / map_index into it)
var fingerprint := false      # --state: add the start-of-sim state fingerprint to each row (determinism diagnostics)
var legacy_carry := false     # --legacy-carry: the pre-VN3-8 behaviour (no restore), only to reproduce the old drift


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out_path = a[i + 1]
		if a[i] == "--quick": quick = true
		if a[i] == "--legacy-carry": legacy_carry = true
		if a[i] == "--state": fingerprint = true
		if a[i] == "--bodies" and i + 1 < a.size(): body_recipe = a[i + 1]
		if a[i] == "--economy": economy_only = true
		if a[i] == "--only" and i + 1 < a.size(): only = Array(a[i + 1].split(","))
		if a[i] == "--no-economy": no_economy = true
		if a[i] == "--builds" and i + 1 < a.size():
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(a[i + 1]))
			if parsed is Array: extra = parsed
			else: push_error("--builds: %s is not a JSON array" % a[i + 1])
	_run.call_deferred()


func _run() -> void:
	seed(11)
	var packed: PackedScene = load("res://main.tscn")
	var scene := packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	game.sandbox = true
	game.paused = false
	game.speed = 1.0
	game.countdown = 1e9
	game.settings["numbers"] = false
	base_wave = int(game.wave)
	base_map = int(game.campaign.run.map_index)
	base_run = game.campaign.run.duplicate(true)
	# towers only shoot visible cells: lift the fog along the whole route once (summons ignore fog)
	var tiles: float = game.wb.curve.get_baked_length() * 0.5
	var s := 0.0
	while s <= tiles:
		V.reveal(game, game.wb.world_to_cell(game.path_point(s)), 6.0)
		s += 1.0
	var rows: Array = []
	if body_recipe != "":
		rows = await _bodies()
		var bf := FileAccess.open(out_path, FileAccess.WRITE)
		bf.store_string(JSON.stringify({"date": Time.get_datetime_string_from_system(), "mode": "bodies", "recipe": body_recipe, "sims": rows.size(), "rows": rows}, "\t"))
		bf.close()
		print("BALANCE_SIMS %d written to %s" % [rows.size(), out_path])
		quit(0)
		return
	var builds: Array = [] if economy_only else (BUILDS.slice(0, 4) if quick else BUILDS.duplicate())
	if not economy_only: builds.append_array(extra)
	var scenarios: Array = ["single_boss", "ten", "wave_m3_w12"] if quick else SCENARIOS.keys()
	for bi in builds.size():
		var b: Array = builds[bi]
		if not only.is_empty() and not only.has(str(b[0])):
			continue
		var cost: Dictionary = game.rl.cost(str(b[1]))
		for sc in scenarios:
			rows.append(await _sim(str(b[0]), str(b[1]), int(cost.total_mana), sc))
			var tier := (str(b[2]) if b.size() > 2 else ("A" if bi < 11 else "B"))
			rows.back()["tier"] = "A (≈G3)" if tier == "A" else "B (≈G4-G5)"
			rows.back()["crafted"] = str(b[1]).contains("{")
			print("SIM %s | %s | dps %.1f kills %d leaks %d frame %.2f ms" % [b[0], sc, rows.back().real_dps, rows.back().kills, rows.back().leaks, rows.back().frame_ms])
	if not no_economy:
		rows.append_array(await _economy())
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"date": Time.get_datetime_string_from_system(), "sims": rows.size(), "rows": rows}, "\t"))
	f.close()
	print("BALANCE_SIMS %d written to %s" % [rows.size(), out_path])
	quit(0)


func _clear() -> void:
	V.reset(game)
	if legacy_carry: return
	game.wave = base_wave
	game.campaign.run = base_run.duplicate(true)
	game.campaign.run.map_index = base_map
	# The lane admission keeps serials and rank/bucket memberships of every enemy ever admitted: a fresh one, so an
	# enemy's lane does not depend on how many enemies earlier sims spawned (second VN3-8 carry-over).
	game.lanes = preload("res://scripts/enemy_lanes.gd").new(game)
	# in-flight bolts / meteors carry their gameplay callbacks in vfx movers: drop them undelivered (third carry-over:
	# meteor3's last meteors landed as fragments in the next build's first sim)
	game.vfx.drop_movers()
	# the enemy-aura refresh runs every 0.20 s of an accumulator that was never reset: its phase decided which step
	# the auras updated on (fourth carry-over); the income buckets are timed too
	game.aura_timer = 0.0
	# enemy.gd picks a sidestep / overtaking side by `eid % 2`: earlier sims shifted the id counter, so the same enemy
	# stepped to the other side (fifth carry-over). Tower ids keep counting: tower-keyed combat memories stay unique.
	game.next_eid = 0
	game.economy._bucket.clear()
	game.economy._global_bucket = {"t": -1.0, "amt": 0.0}
	game.now = 0.0
	game.threat_focus = {}
	game.combat.castle_ward = {"until": -1.0, "pct": 0.0}
	for t in game.towers.duplicate():
		t.cleanup()
		game.wb.release_cell(t.cell)
		game.towers.erase(t)
		t.free()
	game.towers.clear()


func _place(recipe: String) -> void:
	# one tower beside the middle of the route, inside range of the walking enemies
	# (the real map's route is long: the tower stands TOWER_S tiles after the entry so every scenario reaches it)
	var target: Vector3 = game.path_point(TOWER_S)
	var best = null
	var bd := 1e9
	for c in game.wb.buildable.keys():
		if game.tower_at_cell(c) != null: continue
		var d: float = (game.cell_world(c) - target).length()
		if d < bd: bd = d; best = c
	var t = game.place_tower(best, 0)
	V.reveal(game, best, 8.0)
	t.configure("sharpshooter", "common", {})
	t.set_rune(game.rl.parse(recipe))


## Body mode: the towers of `body_set` ([[body, grade], ...]) on the buildable cells nearest the TOWER_S route point,
## each carrying `recipe`.
func _place_bodies(recipe: String, body_set: Array) -> void:
	var target: Vector3 = game.path_point(TOWER_S)
	var cells: Array = game.wb.buildable.keys().filter(func(c): return game.tower_at_cell(c) == null)
	cells.sort_custom(func(p, q): return (game.cell_world(p) - target).length() < (game.cell_world(q) - target).length())
	for i in body_set.size():
		var t = game.place_tower(cells[i], 0)
		V.reveal(game, cells[i], 8.0)
		t.configure_body(str(body_set[i][0]), int(body_set[i][1]))
		t.set_rune(game.rl.parse(recipe))


func _body_cost(body_set: Array) -> int:
	var Bodies := preload("res://scripts/bodies.gd")
	var total := 0
	for b in body_set:
		total += preload("res://scripts/quality.gd").price_single("tower", int(b[1]) - 1, Bodies.rarity(str(b[0])))
	return total


func _bodies() -> Array:
	var out: Array = []
	var ids: Array = preload("res://scripts/bodies.gd").data().bodies.keys()
	var jobs: Array = []
	for id in ids:
		for g in BODY_GRADES:
			jobs.append(["body/%s/G%d" % [id, g], [[id, g]], "single"])
	for tr in TRIOS:
		jobs.append([tr[0], tr[1], "trio"])
	for j in jobs:
		for sc in BODY_SCENARIOS:
			var r: Dictionary = await _sim(str(j[0]), body_recipe, _body_cost(j[1]), sc, j[1])
			r["kind"] = j[2]
			r["bodies"] = j[1]
			out.append(r)
			print("SIM %s | %s | dps %.1f kills %d leaks %d" % [j[0], sc, r.real_dps, r.kills, r.leaks])
	return out


func _spawn(sc: Array) -> void:
	if str(sc[0]) == "campaign":
		var lab = load("res://scripts/dev/wave_lab.gd").new(game)
		var src: Dictionary = lab.resolve(int(sc[1]), (int(sc[2]) - 1) / 5 + 1, (int(sc[2]) - 1) % 5 + 1, 1234)
		game.wave = int(src.wave)
		game.campaign.run.map_index = int(src.map)
		game.campaign.run.seed = 1234
		var s := 0.0
		for k in src.kinds_order:
			game._spawn(str(k), s)
			s += 0.35
		return
	for i in int(sc[1]):
		game._spawn(str(sc[0]), 0.4 * i)
		var e = game.enemies.back()
		e.max_hp = float(sc[2]); e.hp = e.max_hp
		e.armor = float(sc[3])
		e.base_speed *= float(sc[4])
		e.control_resist = float(sc[5])


## Sizes of every Dictionary/Array member of the simulation objects (determinism diagnostics, `--state`).
func _fingerprint() -> Dictionary:
	var out := {}
	for pair in [["game", game], ["combat", game.combat], ["minis", game.combat.minis], ["economy", game.economy], ["lanes", game.lanes], ["vfx", game.vfx], ["campaign", game.campaign]]:
		var o: Object = pair[1]
		for p in o.get_property_list():
			if not (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
			var v = o.get(p.name)
			if v is Dictionary or v is Array: out["%s.%s" % [pair[0], p.name]] = v.size()
			elif v is int or v is float: out["%s.%s" % [pair[0], p.name]] = v
	return out


func _sim(label: String, recipe: String, cost: int, sc_name: String, body_set: Array = []) -> Dictionary:
	_clear()
	var state: Dictionary = _fingerprint() if fingerprint else {}
	game.now = 0.0
	if body_set.is_empty():
		_place(recipe)
	else:
		_place_bodies(recipe, body_set)
	var sc: Array = SCENARIOS[sc_name]
	_spawn(sc)
	var n0: int = game.enemies.size()
	var hp0 := 0.0
	for e in game.enemies: hp0 += e.max_hp
	var cb = game.combat
	var real0: float = cb.damage_real
	var income0: float = game.economy.total_rune_income
	var stones0: int = game.stones
	var control := 0.0
	var dt := 1.0 / 30.0
	var t0 := Time.get_ticks_usec()
	var steps := 0
	var duration := 40.0
	# DPS is measured over the ENGAGEMENT: from the first enemy inside the tower's range until every enemy is dead,
	# leaked or has walked past the range (+2 tiles for lingering fields/units), capped at 40 s.
	var tower = game.towers[0]
	var engaged_at := -1.0
	var past: float = TOWER_S + tower.range_tiles() + 2.0
	while game.now < duration and not game.enemies.is_empty():
		game._process(dt)
		game.vfx._process(dt)
		steps += 1
		if engaged_at < 0.0 and not tower.in_range().is_empty():
			engaged_at = game.now
		var all_past := true
		for e in game.enemies:
			if e.alive and (game.now < e.frozen_until or game.now < e.stun_until):
				control += dt
			if e.alive and float(e.s) <= past:
				all_past = false
		if all_past:
			break
	var engaged: float = game.now - maxf(0.0, engaged_at) if engaged_at >= 0.0 else 0.0
	var wall_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	# "leaks" = enemies that got past this tower alive (the castle is far away on the real map)
	var leaks: int = int(cb.stats.get("leak", 0)) + game.enemies.filter(func(e): return e.alive and float(e.s) > TOWER_S).size()
	var kills := int(cb.stats.get("kill", 0))
	var real: float = cb.damage_real - real0
	return {"build": label, "recipe": recipe, "cost": cost, "scenario": sc_name, "enemies": n0, "hp_total": hp0,
		"time": game.now, "engaged_s": engaged, "real_damage": real, "real_dps": real / maxf(0.5, engaged), "per_target": real / maxf(1, n0),
		"kills": kills, "leaks": leaks, "control_s": control, "rune_mana": game.economy.total_rune_income - income0,
		"stones": game.stones - stones0, "frame_ms": wall_ms / maxf(1, steps), "units": int(cb.stats.get("unit.spawn.volcano", 0) + cb.stats.get("unit.spawn.golem", 0) + cb.stats.get("unit.spawn.hive", 0)),
		"meteors": int(cb.stats.get("meteor.graft.scheduled", 0)), "fragments": int(cb.stats.get("fragment", 0)),
		"lineage_blocked": int(cb.stats.get("lineage.blocked", 0)), "state": state}


## Mana rune economy check: the same 6 campaign waves with a damage tower, with and without a Mana tower beside it.
func _economy() -> Array:
	var out: Array = []
	for arm in [["no_mana", ["fire4", "electric4"]], ["mana", ["fire4", "mana4"]], ["mana5", ["fire4", "mana5"]]]:
		_clear()
		game.now = 0.0
		for r in arm[1]:
			_place(str(r))
		var mana0: float = game.mana
		var income0: float = game.economy.total_rune_income
		var kills0: int = int(game.combat.stats.get("kill", 0))
		var gained_kill := 0.0
		for w in range(1, 7):
			_spawn(["campaign", 1, w])
			var guard := 0
			while not game.enemies.is_empty() and guard < 30 * 120:
				game._process(1.0 / 30.0)
				game.vfx._process(1.0 / 30.0)
				guard += 1
		var rune_income: float = game.economy.total_rune_income - income0
		var kills: int = int(game.combat.stats.get("kill", 0)) - kills0
		out.append({"build": "economy:" + str(arm[0]), "recipe": "+".join(arm[1]), "scenario": "campaign_m1_w1-6", "rune_mana": rune_income,
			"kills": kills, "kill_mana": kills * float(game.spec.economy.mana_per_kill), "real_damage": 0.0, "real_dps": 0.0, "cost": 0,
			"leaks": int(game.combat.stats.get("leak", 0)), "time": game.now})
	return out
