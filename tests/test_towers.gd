extends RefCounted
## Tower delivery is tested with a small payload so native rune propagation cannot hide target counts.
## VN3-2b: the passive runtime/transform layer is gone; this file now covers the legacy class delivery
## (neutral sim towers), v2 body items in the armory and the pre-v12 save migration. The removed passive
## combat/equip/pack checks lived in test_passive_v1/v2.gd (deleted with the system).
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")


func run(game, t) -> void:
	_data(game, t)
	_delivery(game, t)
	_items(game, t)
	await _saves(game, t)
	t.finish()


func _damage(depth := 0, amount := 10.0) -> Dictionary:
	return {"family": "Damage", "params": {"amount": amount, "element": "light"}, "slots": {}, "uid": "test.hit.%d" % depth, "depth": depth, "grade": 1}


func _first(c: Dictionary, family: String, status := "") -> Dictionary:
	for o in Towers.walk(c.ops):
		if o.family == family and (status == "" or o.params.get("status") == status):
			return o
	return {}


func _data(g, t) -> void:
	t.context = "towers/data"
	# VN3-2b: the passive tables stay only as validation/migration data (passive_ok, refund quote); no
	# live code may read them, so they are no longer exercised here as mechanics.
	t.check(Towers.data().classes.size() == 6, "six legacy classes (neutral sim towers)")
	for quality in Towers.data().rarities:
		var bounds: Dictionary = Towers.data().rarities[quality]
		for serial in 25:
			var rolled := Towers.roll_stats(42, serial, quality)
			t.check(rolled == Towers.roll_stats(42, serial, quality), "%s roll %d deterministic" % [quality, serial])
			for k in rolled:
				t.check(float(rolled[k]) >= float(bounds[k][0]) - 0.00001 and float(rolled[k]) <= float(bounds[k][1]) + 0.00001 and is_equal_approx(float(rolled[k]), snappedf(float(rolled[k]), 0.01)), "%s %s in rounded bounds" % [quality, k])
	var rarities := {}
	for i in 100:
		t.check(Towers.roll_rarity(23, i) == Towers.roll_rarity(23, i), "seeded rarity %d" % i)
		rarities[Towers.roll_rarity(23, i)] = true
	t.check(rarities.size() >= 4, "rarity stream varies across serials")
	var packs := preload("res://scripts/packs.gd")
	for id in Bodies.data().bodies:
		var d: Dictionary = Bodies.data().bodies[id]
		t.check(Bodies.has(id) and str(d.rarity) in Bodies.data().rarities and d.dmg_mult.size() == 5 and d.aps_mult.size() == 5, "body %s has five-grade growth and a fixed rarity" % id)
		t.check(not d.icon.is_empty(), "body %s has a slot/card icon (existing Penpot art)" % id)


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
	t.check(tower.tower_class == "sharpshooter" and tower.rarity == "common" and tower.rolls.is_empty() and tower.passives.is_empty(), "neutral default tower (no passive slots)")
	t.check(is_equal_approx(tower.range_tiles(), g.tower_range(g.cell_level(tower.cell))), "default range unchanged")
	t.check(is_equal_approx(tower.period(), 1.2 / g.pace("attack_speed")), "default rate unchanged")
	t.check(is_equal_approx(float(tower.root_ctx().power), g.pace("hit_damage")), "default root power unchanged")
	t.check(not tower.root_ctx().has("echo"), "root context carries no echo flag")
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


func _items(g, t) -> void:
	t.context = "towers/items"
	g.inventory.fill(null)
	for i in g.ARMORY_SIZE:
		g.armory[i] = null
	var tower = _tower(g)
	tower.configure("volley", "rare", Towers.roll_stats(g.seed_value, tower.tid, "rare"))
	# VN3-2b: the armory holds bodies only; two identical v2 bodies combine into the next grade (atomic, no cost).
	g.armory[0] = {"tower": "hunter", "grade": 2}
	g.armory[1] = {"tower": "hunter", "grade": 2}
	var before: Dictionary = g.serialize()
	t.check(g.store.combine_armory(0, 1) and g.armory[0] == {"tower": "hunter", "grade": 3} and g.armory[1] == null, "identical bodies combine into the next grade")
	g.armory[1] = {"tower": "ricochet", "grade": 3}
	before = g.serialize()
	t.check(not g.store.combine_armory(0, 1) and before == g.serialize(), "different bodies do not combine")
	g.armory[1] = {"tower": "hunter", "grade": 5}
	before = g.serialize()
	t.check(not g.store.combine_armory(0, 1) and before == g.serialize(), "G5 bodies do not combine")
	t.check(not g.socket(tower, 0) and not g.craft_set_base(0), "body rejected as rune and craft base")
	t.check(not g.graft_check("light_hit", g.armory[0])[0], "body rejected as graft")
	g.armory[0] = null
	g.armory[1] = null
	# a full armory refuses new body purchases atomically (AV2 / AV11 tower-kind capacity)
	for i in int(g.armory_unlocked.tower):
		g.armory[i] = {"tower": "hunter", "grade": 1}
	before = g.serialize()
	t.check(not g.buy_body("hunter", 1) and g.serialize() == before, "full armory refuses buy_body atomically")
	# a full rune inventory keeps selling atomic (the tower's rune must come back somewhere)
	for i in g.ARMORY_SIZE:
		g.armory[i] = null
	t.fill(g, true)
	before = g.serialize()
	t.check(not g.sell_tower(tower) and g.serialize() == before, "full rune inventory sale is atomic")
	for i in g.inventory.size():
		g.inventory[i] = null
	g.sell_tower(tower)


func _saves(g, t) -> void:
	t.context = "towers/save"
	var tower = _tower(g)
	tower.configure("siege", "legendary", Towers.roll_stats(g.seed_value, tower.tid, "legendary"))
	g.chosen_class = "focus"
	g.passive_pack_serial = 14
	var d: Dictionary = g.serialize()
	t.check(d.version == preload("res://scripts/save_system.gd").VERSION and g.saves.check(d) == "", "current save validates")
	t.check(not d.towers.back().has("blood_oath") and d.towers.back().passives.is_empty(), "current tower save carries no passive state")
	# VN3-2b: legacy passive blobs still validate and reject — injected on the current dict on purpose
	# (validation-only coverage for pre-v12 saves; live towers carry no passives).
	var legacy_shape := d.duplicate(true)
	legacy_shape.towers[0].passives = [{"passive": "blood_oath", "tier": 5}, {"passive": "harvest", "tier": 3}]
	legacy_shape.towers[0].blood_oath = 0.24
	legacy_shape.armory[2] = {"passive": "chain_master", "tier": 4}
	t.check(g.saves.check(legacy_shape) == "", "legacy-shaped passive blob still validates")
	var bads := {
		"class": func(b): b.towers[0]["class"] = "missing",
		"rarity": func(b): b.towers[0].rarity = "missing",
		"passive": func(b): b.towers[0].passives[0].passive = "missing",
		"tier": func(b): b.armory[2].tier = 6,
		"fractional tier": func(b): b.armory[2].tier = 2.5,
		"roll": func(b): b.towers[0].rolls.power = 900,
		"blood": func(b): b.towers[0].blood_oath = -1,
		"slots": func(b): b.towers[0].passives.append({"passive": "echo", "tier": 1}),
		"serial": func(b): b.next_tid = 0,
	}
	for why in bads:
		var b: Dictionary = legacy_shape.duplicate(true)
		bads[why].call(b)
		t.check(g.saves.check(b) != "", "reject invalid " + why)
		t.check(not g.restore(b) and g.serialize() == d, "reject " + why + " before mutation")
	# pre-v12 migration: socketed + armory passives refund in Mana Stones, the class tower becomes a body.
	var legacy: Dictionary = d.duplicate(true)
	legacy.version = 4
	legacy.towers[0].passives = [{"passive": "blood_oath", "tier": 5}, {"passive": "harvest", "tier": 3}]
	legacy.towers[0].blood_oath = 0.24
	legacy.inventory[2] = {"passive": "chain_master", "tier": 4}
	legacy.erase("armory")
	t.check(g.saves.check(legacy) == "", "v4 tower fixture validates")
	var next: int = g.next_tid
	var stones: int = g.stones
	g._clear_run()
	t.check(g.restore(JSON.parse_string(JSON.stringify(legacy))), "v4 JSON restore")
	var loaded = g.towers.back()
	t.check(loaded.body_id == "sentinel" and loaded.body_grade == 5, "siege/legendary migrates to Sentinel G5", "%s G%d" % [loaded.body_id, loaded.body_grade])
	t.check(loaded.tower_class == "siege" and loaded.rarity == "legendary" and loaded.rolls == d.towers.back().rolls, "class rarity and exact rolls persist")
	t.check(loaded.passives.is_empty(), "migrated tower carries no passives")
	t.check(not g.armory.any(func(x): return Towers.is_passive(x)), "no passive survives the migration")
	var refund: int = int(g.bodies_migration.passives)
	var expect_stones: int = 0
	for p in [["blood_oath", 5], ["harvest", 3], ["chain_master", 4]]:
		expect_stones += preload("res://scripts/packs.gd").removed_value({"tier": p[1]}, g.economy.tower_cost(0, false))
	t.check(refund == 3 and g.stones == stones + expect_stones, "three passives refund at their shop value", str(g.stones - stones))
	t.check(g.next_tid == next and g.chosen_class == "focus" and g.passive_pack_serial == 14, "serials and chosen class persist")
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
	t.check(loaded.tower_class == "sharpshooter" and loaded.rarity == "common" and loaded.rolls.is_empty() and loaded.passives.is_empty(), "v3 neutral defaults")
	t.check(is_equal_approx(loaded.range_tiles(), g.tower_range(g.cell_level(loaded.cell))), "v3 range retains legacy balance")
	await t.process_frame
