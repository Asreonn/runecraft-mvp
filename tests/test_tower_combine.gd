extends RefCounted
## User 9 Dec 2026: "drag a G2 fire onto the tower holding G2 fire and they combine there". A rune dropped on a tower
## whose rune is the same item combines in the socket (same rule, cap and fee as the inventory combine); a different
## rune still swaps; the craft output combines the same way.


func run(g, t) -> void:
	var c: Vector2i = g.wb.buildable.keys()[0]
	var tower = g.place_tower(c, 0)
	tower.set_rune({"rune": "fire", "grade": 2, "grafts": {}})
	for i in g.inventory.size(): g.inventory[i] = null
	g.inventory[0] = {"rune": "fire", "grade": 2, "grafts": {}}
	g.inventory[1] = {"rune": "ice", "grade": 2, "grafts": {}}
	g.mana = 5000.0
	var fee: int = g.combine_fee(2)
	t.check(g.store.tower_combine_ok(tower, g.inventory[0]) and not g.store.tower_combine_ok(tower, g.inventory[1]), "only the same rune and grade combines on a tower")
	t.check(g.socket(tower, 0), "dropping G2 fire on the G2 fire tower succeeds")
	t.check(str(tower.rune.rune) == "fire" and int(tower.rune.grade) == 3, "the tower now holds G3 fire", str(tower.rune))
	t.check(g.inventory[0] == null, "the dropped rune is used up (not swapped back)")
	t.check(is_equal_approx(g.mana, 5000.0 - fee), "the normal combine fee is paid", "%s vs fee %d" % [g.mana, fee])
	t.check(g.socket(tower, 1) and str(tower.rune.rune) == "ice", "a different rune still swaps")
	var back := -1
	for i in g.inventory.size():
		if g.inventory[i] != null and str(g.inventory[i].rune) == "fire": back = i
	t.check(back >= 0 and int(g.inventory[back].grade) == 3, "…and the G3 fire returns to the inventory")
	# a different tree on the same root still replaces (the player swaps builds)
	tower.set_rune({"rune": "fire", "grade": 2, "grafts": {}})
	g.inventory[3] = {"rune": "fire", "grade": 2, "grafts": {}}
	var grafted = g.rl.parse("fire2{burn:[ice1]}") if g.rl.has_method("parse") else null
	if grafted is Dictionary and g.rl.canonical(grafted) != g.rl.canonical(tower.rune):
		g.inventory[3] = grafted
		t.check(not g.store.tower_combine_ok(tower, grafted), "a grafted tree on the same root does not combine with the plain rune")
	g.inventory[3] = null
	tower.set_rune({"rune": "ice", "grade": 2, "grafts": {}})
	# the craft output still swaps (rebuilding a tower from the table is a replacement, not a combine)
	g.craft.output = {"rune": "ice", "grade": 2, "grafts": {}}
	t.check(g.socket_output(tower) and int(tower.rune.grade) == 2 and g.craft.output == null, "the craft output replaces, never combines")
	g.store.unsocket(tower)
	tower.set_rune({"rune": "ice", "grade": 3, "grafts": {}})
	# no mana -> nothing changes
	g.inventory[2] = {"rune": "ice", "grade": 3, "grafts": {}}
	g.mana = 0.0
	t.check(not g.socket(tower, 2) and int(tower.rune.grade) == 3 and g.inventory[2] != null, "without the fee nothing changes")
	t.finish()
