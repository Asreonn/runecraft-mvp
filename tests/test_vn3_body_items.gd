extends RefCounted
## VN3-2c / VN3-2d: body items. Buying a body takes Mana Stones and puts {tower: body, grade} in the armory (locked
## bodies are not sold); placing it builds that body; 2x the same body + grade merge one grade up (armory and onto a
## placed tower, rune kept); another body swaps in and the old one returns as an item; G5 never merges further;
## a pre-v12 save migrates classes → bodies and refunds passives in Mana Stones without losing anything.
const Bodies := preload("res://scripts/bodies.gd")
const Towers := preload("res://scripts/towers.gd")


func _free_cell(g) -> Vector2i:
	var cells: Array = g.wb.buildable.keys().filter(func(c): return g.cell_visible(c) and g.tower_at_cell(c) == null and g.merchants.at_cell(c) == "")
	cells.sort_custom(func(a, b): return a.y < b.y if a.y != b.y else a.x < b.x)
	return cells[0]


func run(g, t) -> void:
	t.fresh_all_unlocked = false
	g = await t.fresh_game()
	g.stones = 5000
	var before: int = g.stones
	t.check(not g.buy_body("executioner"), "a locked Legendary body is not sold")
	var price: int = g.body_price("hunter")
	t.check(g.buy_body("hunter") and g.stones == before - price, "buying a body takes its Mana Stone price")
	var idx: int = g.armory.find_custom(func(x): return x is Dictionary and str(x.get("tower", "")) == "hunter")
	t.check(idx >= 0 and int(g.armory[idx].grade) == 1 and not g.armory[idx].has("rarity"), "the item is {tower: body, grade}; rarity is the body's, never rolled")
	t.check(g.body_price("hunter") > g.body_price("sentinel"), "an Uncommon body costs more than a Common one")

	# place, then merge an equal body onto the placed tower (its rune stays)
	var c := _free_cell(g)
	t.check(g.use_tower_body(idx, c), "placing a body item builds that body")
	var tw = g.tower_at_cell(c)
	t.check(tw != null and tw.body_id == "hunter" and tw.body_grade == 1, "the placed tower is a G1 Hunter")
	tw.set_rune({"rune": "fire", "grade": 2, "grafts": {}})
	g.buy_body("hunter")
	idx = g.armory.find_custom(func(x): return x is Dictionary and str(x.get("tower", "")) == "hunter")
	t.check(g.use_tower_body(idx, c) and tw.body_grade == 2 and tw.rune != null and str(tw.rune.rune) == "fire", "an equal body merges onto the tower: G2, rune kept")

	# merge two G1 bodies in the armory
	g.buy_body("sentinel")
	g.buy_body("sentinel")
	var s: Array = []
	for i in g.armory.size():
		if g.armory[i] is Dictionary and str(g.armory[i].get("tower", "")) == "sentinel": s.append(i)
	t.check(s.size() == 2 and g.store.combine_armory(s[0], s[1]), "two equal G1 bodies combine in the armory")
	t.check(int(g.armory[s[0]].grade) == 2 and g.armory[s[1]] == null, "one G2 body remains, the other cell is free")
	t.check(not g.store.combine_armory(s[0], s[0]), "an item never combines with itself")

	# swap: another body onto the tower returns the old body as an item
	var free_before: int = g.armory.count(null)
	t.check(g.use_tower_body(s[0], c) and tw.body_id == "sentinel" and tw.body_grade == 2, "another body swaps onto the tower")
	var back: int = g.armory.find_custom(func(x): return x is Dictionary and str(x.get("tower", "")) == "hunter")
	t.check(back >= 0 and int(g.armory[back].grade) == 2 and g.armory.count(null) == free_before, "the old body returns to the armory, nothing is lost")
	t.check(tw.rune != null and str(tw.rune.rune) == "fire", "the rune stays on the tower through the swap")

	# G5 cap
	g.armory[back] = {"tower": "hunter", "grade": 5}
	var other: int = g.armory.find(null)
	g.armory[other] = {"tower": "hunter", "grade": 5}
	t.check(not g.store.combine_armory(back, other), "G5 bodies do not merge further")

	# save / load keeps bodies
	t.check(g.save_game(t.fixture_dir + "/vn3_bodies.json"), "save with body towers")
	g = await t.fresh_game()
	t.check(g.load_game(t.fixture_dir + "/vn3_bodies.json"), "load it")
	tw = g.tower_at_cell(c)
	t.check(tw != null and tw.body_id == "sentinel" and tw.body_grade == 2 and tw.rune != null, "a loaded tower keeps its body, grade and rune")

	# pre-v12 migration: legacy class tower with passives + legacy armory items
	var f := FileAccess.open(t.fixture_dir + "/vn3_bodies.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d.version = 11
	d.erase("unlocks")
	for row in d.towers:
		row.erase("body")
		row.erase("grade")
		row["class"] = "siege"
		row["rarity"] = "rare"
		row["rolls"] = {"attack": 1.05, "power": 1.05, "range_add": 0.0}
		row["passives"] = [{"passive": "echo", "tier": 2}]
	for i in d.armory.size():
		if d.armory[i] is Dictionary and d.armory[i].has("tower"):
			d.armory[i] = {"tower": "volley", "rarity": "common", "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}, "paid": 30}
	var pi: int = d.armory.find(null)
	d.armory[pi] = {"passive": "momentum", "tier": 1}
	var stones_before := int(d.stones)
	f = FileAccess.open(t.fixture_dir + "/vn3_bodies_v11.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	t.check(g.load_game(t.fixture_dir + "/vn3_bodies_v11.json"), "a pre-v12 save with classes and passives loads")
	tw = g.tower_at_cell(c)
	t.check(tw != null and tw.body_id == "sentinel" and tw.body_grade == 3 and tw.passives.is_empty() and tw.rune != null, "siege/rare → Sentinel G3, passives removed, rune kept", "%s G%d" % [tw.body_id, tw.body_grade] if tw != null else "")
	t.check(g.armory.filter(func(x): return x is Dictionary and x.has("tower")).all(func(x): return Towers.is_v2_body(x) and str(x.tower) == "prism"), "stored volley bodies became Prism body items")
	t.check(not g.armory.any(func(x): return Towers.is_passive(x)), "no passive survives the migration")
	var m: Dictionary = g.bodies_migration
	t.check(int(m.passives) == 2 and int(m.stones) > 0 and g.stones == stones_before + int(m.stones), "passives are refunded in Mana Stones", str(m))
	t.check(g.unlocks.all_open, "the old run keeps all content open")
	t.fresh_all_unlocked = true
	t.finish()
