extends RefCounted
## VN3-2b: v2 body item flow (the legacy class-item upgrade ladder and its passive-overflow bookkeeping
## went with the passive system; legacy class towers stay only as the neutral sim tower and in migration).
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")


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
		t.check(tw.body_id == str(Bodies.data().legacy_class_map.get(cls, "hunter")) and tw.body_grade == 1, cls + " build maps to its G1 body")
		t.check(g.stones == wallet - cost and g.economy.tower_buys == buys + 1, cls + " build keeps purchase price growth")
	var cell: Vector2i = g.wb.buildable.keys()[0]
	g.armory[0] = {"tower": "sentinel", "grade": 2, "paid": 7}
	var item: Dictionary = g.armory[0].duplicate(true)
	var wallet := [g.mana, g.stones, g.economy.tower_buys]
	t.check(g.use_tower_body(0, cell), "paid body places on explored free build cell")
	var tower = g.tower_at_cell(cell)
	if not t.check(tower != null, "body created tower"):
		t.finish()
		return
	t.check(g.armory[0] == null and [g.mana, g.stones, g.economy.tower_buys] == wallet, "body consumes item without extra charge or build purchase")
	t.check(tower.body_id == "sentinel" and tower.body_grade == 2 and int(tower.get_meta("paid", 0)) == 7, "placed body uses exact item identity and paid price")
	tower.set_rune(t.node("fire", 3, {"fire_hit": [t.node("water")]}))
	tower.attacks = 29
	var before_rune: Dictionary = tower.rune.duplicate(true)
	# merge: 2x the same body at the same grade -> one grade up, rune tree and rhythm preserved
	g.armory[0] = {"tower": "sentinel", "grade": 2, "paid": 5}
	t.check(g.use_tower_body(0, cell), "same body same grade merges")
	t.check(g.tower_at_cell(cell) == tower and tower.cell == cell, "merge preserves tower identity and cell")
	t.check(tower.rune == before_rune and tower.attacks == 29, "merge preserves rune tree and attack rhythm")
	t.check(tower.body_id == "sentinel" and tower.body_grade == 3 and int(tower.get_meta("paid", 0)) == 12, "merge raises the grade and accumulates the paid price")
	# merge at the cap is refused atomically (a G5 tower with a G5 item of the same body)
	var keep_grade: int = tower.body_grade
	tower.configure_body("sentinel", 5)
	g.armory[0] = {"tower": "sentinel", "grade": 5}
	var snapshot: Dictionary = g.serialize()
	t.check(not g.use_tower_body(0, cell) and g.serialize() == snapshot, "G5 merge refused atomically")
	tower.configure_body("sentinel", keep_grade)
	# swap: another body replaces the tower's, the old body returns to the consumed item's own cell
	g.armory[0] = {"tower": "hunter", "grade": 1, "paid": 4}
	t.check(g.use_tower_body(0, cell), "different body swaps")
	t.check(tower.body_id == "hunter" and tower.body_grade == 1 and tower.rune == before_rune, "swap takes the new body and keeps the rune")
	t.check(g.armory[0] == {"tower": "sentinel", "grade": 3, "paid": 12}, "swap returns the old body to the armory, never losing it")
	for bad in [-1, g.ARMORY_SIZE]:
		snapshot = g.serialize()
		t.check(not g.use_tower_body(bad, cell) and g.serialize() == snapshot, "bad inventory index refused atomically %d" % bad)
	g.armory[0] = t.node("fire")
	snapshot = g.serialize()
	t.check(not g.use_tower_body(0, cell) and g.serialize() == snapshot, "rune cannot be used as body")
	g.armory[0] = {"tower": "hunter", "grade": 1}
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
	# A full armory still allows a swap: the consumed item frees its own cell for the returning body.
	t.fill_armory(g, true)
	g.armory[0] = {"tower": "hunter", "grade": 2}
	snapshot = g.serialize()
	t.check(g.use_tower_body(0, cell) and g.armory[0] == {"tower": "hunter", "grade": 1, "paid": 4}, "full armory swap returns the old body into the freed cell", str(g.armory[0]))
	t.finish()
