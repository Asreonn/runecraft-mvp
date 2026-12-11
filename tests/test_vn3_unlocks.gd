extends RefCounted
## VN3-1b: central unlock flags. A real new run starts with Fire/Water/Electric/Ice, one graft layer, no relics and no
## Legendary body; no source produces locked content; the snapshot survives save/load; pre-VN3 saves load fully open;
## Developer Mode (everything()) opens all without becoming progress.
const Unlocks := preload("res://scripts/unlocks.gd")

func run(g, t) -> void:
	t.fresh_all_unlocked = false
	g = await t.fresh_game()
	var u = g.unlocks
	t.check(u != null and not u.all_open, "a new run uses the starting unlocks, not everything")
	var start: Array = ["fire", "water", "electric", "ice"]
	t.check(g.spec.runes.keys().filter(func(r): return u.rune_open(r)) == g.spec.runes.keys().filter(func(r): return r in start),
		"only Fire, Water, Electric and Ice are open", str(u.rune_families))
	# final polish 2026-11-27: First Holy Relic is open from the start (common relics); rarer ones stay Grace nodes
	t.check(u.graft_depth_limit() == 1 and u.artifacts_open() and not u.artifact_rarity_open("rare"), "one graft layer, common relics open, rare locked")
	t.check(not u.body_open("executioner", "legendary"), "the Legendary body is locked")
	t.check(u.filter("rune", ["fire", "volcano", "ice", "mana"]) == ["fire", "ice"], "filter keeps order and drops locked")

	# no content source produces a locked rune family / relic
	t.check(not g.buy_rune("volcano") and g.buy_rune("fire"), "the castle sells open families only")
	var was_open: bool = u.artifacts
	u.artifacts = false                       # the acquisition gate itself still empties every roll
	t.check(g.artifacts.roll("caravan", 3, 0).is_empty(), "relic rolls are empty while relics are locked")
	u.artifacts = was_open
	var leaked: Array = []
	var runes_seen := 0
	for i in 60:
		for o in g.merchants.visit_stock("vn3_probe_%d" % i):
			if o.get("item") is Dictionary and o.item.has("rune"):
				runes_seen += 1
				if not u.rune_open(str(o.item.rune)): leaked.append(o.item.rune)
			if str(o.get("type", "")) == "artifact": leaked.append(o.get("artifact"))
	t.check(runes_seen > 0 and leaked.is_empty(), "60 merchant visits sell no locked rune and no relic", "%d runes, leaked %s" % [runes_seen, str(leaked)])
	var pool_ids: Array = []
	for i in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var ids: Array = u.filter("rune", g.spec.runes.keys())
		pool_ids.append(ids[rng.randi_range(0, ids.size() - 1)])
	t.check(pool_ids.all(func(r): return r in start), "reward pools draw only open families")

	# depth lock: a donor that already carries a graft would make a second layer
	g.craft.base = {"rune": "fire", "grade": 3, "grafts": {}}
	var deep_donor := {"rune": "electric", "grade": 3, "grafts": {"chain": [{"rune": "ice", "grade": 2, "grafts": {}}]}}
	var flat_donor := {"rune": "electric", "grade": 3, "grafts": {}}
	t.check(not g.graft_check("burn", deep_donor)[0], "a second graft layer is refused while depth is locked")
	t.check(g.graft_check("burn", flat_donor)[0], "a single graft layer is allowed")

	# grants (future Grace Tree) and save round trip
	t.check(u.grant("rune_families", "volcano") and not u.grant("rune_families", "volcano"), "grant is idempotent")
	u.grant("max_graft_depth", 2)
	t.check(g.save_game(t.fixture_dir + "/vn3_unlocks.json"), "save with an unlock snapshot")
	g = await t.fresh_game()
	t.check(g.load_game(t.fixture_dir + "/vn3_unlocks.json"), "load the save")
	t.check(g.unlocks.rune_open("volcano") and g.unlocks.graft_depth_limit() == 2 and not g.unlocks.rune_open("mana"),
		"the snapshot survives save/load", str(g.unlocks.serialize()))

	# pre-VN3 save (no "unlocks" key) loads fully open: an old run never loses content
	var f := FileAccess.open(t.fixture_dir + "/vn3_unlocks.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d.erase("unlocks")
	f = FileAccess.open(t.fixture_dir + "/vn3_unlocks_legacy.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	t.check(g.load_game(t.fixture_dir + "/vn3_unlocks_legacy.json") and g.unlocks.all_open, "a pre-VN3 save loads with everything open")
	t.check(Unlocks.check_blob({"rarity_access": ["mythic"]}) != "" and Unlocks.check_blob({"max_graft_depth": 0}) != "", "damaged snapshots are refused")
	t.check(Unlocks.everything().all_open and not Unlocks.starting().all_open, "Developer Mode opens everything; a new run does not")
	t.fresh_all_unlocked = true
	t.finish()
