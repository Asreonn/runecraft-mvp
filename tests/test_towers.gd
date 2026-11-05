extends RefCounted
## Tower delivery is tested with a small payload so native rune propagation cannot hide target counts.
const Towers := preload("res://scripts/towers.gd")


func run(game, t) -> void:
	_data_and_passives(game, t)
	_delivery(game, t)
	_runtime(game, t)
	_items(game, t)
	await _saves(game, t)
	t.finish()


func _damage(depth := 0, amount := 10.0) -> Dictionary:
	return {"family": "Damage", "params": {"amount": amount, "element": "light"}, "slots": {}, "uid": "test.hit.%d" % depth, "depth": depth, "grade": 1}


func _passive(id: String, tier := 1) -> Dictionary:
	return {"passive": id, "tier": tier}


func _first(c: Dictionary, family: String, status := "") -> Dictionary:
	for o in Towers.walk(c.ops):
		if o.family == family and (status == "" or o.params.get("status") == status):
			return o
	return {}


func _data_and_passives(g, t) -> void:
	t.context = "towers/data"
	t.check(Towers.data().classes.size() == 6 and Towers.data().passives.size() == 10, "six classes and ten passives")
	for id in Towers.data().passives:
		for key in Towers.data().passives[id]:
			var v = Towers.data().passives[id][key]
			if v is Array:
				t.check(v.size() == 5, "%s.%s has five fixed tiers" % [id, key])
	for quality in Towers.data().rarities:
		var bounds: Dictionary = Towers.data().rarities[quality]
		for serial in 25:
			var rolled := Towers.roll_stats(42, serial, quality)
			t.check(rolled == Towers.roll_stats(42, serial, quality), "%s roll %d deterministic" % [quality, serial])
			for k in rolled:
				t.check(float(rolled[k]) >= float(bounds[k][0]) - 0.00001 and float(rolled[k]) <= float(bounds[k][1]) + 0.00001 and is_equal_approx(float(rolled[k]), snappedf(float(rolled[k]), 0.01)), "%s %s in rounded bounds" % [quality, k])
	var packs := {}
	var rarities := {}
	for i in 100:
		var pack := Towers.roll_pack(23, i)
		t.check(pack == Towers.roll_pack(23, i) and Towers.passive_ok(pack), "seeded pack %d" % i)
		t.check(Towers.roll_rarity(23, i) == Towers.roll_rarity(23, i), "seeded rarity %d" % i)
		packs[pack.passive] = true
		rarities[Towers.roll_rarity(23, i)] = true
	t.check(packs.size() > 5 and rarities.size() >= 4, "streams vary across serials")
	# Actual nested recipes: every support traverses slots at arbitrary graft depth.
	var host: Dictionary = g.rl.compile_recipe(t.node("fire", 5, {"burn": [t.node("ice", 5, {"freeze": [t.node("electric", 5)]}), t.node("blood", 5), t.node("volcano", 5)]}))
	var original := var_to_str(host)
	for id in ["swift_decay", "chain_master", "lingering", "breaking_point", "expanse", "soul_tether"]:
		for tier in range(1, 6):
			var modified := Towers.apply(host, [_passive(id, tier)], "nova")
			t.check(var_to_str(host) == original, "%s T%d leaves compiler input immutable" % [id, tier])
			t.check(modified != host, "%s T%d changes nested recipe" % [id, tier])
			t.check(Towers.has_effect(host, _passive(id, tier)), "%s T%d detects nested effect" % [id, tier])
			t.check(Towers.apply(host, [_passive(id, 1), _passive(id, tier)]) == modified, "%s T%d highest copy wins" % [id, tier])
	var chain: Dictionary = g.rl.compile_recipe(t.node("electric", 5))
	var boosted := Towers.apply(chain, [_passive("chain_master", 5)])
	t.check(int(_first(boosted, "ChainTransfer").params.hops) == int(_first(chain, "ChainTransfer").params.hops) + 2, "chain adds hops")
	t.check(is_equal_approx(float(_first(boosted, "ChainTransfer").params.power), float(_first(chain, "ChainTransfer").params.power) * 1.15), "chain multiplies propagator power")
	var light: Dictionary = g.rl.compile_recipe(t.node("light", 5))
	t.check(int(_first(Towers.apply(light, [_passive("chain_master", 4)]), "Pierce").params.n) == int(_first(light, "Pierce").params.n) + 2, "pierce adds targets")
	var ice: Dictionary = g.rl.compile_recipe(t.node("ice", 5))
	var cold := _first(Towers.apply(ice, [_passive("breaking_point", 5)]), "ApplyStatus", "cold")
	t.check(int(cold.params.threshold) == maxi(1, int(_first(ice, "ApplyStatus", "cold").params.threshold) - 1), "cold threshold reduced")
	t.check(is_equal_approx(float(cold.params.shard_dmg), float(_first(ice, "ApplyStatus", "cold").params.shard_dmg) * 1.4), "threshold death shards boosted")
	for rid in ["poison", "blood", "electric"]:
		var c: Dictionary = g.rl.compile_recipe(t.node(rid, 5))
		var status: String = {"poison": "poison", "blood": "bleed", "electric": "charge"}[rid]
		var key: String = {"poison": "max_stacks", "blood": "max_int", "electric": "max"}[rid]
		var before := _first(c, "ApplyStatus", status)
		var after := _first(Towers.apply(c, [_passive("breaking_point", 3)]), "ApplyStatus", status)
		if rid == "poison":            # user, 2026-11-02: the poison stack cap stays, only its threshold is earlier
			t.check(int(after.params[key]) == int(before.params[key]) and int(after.params.stack_threshold) == maxi(1, int(before.params[key]) - 1), rid + " threshold reduced, cap kept")
		else:
			t.check(int(after.params[key]) == maxi(1, int(before.params[key]) - 1), rid + " threshold reduced")
	var control := Towers.apply(ice, [_passive("lingering", 5)])
	t.check(is_equal_approx(float(_first(control, "ApplyStatus", "slow").params.pct), float(_first(ice, "ApplyStatus", "slow").params.pct) * 1.5), "slow magnitude")
	t.check(is_equal_approx(float(_first(control, "ApplyStatus", "cold").params.freeze), float(_first(ice, "ApplyStatus", "cold").params.freeze) * 1.5), "freeze duration")
	var meteor: Dictionary = g.rl.compile_recipe(t.node("meteor", 5))
	var area := Towers.apply(meteor, [_passive("expanse", 5)])
	t.check(is_equal_approx(float(_first(area, "AreaImpact").params.r), float(_first(meteor, "AreaImpact").params.r) + 0.5), "area radius")
	t.check(int(_first(area, "SpawnFragments").params.n) == int(_first(meteor, "SpawnFragments").params.n) + 2, "fragment count")
	for rid in ["volcano", "golem", "hive"]:
		var c: Dictionary = g.rl.compile_recipe(t.node(rid, 1))
		var a := Towers.apply(c, [_passive("soul_tether", 5)])
		t.check(is_equal_approx(float(a.ops[0].params.life), float(c.ops[0].params.life) * 1.75), rid + " main summon life")
	var bare := {"ops": [_damage()]}
	for id in ["swift_decay", "chain_master", "lingering", "breaking_point", "expanse", "soul_tether", "echo"]:
		t.check(not Towers.has_effect(bare, _passive(id)), id + " no-effect detection")
	for id in ["blood_oath", "momentum", "harvest"]:
		t.check(Towers.has_effect(bare, _passive(id)), id + " runtime effect detected")
	t.check(Towers.apply(host, []) == host, "no supports is an equal deep copy")


func _tower(g):
	var c: Vector2i = g.wb.buildable.keys()[0]
	var tower = g.place_tower(c, 0)
	tower.set_rune({"rune": "light", "grade": 1, "grafts": {}})
	tower.hit_ops = [_damage()]
	return tower


func _enemies(g, tower, n: int) -> Array:
	for e in g.enemies:
		e.queue_free()
	g.enemies.clear()
	var out := []
	for i in n:
		g._spawn("normal")
		var e = g.enemies.back()
		e.hp = 10000.0
		e.armor = 0.0
		e.s = float(i)
		e.position = tower.position + Vector3(0, 0, -0.2)
		out.append(e)
	return out


func _delivery(g, t) -> void:
	t.context = "towers/delivery"
	var tower = _tower(g)
	t.check(tower.tower_class == "sharpshooter" and tower.rarity == "common" and tower.rolls.is_empty() and tower.passives.is_empty(), "neutral default tower")
	t.check(is_equal_approx(tower.range_tiles(), g.tower_range(g.cell_level(tower.cell))), "default range unchanged")
	t.check(is_equal_approx(tower.period(), 1.2 / g.pace("attack_speed")), "default rate unchanged")
	t.check(is_equal_approx(float(tower.root_ctx().power), g.pace("hit_damage")), "default root power unchanged")
	for cls in ["sharpshooter", "volley", "nova", "siege", "focus"]:
		tower.configure(cls, "common", Towers.roll_stats(g.seed_value, tower.tid, "common"))
		tower.hit_ops = [_damage()]
		var es := _enemies(g, tower, 10)
		tower.timer = 0.0
		tower.step(0.0)
		var hit := es.filter(func(e): return e.hp < 10000.0).size()
		var expected: int = {"sharpshooter": 1, "volley": 3, "nova": 8, "siege": 10, "focus": 1}[cls]
		t.check(hit == expected, "%s target count %d" % [cls, expected], str(hit))
		t.check(is_equal_approx(tower.period(), 1.2 / (g.pace("attack_speed") * float(Towers.data().classes[cls].get("attack", 1.0)))), cls + " class rate")
		if cls == "volley":
			t.check(es[9].hp < 10000.0 and es[7].hp < 10000.0 and es[6].hp == 10000.0, "volley nearest castle first")
		if cls == "siege":
			t.check(is_equal_approx(10000.0 - es[0].hp, (10000.0 - es[9].hp) * 0.4), "siege carries payload at splash fraction")
		if cls == "focus":
			var early: float = 10000.0 - es[9].hp
			tower._lock(es[9], 3.0)
			es[9].hp = 10000.0
			tower._deliver(es[9])
			t.check(is_equal_approx(10000.0 - es[9].hp, early * 3.5), "focus reaches full beam power in three seconds")
			tower._lock(es[8], 1.0)
			t.check(tower.lock_time == 0.0, "focus resets on a different target")
	tower.configure("trapper", "common", Towers.roll_stats(g.seed_value, tower.tid, "common"))
	tower.hit_ops = [_damage()]
	var victim = _enemies(g, tower, 1)[0]
	for i in 4:
		victim.s = float(i * 4)
		tower._lay_trap(victim)
	t.check(tower.traps.size() == 3, "trapper live cap")
	var at: Vector2i = tower.traps[0].cell
	victim.position = g.cell_world(at)
	tower._update_traps(0.01)
	t.check(victim.hp < 10000.0 and tower.traps.size() == 2, "first crossing fires and consumes trap")
	tower._update_traps(10.0)
	t.check(tower.traps.is_empty(), "trap lifetime")
	for rid in ["volcano", "golem", "hive", "meteor"]:
		tower.configure("nova", "common", Towers.roll_stats(g.seed_value, tower.tid, "common"))
		tower.set_rune({"rune": rid, "grade": 1, "grafts": {}})
		t.check(tower.kind == rid and tower.summon != null, rid + " keeps native delivery")
		t.check(is_equal_approx(float(tower.root_ctx().power), g.pace("hit_damage") * 0.45), rid + " receives class root multiplier")
	g.sell_tower(tower)


func _runtime(g, t) -> void:
	t.context = "towers/runtime"
	var tower = _tower(g)
	tower.configure("sharpshooter", "epic", Towers.roll_stats(g.seed_value, tower.tid, "epic"))
	tower.passives = [_passive("blood_oath", 5), _passive("harvest", 5)]
	var victim = _enemies(g, tower, 1)[0]
	var wallet: float = g.mana
	victim.hp = 1.0
	g.combat.deal(victim, 100.0, "light", tower.root_ctx())
	t.check(is_equal_approx(tower.blood_oath, 0.006), "blood oath credited actual kill")
	t.check(is_equal_approx(g.mana - wallet, 2.5 + float(g.spec.economy.mana_per_kill)), "harvest credited actual kill")
	for i in 200:
		tower.on_kill()
	t.check(is_equal_approx(tower.blood_oath, 0.6), "blood oath caps")
	tower.passives = [_passive("momentum", 5), null]
	tower._lock(victim, 0.0)
	tower._lock(victim, 4.0)
	t.check(is_equal_approx(tower.attack_speed(), float(tower.class_def().attack) * float(tower.rolls.attack) * 2.0), "momentum four second ramp")
	tower._lock(null, 0.0)
	t.check(tower.lock_time == 0.0, "momentum resets after losing target")
	tower.passives = [_passive("echo", 5), null]
	tower.attacks = 2
	tower._begin_attack()
	victim = _enemies(g, tower, 1)[0]
	var graft := [_damage(0, 10), _damage(1, 2)]
	var power: float = tower.root_ctx().power
	g.combat.run_event(graft, victim, victim.tile_pos(), tower.root_ctx())
	t.check(is_equal_approx(10000.0 - victim.hp, 14.0 * power), "echo third attack repeats graft only")
	tower._begin_attack()
	victim.hp = 10000.0
	g.combat.run_event(graft, victim, victim.tile_pos(), tower.root_ctx())
	t.check(is_equal_approx(10000.0 - victim.hp, 12.0 * power), "echo other attacks run once")
	tower.passives = [_passive("swift_decay", 5), null]
	for status in ["burn", "poison"]:
		var raw := {"ops": [{"family": "ApplyStatus", "uid": "test." + status, "slots": {}, "params": {"status": status, "dps": 10.0, "dur": 5.0, "max_stacks": 1}}]}
		var fast := Towers.apply(raw, [_passive("swift_decay", 5)])
		victim.st.clear()
		victim.hp = 10000.0
		g.combat.apply_status(victim, fast.ops[0], g.combat.ctx_new(tower.tid))
		g.combat.tick_statuses(victim, 0.63)
		t.check(victim.hp < 10000.0, status + " ticks before one second")
		t.check(is_equal_approx(float(victim.st.values()[0].left), 4.37), status + " duration unchanged")
		g.combat.tick_statuses(victim, 1.25)
		t.check(is_equal_approx(10000.0 - victim.hp, 30.0), status + " catches multiple elapsed ticks")
	victim.st.clear()
	var bleed := Towers.apply({"ops": [{"family": "ApplyStatus", "uid": "test.bleed", "slots": {"move": [_damage(1, 1)]}, "params": {"status": "bleed", "per_tile": 10.0, "dur": 5.0, "max_int": 1}}]}, [_passive("swift_decay", 5)])
	g.combat.apply_status(victim, bleed.ops[0], g.combat.ctx_new(tower.tid))
	victim.hp = 10000.0
	g.combat.move(victim, 0.7, false)
	t.check(is_equal_approx(10000.0 - victim.hp, 12.2), "bleed native movement clock and graft accelerate")
	# Live support changes rescale an already-running clock; the native default still ticks once per step.
	victim.st.clear()
	tower.passives = [null, null]
	var native := {"family": "ApplyStatus", "uid": "test.live", "slots": {}, "params": {"status": "burn", "dps": 10.0, "dur": 10.0}}
	g.combat.apply_status(victim, native, g.combat.ctx_new(tower.tid))
	victim.hp = 10000.0
	g.combat.tick_statuses(victim, 0.4)
	tower.passives[0] = _passive("swift_decay", 5)
	g.combat.tick_statuses(victim, 0.38)
	t.check(victim.hp == 9990.0, "equipping Swift Decay reschedules an existing status")
	victim.st.clear()
	tower.passives = [null, null]
	g.combat.apply_status(victim, native, g.combat.ctx_new(tower.tid))
	victim.hp = 10000.0
	g.combat.tick_statuses(victim, 3.0)
	t.check(victim.hp == 9990.0, "default one-tick-per-step behavior is unchanged")
	for status in ["poison", "bleed"]:
		victim.st.clear()
		victim.hp = 10000.0
		var p := {"status": status, "dps": 0.0, "dur": 5.0, "per_tile": 0.0, "max_stacks": 2, "max_int": 2, "rupture": 0.0}
		var c := Towers.apply({"ops": [{"family": "ApplyStatus", "uid": "test.edge", "params": p, "slots": {"threshold": [_damage(1)]}}]}, [_passive("breaking_point", 3)])
		g.combat.apply_status(victim, c.ops[0], g.combat.ctx_new(tower.tid))
		t.check(is_equal_approx(10000.0 - victim.hp, 12.0), status + " threshold reduced to one triggers on first application")

	g.sell_tower(tower)


func _items(g, t) -> void:
	t.context = "towers/items"
	g.inventory.fill(null)
	for i in g.ARMORY_SIZE:
		g.armory[i] = null
	var tower = _tower(g)
	tower.configure("volley", "rare", Towers.roll_stats(g.seed_value, tower.tid, "rare"))
	g.armory[0] = _passive("expanse", 2)
	g.armory[1] = _passive("expanse", 2)
	var mana: float = g.mana
	t.check(g.store.combine_armory(0, 1) and g.armory[0] == _passive("expanse", 3) and g.armory[1] == null, "passives combine id + tier")
	t.check(is_equal_approx(mana - g.mana, 8.0), "passive combine data price")
	t.check(not g.socket(tower, 0) and not g.craft_set_base(0), "passive rejected as rune and craft base")
	t.check(not g.graft_check("light_hit", g.armory[0])[0], "passive rejected as graft")
	t.check(g.equip_passive(tower, 0, 0) and g.armory[0] == null, "equip passive")
	g.armory[1] = {"rune": "fire", "grade": 1, "grafts": {}}
	t.check(not g.equip_passive(tower, 0, 1), "normal rune rejected by passive slot")
	# "full" = every unlocked passive cell (AV2 / AV11 per-kind capacity)
	for i in int(g.armory_unlocked.passive):
		g.armory[i] = _passive("echo", 1)
	var before: Dictionary = g.serialize()
	t.check(not g.remove_passive(tower, 0) and g.serialize() == before, "full inventory removal is atomic")
	t.check(not g.sell_tower(tower) and g.serialize() == before, "full inventory sale is atomic")
	t.check(g.equip_passive(tower, 0, 0) and g.armory[0] == _passive("expanse", 3), "full inventory equip swaps")
	g.armory[3] = null
	t.check(g.remove_passive(tower, 0, 3) and g.armory[3] == _passive("echo", 1), "drag out returns to requested empty slot")
	before = g.serialize()
	t.check(not g.buy_passive_pack() and g.serialize() == before, "full inventory pack failure preserves serial and money")
	g.armory[3] = null
	var expected: Dictionary = preload("res://scripts/packs.gd").generate(g.seed_value, g.passive_pack_serial, {"kind": "passive_wild", "size": "small", "quality": "common"})[0]
	t.check(g.buy_passive_pack() and g.armory[3] == expected, "shop buys deterministic pack")
	g.armory[0] = _passive("echo", 5)
	g.armory[1] = _passive("echo", 5)
	before = g.serialize()
	t.check(not g.store.combine_armory(0, 1) and before == g.serialize(), "max tier does not combine")
	g.armory[1] = _passive("echo", 4)
	before = g.serialize()
	t.check(not g.store.combine_armory(0, 1) and before == g.serialize(), "different tiers do not combine")
	for i in g.ARMORY_SIZE:
		g.armory[i] = null
	g.sell_tower(tower)


func _saves(g, t) -> void:
	t.context = "towers/save"
	var tower = _tower(g)
	tower.configure("siege", "legendary", Towers.roll_stats(g.seed_value, tower.tid, "legendary"))
	tower.passives = [_passive("blood_oath", 5), _passive("harvest", 3)]
	tower.blood_oath = 0.24
	tower.refresh_program()
	g.armory[2] = _passive("chain_master", 4)
	g.chosen_class = "focus"
	g.passive_pack_serial = 14
	var d: Dictionary = g.serialize()
	t.check(d.version == preload("res://scripts/save_system.gd").VERSION and g.saves.check(d) == "", "current save validates")
	var legacy: Dictionary = d.duplicate(true)
	legacy.version = 4
	legacy.inventory[2] = legacy.armory[2]
	legacy.erase("armory")
	t.check(g.saves.check(legacy) == "", "v4 tower fixture validates")
	var expect := Towers.roll_pack(g.seed_value, g.passive_pack_serial)
	var next: int = g.next_tid
	var bads := {
		"class": func(b): b.towers[0]["class"] = "missing",
		"rarity": func(b): b.towers[0].rarity = "missing",
		"passive": func(b): b.towers[0].passives[0].passive = "missing",
		"tier": func(b): b.armory[2].tier = 6,
		"fractional tier": func(b): b.armory[2].tier = 2.5,
		"roll": func(b): b.towers[0].rolls.power = 900,
		"blood": func(b): b.towers[0].blood_oath = -1,
		"slots": func(b): b.towers[0].passives.append(_passive("echo")),
		"serial": func(b): b.next_tid = 0,
	}
	for why in bads:
		var b: Dictionary = d.duplicate(true)
		bads[why].call(b)
		t.check(g.saves.check(b) != "", "reject invalid " + why)
		t.check(not g.restore(b) and g.serialize() == d, "reject " + why + " before mutation")
	g._clear_run()
	t.check(g.restore(JSON.parse_string(JSON.stringify(legacy))), "v4 JSON restore")
	var loaded = g.towers.back()
	t.check(loaded.tower_class == "siege" and loaded.rarity == "legendary" and loaded.rolls == d.towers.back().rolls, "class rarity and exact rolls persist")
	t.check(loaded.passives == d.towers.back().passives and is_equal_approx(loaded.blood_oath, 0.24), "passives and blood progress persist")
	t.check(g.next_tid == next and g.chosen_class == "focus" and Towers.roll_pack(g.seed_value, g.passive_pack_serial) == expect, "future roll streams persist")
	var v3 := d.duplicate(true)
	v3.version = 3
	v3.inventory[2] = null
	for tw in v3.towers:
		for key in ["class", "rarity", "rolls", "passives", "blood_oath", "serial"]:
			tw.erase(key)
	for key in ["chosen_class", "passive_pack_serial", "next_tid", "unplaced_items"]:
		v3.erase(key)
	g._clear_run()
	t.check(g.restore(v3), "v3 restore")
	loaded = g.towers.back()
	t.check(loaded.tower_class == "sharpshooter" and loaded.rarity == "common" and loaded.rolls.is_empty() and loaded.passives.is_empty() and loaded.blood_oath == 0.0, "v3 neutral defaults")
	t.check(is_equal_approx(loaded.range_tiles(), g.tower_range(g.cell_level(loaded.cell))), "v3 range retains legacy balance")
	await t.process_frame
