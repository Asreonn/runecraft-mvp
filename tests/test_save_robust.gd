extends RefCounted
## Save robustness (free-model review findings 4–6, 13): "valid-looking but wrong" saves are rejected before
## anything changes, saving is atomic, and a load never drops a rune even with no free cell and a full inventory.

func run(game, t) -> void:
	var good: Dictionary = game.serialize()
	t.check(game.saves.check(good) == "", "fresh save passes check")
	var cases := {
		"v3 without world": func(d): d.erase("world"),
		"tower without cell": func(d): d.towers = [{"rune": null}],
		"tower cell not a pair": func(d): d.towers = [{"cell": [1], "rune": null}],
		"tower rune not a dict": func(d): d.towers = [{"cell": [1, 1], "rune": 5}],
		"inventory too large": func(d): d.inventory = range(40).map(func(_i): return null),
		"craft not a dict": func(d): d.craft = [],
	}
	for name in cases:
		var d: Dictionary = good.duplicate(true)
		cases[name].call(d)
		t.check(game.saves.check(d) != "", "rejected: " + name)
	# atomic save: writes the file, leaves no temporary
	game.wave_state = "build"
	var path: String = t.fixture_dir.path_join("robust_save.json")
	t.check(game.saves.save(path), "save succeeds")
	t.check(FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".tmp"), "atomic save leaves no .tmp")
	t.check(game.saves.read(path) != null, "saved file reads back")
	# no free cell + full inventory + full craft slots: the tower's rune is still kept
	var d2: Dictionary = good.duplicate(true)
	d2.towers = [{"cell": [-999, -999], "rune": {"rune": "fire", "grade": 2, "grafts": {}}, "paid": 4}]
	var full := []
	for i in game.INV_SIZE:
		full.append({"rune": "mana", "grade": 1, "grafts": {}})
	d2.inventory = full
	d2.craft = {"base": {"rune": "ice", "grade": 1, "grafts": {}}, "pending": {}, "output": {"rune": "stone", "grade": 1, "grafts": {}}}
	if game.world_rt != null:                # large world: nothing explored → no buildable cell anywhere
		var r: Rect2i = game.world_rt.vis.rect
		d2.world.explored.runs = [r.size.x * r.size.y]
	var keep: Dictionary = game.wb.buildable.duplicate()
	game.wb.buildable.clear()              # nothing buildable anywhere
	game._clear_run()
	game.wb.buildable.clear()
	var ok: bool = game.saves.restore(d2)
	t.check(ok, "restore runs")
	var all: Array = game.all_items()
	t.check(all.filter(func(n): return n.has("rune")).size() == game.INV_SIZE + 3, "no rune lost on load (24 inventory + base + output + unplaced tower rune)", str(all.size()))
	t.check(game.armory.filter(func(n): return n != null and n.has("tower")).size() == 1, "unplaceable tower body is also recovered")
	t.check(game.unplaced_runes.size() == 1 and game.unplaced_runes[0].rune == "fire", "the unplaceable tower rune is kept in unplaced_runes")
	game._clear_run()
	t.check(game.unplaced_runes.is_empty(), "_clear_run empties unplaced_runes")
	if game.world_rt != null:
		game.world_rt.restore(good.world)
	for c in keep:
		game.wb.buildable[c] = true
	t.finish()
