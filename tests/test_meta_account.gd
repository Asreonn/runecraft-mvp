extends RefCounted
## F2/F3 (user 2026-11-20): persistent account + hrp wallet, Grace purchase policy, hrp boss/POI rewards, main menu.
## Files live in tests/artifacts/meta_account/ (never the player's user:// account).

const Account := preload("res://scripts/meta/account.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")
const Prog := preload("res://scripts/meta/progression.gd")
const DIR := "res://tests/artifacts/meta_account"


func _path(name: String) -> String:
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var p := dir.path_join(name)
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(p + suffix): DirAccess.remove_absolute(p + suffix)
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(name.get_basename()) and f.contains(".corrupt-"): DirAccess.remove_absolute(dir.path_join(f))
	return p


func _write(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _invariant(a) -> bool:
	var e := 0
	var s := 0
	for id in a.data.ledger:
		if str(a.data.ledger[id].kind) == "earn": e += int(a.data.ledger[id].amount)
		elif str(a.data.ledger[id].kind) == "refund": s -= int(a.data.ledger[id].amount)
		else: s += int(a.data.ledger[id].amount)
	return a.earned() == e and a.spent() == s and a.balance() == e - s


func run(g, t) -> void:
	t.context = "meta_account"
	_wallet(t)
	_files(t)
	_capacity_profiles(t)
	_grace(t)
	await _rewards(t)
	_menu(t)
	t.finish()


func _wallet(t) -> void:
	var a = Account.memory()
	t.check(a.balance() == 0 and a.spec_capacity() == 0 and not a.persistent(), "a new account starts at 0 hrp / 0 capacity in memory")
	t.check(a.earn("boss:x", 2, "camp_boss") and not a.earn("boss:x", 2, "camp_boss"), "the same earn transaction is credited once")
	t.check(not a.earn("bad", 0, "x") and not a.earn("", 1, "x"), "zero amounts / empty ids are refused")
	t.check(not a.spend("s1", 3, "grace") and a.spend("s1", 2, "grace") and not a.spend("s1", 2, "grace"), "spend needs balance and is idempotent per txn id")
	t.check(a.balance() == 0 and a.earned() == 2 and a.spent() == 2 and _invariant(a), "earned − spent = balance and equals the ledger")
	t.check(Account.shared().path == "" if Account.shared_path_override == "" else true, "`--script` processes get a memory shared account (never the player file)")
	# 10 Dec 2026: a WON run is a final settlement too (the faith tree unlocks, kills credited once)
	var w = Account.memory()
	w.data.active_run = {"run_id": "won-run"}
	var wr: Dictionary = Prog.settle(w, "won-run", 40, "won")
	t.check("won" in Prog.rules().settlement.final_reasons and Prog.active_run(w) == "" and int(wr.get("credited", 0)) == 40,
		"won run settles finally and clears the active run", str(wr))


func _files(t) -> void:
	var p := _path("acc_files.json")
	var a = Account.open(p)
	a.earn("t1", 3, "camp_boss")
	a.earn("t2", 1, "poi_altar")
	var b = Account.open(p)
	t.check(b.balance() == 4 and b.has_txn("t1") and b.has_txn("t2") and _invariant(b), "a reopened account keeps balance and ledger (quit / death safe)")
	t.check(FileAccess.file_exists(p + ".bak") and not FileAccess.file_exists(p + ".tmp"), "atomic write keeps a .bak and leaves no .tmp")
	# crash between writing the tmp and the rename: main damaged, newer tmp present
	var newer: Dictionary = b.data.duplicate(true)
	newer.revision = int(newer.revision) + 5
	newer.ledger["t3"] = {"kind": "earn", "amount": 2, "source": "camp_boss", "t": 0}
	newer.wallet.hrp = {"earned": 6, "spent": 0, "balance": 6}
	_write(p + ".tmp", JSON.stringify(newer))
	_write(p, "{ broken json")
	var c = Account.open(p)
	t.check(c.balance() == 6 and c.has_txn("t3"), "crash recovery takes the newest valid copy (the finished tmp)")
	var aside: Array = Array(DirAccess.get_files_at(ProjectSettings.globalize_path(DIR))).filter(func(f): return f.begins_with("acc_files") and f.contains(".corrupt-"))
	t.check(not aside.is_empty() and not c.notes.is_empty(), "a damaged account file is set aside (never silently deleted) and logged")
	# only the backup survives
	_write(p, "[]")
	DirAccess.remove_absolute(p + ".tmp")
	var d = Account.open(p)
	t.check(d.has_txn("t1") and d.balance() >= 3 and _invariant(d), "a damaged main file falls back to the .bak copy (one write behind)")
	# a hand-edited wallet is repaired from the ledger
	var blob: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p))
	blob.wallet.hrp.balance = 999
	_write(p, JSON.stringify(blob))
	DirAccess.remove_absolute(p + ".bak")
	var e = Account.open(p)
	t.check(e.balance() != 999 and _invariant(e), "the wallet is recomputed from the ledger (no currency duplication by editing)")
	var future: Dictionary = e.data.duplicate(true)
	future.version = Account.VERSION + 1
	t.check(Account.check_blob(future) != "", "an account from a newer game version is not trusted")
	# sandbox copies never write
	var before := FileAccess.get_file_as_string(p)
	var sb = e.sandbox_copy()
	sb.earn("dev:1", 50, "dev")
	sb.buy_spec_capacity()
	t.check(sb.sandbox and not sb.persistent() and FileAccess.get_file_as_string(p) == before and Account.open(p).balance() == e.balance(), "a sandbox (Developer Mode) copy never reaches the account file")


func _capacity_profiles(t) -> void:
	var p := _path("acc_cap.json")
	var a = Account.open(p)
	# ST3: HRP is allocated in the Specialization tree (refundable); the old capacity purchase is gone and never charges
	t.check(not a.buy_spec_capacity(), "no capacity purchase (HRP is allocated directly)")
	a.earn("t", 3, "camp_boss")
	t.check(not a.buy_spec_capacity() and a.balance() == 3 and STree.spec_budget(a) == 3 and _invariant(a), "HRP stays earned: the Specialization budget is min(earned, cap)")
	a.save()
	t.check(STree.spec_budget(Account.open(p)) == 3, "the budget persists with the earned HRP")
	var first: String = str(a.selected_profile().id)
	t.check(a.profiles().size() == 1 and first != "", "an account always has a selected build profile")
	for i in 7: a.create_profile()
	t.check(a.profiles().size() == int(Account.rules().profiles.max), "at most %d profiles" % int(Account.rules().profiles.max))
	t.check(a.rename_profile(first, "  Fırtına Atölyesi  ") and a.profile(first).name == "Fırtına Atölyesi" and not a.rename_profile(first, "   "), "profiles can be renamed (blank names refused)")
	t.check(a.select_profile(first) and a.delete_profile(first) and str(a.selected_profile().id) != first, "deleting the selected profile selects another")
	var b = Account.open(p)
	t.check(b.profiles().size() == int(Account.rules().profiles.max) - 1 and not b.selected_profile().is_empty(), "profiles persist")
	while b.profiles().size() > 1: b.delete_profile(str(b.profiles()[0].id))
	t.check(not b.delete_profile(str(b.profiles()[0].id)), "the last profile cannot be deleted")


func _grace(t) -> void:
	# ST3 Grace (Lütuf) v3: points come from levels; experience gates (G4/G5, tower IV/V) stay; dev grants are sandbox only
	var a = Account.memory()
	Prog.settle(a, "acc-grace", 5000000, "lost")
	t.check(STree.grace_state(a, "GR_wind").reason == "st3_err_parent" and STree.grace_purchase(a, "GR_poison").ok and STree.grace_purchase(a, "GR_stone").ok and STree.grace_purchase(a, "GR_wind").ok, "Wind follows its soft chain (Poison → Stone → Wind)")
	t.check(preload("res://scripts/unlocks.gd").from_account(a).rune_open("wind"), "buying Wind grants it to a new run snapshot")
	t.check(STree.grace_state(a, "GR_fire").state == "owned" and STree.grace_state(a, "GT_hunter").state == "owned", "the starting runes / bodies are owned from the start")
	var g4 := STree.grace_state(a, "GR_G4")
	t.check(g4.reason == "st3_err_requirement", "G4 needs a new rune family used in battle (not a purchase): " + str(g4.reason))
	a.stat_add("families_used_in_combat", ["fire", "ice"])
	t.check(STree.grace_state(a, "GR_G4").reason == "st3_err_requirement", "starting families do not count as new")
	a.stat_add("families_used_in_combat", ["poison"])
	t.check(STree.grace_purchase(a, "GR_G4").ok, "G4 opens after using a new family in battle")
	t.check(STree.grace_state(a, "GR_G5").reason == "st3_err_requirement", "G5 needs a cross-family craft as well")
	a.stat_count("cross_family_crafts")
	t.check(STree.grace_purchase(a, "GR_G5").ok, "G5 opens after 3 families in battle + a cross-family craft")
	t.check(STree.grace_purchase(a, "GT_piercer").ok and STree.grace_state(a, "GT_B4").reason == "st3_err_requirement", "tower G4 needs varied bodies and camp bosses")
	var p := _path("acc_dev.json")
	var real = Account.open(p)
	var before := FileAccess.get_file_as_string(p)
	var sb = real.sandbox_copy()
	sb.data.grace_v3.owned.append("GR_hive")
	t.check(not sb.persistent() and FileAccess.get_file_as_string(p) == before and STree.grace_state(Account.open(p), "GR_hive").state != "owned", "a sandbox (dev) grant never reaches the account file")


func _rewards(t) -> void:
	var p := _path("acc_run.json")
	Account.shared_path_override = p
	Account.reset_shared()
	t.fresh_meta_rewards = true
	var g = await t.fresh_game()
	var acc = g.account
	t.check(g.meta != null and acc.path == p and str(g.campaign.run.run_id).begins_with("run-"), "a new run has an id and plays on the shared account")
	# camp boss: first-boss guarantee, once per claim
	# the real hook: the camp's boss wave finishes (boss dead, no troops left) → enemy_camps.finish_wave pays
	g.camps.current_wave = 5
	g.camps.boss_dead = true
	g.camps.camps[0].troops = []
	t.check(g.camps.finish_wave() and acc.claim(g.meta.boss_key(0)) != null, "finishing a camp's boss wave resolves its hrp claim")
	var got: int = int(acc.claim(g.meta.boss_key(0)).hrp)
	t.check(got == 1 and acc.balance() == 1 and acc.claim(g.meta.boss_key(0)).why == "first_boss", "the account's first camp boss always gives 1 hrp")
	t.check(g.meta.on_camp_boss(0) == 0 and acc.balance() == 1, "the same boss cannot give hrp twice")
	t.check(Account.open(p).balance() == 1, "boss hrp is in the file at once")
	# pity: with a 0 % table `pity_failures` empty bosses, then a guaranteed one (F8: 8, data-driven)
	var row: Dictionary = Account.rules().rewards.boss.by_map["1"]
	var pity: int = int(Account.rules().rewards.boss.pity_failures)
	var old_chance: float = row.chance
	row.chance = 0.0
	var outs: Array = []
	for camp in range(1, pity + 2): outs.append(g.meta.on_camp_boss(camp))
	row.chance = old_chance
	var want: Array = []
	for i in pity: want.append(0)
	want.append(1)
	t.check(outs == want and acc.claim(g.meta.boss_key(pity + 1)).why == "pity" and int(acc.data.rewards.boss_pity_failures) == 0, "boss pity: after %d empty bosses the next gives 1 (%s)" % [pity, str(outs)])
	t.check(acc.stat("camp_bosses_defeated") == pity + 2, "every resolved boss counts once for the tower-grade gates")
	# Charge (Hücum Et) multiplier kept in the model: quantity ×2, never a second roll
	var m = Account.memory()
	m.data.rewards.first_boss_granted = true
	var save_acc = g.meta.account
	g.meta.account = m
	var doubled: int = g.meta.on_camp_boss(7, 2)
	var key7: String = g.meta.boss_key(7)
	g.meta.account = save_acc
	t.check(doubled % 2 == 0 and int(m.claim(key7).multiplier) == 2, "Charge doubles the resolved quantity (%d)" % doubled)
	# deterministic + table rates. A fixed run id: the rolls are keyed by run id, and a fresh game's id is random, so the
	# 400-sample rate check (~10 expected 2s on map 3, pass > 3) used to fail ~1-2 % of full runs by chance.
	var rid_saved = g.campaign.run.get("run_id", null)
	g.campaign.run["run_id"] = "test-map-tables"
	var hits := {"1": 0, "3": 0}
	var twos := 0
	for map in ["1", "3"]:
		for i in 400:
			var mm = Account.memory()
			mm.data.rewards.first_boss_granted = true
			g.meta.account = mm
			g.campaign.run.map_index = int(map)
			var q: int = g.meta.on_camp_boss(100 + i)
			if q > 0: hits[map] += 1
			if q == 2: twos += 1
			var mm2 = Account.memory()
			mm2.data.rewards.first_boss_granted = true
			g.meta.account = mm2
			if i < 20: t.check(g.meta.on_camp_boss(100 + i) == q, "the boss roll is deterministic per run/map/camp")
	g.meta.account = save_acc
	g.campaign.run.map_index = 1
	if rid_saved == null: g.campaign.run.erase("run_id")
	else: g.campaign.run["run_id"] = rid_saved
	var bm: Dictionary = Account.rules().rewards.boss.by_map          # rates from the data (F8 tuning)
	var c1: float = float(bm["1"].chance)
	var c3: float = float(bm["3"].chance)
	var two3: float = 0.0
	for qw in bm["3"].quantity: if int(qw[0]) >= 2: two3 += float(qw[1])
	t.check(absf(hits["1"] / 400.0 - c1) < 0.06 and absf(hits["3"] / 400.0 - c3) < 0.06 and twos > int(400.0 * c3 * two3 * 0.4), "map tables: ~%d %% on map 1, ~%d %% on map ≥3 with some 2s (%d, %d, %d)" % [int(c1 * 100), int(c3 * 100), hits["1"], hits["3"], twos])
	# death / quit keep it; save → load never re-pays
	g.castle_hp = 0
	var image: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(Account.open(p).balance() == acc.balance(), "losing the run keeps every earned hrp")
	t.check(g.saves.check(image) == "" and image.run.run_id == g.campaign.run.run_id, "the run id travels in the run save")
	g._clear_run()
	t.check(g.restore(image) and g.meta.on_camp_boss(0) == 0, "loading the run save does not pay the boss again")
	var legacy: Dictionary = image.duplicate(true)
	legacy.run.erase("run_id")
	t.check(g.saves.check(legacy) == "", "an old save without a run id still validates")
	g._clear_run()
	t.check(g.restore(legacy) and g.meta.run_id() == "legacy-%d" % int(g.campaign.run.seed), "an old save gets a stable legacy run id")
	var bal_legacy: int = acc.balance()
	g.meta.on_camp_boss(2)
	var after_first: int = acc.balance()
	g._clear_run()
	g.restore(legacy)
	t.check(g.meta.on_camp_boss(2) == 0 and acc.balance() == after_first and after_first >= bal_legacy, "reloading an old save cannot re-roll its bosses")
	g._clear_run()
	g.restore(image)
	await _pois(g, t, acc)
	# stats: towers that dealt damage this wave record their family and body
	var cell: Vector2i = g.wb.buildable.keys()[0]
	var tw = g.place_tower(cell, 0)
	tw.configure_body("piercer", 1)
	tw.set_rune(g.rl.parse("poison1"))
	g.damage_ledger.start_wave(1)
	g.damage_ledger.record(int(tw.tid), 10.0, 10.0, "poison", {})
	g.meta.on_wave_cleared()
	t.check("poison" in acc.data.stats.families_used_in_combat and "piercer" in acc.data.stats.bodies_used_in_combat, "a wave records the families / bodies that dealt damage")
	t.check(Account.open(acc.path).stat("new_families_used_in_combat") >= 1, "battle stats persist account-wide")
	# stats
	var crafts: int = acc.stat("cross_family_crafts")
	g.meta.on_craft({"rune": "fire", "grade": 1, "grafts": {}}, {"fire_hit": [{"rune": "fire", "grade": 1, "grafts": {}}]})
	t.check(acc.stat("cross_family_crafts") == crafts, "a same-family craft is not a cross-family craft")
	g.meta.on_craft({"rune": "fire", "grade": 1, "grafts": {}}, {"fire_hit": [{"rune": "ice", "grade": 1, "grafts": {}}]})
	t.check(acc.stat("cross_family_crafts") == crafts + 1, "a fire base with an ice donor counts a cross-family craft")
	t.fresh_meta_rewards = false
	Account.shared_path_override = ""
	Account.reset_shared()


var protect: Array = []      # POIs whose claim a later check reads


## A fresh POI of `kind` (state and its account roll / settle markers reset; protected POIs are kept).
func _fixture(g, kind: String) -> String:
	for p in g.map.pois:
		if not g.structures.data().kinds.has(str(p.kind)): continue
		var id := str(p.id)
		if id in protect: continue
		var key: String = g.meta.poi_key(id)
		g.meta.account.data.poi_rolls.erase(key)
		g.meta.account.data.once.erase("settle:" + key)
		g.meta.account.data.claims.erase(key)
		p.kind = kind
		p.seraph = false
		g.structures.meta().decision = {}
		g.world_rt.content.erase(id)
		g.world_rt.vis.explore(p.cell)
		g.structures.refresh()
		return id
	return ""


func _labels(view: Dictionary) -> Array:
	return view.options.map(func(o): return [o.label, o.get("cost", ""), o.get("disabled", false)])


func _pois(g, t, acc) -> void:
	var kinds: Dictionary = Account.rules().rewards.poi.kinds
	var saved := {}
	for k in kinds: saved[k] = kinds[k].chance
	var c = g.structures
	# not offered → the structure looks and plays exactly as without the meta system
	for k in kinds: kinds[k].chance = 0.0
	acc.data.rewards.poi_pity_misses = 0
	for kind in ["caravan", "runestone", "altar", "cave", "tribe"]:
		var id := _fixture(g, kind)
		t.check(id != "" and c.interact(id), kind + " fixture opens")
		var with_meta: Array = _labels(c.decision_view())
		var meta = g.meta
		g.meta = null
		var without: Array = _labels(c.decision_view())
		g.meta = meta
		t.check(with_meta == without and not c.decision_view().options.any(func(o): return o.get("hrp", false)), kind + ": no card → options unchanged")
		c.cancel()
		c.meta().decision = {}
	# caravan card: an added alternative; taking it uses the caravan and pays once
	kinds.caravan.chance = 1.0
	var cid := _fixture(g, "caravan")
	protect.append(cid)
	c.interact(cid)
	var view: Dictionary = c.decision_view()
	var hi: int = view.options.size() - 1
	t.check(view.options.size() == 2 and view.options[0].label == preload("res://ui/i18n.gd").t("structure_search") and view.options[hi].get("hrp", false), "caravan: search stays, the hrp card is added beside it")
	var bal: int = acc.balance()
	t.check(c.choose(hi) and acc.balance() == bal + 1 and c.state(cid).used, "taking the caravan card pays 1 hrp and uses the caravan")
	t.check(c.decision_view().get("rewards", []).any(func(r): return r.kind == "hrp"), "the receipt shows the hrp")
	c.choose(0)
	t.check(not c.interact(cid) and acc.balance() == bal + 1, "the same POI reward cannot be taken twice")
	t.check(int(acc.data.rewards.poi_pity_misses) == 0, "a taken card resets POI pity")
	# runestone: declining the offered card is not a miss
	kinds.runestone.chance = 1.0
	acc.data.rewards.poi_pity_misses = 2
	var rid := _fixture(g, "runestone")
	c.interact(rid)
	t.check(c.decision_view().options.back().get("hrp", false), "runestone offers the card next to its gifts")
	var guard := 0
	while not c.state(rid).used and guard < 10:
		guard += 1
		if c.meta().decision.get("mode", "") == "receipt": c.choose(0)
		else: c.choose(0)
	if c.is_open(): c.choose(0)
	t.check(c.state(rid).used and int(acc.data.rewards.poi_pity_misses) == 0, "declining an offered card is not a pity miss")
	# misses and the pity guarantee
	kinds.altar.chance = 0.0
	var poi_pity: int = int(Account.rules().rewards.poi.pity_misses)
	acc.data.rewards.poi_pity_misses = poi_pity - 1
	var aid := _fixture(g, "caravan")
	kinds.caravan.chance = 0.0
	c.interact(aid)
	c.choose(0)
	if c.is_open(): c.choose(0)
	t.check(int(acc.data.rewards.poi_pity_misses) == poi_pity, "a completed POI without a card counts one miss")
	var pid := _fixture(g, "altar")
	c.interact(pid)
	t.check(acc.data.poi_rolls[g.meta.poi_key(pid)].guaranteed and c.decision_view().options.back().get("hrp", false), "after %d misses the next POI offers the card (0 %% table)" % poi_pity)
	c.cancel()
	c.meta().decision = {}
	# cave: the card shows from the min depth on
	kinds.cave.chance = 1.0
	var vid := _fixture(g, "cave")
	protect.append(vid)
	c.interact(vid)
	t.check(not c.decision_view().options.any(func(o): return o.get("hrp", false)), "cave card hidden on the first floor")
	for i in int(kinds.cave.min_depth):
		c.choose(0)
		if c.is_open() and c.meta().decision.get("mode", "") == "receipt": c.choose(0)
	if not c.state(vid).used:
		t.check(c.decision_view().options.back().get("hrp", false), "cave card shows from floor %d" % int(kinds.cave.min_depth))
		var vb: int = acc.balance()
		c.choose(c.decision_view().options.size() - 1)
		t.check(acc.balance() == vb + 1 and c.state(vid).used, "taking the cave card leaves the cave with the bag")
		if c.is_open(): c.choose(0)
	# tribe: the card costs the tribe's stone price
	kinds.tribe.chance = 1.0
	var tid := _fixture(g, "tribe")
	if c.interact(tid) and c.decision_view().options.back().get("hrp", false):
		var stones: int = g.stones
		var tb: int = acc.balance()
		c.choose(c.decision_view().options.size() - 1)
		t.check(g.stones == stones - int(c.costs("tribe").stones) and acc.balance() == tb + 1, "the tribe card costs the tribe's stone price")
		if c.is_open(): c.choose(0)
	if c.is_open(): c.cancel()
	# reload: the claimed caravan card stays claimed, rolls are not re-rolled
	var image: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	g._clear_run()
	g.restore(image)
	t.check(not g.meta.poi_card_visible(cid) and g.meta.poi_claimed(cid), "after a reload the taken card is gone and stays claimed")
	for k in kinds: kinds[k].chance = saved[k]
	t.check(Account.open(acc.path).balance() == acc.balance() and _invariant(Account.open(acc.path)), "the account file matches the session and its ledger")


func _menu(t) -> void:
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	t.root.add_child(menu)
	t.check(menu.account != null and menu.account_body.get_child_count() >= 4, "the main menu builds the account / profile screen")
	t.check(menu.continue_btn != null, "the main menu has Continue / New Run")
	menu.queue_free()
	Menu.autostart = true
	t.check(ProjectSettings.get_setting("application/run/main_scene") == "res://ui/meta_menu.tscn", "the game starts at the main menu")
