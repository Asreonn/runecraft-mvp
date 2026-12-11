extends RefCounted
## ST3 (2026-11-23) two skill trees v3: player level + idempotent run settlement, Grace (Lütuf) purchases and their real
## unlock payloads, Specialization allocation / refund / reset with whole-build validation (exclusive keystones both
## ways, derived artifact-slot constraint both ways, rune-pool exclusion vs rune-dependent nodes both ways), the
## run-time edit lock, run snapshot, account v1 → v2 migration and save round trips. The settle_paths context runs
## the REAL settlement routes (castle fall, New Run over a save, End Run, quit-from-menu) against a live game.

const Account := preload("res://scripts/meta/account.gd")
const Prog := preload("res://scripts/meta/progression.gd")
const ST := preload("res://scripts/meta/tree_engine.gd")
const Unlocks := preload("res://scripts/unlocks.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")


func _rich(kills := 0, hrp := 0) -> Object:
	var a = Account.memory()
	if hrp > 0: a.earn("t-hrp", hrp, "test")
	if kills > 0: Prog.settle(a, "run-fixture", kills, "lost")
	return a


## Buy every Grace node in data order, repeating passes until nothing more can be bought.
func _buy_all(a) -> int:
	var bought := 0
	var again := true
	while again:
		again = false
		for n in ST.nodes("grace"):
			if ST.grace_state(a, str(n.id)).state == "available" and ST.grace_purchase(a, str(n.id)).ok:
				bought += 1
				again = true
	return bought


func run(g, t) -> void:
	t.context = "trees_v3/level"
	var a = Account.memory()
	t.check(Prog.level(a) == 1 and Prog.points_earned(a) == 0 and Prog.total_kills(a) == 0, "a new account: level 1, 0 points, 0 kills")
	var top := Prog.max_level()
	t.check(top == 1 + Prog.grace_points_total() and top > 40, "max level = 1 + every purchasable Grace point (%d)" % top)
	var need2 := Prog.xp_to_next(1)
	var need3 := Prog.xp_to_next(2)
	# 4 Dec (user): every level is a new mechanic — few levels per run, a gentle rise (no steep late slowdown)
	t.check(need2 > 0 and need3 >= need2 and Prog.xp_to_next(40) > need2 and Prog.xp_to_next(40) < 4 * need2,
		"levels get a little dearer, never a wall (%d, %d … %d)" % [need2, need3, Prog.xp_to_next(40)])
	t.check(Prog.level_info(160).level <= 5, "a ~160-kill first run gives at most 4 new Grace points (level %d)" % Prog.level_info(160).level)
	var r: Dictionary = Prog.settle(a, "run-A", need2 + need3 + 1, "lost")
	t.check(int(r.credited) == need2 + need3 + 1 and int(r.levels_gained) == 2 and Prog.level(a) == 3 and Prog.points_earned(a) == 2, "one run crosses two levels: +2 Grace points", str(r))
	var r2: Dictionary = Prog.settle(a, "run-A", need2 + need3 + 1, "lost")
	t.check(int(r2.credited) == 0 and Prog.total_kills(a) == need2 + need3 + 1, "settling the same finished run again adds nothing (run id is final)")
	t.check(int(Prog.settle(a, "run-A", 99999, "abandoned").credited) == 0, "a final run never credits more (older save of a finished run)")
	var b = Account.memory()
	Prog.settle(b, "run-B", 50, "")
	Prog.settle(b, "run-B", 80, "")
	var rb: Dictionary = Prog.settle(b, "run-B", 70, "replaced")
	t.check(Prog.total_kills(b) == 80 and bool(rb.final), "interim settles credit only the growth (max kills), then the run closes", str(Prog.total_kills(b)))
	var info: Dictionary = Prog.level_info(Prog.total_kills(a))
	t.check(int(info.level) == 3 and int(info.into) == 1 and int(info.need) == Prog.xp_to_next(3), "level info: progress inside the level")
	t.check(Prog.take_level_notice(a) == 2 and Prog.take_level_notice(a) == 0, "level-up notice once")

	t.context = "trees_v3/grace"
	var fresh = Account.memory()
	for id in ["G00", "GR_fire", "GR_water", "GR_electric", "GR_ice", "GT_hunter", "GT_ricochet", "GT_prism", "GT_sentinel", "GM_rune_trader"]:
		t.check(ST.grace_state(fresh, id).state == "owned", "start-open for free: " + id)
	t.check(ST.grace_spent(fresh) == 0, "start-open nodes cost nothing")
	t.check(ST.grace_state(fresh, "GR_poison").reason == "st3_err_points", "no level → no points")
	var full = _rich(Prog.level_info(0).max * 0 + 10000000)
	t.check(Prog.level(full) == top, "enough kills reach the max level")
	var bought := _buy_all(full)
	var all_owned := true
	for n in ST.nodes("grace"):
		if ST.grace_state(full, str(n.id)).state != "owned" and not n.has("requirements"): all_owned = false
	t.check(all_owned and ST.grace_available(full) >= 0, "every Grace node without an experience gate can be bought with the max-level points (%d bought, %d left)" % [bought, ST.grace_available(full)])
	for st in ["families_used_in_combat", "bodies_used_in_combat"]:
		full.data.stats[st] = ["fire", "water", "ice", "electric", "poison", "stone", "x", "y"]
	full.data.stats.cross_family_crafts = 3
	full.data.stats.camp_bosses_defeated = 9
	full.data.stats.maps_completed = 3
	bought += _buy_all(full)
	t.check(ST.grace_completion(full) == 1.0 and ST.grace_available(full) == 0, "with the experience gates met the whole lower tree is owned and the points match exactly (completion 100%)", str([ST.grace_completion(full), ST.grace_available(full)]))
	var u = Unlocks.from_account(fresh)
	t.check(u.v3 and u.rune_open("fire") and not u.rune_open("poison") and u.merchant_open("rune_trader") and not u.merchant_open("gambler"), "start snapshot: start runes + the rune trader only")
	t.check(not u.feature("targeting") and not u.feature("shop_reroll") and not u.feature("speed5") and u.artifacts_open() and not u.artifact_rarity_open("rare"), "start snapshot: no optional features; common relics open (First Holy Relic starts open), rare not")
	var uf = Unlocks.from_account(full)
	var runes_ok := true
	for r_id in ST.all_runes():
		if not uf.rune_open(str(r_id)): runes_ok = false
	t.check(runes_ok and uf.body_open("executioner", "legendary") and uf.rune_grade_cap() == 5 and uf.body_grade_cap() == 5 and uf.graft_depth_limit() == 3, "full tree: every rune, the legendary body, G5 / body V, graft depth 3")
	t.check(uf.artifact_slot_limit() == 8 and uf.artifact_rarity_open("legendary") and uf.relic_dealer_open() and uf.merchant_host_limit(2) == 2, "full tree: 8 relic slots, legendary relics, relic dealer, two hosted merchants")
	t.check(uf.feature("targeting") and uf.feature("shop_reroll") and uf.feature("speed5") and bool(uf.flag("targeting_policies")), "full tree: targeting orders, market reroll, 5x speed")
	for grp in ["basic", "combat", "fire", "chain", "poison", "graft", "tower"]:
		t.check(uf.artifact_group_open(grp), "relic family open: " + grp)
	var mid = _rich(200000)
	t.check(ST.grace_purchase(mid, "GR_poison").ok and Unlocks.from_account(mid).rune_open("poison"), "buying Poison opens the poison rune for the next run")
	t.check(not ST.grace_purchase(mid, "GR_poison").ok, "a node is bought once")
	t.check(ST.grace_state(mid, "GR_stone").state == "available" and ST.grace_state(mid, "GR_wind").reason == "st3_err_parent", "soft chain: Stone after Poison, Wind after Stone")
	t.check(ST.grace_purchase(mid, "GM_gambler").ok and Unlocks.from_account(mid).merchant_open("gambler") and not Unlocks.from_account(mid).merchant_open("tower_architect"), "merchants one by one: the Gambler alone")

	t.context = "trees_v3/spec"
	var s = _rich(0, 40)
	var p: Dictionary = s.selected_profile()
	t.check(ST.spec_ids(p) == ["S00"] and ST.spec_budget(s) == 40 and ST.spec_errors(s, ST.spec_ids(p)).is_empty(), "a profile starts at the root; budget = earned HRP")
	t.check(ST.can_allocate(s, p, "SD2").reason == "st3_err_disconnected", "edges are physical: SD2 needs SD1")
	for id in ["SC1", "SC2", "SC3", "SC4"]:
		t.check(ST.allocate(s, "", id).ok, "allocate " + id)
	var used := ST.spec_used(ST.spec_ids(s.selected_profile()))
	t.check(used == 5 and ST.derived(s, ST.spec_ids(s.selected_profile())).used + (ST.spec_budget(s) - used) == ST.spec_budget(s), "HRP total = allocated + free (%d + %d)" % [used, ST.spec_budget(s) - used])
	t.check(ST.allocate(s, "", "SC8").ok, "Total Crit (keystone)")
	var ex: Dictionary = ST.can_allocate(s, s.selected_profile(), "SC9")
	t.check(not ex.ok and ex.reason == "st3_err_exclusive" and str(ex.args.get("other", "")) == "SC8", "Steady Hand refused while Total Crit is active (shows the conflict)", str(ex))
	var s2 = _rich(0, 40)
	ST.allocate(s2, "", "SC1"); ST.allocate(s2, "", "SC9")
	t.check(ST.can_allocate(s2, s2.selected_profile(), "SC2").ok, "the other order: Steady Hand first …")
	for id in ["SC2", "SC3", "SC4"]: ST.allocate(s2, "", id)
	t.check(ST.can_allocate(s2, s2.selected_profile(), "SC8").reason == "st3_err_exclusive", "… then Total Crit is refused the same way")
	# Single Crown / Swarm Doctrine (towers)
	var tw = _rich(0, 40)
	for id in ["ST1", "ST2", "ST3", "ST4", "ST6", "ST9"]: ST.allocate(tw, "", id)
	t.check("ST9" in ST.spec_ids(tw.selected_profile()) and ST.can_allocate(tw, tw.selected_profile(), "ST10").reason == "st3_err_exclusive", "Single Crown and Swarm Doctrine are mutually exclusive")
	t.check(int(ST.derived(tw, ST.spec_ids(tw.selected_profile())).tower_limit) == 4, "Single Crown: tower limit 4")
	# refund: orphans refused, then refunded together; reset is atomic
	var rf: Dictionary = ST.can_refund(s, s.selected_profile(), "SC2")
	t.check(not rf.ok and rf.reason == "st3_err_refund_orphans" and "SC3" in rf.blockers and "SC8" in rf.blockers, "refunding a middle node that would strand children is refused, the stranded nodes are listed", str(rf.blockers))
	t.check(ST.refund(s, "", "SC2", true).ok and not "SC3" in ST.spec_ids(s.selected_profile()) and ST.spec_errors(s, ST.spec_ids(s.selected_profile())).is_empty(), "refunding with its dependents is atomic and leaves a valid build")
	t.check(ST.refund(s, "", "SC1").ok and ST.spec_ids(s.selected_profile()) == ["S00"] and ST.spec_used(ST.spec_ids(s.selected_profile())) == 0, "points return to the pool")
	for id in ["SC1", "SC2", "SC3"]: ST.allocate(s, "", id)
	t.check(ST.reset(s, "").ok and ST.spec_ids(s.selected_profile()) == ["S00"], "free full respec")

	t.context = "trees_v3/derived"
	# Full Collection needs 8 relic slots (Grace) — Legend Bearer's −1 slot conflicts with it from either side
	var d = _rich(10000000, 60)
	_buy_all(d)
	t.check(ST.grace_slots(d) == 8, "Grace: 8 relic slots")
	for id in ["SE1", "SE4"]: ST.allocate(d, "", id)
	t.check(ST.allocate(d, "", "SE6").ok, "Full Collection with 8 slots")
	ST.allocate(d, "", "SE2"); ST.allocate(d, "", "SE3")
	var lb: Dictionary = ST.can_allocate(d, d.selected_profile(), "SE5")
	t.check(not lb.ok and lb.reason == "st3_err_derived" and int(lb.args.get("need", 0)) == 8 and int(lb.args.get("have", 0)) == 7, "Legend Bearer (−1 slot) is refused while Full Collection needs 8", str(lb))
	var d2 = _rich(10000000, 60)
	_buy_all(d2)
	for id in ["SE1", "SE2", "SE3", "SE5", "SE4"]: ST.allocate(d2, "", id)
	t.check(int(ST.derived(d2, ST.spec_ids(d2.selected_profile())).artifact_slots) == 7 and int(ST.derived(d2, ST.spec_ids(d2.selected_profile())).legendary_capacity) == 3, "Legend Bearer: 7 slots, 3 legendary")
	t.check(ST.can_allocate(d2, d2.selected_profile(), "SE6").reason == "st3_err_derived", "… and the other order: Full Collection refused under Legend Bearer")
	var d3 = _rich(0, 60)
	for id in ["SE1", "SE4"]: ST.allocate(d3, "", id)
	t.check(ST.can_allocate(d3, d3.selected_profile(), "SE6").reason == "st3_err_derived", "without the Grace slots Full Collection is refused (live constraint, not a fixed number)")
	# rune pool exclusion vs rune-dependent nodes, both orders; the Grace unlock itself is never removed
	var r1 = _rich(10000000, 60)
	_buy_all(r1)
	for id in ["SG1", "SG2", "SGG1"]: ST.allocate(r1, "", id)
	ST.allocate(r1, "", "SG3")
	var px: Dictionary = ST.can_allocate(r1, r1.selected_profile(), "SG5")
	t.check(not px.ok and px.reason in ["st3_err_rune", "st3_err_pool_tag"], "Elemental Purity (bans summon runes) refused while Stone Warden needs Golem", str(px))
	var r2b = _rich(10000000, 60)
	_buy_all(r2b)
	ST.allocate(r2b, "", "SG3"); ST.allocate(r2b, "", "SG5")
	t.check(ST.can_allocate(r2b, r2b.selected_profile(), "SG1").reason == "st3_err_pool_tag", "… and the other order: summon nodes refused under Elemental Purity")
	var ur = Unlocks.from_account(r2b)
	t.check(not ur.rune_open("golem") and not ur.rune_open("hive") and not ur.rune_open("volcano") and ur.rune_open("meteor") and "golem" in ur.rune_families, "the run's pools drop the summon runes; the Grace unlock stays in the snapshot")
	t.check(ST.grace_state(r2b, "GR_golem").state == "owned", "the permanent Grace unlock is untouched")
	# eligibility on a Grace feature
	var m0 = _rich(0, 20)
	ST.allocate(m0, "", "SM1")
	t.check(ST.can_allocate(m0, m0.selected_profile(), "SM2").reason == "st3_err_feature", "Extra Reroll needs the Grace Market Reroll feature")

	t.context = "trees_v3/lock"
	var lk = _rich(0, 20)
	Prog.begin_run(lk, "run-L")
	t.check(ST.edit_lock(lk) == "st3_err_run_active" and not ST.allocate(lk, "", "SC1").ok and not ST.reset(lk, "").ok, "a run in progress locks the build (allocate / reset refused)")
	var before_ids: Array = ST.spec_ids(lk.selected_profile())
	Prog.settle(lk, "run-L", 12, "lost")
	t.check(ST.edit_lock(lk) == "" and ST.allocate(lk, "", "SC1").ok and before_ids == ["S00"], "settling the run unlocks the tree")

	t.context = "trees_v3/snapshot"
	var sn = _rich(10000000, 30)
	_buy_all(sn)
	for id in ["ST1", "ST2", "ST3", "ST4"]: ST.allocate(sn, "", id)
	var us = Unlocks.from_account(sn)
	t.check(int(us.spec_build.tree_version) == 3 and "ST4" in us.spec_build.active_node_ids and us.spec_build.grace_flags.has("target.run_default"), "run snapshot: v3 build + Grace flags")
	var fx = SpecEffects.from_build(us.spec_build)
	t.check(fx.has("tower.long_aim") and fx.has("target.bulk_change") and fx.has("craft.event_reader") and fx.has("poison.split_rows"), "run effects: Long Aim (node), targeting (Grace), information defaults for everyone")
	var m = BuildMods.from_ids(us.spec_build.active_node_ids)
	t.check(is_equal_approx(m.value("damage", 1.0), 1.06) and is_equal_approx(m.value("attack_speed", 1.0), 1.05) and is_equal_approx(m.value("range", 3.0), 3.25), "modifiers: +6% damage, +5% speed, +0.25 range")
	var blob: Dictionary = JSON.parse_string(JSON.stringify(us.serialize()))
	t.check(Unlocks.check_blob(blob) == "", "snapshot blob validates", Unlocks.check_blob(blob))
	var back = Unlocks.restore(blob)
	t.check(back.v3 and back.feature("speed5") and back.merchant_open("gambler") and back.legendary_limit() == 2 and back.spec_build.active_node_ids == us.spec_build.active_node_ids and int(back.spec_build.tree_version) == 3, "snapshot round trip keeps the v3 fields")
	var legacy = Unlocks.restore({"rune_families": ["fire"], "bodies": ["hunter"]})
	t.check(not legacy.v3 and legacy.merchant_open("gambler") and legacy.artifact_group_open("fire") and legacy.legendary_limit() == 99 and not legacy.feature("speed5"), "an older snapshot keeps its old behaviour (all merchants / relic families, no legendary cap)")

	t.context = "trees_v3/modifier_order"
	var mo = BuildMods.from_ids(["S00", "SD1", "SD2", "SD3", "SD4", "SD5", "SD6"])
	var dot_f: float = mo.value("damage", 1.0, {"dot": true, "status": "burn", "element": "fire", "rune": "fire", "native": true, "summon": false})
	t.check(is_equal_approx(dot_f, (1.0 + 0.08 + 0.08) * 0.6), "(base + flat) × (1 + Σinc) × Π more: DoT damage %.3f" % dot_f)
	t.check(is_equal_approx(mo.value("dot_tick_rate", 1.0, {"status": "burn"}), 2.5), "tick rate 1 × 1.25 × 2.0 = 2.5 (≤ cap 3)")
	t.check(is_equal_approx(mo.value("damage", 1.0, {"dot": false, "status": "", "element": "fire", "rune": "fire", "native": true, "summon": false}), 1.0), "DoT nodes do not touch hits")
	var cap = BuildMods.from_ids(["S00", "SC9"])
	t.check(cap.value("crit_chance", 0.08) == 0.0, "Steady Hand: crit chance set to 0 (set after the sums)")

	t.context = "trees_v3/migration"
	var old := Account.fresh_data()
	old.erase("st3_migrated"); old.erase("grace_v3"); old.erase("progress"); old.version = 1
	old.ledger = {"boss1": {"kind": "earn", "amount": 20, "source": "boss", "t": 0}, "grace:DR02": {"kind": "spend", "amount": 1, "purpose": "grace", "t": 0},
		"grace:DA01": {"kind": "spend", "amount": 2, "purpose": "grace", "t": 0}, "spec_capacity:1": {"kind": "spend", "amount": 1, "purpose": "spec_capacity", "t": 0},
		"spec_capacity:2": {"kind": "spend", "amount": 1, "purpose": "spec_capacity", "t": 0}}
	old.wallet.hrp = {"earned": 20, "spent": 5, "balance": 15}
	old.grace_owned = ["D00", "DR02", "DA01", "DA02"]
	old.profiles = [{"id": "profile_1", "name": "P", "oath_id": "oath_rune", "active_node_ids": ["U00", "U06", "U11", "UT06"], "planned_node_ids": [], "last_valid_active": ["U00"], "validation_state": "valid", "favorite": false}]
	old.selected_profile_id = "profile_1"
	var dir := "user://test_trees_v3"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + "/acc.json"
	for f in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var fh := FileAccess.open(path, FileAccess.WRITE)
	fh.store_string(JSON.stringify(old))
	fh.close()
	var mig = Account.open(path)
	t.check(mig.balance() == 20 and mig.earned() == 20 and int(mig.data.st3_migration.refunded_hrp) == 5, "migration refunds every v1 HRP purchase (balance 15 → 20)", str([mig.balance(), mig.data.get("st3_migration")]))
	t.check(ST.grace_state(mig, "GR_poison").state == "owned" and ST.grace_state(mig, "GA_first").state == "owned" and Unlocks.from_account(mig).rune_open("poison") and Unlocks.from_account(mig).artifact_slot_limit() == 6, "v1 Grace purchases keep their content (Poison, first relic; 6 base slots) for free")
	t.check(ST.grace_spent(mig) == 0, "legacy unlocks cost no Grace points")
	var ids_m: Array = ST.spec_ids(mig.selected_profile())
	t.check(ids_m.has("S00") and ST.spec_errors(mig, ids_m).is_empty(), "the old build maps onto a valid v3 build", str(ids_m))
	var mig2 = Account.open(path)
	t.check(mig2.balance() == 20 and mig2.data.ledger.size() == mig.data.ledger.size(), "the migration runs once (reopening adds nothing)")

	t.context = "trees_v3/settle_paths"
	# The real settlement paths credit a run exactly once (data/meta/progression_v1.json "settlement"):
	# castle fall (scripts/game.gd settle_run), New Run over a saved run / End Run (settle_saved_blob), and
	# quitting from the menu (no settle — the run stays open for Continue).
	var pg = Account.memory()
	g.account = pg
	g.campaign.run["kills"] = 12
	g.castle_hp = 1
	g._spawn("normal", 10.0, 1)
	g._leak(g.enemies.back())
	t.check(int(g.last_settlement.credited) == 12 and Prog.total_kills(pg) == 12 and bool(g.last_settlement.final), "the castle fall settles the run once (12 kills credited)", str(g.last_settlement))
	g._leak(g.enemies.back())
	t.check(int(g.last_settlement.credited) == 0 and Prog.total_kills(pg) == 12, "a second fall of the same run id credits nothing (final)")
	var pm = Account.memory()
	Prog.begin_run(pm, "run-menu")
	var save_blob := {"run": {"run_id": "run-menu", "kills": 30}}
	var m1: Dictionary = Prog.settle_saved_blob(pm, save_blob, "replaced")
	var m2: Dictionary = Prog.settle_saved_blob(pm, save_blob, "replaced")
	t.check(int(m1.credited) == 30 and int(m2.credited) == 0 and Prog.active_run(pm) == "", "starting a new run over the saved run settles it once (30 kills)", str([m1, m2]))
	t.check(Prog.settle_saved_blob(pm, {"run": {"kills": 9}}, "replaced").is_empty(), "a legacy blob without a run id settles nothing")
	t.check(int(Prog.settle_saved_blob(pm, {"run": {"run_id": "run-menu", "kills": 999}}, "abandoned").credited) == 0, "an older save of the finished run settles nothing")
	var menu_src := FileAccess.get_file_as_string("res://ui/meta_menu.gd")
	t.check(menu_src.contains('settle_saved_blob(account, old, "replaced")'), "the menu's New Run path settles the replaced save")
	var view_src := FileAccess.get_file_as_string("res://ui/meta_trees_view.gd")
	t.check(view_src.contains('settle_saved_blob(account, d, "abandoned")'), "the tree view's End Run path settles the abandoned save")
	var game_src := FileAccess.get_file_as_string("res://scripts/game.gd")
	t.check(game_src.count('settle_run("lost")') == 1, "exactly one settlement call site: the castle fall")
	var pq = Account.memory()
	Prog.begin_run(pq, "run-quit")
	t.check(Prog.active_run(pq) == "run-quit", "quitting from the menu keeps the run open (Continue resumes it)")
	t.check(int(Prog.settle(pq, "run-quit", 25, "lost").credited) == 25 and Prog.active_run(pq) == "", "the next session settles the open run exactly once")
	t.finish()
