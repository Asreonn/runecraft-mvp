extends RefCounted
## Run v3 İP 8 faith tree engine (scripts/meta/faith_tree.gd, data/meta/faith_tree_v1.json): ranks, rights, the
## one-mechanic-per-run rule, keystone exclusivity, respec, mod entries and unlocks.

const FT = preload("res://scripts/meta/faith_tree.gd")
const RunV3 = preload("res://scripts/run_v3.gd")
const Account = preload("res://scripts/meta/account.gd")


func run(game, t) -> void:
	t.check(FT.nodes().size() >= 130, "faith tree data loaded", str(FT.nodes().size()))
	var acc = Account.memory()
	t.check(FT.owned(acc, "FIRE_ROOT") and FT.owned(acc, "TOWER_ROOT"), "start roots are owned", "")
	t.check(FT.can_buy(acc, "FIRE_K1") == "ft_need_faith", "no faith, no rank", FT.can_buy(acc, "FIRE_K1"))
	RunV3.earn_faith(acc, 75.0)                  # ranks 30 + 45 (user 14 Dec: dearer tree)
	t.check(FT.buy(acc, "FIRE_K1") and FT.rank(acc, "FIRE_K1") == 1, "rank 1 bought", "")
	t.check(is_equal_approx(float(RunV3.faith_store(acc).faith), 45.0), "30 faith spent", str(RunV3.faith_store(acc).faith))
	t.check(FT.buy(acc, "FIRE_K1") and FT.rank(acc, "FIRE_K1") == 2, "rank 2 (45)", "")
	t.check(FT.can_buy(acc, "FIRE_KEY") == "ft_unreachable", "keystone needs its path", FT.can_buy(acc, "FIRE_KEY"))
	# mod entries scale with the rank
	var es := FT.mod_entries(acc)
	var burn := es.filter(func(e): return e.stat == "damage" and e.get("filter", {}).get("status", "") == "burn")
	t.check(burn.size() == 1 and is_equal_approx(float(burn[0].value), 0.12), "Fire k1 x2 ranks = +12 % burn damage", str(burn))
	# mechanics need a right, and only one new mechanic between two runs
	RunV3.earn_faith(acc, 2000.0)
	for id in ["FIRE_K2", "AXIS_TICK_E1", "AXIS_TICK_E2"]:
		while FT.can_buy(acc, id) == "": FT.buy(acc, id)
	t.check(FT.can_buy(acc, "POISON_M") == "", "Poison mechanic reachable and affordable with a right", FT.can_buy(acc, "POISON_M"))
	t.check(FT.buy(acc, "POISON_M"), "Poison unlocked", "")
	var other := ""
	for n: Dictionary in FT.nodes():
		if str(n.kind) == "mechanic" and not FT.owned(acc, str(n.id)) and FT.reachable(acc, str(n.id)):
			other = str(n.id); break
	if other != "":
		t.check(FT.can_buy(acc, other) == "ft_one_per_run", "second mechanic waits for the next run", FT.can_buy(acc, other))
		FT.on_run_start(acc)
		t.check(FT.can_buy(acc, other) in ["", "ft_need_right"], "a new run reopens the window", FT.can_buy(acc, other))
	t.check(FT.unlocks(acc).any(func(u): return u.type == "rune_family" and u.value == "poison"), "owned mechanic unlocks poison", "")
	var u = FT.build_unlocks(acc)
	t.check("poison" in u.rune_families and "sentinel" in u.bodies and "hunter" in u.bodies and not "prism" in u.bodies, "v3 unlocks: tree families, two start bodies", str(u.bodies))
	t.check("rune_spring" in FT.open_list(acc, "map_element"), "start map elements open", str(FT.open_list(acc, "map_element")))
	# respec refunds power ranks, keeps mechanics
	var before := float(RunV3.faith_store(acc).faith)
	var back := FT.respec(acc)
	t.check(back > 0.0 and FT.rank(acc, "FIRE_K1") == 0 and FT.owned(acc, "POISON_M"), "respec refunds power, keeps mechanics", "%f" % back)
	t.check(is_equal_approx(float(RunV3.faith_store(acc).faith), before + back), "refund lands in the wallet", "")
	# migration (plan §9): runs once, credits faith for the old level
	var old = Account.memory()
	t.check(FT.migrate(old) and not FT.migrate(old), "migration runs once", "")
	t.check(float(RunV3.faith_store(old).total) == 0.0, "fresh account does not receive migration Faith", "")
	var returning = Account.memory()
	returning.data.grace_v3.owned = ["GR_G4", "GT_B4", "GR_D2", "GM_rune_trader", "GM_relic_dealer"]
	t.check(FT.migrate(returning), "F07: returning account migrates")
	var recovered = FT.build_unlocks(returning)
	t.check(recovered.rune_grade_cap() == 4 and recovered.body_grade_cap() == 4 and recovered.graft_depth_limit() >= 2,
		"F07: migration preserves earned grade and graft ceilings")
	t.check("rune_merchant" in FT.open_list(returning, "merchant") and "packer" in FT.open_list(returning, "merchant"),
		"F07: migration preserves professions by their live IDs")
	t.finish()
