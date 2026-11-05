extends RefCounted
const Towers := preload("res://scripts/towers.gd")

func _body(cls := "volley", rarity := "epic", serial := 3) -> Dictionary:
	return {"tower": cls, "rarity": rarity, "rolls": Towers.roll_stats(17, serial, rarity)}

func run(g, t) -> void:
	t.context = "tower_bodies"
	t.fill_armory(g, false)
	for cls in Towers.data().classes:
		g.chosen_class = cls
		var buys: int = g.economy.tower_buys
		var cost: int = g.tower_cost()
		var wallet: int = g.stones
		var tw = t.build(g)
		if tw == null:
			continue
		t.check(tw.tower_class == cls and tw.rarity == "common", cls + " build uses Common body")
		t.check(g.stones == wallet - cost and g.economy.tower_buys == buys + 1, cls + " build keeps purchase price growth")
	var cell: Vector2i = g.wb.buildable.keys()[0]
	g.armory[0] = _body()
	var item: Dictionary = g.armory[0].duplicate(true)
	var wallet := [g.mana, g.stones, g.economy.tower_buys]
	t.check(g.use_tower_body(0, cell), "paid body places on explored free build cell")
	var tower = g.tower_at_cell(cell)
	if not t.check(tower != null, "body created tower"):
		t.finish()
		return
	t.check(g.armory[0] == null and [g.mana, g.stones, g.economy.tower_buys] == wallet, "body consumes item without extra charge or build purchase")
	t.check(tower.tower_class == item.tower and tower.rarity == item.rarity and tower.rolls == item.rolls, "placed body uses exact contract stats")
	tower.set_rune(t.node("fire", 3, {"fire_hit": [t.node("water")]}))
	tower.passives[0] = {"passive": "blood_oath", "tier": 3}
	tower.passives[1] = {"passive": "harvest", "tier": 2}
	tower.blood_oath = 0.12
	tower.attacks = 29
	var before_rune: Dictionary = tower.rune.duplicate(true)
	var before_passives: Array = tower.passives.duplicate(true)
	g.armory[0] = _body("focus", "legendary", 4)
	item = g.armory[0].duplicate(true)
	t.check(g.use_tower_body(0, cell), "higher rarity upgrades existing tower")
	t.check(g.tower_at_cell(cell) == tower and tower.cell == cell, "upgrade preserves tower identity and cell")
	t.check(tower.rune == before_rune and tower.attacks == 29 and tower.passives == before_passives, "upgrade preserves rune tree attack rhythm and passives")
	t.check(is_equal_approx(tower.blood_oath, 0.12), "upgrade preserves accumulated blood progress")
	t.check(tower.tower_class == "focus" and tower.rarity == "legendary" and tower.rolls == item.rolls, "upgrade takes class rarity and rolls")
	g.armory[0] = _body("siege", "epic")
	var snapshot: Dictionary = g.serialize()
	t.check(not g.use_tower_body(0, cell) and g.serialize() == snapshot, "rarity downgrade refused atomically")
	g.armory[0] = _body("siege", "legendary")
	t.check(g.use_tower_body(0, cell) and tower.tower_class == "siege", "equal rarity class replacement allowed")
	for bad in [-1, g.ARMORY_SIZE]:
		snapshot = g.serialize()
		t.check(not g.use_tower_body(bad, cell) and g.serialize() == snapshot, "bad inventory index refused atomically %d" % bad)
	g.armory[0] = t.node("fire")
	snapshot = g.serialize()
	t.check(not g.use_tower_body(0, cell) and g.serialize() == snapshot, "rune cannot be used as body")
	g.armory[0] = _body()
	var blocked: Vector2i = g.map.path[0]
	snapshot = g.serialize()
	t.check(not g.use_tower_body(0, blocked) and g.serialize() == snapshot, "path placement refused atomically")
	if g.world_rt != null:
		var hidden := Vector2i(-999, -999)
		for c in g.map.buildable:
			if not g.cell_visible(c):
				hidden = c
				break
		t.check(hidden != Vector2i(-999, -999), "fixture has hidden build cell")
		snapshot = g.serialize()
		t.check(not g.use_tower_body(0, hidden) and g.serialize() == snapshot, "fog placement refused atomically")
	# Defensive overflow case: stale imported slot counts must not silently discard items.
	# Current authored rarity slots never decrease on a valid equal-or-higher upgrade.
	t.fill_armory(g, true)
	# AV2 / AV11: passives and bodies have their own capacity, so the excess passives need passive room
	var body_at: int = int(g.armory_unlocked.passive)          # the fixture's first body cell
	g.armory[body_at] = _body("volley", "legendary")
	tower.passives = [{"passive": "echo", "tier": 1}, {"passive": "harvest", "tier": 2}, {"passive": "momentum", "tier": 3}, {"passive": "expanse", "tier": 4}]
	snapshot = g.serialize()
	t.check(not g.use_tower_body(body_at, cell) and g.serialize() == snapshot, "overflow exceeding passive room refused atomically")
	g.armory[0] = null
	snapshot = g.serialize()
	t.check(not g.use_tower_body(body_at, cell) and g.serialize() == snapshot, "one passive cell is not enough for two excess passives")
	g.armory[1] = null
	t.check(g.use_tower_body(body_at, cell), "overflow fits once two passive cells are free")
	t.check(tower.passives.size() == 2 and g.armory[0] == {"passive": "momentum", "tier": 3} and g.armory[1] == {"passive": "expanse", "tier": 4}, "excess passives return intact in slot order", str(g.armory.slice(0, 3)) + " " + str(tower.passives))
	t.finish()
