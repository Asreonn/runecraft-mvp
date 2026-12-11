extends RefCounted
## Quality pass 2026-11-27 (user-approved contract §2): every run starts with 6 open, empty relic slots on any account
## (data/meta/progression_v1.json artifacts.base_slots), capacity is separate from acquisition, First Holy Relic is open
## from the start at no cost (final polish 2026-11-27: a clean profile earns relics from the first boss; buyers get the
## point back), Grace Relic Slot 7/8 raise it to the real maximum 8 (data/artifacts_v1.json "slots"), the
## removed Relic Slot 3–6 nodes refund themselves, old saves keep the relics they carry, migration is idempotent, and
## a 7th relic on a 6-slot belt goes through the replace / Back / Skip flow.

const Account := preload("res://scripts/meta/account.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")
const Prog := preload("res://scripts/meta/progression.gd")
const Unlocks := preload("res://scripts/unlocks.gd")
const Artifacts := preload("res://scripts/artifacts.gd")


func _rich() -> Object:
	var a = Account.memory()
	Prog.settle(a, "rich-run", 5000000, "lost")
	return a


func run(g, t) -> void:
	t.context = "relic_capacity"
	_rules(t)
	_accounts(t)
	_v1_save(t)
	await _run_flow(t)
	t.finish()


func _rules(t) -> void:
	t.check(STree.base_slots() == 6, "the rules give every run 6 base relic slots")
	t.check(Artifacts.slot_count() == 8, "the real maximum stays 8 (data/artifacts_v1.json slots)")
	var slot_nodes: Array = []
	for n in STree.nodes("grace"):
		for e in n.effects:
			if str(e.stat) == "unlock" and str(e.category) == "artifact_slots": slot_nodes.append([str(n.id), int(e.value)])
	t.check(slot_nodes == [["GA_slot7", 7], ["GA_slot8", 8]], "only Relic Slot 7 and 8 remain in the tree", str(slot_nodes))
	t.check(STree.node("grace", "GA_slot7").prerequisites == ["GA_first"] and STree.node("grace", "GA_slot8").prerequisites == ["GA_slot7"], "Relic Slot 7 follows First Holy Relic, Slot 8 follows Slot 7")
	var first: Dictionary = STree.node("grace", "GA_first")
	t.check(not first.effects.any(func(e): return str(e.category) == "artifact_slots"), "First Holy Relic no longer grants slots (only acquisition)")
	t.check(first.effects.any(func(e): return str(e.category) == "artifacts"), "First Holy Relic still opens relic acquisition")
	t.check(bool(first.start_open) and int(first.cost) == 0, "First Holy Relic is open from the start at no cost")


func _accounts(t) -> void:
	# clean profile: 6 open slots and relic acquisition (common, basic family) from the start
	var clean = Account.memory()
	var u = Unlocks.from_account(clean)
	t.check(u.artifact_slot_limit() == 6 and u.artifacts_open() and u.artifact_rarity_open("common") and not u.artifact_rarity_open("rare"), "clean profile: 6 slots, common relics open from the start, rare still a Grace node")
	t.check(STree.grace_owned(clean).get("GA_first", "") == "start", "First Holy Relic is owned from the start")
	t.check(int(STree.derived(clean, []).artifact_slots) == 6, "derived() is the one capacity source (6)")
	# the old 2-slot profile (First Holy Relic only) now has 6
	var two = _rich()
	t.check(not STree.grace_purchase(two, "GA_first").ok, "First Holy Relic cannot be bought again (already owned)")
	two.data.grace_v3.owned.append("GA_first")        # an account that bought it before the change
	t.check(STree.grace_spent(two) == 0, "a former buyer of First Holy Relic gets its point back")
	t.check(Unlocks.from_account(two).artifact_slot_limit() == 6 and Unlocks.from_account(two).artifacts_open(), "old 2-slot profile: 6 slots, relics open")
	# a profile that had bought Relic Slot 3, 4, 5 (removed) and 7, 8 (kept)
	var big = _rich()
	var store: Dictionary = big.data.grace_v3
	store.owned.append_array(["GA_first", "GA_slot3", "GA_slot4", "GA_slot5"])
	var spent_before: int = STree.grace_spent(big)
	t.check(spent_before == 0, "removed slot nodes cost nothing (their points are back)", str(spent_before))
	t.check(not STree.grace_owned(big).has("GA_slot5"), "removed slot nodes are not owned any more")
	t.check(STree.grace_purchase(big, "GA_slot7").ok and Unlocks.from_account(big).artifact_slot_limit() == 7, "Relic Slot 7 follows First Holy Relic and gives 7")
	t.check(STree.grace_purchase(big, "GA_slot8").ok and Unlocks.from_account(big).artifact_slot_limit() == 8, "Relic Slot 8 gives the real maximum 8")
	t.check(STree.grace_spent(big) == int(STree.node("grace", "GA_slot7").cost) + int(STree.node("grace", "GA_slot8").cost), "points spent = only nodes that still exist")
	# Specialization still modifies the base (SE5 Legend Bearer: −1 slot)
	t.check(int(STree.derived(two, ["S00", "SE5"]).artifact_slots) == 5, "Legend Bearer (−1 slot) works on the 6 base", str(STree.derived(two, ["S00", "SE5"]).artifact_slots))
	# idempotent save / reload
	var dir := "user://test_relic_capacity"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + "/acc.json"
	for f in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var fh := FileAccess.open(path, FileAccess.WRITE)
	fh.store_string(JSON.stringify(big.data))
	fh.close()
	var r1 = Account.open(path)
	var s1 := [Unlocks.from_account(r1).artifact_slot_limit(), STree.grace_spent(r1), STree.grace_available(r1)]
	r1.save()
	var r2 = Account.open(path)
	var s2 := [Unlocks.from_account(r2).artifact_slot_limit(), STree.grace_spent(r2), STree.grace_available(r2)]
	t.check(s1 == s2 and int(s1[0]) == 8, "save / reload / reload gives the same slots and points", str([s1, s2]))


func _v1_save(t) -> void:
	# a v1 account that bought DA01 (first relic), DA02 (2 slots), DA05 (5 slots, now removed) and DA08 (8 slots)
	var old := Account.fresh_data()
	old.erase("st3_migrated"); old.erase("grace_v3"); old.erase("progress"); old.version = 1
	old.ledger = {"boss1": {"kind": "earn", "amount": 20, "source": "boss", "t": 0}}
	old.wallet.hrp = {"earned": 20, "spent": 0, "balance": 20}
	old.grace_owned = ["D00", "DA01", "DA02", "DA05", "DA08"]
	var dir := "user://test_relic_capacity"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + "/v1.json"
	for f in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var fh := FileAccess.open(path, FileAccess.WRITE)
	fh.store_string(JSON.stringify(old))
	fh.close()
	var mig = Account.open(path)
	var u = Unlocks.from_account(mig)
	t.check(u.artifacts_open() and u.artifact_slot_limit() == 8, "v1 DA08 owner keeps 8 slots after migration", str(u.artifact_slot_limit()))
	t.check(STree.grace_spent(mig) == 0, "legacy slot unlocks cost no Grace points")
	mig.save()
	var again = Account.open(path)
	t.check(Unlocks.from_account(again).artifact_slot_limit() == 8 and STree.grace_spent(again) == 0, "re-opening the migrated account changes nothing")


func _run_flow(t) -> void:
	t.fresh_all_unlocked = false
	var g = await t.fresh_game()
	var a = _rich()
	STree.grace_purchase(a, "GA_rare")
	g.unlocks = Unlocks.from_account(a)
	for aid in g.artifacts.ids(): g.artifacts.remove(aid)
	t.check(g.artifacts.slot_limit() == 6 and g.artifacts.ids().is_empty(), "a new run: 6 empty slots")
	var cat: Dictionary = Artifacts.data().artifacts
	var commons: Array = cat.keys().filter(func(id): return str(cat[id].rarity) == "common")
	var placed := 0
	for i in 6:
		if g.artifacts.add(str(commons[i])): placed += 1
	t.check(placed == 6 and g.artifacts.is_full(), "the first 6 relics fit")
	t.check(not g.artifacts.add(str(commons[6])) and g.artifacts.ids().size() == 6, "a 7th relic does not fit by itself")
	# a 7th from a camp boss: pick → replace step → Back → Skip keeps the belt
	var c = g.structures
	c.meta().bosses.clear()
	var before: Array = g.artifacts.ids()
	var wave := 5
	while wave <= 40 and not g.campaign.boss_wave(wave): wave += 5
	t.check(c.after_camp(wave), "camp boss opens the reward on a full belt")
	if c.is_open():
		t.check(c.choose(0) and str(c.meta().decision.get("phase", "")) == "replace", "picking on a full belt goes to the replace step")
		var v: Dictionary = c.decision_view()
		t.check(v.options.size() == 6, "the replace step lists the 6 carried relics", str(v.options.size()))
		c.cancel()
		t.check(c.is_open() and str(c.meta().decision.get("phase", "")) == "pick", "Back returns to the offer")
		c.cancel()
		t.check(not c.is_open() and g.artifacts.ids() == before, "Skip keeps the 6 relics")
	# replacing really swaps one relic
	c.meta().bosses.clear()
	if c.after_camp(wave):
		var incoming: String = str(c.meta().decision.ids[0])
		c.choose(0)
		c.choose(2)
		t.check(g.artifacts.has(incoming) and not g.artifacts.has(str(before[2])) and g.artifacts.ids().size() == 6, "replace swaps the chosen relic, belt stays at 6")
	if c.is_open(): c.cancel()
	# an active save carrying more relics than the capacity keeps them (items first)
	var over: Array = commons.slice(0, 8)
	g.artifacts.restore({"ids": over})
	t.check(g.artifacts.ids().size() == 8 and g.artifacts.is_full(), "a save with 8 relics on 6 slots keeps all 8 (no new ones fit)")
	t.fresh_all_unlocked = true
