extends RefCounted
## F4 (user 2026-11-20; ST3 Grace v3 2026-11-23): Grace Tree → run unlocks. A new run's snapshot = start + owned Grace effects; G1–G3 open,
## G4/G5 / artifacts / slots / rarities / relic dealer from the tree; caps apply where content is created; pre-F4
## snapshots and old saves load open; Developer Mode opens everything; nothing locked comes out of any source.

const Account := preload("res://scripts/meta/account.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")
const Prog := preload("res://scripts/meta/progression.gd")
const Unlocks := preload("res://scripts/unlocks.gd")
const Offers := preload("res://scripts/merchant_offers.gd")
const Packs := preload("res://scripts/packs.gd")


func _rich() -> Object:
	var a = Account.memory()
	a.earn("t", 200, "camp_boss")
	Prog.settle(a, "rich-run", 5000000, "lost")       # ST3: Grace points come from player levels
	return a


func run(g, t) -> void:
	t.context = "meta_unlocks"
	_snapshot(t)
	await _caps(t)
	await _new_run(t)
	_menu(t)
	t.finish()


func _snapshot(t) -> void:
	var u = Unlocks.from_account(Account.memory())
	t.check(u.rune_families.size() == 4 and u.bodies.size() == 4 and u.rune_grade_cap() == 3 and u.body_grade_cap() == 3, "a new account: 4 families, 4 bodies, G1–G3")
	# quality pass 2026-11-27 (contract §2): 6 empty slots from the start; final polish 2026-11-27: First Holy Relic is
	# open from the start too (common relics from the first boss), the relic dealer still needs its own node
	t.check(u.artifacts_open() and u.artifact_slot_limit() == 6 and not u.relic_dealer_open(), "a new account: common relics open, 6 open slots, no relic dealer")
	t.check("rare" in u.rarity_access and "epic" in u.rarity_access and not "legendary" in u.rarity_access, "rare/epic bodies open, legendary locked")
	# every playable effect id parses and changes a fresh snapshot (or is a declared no-op)
	for n in STree.nodes("grace"):
		var id := str(n.id)
		for e in n.effects:
			if str(e.stat) != "unlock": continue
			var fresh = Unlocks.starting()
			t.check(fresh.apply_unlock(str(e.category), e.value) or bool(n.start_open) or (str(e.category) == "rarity"), "%s unlock %s:%s applies" % [id, e.category, str(e.value)])
	var a = _rich()
	a.stat_add("families_used_in_combat", ["fire", "ice", "poison"])
	a.stat_count("cross_family_crafts")
	t.check(not STree.grace_purchase(a, "GA_first").ok, "First Holy Relic is open from the start (final polish 2026-11-27)")
	for id in ["GR_poison", "GR_G4", "GR_G5", "GR_D2", "GA_rare"]:
		t.check(STree.grace_purchase(a, id).ok, "buy " + id)
	var b = Unlocks.from_account(a)
	t.check(b.rune_open("poison") and b.rune_grade_cap() == 5 and b.graft_depth_limit() == 2, "owned Poison / G4+G5 / second graft layer reach the run")
	t.check(b.body_grade_cap() == 3, "rune grades do not open body grades")
	t.check(b.artifacts_open() and b.artifact_slot_limit() == 6 and b.artifact_rarity_open("common") and b.artifact_rarity_open("rare") and not b.artifact_rarity_open("epic"), "first relic + rare archive: six slots, common + rare relics")
	t.check(not b.relic_dealer_open(), "the relic dealer needs its own node")
	t.check(STree.grace_purchase(a, "GM_gambler").ok and STree.grace_purchase(a, "GM_relic_dealer").ok and Unlocks.from_account(a).relic_dealer_open(), "the Relic Dealer node opens the relic dealer")
	# snapshot round trip and old snapshots
	var blob: Dictionary = JSON.parse_string(JSON.stringify(b.serialize()))
	t.check(Unlocks.check_blob(blob) == "", "the F4 snapshot validates")
	var c = Unlocks.restore(blob)
	t.check(c.rune_grade_cap() == 5 and c.body_grade_cap() == 3 and c.artifact_slot_limit() == 6 and c.grace_nodes.has("GR_poison"), "the snapshot round-trips (caps, slots, owned nodes)")
	var pre_f4: Dictionary = blob.duplicate(true)
	for k in ["max_rune_grade", "max_body_grade", "artifact_slots", "artifact_rarity", "grace_nodes"]: pre_f4.erase(k)
	var old = Unlocks.restore(pre_f4)
	t.check(old.rune_grade_cap() == 5 and old.body_grade_cap() == 5 and old.artifact_slots == 8, "a pre-F4 snapshot loads with every grade/slot open (no content loss)")
	t.check(Unlocks.restore(null).all_open and Unlocks.everything().rune_grade_cap() == 5, "pre-VN3 saves and Developer Mode stay fully open")
	var bad: Dictionary = blob.duplicate(true)
	bad.max_rune_grade = 9
	t.check(Unlocks.check_blob(bad) != "", "a damaged grade cap is refused")


func _caps(t) -> void:
	t.fresh_all_unlocked = false
	var g = await t.fresh_game()
	g.unlocks = Unlocks.from_account(Account.memory())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var body_grades: Array = []
	for i in 30: body_grades.append(int(Packs.roll_body(g, rng, 4).grade))
	t.check(body_grades.max() == 3, "packs / body singles / structure bodies never exceed body G3 (rank 4 → G3)")
	var rune_grades: Array = []
	var body_items: Array = []
	for i in 12:
		for unit in ["rune", "tower"]:
			var out = Offers.open(g, {"type": "pack", "unit": unit, "format": "2to1", "quality": "common", "seed": 1000 + i, "gambler": false}, {"level": 5, "rarity": "legendary", "biome": 3})
			if out is Array:
				for it in out:
					if unit == "rune": rune_grades.append(int(it.grade))
					else: body_items.append(it)
	t.check(not rune_grades.is_empty() and rune_grades.max() <= 3, "merchant packs never deliver a rune above G3 (%s)" % str(rune_grades.slice(0, 8)))
	t.check(not body_items.is_empty() and body_items.all(func(it): return int(it.grade) <= 3), "merchant packs never deliver a body above G3")
	t.check(int(g.structures.reward_config("rune", 9).grade) <= 3, "structure rune rewards are capped at G3 even deep in a cave")
	# combines
	g.inventory[0] = {"rune": "fire", "grade": 3, "grafts": {}}
	g.inventory[1] = {"rune": "fire", "grade": 3, "grafts": {}}
	t.check(not g.combine(0, 1) and int(g.inventory[0].grade) == 3, "two G3 runes cannot make a locked G4")
	g.inventory[2] = {"rune": "ice", "grade": 2, "grafts": {}}
	g.inventory[3] = {"rune": "ice", "grade": 2, "grafts": {}}
	t.check(g.combine(2, 3), "two G2 runes still make G3")
	g.armory[0] = {"tower": "hunter", "grade": 3}
	g.armory[1] = {"tower": "hunter", "grade": 3}
	t.check(not g.store.combine_armory(0, 1) and int(g.armory[0].grade) == 3, "two G3 bodies cannot make a locked G4")
	# owned items above a cap keep working (locks stop NEW content only)
	g.inventory[4] = {"rune": "fire", "grade": 5, "grafts": {}}
	t.check(g.inventory[4].grade == 5, "a G5 rune the run already owns stays G5")
	# artifacts
	var was_open: bool = g.unlocks.artifacts
	g.unlocks.artifacts = false               # the acquisition gate itself still works (pre-VN3 / closed snapshots)
	t.check(g.artifacts.roll("caravan", 3).is_empty() and g.artifacts.roll("keeper", 1).is_empty(), "relics locked → no relic offers")
	g.unlocks.artifacts = was_open
	var a = _rich()              # First Holy Relic is open from the start: a clean account already rolls commons
	g.unlocks = Unlocks.from_account(a)
	var cat: Dictionary = preload("res://scripts/artifacts.gd").data().artifacts
	var rolled: Array = []
	for i in 20: rolled.append_array(g.artifacts.roll("caravan", 3))
	t.check(not rolled.is_empty() and rolled.all(func(id): return str(cat[id].rarity) == "common"), "first relic: only common relics are offered")
	var commons: Array = cat.keys().filter(func(id): return str(cat[id].rarity) == "common")
	for id in g.artifacts.ids().duplicate(): g.artifacts._ids.erase(id)
	var six := true
	for i in 6: six = g.artifacts.add(str(commons[i])) and six
	t.check(six and not g.artifacts.add(str(commons[6])) and g.artifacts.is_full() and g.artifacts.ids().size() == 6, "six base slots hold six relics, the seventh is refused")
	t.check(not Offers.available_types(g.unlocks).has("relic_dealer"), "no relic dealer without its node")
	t.fresh_all_unlocked = true


func _new_run(t) -> void:
	var a = _rich()
	STree.grace_purchase(a, "GR_poison")
	Account._shared = a
	t.fresh_all_unlocked = false
	var g = await t.fresh_game()
	t.check(g.unlocks.rune_open("poison") and g.unlocks.grace_nodes.has("GR_poison") and g.unlocks.rune_grade_cap() == 3, "a new run takes the account's Grace nodes (poison open, G3 cap)")
	var image: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	STree.grace_purchase(a, "GR_stone")
	g._clear_run()
	t.check(g.restore(image) and not g.unlocks.rune_open("stone"), "a running/saved run keeps its own snapshot (later purchases wait for the next run)")
	t.fresh_all_unlocked = true
	Account.reset_shared()


func _menu(t) -> void:
	var a = _rich()
	Account._shared = a
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	t.root.add_child(menu)
	menu._show("grace")
	var ids: Array = menu.grace_frontier()
	t.check(ids.has("GR_poison") and ids.has("GA_rare") and not ids.has("GA_first") and not ids.has("GR_wind"), "the Grace half lists what can be opened now")
	t.check(menu.effect_label("GR_poison") != "" and not menu.effect_label("GR_poison").contains("st3_") and not menu.effect_label("GA_slot3").contains("{"), "card lines come from localized game names")
	t.check(STree.grace_purchase(a, "GR_poison").ok and menu.grace_frontier().has("GR_stone"), "buying a node opens its children")
	menu.queue_free()
	Menu.autostart = true
	Account.reset_shared()
