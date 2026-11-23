extends SceneTree
## VN3-2e (2026-11-20): early crafting measurement — can a player make a first graft in waves 1–5 of a real new run?
## Real main scene with the STARTING unlocks (fire/water/electric/ice, one graft layer; `--script` runs would otherwise
## open everything), layout v2, V2 merchants, real prices, fixed 50 ms steps at speed 1. Nothing is granted.
## Two headless players per seed:
##   builder  one tower per build phase while stones allow (max 3), a G1 rune in each; never grafts — only records
##            whether a graft WOULD be affordable (mana ≥ donor G1 price + graft fee) at each build phase.
##   grafter  same towers, and at the first build phase where it is affordable: unsocket tower 1, graft a G1 donor
##            of another family onto its `<family>_hit`, socket the result (the real craft-table API).
## Output: one JSON line per seed/player (`EARLY_CRAFT {...}`) and the summary file given with --out.
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data" flock work/locks/godot.lock timeout 1200 nice -n 10 godot --headless --path . \
##     --script res://tools/vn3/early_craft_probe.gd -- --seeds 8 --waves 5 --out docs/research/vn3_early_craft/probe.json

const FAMS := ["electric", "fire", "ice", "water"]

var seeds := 8
var waves := 5
var out := "docs/research/vn3_early_craft/probe.json"
var game
var results: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		match a[i]:
			"--seeds": seeds = int(a[i + 1])
			"--waves": waves = int(a[i + 1])
			"--out": out = a[i + 1]
	_run.call_deferred()


func _new_game(seed_v: int) -> Node:
	var G := load("res://scripts/game.gd")
	G.new_runs_all_unlocked = false
	G.new_runs_meta_rewards = false
	G.menu_new_run = true                 # never pick up a parked dev run
	G.replay_seed = seed_v                # the map seed of this run (args are parsed again in _ready)
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false)
	g.vfx.set_process(false)
	g.set_process_unhandled_input(false)
	g.speed = 1.0
	return g


func _last_rune_idx(rid: String) -> int:
	for i in range(game.inventory.size() - 1, -1, -1):
		var n = game.inventory[i]
		if n is Dictionary and str(n.get("rune", "")) == rid and n.get("grafts", {}).is_empty(): return i
	return -1


func _cells() -> Array:
	var castle: Vector2i = game.map.castle
	var cells: Array = game.wb.buildable.keys().filter(func(c): return game.tower_at_cell(c) == null)
	cells.sort_custom(func(p, q): return (p - castle).length_squared() < (q - castle).length_squared())
	return cells


func _build_one(fam: String) -> bool:
	if game.towers.size() >= 3 or game.mana < game.rune_cost(fam): return false
	for c in _cells().slice(0, 40):
		if game.try_build(c):
			var t = game.tower_at_cell(c)
			if game.buy_rune(fam):
				game.socket(t, _last_rune_idx(fam))
			return true
	return false


func _graft_cost(host, donor_fam: String) -> int:
	return game.rune_cost(donor_fam) + roundi(game.rl.graft_fee(game.rl.node_size(host) + 1))


func _try_graft() -> Dictionary:
	if game.towers.is_empty() or game.towers[0].rune == null: return {}
	var t = game.towers[0]
	var host = t.rune
	if not host.grafts.is_empty(): return {}
	var hf := str(host.rune)
	var donor_fam: String = FAMS[(FAMS.find(hf) + 1) % FAMS.size()]
	if game.mana < _graft_cost(host, donor_fam): return {}
	var before: float = game.mana
	if not game.unsocket(t): return {"error": "unsocket"}
	var hi := -1
	for i in game.inventory.size():
		var n = game.inventory[i]
		if n is Dictionary and str(n.get("rune", "")) == hf and int(n.grade) == int(host.grade) and n.get("grafts", {}).is_empty(): hi = i
	if hi < 0 or not game.craft_set_base(hi): return {"error": "set_base"}
	if not game.buy_rune(donor_fam): return {"error": "buy_donor"}
	var ability := "%s_hit" % hf
	var ok_check: Array = game.graft_check(ability, game.inventory[_last_rune_idx(donor_fam)])
	if not ok_check[0]: return {"error": "graft_check", "why": str(ok_check[1])}
	if not game.craft_add(ability, _last_rune_idx(donor_fam)): return {"error": "craft_add"}
	if not game.do_craft(): return {"error": "do_craft"}
	if not game.socket_output(t): return {"error": "socket_output"}
	return {"recipe": game.recipe(t.rune), "mana_spent": roundi(before - game.mana)}


func _play(seed_v: int, player: String) -> Dictionary:
	game = _new_game(seed_v)
	await process_frame
	var r := {"seed": seed_v, "player": player, "start_mana": game.mana, "start_stones": game.stones,
		"unlocks_depth": int(game.unlocks.graft_depth_limit()) if game.unlocks != null else -1, "waves": [],
		"first_graft_wave": -1, "graft": {}}
	var fam_i := 0
	var seen := 0
	var frames := 0
	while game.wave_state != "lost" and game.wave <= waves:
		if game.wave_state == "build" and game.wave >= seen:
			seen = game.wave + 1
			while _build_one(FAMS[fam_i % FAMS.size()]): fam_i += 1
			var host = game.towers[0].rune if not game.towers.is_empty() else null
			var cost: int = _graft_cost(host, "ice" if host != null and str(host.rune) != "ice" else "fire") if host != null else -1
			var row := {"wave": game.wave + 1, "mana": roundi(game.mana), "stones": int(game.stones), "towers": game.towers.size(),
				"castle_hp": int(game.castle_hp), "graft_cost": cost, "graft_affordable": host != null and game.mana >= cost}
			if player == "grafter" and r.first_graft_wave < 0:
				var gr := _try_graft()
				if not gr.is_empty():
					r.graft = gr
					if not gr.has("error"): r.first_graft_wave = game.wave + 1
			r.waves.append(row)
			if game.wave >= waves: break
			game.start_wave()
		game._process(0.05)
		game.vfx._process(0.05)
		frames += 1
		if frames % 100 == 0: await process_frame
		if game.now > 6000.0: break
	r["lost"] = game.wave_state == "lost"
	r["end_wave"] = game.wave
	game.queue_free()
	await process_frame
	return r


func _run() -> void:
	for s in seeds:
		for player in ["builder", "grafter"]:
			var r := await _play(1000 + s, player)
			print("EARLY_CRAFT ", JSON.stringify(r))
			results.append(r)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(results, "\t"))
	f.close()
	print("EARLY_CRAFT_DONE ", results.size())
	quit(0)
