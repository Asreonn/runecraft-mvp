extends SceneTree
## Run v3 smoke (İP 12 helper): a scripted player plays a v3 run end to end through tools/player_session.gd —
## build, socket, start waves, answer every decision with its first option, read castle letters. Not a balance bot:
## it proves the v3 loop runs (maps, transitions, salvage, events, bazaar, champions) without script errors.
##   godot --headless --path . --audio-driver Dummy --script res://tests/v3_run_smoke.gd -- --seed 3 --waves 40
const Session = preload("res://tools/player_session.gd")
const Game = preload("res://scripts/game.gd")
const RunV3 = preload("res://scripts/run_v3.gd")
var s
var log_rows: Array = []
var seed_value := 3
var wave_cap := 40


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--seed" and i + 1 < a.size(): seed_value = int(a[i + 1])
		if a[i] == "--waves" and i + 1 < a.size(): wave_cap = int(a[i + 1])
	create_timer(900.0, true, false, true).timeout.connect(func():
		push_error("V3_SMOKE_TIMEOUT")
		_report("timeout")
		quit(2))
	_run.call_deferred()


func act(action: Dictionary) -> bool:
	var turn: Dictionary = await s.turn([action])
	return turn.results.size() == 1 and turn.results[0].ok


func _road_cells() -> Array:
	var net: Dictionary = s.game.map.get("road_net", {})
	return net.get("masks", {}).keys()


func _build_one() -> bool:
	var body := "hunter" if s.game.towers.size() % 2 == 0 else "sentinel"
	var arm: int = s.game.armory.find(null)
	if not await act({"type": "buy_tower", "body": body}): return false
	var road := _road_cells()
	var best := Vector2i(-1, -1)
	var best_score := -INF
	for cell: Vector2i in s.game.wb.buildable.keys():
		if not s.game.can_use_tower_body(arm, cell): continue
		var score := 0.0
		for rc in road:
			if Vector2(cell).distance_to(Vector2(rc)) <= 4.0: score += 1.0
		for tower in s.game.towers:
			score -= maxf(0.0, 3.0 - Vector2(cell).distance_to(Vector2(tower.cell))) * 2.0
		if score > best_score:
			best_score = score
			best = cell
	if best.x < 0: return false
	return await act({"type": "build", "armory": arm, "cell": [best.x, best.y]})


func _socket_empty() -> void:
	for i in s.game.towers.size():
		var t = s.game.towers[i]
		if t.rune is Dictionary and not t.rune.is_empty(): continue
		var rid := "fire" if i % 2 == 0 else "electric"
		var slot: int = s.game.inventory.find(null)
		if slot < 0 or s.game.mana < float(s.game.rune_cost(rid)): return
		if not await act({"type": "buy_rune", "rune": rid}): return
		await act({"type": "socket", "tower": i, "inventory": slot})


func _decisions() -> void:
	for step in 12:
		if s.game.structures.is_open():
			var view: Dictionary = s.game.structures.decision_view()
			if view.get("is_event", false):
				# castle letter: take the first card that is not disabled, else close
				var idx := -1
				for i in view.options.size():
					if not view.options[i].get("disabled", false): idx = i; break
				if idx >= 0: await act({"type": "choose", "index": idx})
				else: await act({"type": "cancel"})
			else:
				await act({"type": "choose", "index": 0})
			continue
		if not s.game.merchants.pending.is_empty():
			await act({"type": "open_pack"})
			await act({"type": "pick_pack", "indices": [0]})
			continue
		break


func _read_letters() -> void:
	if s.game.get("events") == null: return
	for id in s.game.events.pending():
		if s.game.structures.open_event(str(id)): await _decisions()


func _run() -> void:
	Game.new_runs_v3 = true
	s = Session.new(self)
	s.start(seed_value)
	var g = s.game
	if not RunV3.active(g):
		print("V3_SMOKE FAIL not a v3 run")
		quit(1)
		return
	var last_map := 0
	var waves := 0
	while waves < wave_cap:
		g = s.game
		if g.wave_state in ["lost", "run_won"]: break
		if int(g.campaign.run.map_index) != last_map:
			last_map = int(g.campaign.run.map_index)
			log_rows.append({"map": last_map, "tier": g.v3_tier(), "kind": str(RunV3.map_info(last_map).kind),
				"start_mana": roundi(g.mana), "start_stones": g.stones, "camps": g.camps.camps.size(), "waves": g.camps.last_wave(),
				"elements": (g.map.get("v3", {}).get("elements", []) as Array).map(func(e): return e.type),
				"gen_ms": roundi(g.campaign.generation_ms), "rebuild_ms": roundi(g.campaign.rebuild_ms), "terrain_ms": roundi(g.campaign.terrain_ms)})
		await _decisions()
		await _read_letters()
		var guard := 0
		while g.stones >= g.tower_cost() and g.towers.size() < 9 and guard < 6:
			guard += 1
			if not await _build_one(): break
		await _socket_empty()
		if not await act({"type": "start_wave"}):
			await _decisions()
			if not await act({"type": "start_wave"}): break
		waves += 1
		for spin in 40:
			var r: Dictionary = await s.turn([{"type": "wait", "seconds": 30.0}])
			await _decisions()
			if s.game.wave_state in ["build", "lost", "run_won", "travel"]: break
		log_rows.back()["last_wave"] = s.game.wave
		log_rows.back()["castle_hp"] = s.game.castle_hp
	_report(str(s.game.wave_state))
	quit(0 if s.game.wave_state == "run_won" or waves >= wave_cap else 1)


func _report(result: String) -> void:
	var g = s.game if s != null else null
	print("V3_SMOKE result=%s waves=%d" % [result, int(g.wave) if g != null else -1])
	for row in log_rows: print("V3_SMOKE_MAP ", JSON.stringify(row))
	if g != null:
		print("V3_SMOKE_FINAL ", JSON.stringify({"map": int(g.campaign.run.map_index), "artifacts": g.artifacts.ids(),
			"faith": RunV3.faith_store(g.account), "bestiary": RunV3.bestiary(g.account), "ledger": g.v3_state().get("ledger", [])}))
