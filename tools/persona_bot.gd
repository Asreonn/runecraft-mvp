extends "res://tools/econ_bot.gd"
## Research policies only. The accepted bot and all gameplay rules remain untouched.
var persona := "builder"
var policy := RandomNumberGenerator.new()
var next_think := 0.0
var next_call := 0.0
var frame := 0
var commands: Array = []
var replay: Array = []
var replay_enabled := false
var replay_cursor := 0
var ablate := ""
var substitute_class := ""
var budget := -1.0
var frozen := false
var context := "runes"
var graft_depth := 0
var last_hp := 20
var damage_by_tower: Dictionary = {}
var wave_damage_by_tower: Dictionary = {}
var log_cursors: Dictionary = {}
var stats_start: Dictionary = {}
var decision_log: Array = []
var class_cycle := ["volley", "focus", "nova", "trapper", "siege", "sharpshooter"]
var elements: Array = []
var replay_errors: Array = []

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var key: String = args[i]
		if key not in ["--persona", "--seed", "--out", "--waves", "--world", "--replay", "--ablate-passive", "--substitute-class", "--budget"] or i + 1 >= args.size():
			_require(false, "invalid option " + key)
			return
		var value: String = args[i + 1]
		match key:
			"--persona": persona = value
			"--seed": bot_seed = int(value)
			"--out": out = value
			"--waves": max_waves = int(value)
			"--budget": budget = float(value)
			"--ablate-passive": ablate = value
			"--substitute-class": substitute_class = value
			"--replay":
				var d = JSON.parse_string(FileAccess.get_file_as_string(value))
				if not d is Dictionary or not d.has("commands"):
					_require(false, "invalid replay")
					return
				replay = d.commands
				replay_enabled = true
		i += 2
	if persona not in ["simple", "builder", "crafter", "crafter_v2", "greedy", "novice"] or max_waves < 1 or max_waves > 25 or out == "":
		_require(false, "invalid persona/waves/output")
		return
	policy.seed = bot_seed * 1009 + 20261102
	elements = ["electric", "ice", "water", "poison", "fire", "hive", "volcano", "light"]
	# Same world, item and tower RNG per seed; policy RNG is private.
	if persona == "simple": elements = ["electric", "ice"]
	if persona == "novice": elements = ["fire", "stone", "electric", "ice", "water", "poison"]
	if policy.randf() < 0.5:
		var tmp = elements[0]; elements[0] = elements[1]; elements[1] = tmp
	_run.call_deferred()

func _run() -> void:
	for path in ["res://scripts/game.gd", "res://scripts/combat.gd", "res://scripts/economy.gd", "res://scripts/rune_lib.gd", "res://scripts/rune_store.gd", "res://scripts/tower.gd", "res://scripts/towers.gd", "res://tools/econ_bot.gd", "res://tools/persona_bot.gd", "res://data/rune_mechanics_v1.json", "res://data/towers_v1.json"]:
		runtime_hashes[path] = FileAccess.get_sha256(path)
	seed(bot_seed)
	game = _create_game()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.vfx.set_process(false)
	game.set_process_unhandled_input(false)
	game.speed = 1.0
	if not _capture_opening_wallet(): return
	var wave_limit: int = mini(max_waves, game.camps.last_wave())
	next_call = 3.0 + policy.randf_range(0.0, 5.0)
	while game.wave_state not in ["lost", "travel"]:
		if not _resolve_camp_decisions(): return
		if game.wave_state == "travel": break
		# Close the completed wave BEFORE the next wave's shopping.
		if game.wave_state == "build" and game.wave > rows.size():
			_snapshot(false)
			if game.wave >= wave_limit: break
			next_call = game.now + policy.randf_range(2.0, 7.0)
		_shop()
		if failed: return
		if game.wave_state == "build" and game.now >= next_call:
			var before: float = game.mana
			game.start_wave()
			early_income += game.mana - before
		var dt := 0.05
		passive_income += (0.0 if not game.passive_mana() else 1.0) * game.effective_mana_regen() * (minf(dt, maxf(0.0, game.countdown)) if game.wave_state == "build" else dt)
		game._process(dt)
		game.vfx._process(dt)
		_capture_damage()
		frame += 1
		if frame % 100 == 0: await process_frame
		if game.now > 12000.0:
			_require(false, "simulation timeout")
			return
	if game.wave_state == "lost" or (game.wave_state == "travel" and game.wave > rows.size()):
		_snapshot(game.wave_state == "lost")
	var result := {"schema":2, "persona":persona, "seed":bot_seed, "world":game.world_kind, "dt":0.05, "wave_limit":wave_limit,
		"runtime_script_sha256":runtime_hashes, "initial_wallet":opening_wallet, "mana_per_stone":game.spec.economy.mana_per_stone, "effective_spec_sha256":JSON.stringify(game.spec).sha256_text(),
		"effective_towers_sha256":JSON.stringify(Towers.data()).sha256_text(), "budget":budget,
		"replay":replay_enabled, "replay_errors":replay_errors, "ablate_passive":ablate, "substitute_class":substitute_class,
		"lost_wave":game.wave if game.wave_state == "lost" else null, "completed":rows.size() - (1 if game.wave_state == "lost" else 0),
		"purchases":actions, "commands":commands, "decisions":decision_log, "waves":rows,
		"inventory":game.inventory, "final_stats":game.combat.stats, "mana_source_income":game.economy.source_income,
		"spent":spent, "stones_spent":stone_spent, "hp":game.castle_hp, "damage_by_tower":damage_by_tower}
	var f := FileAccess.open(out, FileAccess.WRITE)
	_require(f != null, "output open")
	if failed: return
	f.store_string(JSON.stringify(result, "  "))
	f.close()
	print("PERSONA_RESULT persona=%s seed=%d completed=%d lost=%s hp=%d spent=%.0f" % [persona, bot_seed, result.completed, str(result.lost_wave), game.castle_hp, spent])
	root.remove_child(game)
	game.combat.minis.combat = null
	game.free()
	await process_frame
	quit()

func _capture_damage() -> void:
	# record_damage retains eight seconds, but timestamps identify this 50-ms step.
	# One pass per step catches HP and shield removal, including DoT / summon ownership.
	for tid in game.dmg_log:
		var lst: Array = game.dmg_log[tid]
		var cursor: Dictionary = log_cursors.get(tid, {"time":-1.0,"count":0})
		var previous_time: float = float(cursor.time)
		var same_time_count := 0
		var last_time := previous_time
		var last_count := int(cursor.count)
		for hit in lst:
			var at := float(hit[0])
			if at == previous_time: same_time_count += 1
			if at > previous_time or (at == previous_time and same_time_count > int(cursor.count)):
				damage_by_tower[str(tid)] = float(damage_by_tower.get(str(tid), 0.0)) + float(hit[1])
				if at != last_time: last_time=at; last_count=0
				last_count += 1
		log_cursors[tid] = {"time":last_time,"count":last_count}

func _reconcile_tower_damage(row: Dictionary) -> void:
	var shield: float = float(row.combat_stats.get("real.shield", 0.0))
	var attributed: float = row.damage_by_tower.values().reduce(func(a, b): return a + b, 0.0)
	row["real_shield_damage"] = shield
	row["tower_damage_residual"] = float(row.real_damage) + shield - attributed

func _snapshot(lost: bool) -> void:
	super._snapshot(lost)
	var row: Dictionary = rows.back()
	row["hp_lost"] = last_hp - game.castle_hp
	last_hp = game.castle_hp
	row["combat_stats"] = {}
	for key in game.combat.stats:
		row.combat_stats[key] = float(game.combat.stats[key]) - float(stats_start.get(key, 0.0))
	stats_start = game.combat.stats.duplicate(true)
	row["damage_by_tower"] = {}
	row["recipe_depth_distribution"] = {}
	row["class_damage"] = {}
	for j in game.towers.size():
		var t = game.towers[j]
		var tid := str(t.tid)
		var damage: float = float(damage_by_tower.get(tid, 0.0)) - float(wave_damage_by_tower.get(tid, 0.0))
		row.damage_by_tower[tid] = damage
		row.class_damage[t.tower_class] = float(row.class_damage.get(t.tower_class, 0.0)) + damage
		var depth := _depth(t.rune)
		row.recipe_depth_distribution[str(depth)] = int(row.recipe_depth_distribution.get(str(depth), 0)) + 1
		var setup: Dictionary = row.setup[j]
		setup["depth"] = depth
		setup["passives"] = t.passives.duplicate(true)
		setup["passive_eligible"] = {}
		# VN3-2b: passives were removed from the game; the field stays empty for report compatibility
		setup["real_damage"] = damage
		setup["real_dps_wave"] = damage / maxf(0.05, float(row.duration))
		setup["attack_speed_at_end"] = t.attack_speed()
		setup["power_at_end"] = t.power_mult()
		setup["compiled_sha256"] = JSON.stringify(t.compiled).sha256_text()
	_reconcile_tower_damage(row)
	wave_damage_by_tower = damage_by_tower.duplicate(true)
	if not lost and game.wave in [5,10,15,20,25]:
		var checkpoint := FileAccess.open(out.get_basename() + "-w%d.save.json" % game.wave, FileAccess.WRITE)
		checkpoint.store_string(JSON.stringify({"save":game.serialize(), "spent":spent, "stones_spent":stone_spent,
			"persona":persona,"origin_wave":game.wave,"hashes":runtime_hashes}))
		checkpoint.close()

func _depth(node) -> int:
	if node == null: return 0
	var d := 0
	for donors in node.grafts.values():
		for donor in donors: d = maxi(d, 1 + _depth(donor))
	return d

func _record(kind: String, before: float, stones_before: int, detail: String) -> void:
	super._record(kind, before, stones_before, detail)
	var a: Dictionary = actions.back()
	a["frame"] = frame
	a["context"] = context
	a["graft_depth"] = graft_depth
	a["cumulative_spending"] = spent

func _can_pay(price: float) -> bool:
	return game.mana + 0.00001 >= price and (budget < 0.0 or spent + price <= budget + 0.00001)

func _make(rid: String, grade: int) -> int:
	if grade == 1:
		var idx: int = game.inventory.find(null)
		var before: float = game.mana
		_require(idx >= 0 and game.buy_rune(rid), "buy " + rid)
		_record("rune", before, game.stones, rid + "1")
		return idx
	var a := _make(rid, grade - 1)
	var b := _make(rid, grade - 1)
	var before: float = game.mana
	_require(game.combine(a, b), "combine " + rid)
	_record("combine", before, game.stones, rid + str(grade))
	return a

func _goal() -> int:
	match persona:
		"simple": return mini(8, 3 + game.wave / 3)
		"builder": return mini(12, 4 + game.wave / 2)
		"crafter", "crafter_v2": return 4 if game.wave < 10 else 5
		"greedy": return mini(9, 3 + game.wave / 3)
	return mini(9, 2 + game.wave / 3)

func _shop() -> void:
	if game.has_method("can_act") and not game.can_act("shop"): return      # Gameplay V2 D3: combat is read-only
	if replay_enabled:
		while replay_cursor < replay.size() and int(replay[replay_cursor].frame) <= frame:
			var c: Dictionary = replay[replay_cursor]
			if not _execute(c):
				replay_errors.append({"frame":frame, "command":c, "mana":game.mana, "spent":spent})
				_require(false, "replay no longer affordable/valid")
				return
			replay_cursor += 1
		return
	if frozen or game.now < next_think: return
	next_think = game.now + policy.randf_range(1.0, 3.5) * (2.2 if persona == "novice" else 1.0)
	if persona == "novice" and policy.randf() < 0.22:
		decision_log.append({"frame":frame,"kind":"late_reaction"})
		return
	var n: int = game.towers.size()
	var c: Dictionary = {}
	# Two bought Mana bodies before recovery defence; no economic exemption.
	if persona == "greedy" and n < 3:
		c = {"kind":"build", "rune":"mana" if n < 2 else "electric", "class":"volley", "mana_position":n if n < 2 else -1}
	elif n == 0 or (n < _goal() and (n < 3 or policy.randf() < 0.57)):
		var cls := "volley" if persona == "simple" else str(class_cycle[n % 6])
		if persona == "novice": cls = str(class_cycle[policy.randi_range(0,5)])
		c = {"kind":"build", "rune":str(elements[n % elements.size()]), "class":cls, "mana_position":-1}
	elif persona in ["crafter", "crafter_v2"] and game.wave >= 3:
		# Save for one complete recipe; grade buying, fees and nesting are real.
		for j in mini(3,n):
			var target = game.towers[j]
			if not target.has_meta("deep_done"):
				c = {"kind":"recipe", "tower":target.tid, "recipe":_creative(j)}
				break
	if c.is_empty() and persona in ["builder", "greedy", "crafter", "crafter_v2"] and game.wave >= 4 and policy.randf() < (0.32 if persona == "builder" else 0.15):
		c = {"kind":"passive"}
	if c.is_empty() and persona == "builder" and game.wave >= 7 and policy.randf() < 0.18:
		for t in game.towers:
			if _depth(t.rune) == 0:
				c = {"kind":"graft", "tower":t.tid, "donor":"ice3" if t.rune.rune == "electric" else "electric3"}
				break
	if c.is_empty() and persona == "novice" and policy.randf() < 0.12:
		c = {"kind":"waste", "rune":str(elements[policy.randi_range(0,elements.size()-1)])}
	if c.is_empty():
		var choices: Array = game.towers.filter(func(t): return int(t.rune.grade) < 5)
		if not choices.is_empty():
			# Usually improve the weakest; sometimes favour a pet tower early.
			choices.sort_custom(func(a,b): return int(a.rune.grade) < int(b.rune.grade))
			var t = choices[0] if policy.randf() < 0.7 else choices[policy.randi_range(0,choices.size()-1)]
			c = {"kind":"upgrade", "tower":t.tid}
	if not c.is_empty():
		c["frame"] = frame
		if _execute(c): commands.append(c.duplicate(true))

func _tower(tid: int):
	for t in game.towers:
		if int(t.tid) == tid: return t
	return null

func _execute(c: Dictionary) -> bool:
	context = str(c.kind)
	graft_depth = 0
	match c.kind:
		"build":
			var rid := str(c.rune)
			if not _can_pay(_quote(rid,1)) or game.stones < game.tower_cost(): return false
			game.chosen_class = "sharpshooter" if str(c["class"]) == substitute_class else str(c["class"])
			var cell = Vector2i(int(c.cell[0]), int(c.cell[1])) if c.has("cell") else _role_spot(int(c.get("mana_position", -1)))
			if cell == null: return false
			c["cell"] = [cell.x,cell.y]
			var stones_before: int = game.stones
			_require(game.try_build(cell), "build")
			_record("tower", game.mana, stones_before, str(game.towers.back().tid) + ":" + game.chosen_class)
			_require(game.socket(game.towers.back(), _make(rid,1)), "socket")
		"upgrade":
			var t = _tower(int(c.tower))
			if t == null: return false
			var g: int = t.rune.grade
			if g >= 5 or game.store.free_slots() < g+2 or not _can_pay(_quote(t.rune.rune,g) + game.combine_fee(g)): return false
			var donor := _make(t.rune.rune,g)
			var host_i: int = game.inventory.find(null)
			_require(game.unsocket(t), "upgrade unsocket")
			var before: float = game.mana
			_require(game.combine(host_i,donor) and game.socket(t,host_i), "upgrade combine/socket")
			_record("combine",before,game.stones,str(t.tid)+":"+str(g+1))
		"recipe":
			var t = _tower(int(c.tower))
			if t == null: return false
			var node: Dictionary = game.rl.parse(str(c.recipe))
			_require(not node.has("error"), "recipe parse " + str(c.recipe))
			if failed: return false
			if game.store.free_slots() < _recipe_space(node) or not _can_pay(_recipe_quote(node)): return false
			var idx := _make_recipe(node,0)
			# Socket swaps the old paid rune back into inventory; it is not deleted.
			_require(game.socket(t,idx,false), "deep recipe socket")   # a rebuild is a swap, never the drag-combine
			t.set_meta("deep_done",true)
		"graft":
			var t = _tower(int(c.tower))
			if t == null: return false
			var donor_node: Dictionary = game.rl.parse(str(c.donor))
			var fee: int = roundi(game.rl.graft_fee(game.rl.node_size(t.rune) + game.rl.node_size(donor_node)))
			if not _can_pay(_recipe_quote(donor_node) + fee): return false
			var donor_i := _make_recipe(donor_node,1)
			var host_i: int = game.inventory.find(null)
			var ability: String = game.spec.runes[t.rune.rune].abilities[0].id
			_require(game.unsocket(t) and game.craft_set_base(host_i) and game.craft_add(ability,donor_i), "shallow graft")
			var before: float = game.mana
			_require(game.do_craft() and game.socket_output(t), "shallow output")
			graft_depth = 1
			_record("graft",before,game.stones,ability)
			graft_depth = 0
		"passive":
			if not _passive_action(c): return false
		"waste":
			if not _can_pay(_quote(str(c.rune),1)) or game.store.free_slots() < 10: return false
			_make(str(c.rune),1)
		_:
			return false
	return not failed

func _role_spot(mana_position: int):
	if mana_position >= 0: return _spot(mana_position)
	var candidates: Array = []
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(a,b): return a.y < b.y if a.y != b.y else a.x < b.x)
	for c in cells:
		if not game.can_place(c): continue
		var reach: float = game.build_range(c)
		var score := 0.0
		for i in game.map.path.size():
			var p: Vector2i = game.map.path[i]
			var dist := Vector2(c).distance_to(Vector2(p))
			if dist > reach: continue
			var weight := 1.0
			if game.chosen_class == "focus": weight += 1.5 * float(i) / game.map.path.size()
			if game.chosen_class in ["nova", "siege"]: weight += maxf(0.0, 2.0-dist)
			if game.chosen_class == "trapper" and i > 0 and i < game.map.path.size()-1:
				if p-game.map.path[i-1] != game.map.path[i+1]-p: weight += 4.0
			score += weight
		for t in game.towers:
			if Vector2(c).distance_to(Vector2(t.cell)) < 3.0: score -= 3.0
		candidates.append({"cell":c,"score":score})
	candidates.sort_custom(func(a,b): return float(a.score) > float(b.score))
	if candidates.is_empty(): return null
	return candidates[policy.randi_range(0,mini(3,candidates.size()-1))].cell

func _creative(j: int) -> String:
	return ["ice5{ice_shards:[electric3{chain:[ice3{ice_hit:[water1]}]}]}",
		"electric4{chain:[ice3{ice_hit:[water2]}]}",
		"fire4{fire_hit:[volcano4{lava_pool:[ice3]}]}"][j]

func _recipe_quote(node: Dictionary) -> float:
	var counters: Dictionary = game.economy.rune_buys.duplicate(true)
	return _quote_tree(node,counters)

func _recipe_space(node: Dictionary) -> int:
	# Combining a Gg needs at most g loose slots; a completed host occupies
	# one while the donor subtree is made. Do not mistake a conservative
	# inventory reserve for an unaffordable recipe and save forever.
	var slots := int(node.grade)
	for donors in node.grafts.values():
		for donor in donors: slots = maxi(slots,1+_recipe_space(donor))
	return slots

func _quote_tree(node: Dictionary, counters: Dictionary) -> float:
	var rid: String = node.rune
	var g := int(node.grade)
	var total := 0.0
	var shop: Dictionary = game.spec.economy.shop
	var base := float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
	var k := int(counters.get(rid,0))
	var count := int(pow(2,g-1))
	for i in count: total += roundi(base * minf(pow(float(shop.rune_price_growth), k+i), float(shop.rune_price_max_mult)))
	counters[rid] = k + count
	for grade in range(1,g): total += game.combine_fee(grade) * int(pow(2,g-grade-1))
	var size := 1
	for ab in node.grafts:
		for donor in node.grafts[ab]:
			total += _quote_tree(donor,counters)
			size += game.rl.node_size(donor)
			total += roundi(game.rl.graft_fee(size))
	return total

func _make_recipe(node: Dictionary, depth: int) -> int:
	var host_i := _make(str(node.rune),int(node.grade))
	for ab in node.grafts:
		for donor in node.grafts[ab]:
			var donor_i := _make_recipe(donor,depth+1)
			_require(game.craft_set_base(host_i) and game.craft_add(str(ab),donor_i), "recipe pending")
			var before: float = game.mana
			_require(game.do_craft(), "recipe craft")
			graft_depth = depth+1
			_record("graft",before,game.stones,str(ab))
			graft_depth = 0
			host_i = game.inventory.find(null)
			_require(game.output_to_slot(host_i), "recipe output")
	return host_i

func _passive_action(c: Dictionary) -> bool:
	if game.armory_free_slots() < 5: return false
	# An equipped equal-tier duplicate is also a legal combine ingredient.
	for a in game.armory.size():
		var p = game.armory[a]
		if not Towers.is_passive(p) or int(p.tier) >= 5: continue
		for t in game.towers:
			for slot in t.passives.size():
				if Towers.same_item(p,t.passives[slot]) and _can_pay(float(Towers.data().passive_combine_mana[int(p.tier)-1])):
					var b: int = game.armory.find(null)
					_require(game.remove_passive(t,slot,b), "remove equal passive")
					var before: float = game.mana
					_require(game.store.combine_armory(a,b), "combine equipped passive")
					_record("passive_combine",before,game.stones,str(p.passive)+str(int(p.tier)+1))
					_equip_passives()
					return true
	# Combine loose duplicates first, then buy a pack when a real socket exists.
	for a in game.armory.size():
		var p = game.armory[a]
		if not Towers.is_passive(p) or int(p.tier) >= 5: continue
		for b in range(a+1,game.armory.size()):
			if Towers.same_item(p,game.armory[b]):
				var cost: int = Towers.data().passive_combine_mana[int(p.tier)-1]
				if not _can_pay(cost): return false
				var before: float = game.mana
				_require(game.store.combine_armory(a,b), "passive combine")
				_record("passive_combine",before,game.stones,str(p.passive)+str(int(p.tier)+1))
				_equip_passives()
				return true
	var slots := 0
	for t in game.towers: slots += t.passives.size()
	if slots == 0 or game.stones < game.passive_pack_cost(): return false
	if game.passive_pack_serial >= 40: return false
	var idx: int = game.armory.find(null)
	var before: float = game.mana
	var stones_before: int = game.stones
	_require(game.buy_passive_pack(), "passive pack")
	_record("passive_pack",before,stones_before,JSON.stringify(game.armory[idx]))
	_equip_passives()
	return true

func _equip_passives() -> void:
	# Only real equip/remove calls; ablation leaves paid items in inventory.
	for i in game.armory.size():
		var p = game.armory[i]
		if not Towers.is_passive(p) or str(p.passive) == ablate or ablate == "all": continue
		var best = null
		var best_slot := -1
		var best_score := -1e9
		for t in game.towers:
			continue                         # VN3-2b: passives no longer exist in live play
			for slot in t.passives.size():
				var old = t.passives[slot]
				var score := float(t.rune.grade) + float(damage_by_tower.get(str(t.tid),0.0)) * 0.0001
				if old != null:
					if old.passive != p.passive or int(old.tier) >= int(p.tier): continue
					score += 10.0
				if score > best_score: best=t; best_slot=slot; best_score=score
		if best != null:
			var detail := "%d:%d:%s" % [best.tid,best_slot,JSON.stringify(p)]
			_require(game.equip_passive(best,best_slot,i), "equip passive")
			_record("equip_passive",game.mana,game.stones,detail)
