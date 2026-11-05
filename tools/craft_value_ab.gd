extends "res://tools/sandbox.gd"
## Purchase/craft through the real game APIs; fixed-wallet wave test, no gameplay edits.
const STEP := 0.05
class CraftGame extends "res://scripts/game.gd":
	# Classic has one camp. Keep the controlled geometry for a multi-wave band
	# instead of rebuilding a new map after its native victory. Combat is native.
	func _next_map() -> void:
		pass
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("RUNE_BALANCE_MANIFEST")))
	out = OS.get_environment("RUNE_BALANCE_OUT")
	var result := {"metadata": manifest.metadata, "rows": []}
	result.metadata["complete"] = false
	result.metadata["spec_sha256"] = FileAccess.get_sha256("res://data/rune_mechanics_v1.json")
	result.metadata["probe_sha256"] = FileAccess.get_sha256("res://tools/craft_value_ab.gd")
	result.metadata["override"] = OS.get_environment("RUNECRAFT_BALANCE_OVERRIDE")
	for c in manifest.cases:
		seed(3)
		game = CraftGame.new()
		root.add_child(game)
		result.metadata["effective_spec_sha256"] = JSON.stringify(game.spec).sha256_text()
		result.metadata["effective_towers_sha256"] = JSON.stringify(Towers.data()).sha256_text()
		game.set_process(false); game.hud.set_process(false); game.vfx.set_process(false)
		game.speed = 1.0; game.sandbox = false
		game.combat.minis.combat = null
		game.combat = load("res://tools/balance_trace_combat.gd").new(game, game.spec)
		game.mana = float(c.mana_budget); game.stones = int(c.stone_budget)
		game.campaign.run.map_index = int(c.map_index)
		game.wave = int(c.wave) - 1; game.wave_state = "build"; game.countdown = 1e9
		game.combat.intent_measure = true
		var row: Dictionary = await _case(c)
		result.rows.append(row)
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(result, "  ")); f.close()
		game.combat.minis.combat = null
		root.remove_child(game); game.free()
		await process_frame
		if failed: quit(3); return
	result.metadata.complete = true
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  ")); f.close()
	quit()

func _empty() -> int:
	for i in game.inventory.size():
		if game.inventory[i] == null: return i
	return -1

func _ok(value: bool, action: String) -> bool:
	if not value:
		push_error("CRAFT_VALUE transaction failed: " + action)
		failed = true
	return value

func _plain(rid: String, grade: int) -> int:
	if grade == 1:
		var slot := _empty()
		if not _ok(slot >= 0 and game.buy_rune(rid), "buy " + rid): return -1
		return slot
	var a := _plain(rid, grade - 1)
	var b := _plain(rid, grade - 1)
	if a < 0 or b < 0 or not _ok(game.combine(a, b), "combine"): return -1
	return a

func _make(node: Dictionary) -> int:
	var slot := _plain(str(node.rune), int(node.grade))
	if slot < 0: return -1
	for ab in node.grafts:
		for child in node.grafts[ab]:
			var donor := _make(child)
			if donor < 0: return -1
			if not _ok(game.craft_set_base(slot), "set base"): return -1
			if not _ok(game.craft_add(str(ab), donor, str(child.get("pick", ""))), "graft choice"): return -1
			if not _ok(game.do_craft(), "craft"): return -1
			slot = -1
			for i in game.inventory.size():
				if game.inventory[i] != null and game.inventory[i] == game.store.last_crafted:
					slot = i; break
			if not _ok(slot >= 0, "find crafted inventory output"): return -1
	return slot

## Same arithmetic as econ_bot._quote, with evolving purchase counters and recursive real graft fees.
func _quote(node: Dictionary, buys: Dictionary) -> float:
	var rid := str(node.rune)
	var k := int(buys.get(rid, 0))
	var count := int(pow(2, int(node.grade) - 1))
	var base := float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
	var shop: Dictionary = game.spec.economy.shop
	var cost := 0.0
	for i in count:
		cost += roundi(base * minf(pow(float(shop.rune_price_growth), k + i), float(shop.rune_price_max_mult)))
	buys[rid] = k + count
	for grade in range(1, int(node.grade)):
		cost += game.combine_fee(grade) * int(pow(2, int(node.grade) - grade - 1))
	var size := 1
	for ab in node.grafts:
		for child in node.grafts[ab]:
			cost += _quote(child, buys)
			size += game.rl.node_size(child)
			cost += roundi(game.rl.graft_fee(size))
	return cost

func _case(c: Dictionary) -> Dictionary:
	var purchased := []
	var marginal_tower_added := false
	var stop := "tower cap"
	var batches := 0
	while purchased.size() < int(c.max_towers):
		if not bool(c.repeat) and batches > 0: stop = "complete authored build"; break
		var nodes := []
		var quote := 0.0
		var buys: Dictionary = game.economy.rune_buys.duplicate(true)
		for text in c.recipes:
			var node: Dictionary = game.rl.parse(str(text))
			if node.has("error"): failed = true; return {"id": c.id, "error": node.error}
			nodes.append(node)
			quote += _quote(node, buys)
		var stone_quote := 0
		for i in nodes.size(): stone_quote += game.economy.tower_cost(game.towers.size() + i)
		if quote > game.mana or stone_quote > game.stones:
			stop = "mana budget" if quote > game.mana else "stone budget"; break
		for node in nodes:
			var before: float = game.mana
			var idx := _make(node)
			if idx < 0: return {"id": c.id, "error": "purchase/craft rejected"}
			var pos := 5.0 + purchased.size() * 1.5
			var want: Vector3 = game.path_point(pos)
			var best = null
			var distance := INF
			for cell in game.wb.buildable:
				if not game.can_place(cell): continue
				var delta: float = game.cell_world(cell).distance_to(want)
				if delta < distance: distance = delta; best = cell
			game.chosen_class = "sharpshooter"
			var stone: int = game.tower_cost()
			if not _ok(best != null and game.try_build(best), "paid tower placement"): return {"id":c.id,"error":"placement"}
			var tower = game.towers.back()
			tower.set_meta("stones_paid", stone)
			if not _ok(game.socket(tower, idx), "socket"): return {"id":c.id,"error":"socket"}
			purchased.append({"recipe": game.rl.canonical(tower.rune), "mana":before-game.mana, "stone":int(tower.get_meta("stones_paid")), "cell":[tower.cell.x,tower.cell.y]})
		batches += 1
	# A spends its remaining mana on actual grade combines after stone-limited
	# expansion. Comparing G1 bodies with an unused mana bank would be a strawman.
	if str(c.id) == "A_plain_many":
		for step in 100:
			var weakest = null
			for t in game.towers:
				if int(t.rune.grade) < 5 and (weakest == null or int(t.rune.grade) < int(weakest.rune.grade)): weakest = t
			if weakest == null: break
			var grade := int(weakest.rune.grade)
			var node := {"rune": str(weakest.rune.rune), "grade": grade, "grafts": {}}
			var upgrade_quote: float = _quote(node, game.economy.rune_buys.duplicate(true)) + game.combine_fee(grade)
			if upgrade_quote > game.mana: break
			var before: float = game.mana
			var donor := _plain(str(node.rune), grade)
			var host := _empty()
			if not _ok(donor >= 0 and host >= 0 and game.unsocket(weakest) and game.combine(host, donor) and game.socket(weakest, host), "plain grade upgrade"): return {}
			for p in purchased:
				if p.cell == [weakest.cell.x, weakest.cell.y]:
					p.recipe = game.rl.canonical(weakest.rune)
					p.mana += before - game.mana
	# Matched marginal alternative: same paid recipe sequence, then one plain body.
	if bool(c.get("extra_plain", false)):
		var extra_node := {"rune": "fire", "grade": 1, "grafts": {}}
		var extra_price := _quote(extra_node, game.economy.rune_buys.duplicate(true))
		if game.mana >= extra_price and game.stones >= game.tower_cost():
			var extra_before: float = game.mana
			var extra_index := _plain("fire", 1)
			var extra_cell = null
			var extra_distance := INF
			var wanted: Vector3 = game.path_point(5.0 + purchased.size() * 1.5)
			for cell in game.wb.buildable:
				if not game.can_place(cell): continue
				var d: float = game.cell_world(cell).distance_to(wanted)
				if d < extra_distance: extra_distance = d; extra_cell = cell
			var extra_stones: int = game.tower_cost()
			if not _ok(extra_cell != null and game.try_build(extra_cell) and game.socket(game.towers.back(), extra_index), "marginal extra tower"): return {}
			var extra_tower = game.towers.back()
			purchased.append({"recipe": game.rl.canonical(extra_tower.rune), "mana": extra_before-game.mana, "stone":extra_stones, "cell":[extra_tower.cell.x,extra_tower.cell.y]})
			marginal_tower_added = true
	var spent_mana: float = float(c.mana_budget) - game.mana
	var spent_stones: int = int(c.stone_budget) - game.stones
	if not _ok(spent_mana <= float(c.mana_budget) and spent_stones <= int(c.stone_budget), "budget invariant"): return {}
	var row := {"id":c.id,"map_index":c.map_index,"start_wave":c.wave,"mana_budget":c.mana_budget,"stone_budget":c.stone_budget,"spent_mana":spent_mana,"spent_stones":spent_stones,"unspent_mana":game.mana,"unspent_stones":game.stones,"purchases":purchased,"purchase_stop":stop,"affordable":not purchased.is_empty(),"waves":[],"survival_censored":true}
	row["simulation_cap_s"] = c.duration_s
	row["wave_cap"] = c.max_waves
	row["marginal_tower_requested"] = bool(c.get("extra_plain",false))
	row["marginal_tower_added"] = marginal_tower_added
	if purchased.is_empty(): row["not_measured_reason"] = "authored build exceeds common budget"; return row
	var enemy_seconds := 0.0
	var frozen_seconds := 0.0
	var frozen_run := {}
	var freeze_max := 0.0
	var frames := 0
	var completed := 0
	for n in int(c.max_waves):
		game.countdown = 0.0
		game.start_wave()
		while game.wave_state not in ["build", "lost", "travel"] and game.now < float(c.duration_s):
			game._process(STEP); game.vfx._process(STEP)
			for enemy in game.enemies:
				if not enemy.alive or enemy.leaked: continue
				enemy_seconds += STEP
				if game.now < enemy.frozen_until:
					frozen_seconds += STEP
					frozen_run[enemy.eid] = float(frozen_run.get(enemy.eid, 0.0)) + STEP
					freeze_max = maxf(freeze_max, frozen_run[enemy.eid])
				else: frozen_run[enemy.eid] = 0.0
			frames += 1
			if frames % 40 == 0: await process_frame
		var clear: bool = game.wave_state in ["build", "travel"]
		row.waves.append({"wave":game.wave,"cleared":clear,"castle_hp":game.castle_hp,"time":game.now})
		if clear: completed += 1
		if not clear: break
		if game.wave_state == "travel" and n + 1 < int(c.max_waves):
			game.wave_state = "build"
			game.hud.veil.visible = false
		game.countdown = 1e9
	var graft_nodes := {}
	var fired_nodes := {}
	var authored_nodes := 0
	for tower in game.towers:
		authored_nodes += game.rl.node_size(tower.rune) - 1
		var ops: Array = game.rl.walk(tower.compiled.ops)
		for op in ops:
			if int(op.depth) <= 0: continue
			var node_path: String = str(op.uid).rsplit(".", true, 1)[0]
			graft_nodes[node_path] = true
			if float(game.combat.stats.get("intent.event.uid." + str(op.uid), 0.0)) > 0: fired_nodes[node_path] = true
	var graft_total := graft_nodes.size()
	var graft_fired := fired_nodes.size()
	row["graft_node_instances"] = authored_nodes
	row["fired_graft_node_instances"] = game.combat.fired_node_instances.size()
	row["graft_instance_firing_share"] = float(game.combat.fired_node_instances.size()) / authored_nodes if authored_nodes else 0.0
	row.merge({"waves_cleared":completed,"last_wave":game.wave,"castle_hp":game.castle_hp,"leaked":game.combat.stats.get("leak",0),"kills":game.combat.stats.get("kill",0),"damage_real":game.combat.damage_real,"duration_s":game.now,"frozen_enemy_seconds":frozen_seconds,"enemy_seconds":enemy_seconds,"frozen_share":frozen_seconds/maxf(enemy_seconds,STEP),"longest_observed_freeze_s":freeze_max,"authored_graft_nodes":authored_nodes,"unique_graft_node_paths":graft_total,"fired_graft_node_paths":graft_fired,"graft_firing_share":float(graft_fired)/graft_total if graft_total else 0.0,"graft_firing_limit":"node path UID union across towers; identical paths share UID; not per-tower activation","stats":game.combat.stats,"survival_censored":game.wave_state != "lost","stop_reason":game.wave_state if game.now < float(c.duration_s) else "simulation time cap","damage_per_spent_mana":game.combat.damage_real/maxf(spent_mana,1.0)})
	return row
