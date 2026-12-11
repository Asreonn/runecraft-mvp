extends RefCounted
## New headless edge-case tests for structures (Overhaul v1). Existing tests cover
## the main transactions; these cases cover save/load mid-cave, caravan escrow with
## a full inventory/armory, altar blessings on socketed runes, tribe with no hidden
## POIs left, every curse across save/load, used/vanished refusal with a harness
## reason, and modal pause restoration while a wave is fighting.
const Session = preload("res://tools/player_session.gd")
const T = preload("res://ui/i18n.gd")
const Towers = preload("res://scripts/towers.gd")

func _fixture(g, kind: String, seraph := false, win := true) -> Dictionary:
	for p in g.map.pois:
		if not g.structures.data().kinds.has(str(p.kind)): continue
		if seraph and ((g.structures._rng(str(p.id), "seraph").randf() < float(g.structures.data().seraph.win_chance)) != win): continue
		p.kind = kind
		p.seraph = seraph
		g.structures.meta().decision = {}
		g.world_rt.content.erase(str(p.id))
		g.world_rt.vis.explore(p.cell)
		g.structures.refresh()
		return p
	return {}

func _save_restore(g, t) -> void:
	var save: Dictionary = g.serialize()
	var checked: Dictionary = JSON.parse_string(JSON.stringify(save))
	t.check(g.saves.check(checked) == "", "qa save validates JSON round trip")
	g._clear_run()
	t.check(g.restore(checked), "qa save restores")

func _fill_inventory(g, item: Dictionary) -> void:
	for i in g.inventory.size():
		g.inventory[i] = item.duplicate(true)

func _free_armory_kinds(g) -> void:
	# VN3-2b: the armory holds bodies only; free one body cell for escrow delivery.
	var saw_tower := false
	for i in g.armory.size():
		var x = g.armory[i]
		if x != null and x.has("tower") and not saw_tower:
			g.armory[i] = null
			saw_tower = true

func any_item(bag: Array, needle: Dictionary) -> bool:
	for item in bag:
		if item is Dictionary and item == needle:
			return true
	return false

func run(g, t) -> void:
	t.context = "structures_qa"
	await _test_cave(g, t)
	await _test_caravan_escrow(t)
	await _test_altar_tower(t)
	await _test_tribe_empty(t)
	await _test_curses(t)
	await _test_used_vanished(t)
	await _test_modal_wave(t)
	await _test_corrupt(t)
	var guard_game = await t.fresh_game()
	_test_guards(guard_game, t)
	t.finish()

func _test_cave(g, t) -> void:
	var p := _fixture(g, "cave")
	t.check(not p.is_empty(), "qa cave fixture exists")
	if p.is_empty():
		return
	var id: String = str(p.id)
	var c = g.structures
	g.mana = 100000.0
	t.check(c.interact(id), "qa cave opens at depth 0")
	for d in 3:
		t.check(c.choose(0), "qa cave descend %d commits" % d)
		t.check(c.choose(0), "qa cave receipt continues to next depth %d" % d)
	var s: Dictionary = c.state(id)
	t.check(int(s.depth) == 3 and s.history.size() == 3 and not s.used, "qa cave at depth 3 after three paid descents")
	var wallet: float = g.mana
	var hist: Array = s.history.duplicate(true)
	var loot_inventory: Array = g.inventory.duplicate(true)
	var loot_armory: Array = g.armory.duplicate(true)
	var loot_tokens: Array = g.structure_run.artifact_tokens.duplicate(true)
	_save_restore(g, t)
	c = g.structures
	s = c.state(id)
	t.check(int(s.depth) == 3, "qa cave depth 3 survives save/load", "depth=%s" % str(s.depth))
	t.check(g.inventory == loot_inventory and g.armory == loot_armory and g.structure_run.artifact_tokens == loot_tokens, "qa cave actual loot survives save/load")
	t.check(s.history == hist, "qa cave loot history survives save/load", "before=%s after=%s" % [str(hist), str(s.history)])
	t.check(is_equal_approx(g.mana, wallet), "qa cave wallet survives save/load", "before=%s after=%s" % [str(wallet), str(g.mana)])
	t.check(c.is_open() and str(c.meta().decision.get("mode", "")) == "structure", "qa cave open offer survives save/load")
	var view: Dictionary = c.decision_view()
	var depth_labels := [Session.T.t("structure_descend", {"n": 4}), Session.T.t("structure_descend_risk", {"n": 4})]
	t.check(view.options.size() == 1 and str(view.options[0].label) in depth_labels, "qa cave next-depth offer is depth 4 after load")
	var before: float = g.mana
	t.check(c.choose(0), "qa cave depth 4 commits once after load")
	t.check(int(s.depth) == 4 and s.history.size() == 4, "qa cave depth 4 records exactly once after load")
	c.choose(0)
	t.check(c.cancel(), "qa cave may leave after load")
	_save_restore(g, t)
	c = g.structures
	t.check(c.state(id).used and int(c.state(id).depth) == 4, "qa cave leaving + load keeps used flag and depth")
	t.check(not c.interact(id), "qa cave spent cannot be reused after load")

func _test_caravan_escrow(t) -> void:
	var g2 = await t.fresh_game()
	var p := _fixture(g2, "caravan")
	t.check(not p.is_empty(), "qa caravan fixture exists")
	if p.is_empty():
		return
	var id: String = str(p.id)
	var c = g2.structures
	_fill_inventory(g2, t.node("mana", 1))
	t.fill_armory(g2, true)
	var pending: Array = [
		{"kind": "rune", "item": t.node("fire", 1)},
		{"kind": "body", "item": {"tower": "sharpshooter", "rarity": "common", "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}}},
		# VN3-2b: a passive still pending in an old save's escrow pays its shop value when granted.
		{"kind": "passive", "item": {"passive": "echo", "tier": 1}},
	]
	c.state(id).pending = pending.duplicate(true)
	g2.mana = 123.0
	g2.stones = 45
	var inv_before: Array = g2.inventory.duplicate(true)
	var arm_before: Array = g2.armory.duplicate(true)
	t.check(c.interact(id), "qa caravan opens with full bags")
	t.check(not c.choose(0), "qa caravan refuses when rune+armory are full")
	t.check(c.state(id).pending == pending and c.state(id).history.is_empty(), "qa caravan escrow kept without granting or history")
	t.check(is_equal_approx(g2.mana, 123.0) and g2.stones == 45 and g2.inventory == inv_before and g2.armory == arm_before, "qa caravan full-bag refusal deletes no items or currency")
	_save_restore(g2, t)
	c = g2.structures
	t.check(c.state(id).pending == pending, "qa caravan escrow persists through save/load")
	t.check(c.is_open(), "qa caravan modal survives save/load with escrow")
	g2.inventory[0] = null
	_free_armory_kinds(g2)
	var mana_before: float = g2.mana
	var stones_before: int = g2.stones
	t.check(c.choose(0), "qa caravan retake grants escrow")
	var Bodies := preload("res://scripts/bodies.gd")
	t.check(any_item(g2.inventory, t.node("fire", 1)) and g2.armory.any(func(x): return x != null and Towers.is_v2_body(x) and int(x.grade) == 1 and Bodies.rarity(str(x.tower)) == "common"), "qa caravan body escrow delivers its v2 body equivalent")
	t.check(g2.stones == stones_before + preload("res://scripts/packs.gd").removed_value(pending[2].item, g2.economy.tower_cost(0, false)), "qa caravan passive escrow pays its shop value")
	t.check(c.state(id).pending.is_empty() and c.state(id).history.size() == 1 and c.state(id).used, "qa caravan used once, escrow cleared")
	t.check(is_equal_approx(g2.mana, mana_before), "qa caravan item rewards do not touch mana")
	c.choose(0)
	t.check(not c.interact(id), "qa caravan cannot be used twice")
	var p2 := _fixture(g2, "runestone")
	var rid: String = str(p2.id)
	_fill_inventory(g2, t.node("mana", 1))
	t.fill_armory(g2, true)
	c.state(rid).pending = [{"kind": "mana", "amount": 100}, {"kind": "stones", "amount": 8}]
	g2.mana = 0.0
	g2.stones = 0
	mana_before = g2.mana
	t.check(c.interact(rid) and c.choose(0), "qa resource-only pending grants despite full bags")
	t.check(is_equal_approx(g2.mana, mana_before + 100.0) and g2.stones == 8, "qa resource-only grant exact amounts")
	c.choose(0)
	t.check(c.state(rid).used, "qa runestone spent after resource grant")

func _test_altar_tower(t) -> void:
	var g3 = await t.fresh_game()
	var tower = t.build(g3)
	t.check(tower != null, "qa altar tower fixture built")
	if tower == null:
		return
	g3.inventory.fill(null)
	g3.inventory[0] = t.node("fire", 3)
	t.check(g3.socket(tower, 0), "qa altar rune sockets")
	t.check(not tower.rune.get("blessed", false), "qa tower rune starts unblessed")
	var p := _fixture(g3, "altar")
	var id: String = str(p.id)
	var c = g3.structures
	g3.structure_run.curses = []
	t.check(c.interact(id), "qa altar opens")
	var targets: Array = c._altar_targets()
	t.check(targets.has({"tower": tower.tid}), "qa altar lists the socketed tower rune")
	t.check(c.choose(0), "qa altar blesses tower rune")
	t.check(tower.rune.get("blessed", false), "qa tower rune blessed in place")
	t.check(g3.structure_run.curses.size() == 1, "qa altar paid exactly one curse")
	var curse_ids: Array = g3.structure_run.curses.duplicate()
	c.choose(0)
	t.check(not c.interact(id), "qa altar cannot bless twice (used)")
	t.check(g3.structure_run.curses == curse_ids, "qa second altar attempt adds no curse")
	t.check(g3.unsocket(tower), "qa blessed tower rune unsockets")
	var blessed_idx: int = -1
	for i in g3.inventory.size():
		if g3.inventory[i] != null and g3.inventory[i].get("blessed", false):
			blessed_idx = i
	t.check(blessed_idx >= 0, "qa unsocketed rune keeps blessing")
	g3.inventory[1] = t.node("fire", 3)
	g3.mana = 100000.0
	t.check(g3.combine(blessed_idx, 1), "qa combine blessed + unblessed succeeds")
	var combined: Dictionary = g3.inventory[blessed_idx]
	t.check(combined.get("blessed", false) and int(combined.grade) == 4, "qa combined rune keeps a single blessing")
	t.check(not g3.rl.bless(combined), "qa combined rune cannot be blessed again (no stacking)")
	var compiled_before: Dictionary = {"ops": g3.rl.to_json(g3.rl.compile_recipe(combined)).ops}
	_save_restore(g3, t)
	var kept := false
	for item in g3.store.all_items():
		if item is Dictionary and item.get("blessed", false):
			kept = true
			t.check(g3.rl.to_json(g3.rl.compile_recipe(item)).ops == compiled_before.ops, "qa blessing compiled effect identical after save/load")
	t.check(kept, "qa blessing survives save/load exactly once")
	t.check(g3.structure_run.curses == curse_ids, "qa altar curse survives save/load")

func _test_tribe_empty(t) -> void:
	var g4 = await t.fresh_game()
	var p := _fixture(g4, "tribe")
	var id: String = str(p.id)
	var c = g4.structures
	for hidden_poi in c.hidden_candidates():
		g4.world_rt.vis.explore(hidden_poi.cell)
	t.check(c.hidden_candidates().is_empty(), "qa tribe fixture has no hidden POIs")
	g4.stones = int(c.data().tribe.stones_cost)
	var explored_before: int = g4.world_rt.vis.explored_count
	t.check(c.interact(id), "qa tribe opens with empty candidate pool")
	t.check(c.decision_view().options.is_empty(), "qa tribe shows no phantom reveal options")
	t.check(g4.stones == int(c.data().tribe.stones_cost) and g4.world_rt.vis.explored_count == explored_before, "qa tribe with no hidden POIs takes no cost and reveals nothing")
	t.check(not c.choose(0), "qa tribe empty choose is refused")
	t.check(c.cancel() and not c.state(id).used, "qa tribe remains usable after cancel with empty pool")
	var g5 = await t.fresh_game()
	g5.campaign.run.modifiers.seraph = true
	var sp := _fixture(g5, "tribe", true, true)
	var sid: String = str(sp.id)
	var sc = g5.structures
	for hidden_poi in sc.hidden_candidates():
		g5.world_rt.vis.explore(hidden_poi.cell)
	g5.stones = int(sc.data().tribe.stones_cost)
	t.check(sc.interact(sid), "qa seraph tribe opens with empty pool")
	t.check(not sc.choose(0), "qa seraph tribe refuses before risk when no hidden POIs")
	t.check(sc.state(sid).seraph_result == "" and not sc.state(sid).paid and g5.stones == int(sc.data().tribe.stones_cost), "qa seraph tribe did not charge or roll")
	sc.cancel()

func _test_curses(t) -> void:
	var g6 = await t.fresh_game()
	var c = g6.structures
	g6.structure_run.curses = []
	g6.inventory.fill(null)
	g6.craft = {"base": null, "pending": {}, "output": null}
	g6.castle_hp = int(g6.spec.economy.start.castle_hp)
	var ids: Array = c.data().curses.keys()
	t.check(ids.size() == 8, "qa curse registry holds eight curses")
	for cid in ids:
		c.apply_curse(str(cid))
	t.check(g6.structure_run.curses.size() == 8, "qa all eight curses applied")
	var before: Dictionary = {
		"locked": c.locked_slots(),
		"limit": g6.inventory_limit(),
		"merchant": c.modifier("merchant"),
		"graft": c.modifier("graft"),
		"castle": c.modifier("castle"),
		"castle_max": g6.castle_max,
		"castle_hp": g6.castle_hp,
		"rune_cost": g6.rune_cost("fire"),
		"tower_cost": g6.tower_cost(),
		"craft_fee": g6.craft_fee(),
		"curses": g6.structure_run.curses.duplicate(),
		"curse_names": g6.structure_run.curses.map(func(x): return c.curse_name(str(x))),
	}
	t.check(before.locked == 4 and before.limit >= 0, "qa sealed bag locks four slots")
	t.check(is_equal_approx(before.merchant, 1.2) and is_equal_approx(before.graft, 1.25) and is_equal_approx(before.castle, 0.8), "qa curse multipliers match data")
	t.check(before.castle_max == maxi(1, roundi(float(g6.spec.economy.start.castle_hp) * 0.8)), "qa fragile throne caps castle max and hp")
	_save_restore(g6, t)
	c = g6.structures
	t.check(g6.structure_run.curses == before.curses, "qa curse list identical after save/load")
	t.check(c.locked_slots() == before.locked and g6.inventory_limit() == before.limit, "qa sealed bag limit identical after load")
	t.check(is_equal_approx(c.modifier("merchant"), before.merchant) and is_equal_approx(c.modifier("graft"), before.graft) and is_equal_approx(c.modifier("castle"), before.castle), "qa curse modifiers identical after load")
	t.check(g6.castle_max == before.castle_max and g6.castle_hp == before.castle_hp, "qa castle hp/max identical after load")
	t.check(g6.rune_cost("fire") == before.rune_cost and g6.tower_cost() == before.tower_cost and g6.craft_fee() == before.craft_fee, "qa shop/graft prices identical after load")
	t.check(g6.structure_run.curses.map(func(x): return c.curse_name(str(x))) == before.curse_names, "qa curse names identical after load")

func _test_used_vanished(t) -> void:
	var g7 = await t.fresh_game()
	var p := _fixture(g7, "caravan")
	var id: String = str(p.id)
	var c = g7.structures
	c.interact(id)
	c.choose(0)
	c.choose(0)
	t.check(c.state(id).used and not c.is_open(), "qa caravan spent after transaction")
	var hist_size: int = c.state(id).history.size()
	g7.message = "QA refusal sentinel"
	t.check(not c.interact(id) and g7.message != "QA refusal sentinel" and not g7.message.is_empty(), "qa used structure refuses interact with a reason")
	t.check(c.state(id).history.size() == hist_size and not c.is_open(), "qa used refusal changes no state")
	# A stale stored decision for a spent POI must never grant a second reward.
	c.meta().decision = {"mode": "structure", "poi": id}
	var stale_mana: float = g7.mana
	var stale_stones: int = g7.stones
	t.check(not c.choose(0), "qa stale spent claim is refused")
	t.check(is_equal_approx(g7.mana, stale_mana) and g7.stones == stale_stones and c.state(id).history.size() == hist_size, "qa stale spent claim grants nothing")
	c.meta().decision = {}
	t.check(not c.interact("missing_poi"), "qa unknown poi refuses interact")
	g7.campaign.run.modifiers.seraph = true
	var lp := _fixture(g7, "caravan", true, false)
	var lid: String = str(lp.id)
	c.interact(lid)
	c.choose(0)
	t.check(c.state(lid).vanished, "qa losing seraph vanishes")
	c.choose(0)
	t.check(not c.interact(lid), "qa vanished structure refuses interact")
	t.check(c.state(lid).history.is_empty(), "qa vanished structure grants nothing")
	var session = Session.new(g7.get_tree())
	session.start(3)
	var sg = session.game
	var sp := _fixture(sg, "caravan")
	sg.structures.interact(str(sp.id))
	sg.structures.choose(0)
	sg.structures.choose(0)
	var refusal: Dictionary = session.apply({"type": "interact_poi", "poi": str(sp.id)})
	t.check(not refusal.ok and str(refusal.get("reason", "")) != "", "qa harness refuses used poi with a reason")
	var hidden_pool: Array = sg.structures.hidden_candidates()
	if not hidden_pool.is_empty():
		var hidden: Dictionary = hidden_pool[0]
		var hidden_refusal: Dictionary = session.apply({"type": "interact_poi", "poi": str(hidden.id)})
		t.check(not hidden_refusal.ok and str(hidden_refusal.get("reason", "")) != "", "qa harness refuses hidden poi with a reason")
	t.check(not session.apply({"type": "interact_poi", "poi": "missing"}).ok, "qa harness refuses unknown poi")
	session.close()

func _test_modal_wave(t) -> void:
	var g8 = await t.fresh_game()
	var p := _fixture(g8, "caravan")
	var id: String = str(p.id)
	var c = g8.structures
	g8.paused = false
	g8.countdown = 0.0
	g8.start_wave()
	t.check(g8.wave_state == "spawning" and g8.wave >= 1, "qa wave started for modal test")
	t.check(c.interact(id), "qa structure opens during wave")
	t.check(g8.paused and is_zero_approx(g8.time_mult()), "qa modal during wave pauses simulation")
	var before: float = g8.now
	g8._process(0.5)
	t.check(is_equal_approx(g8.now, before), "qa wave time frozen while modal owns pause")
	g8.set_speed(2.0)
	t.check(g8.paused, "qa speed keys never resume while the modal owns pause")
	t.check(c.cancel(), "qa modal cancels during wave")
	t.check(not g8.paused and g8.wave_state == "spawning", "qa close restores prior running state mid-wave")
	var g9 = await t.fresh_game()
	var p2 := _fixture(g9, "caravan")
	g9.countdown = 0.0
	g9.start_wave()
	g9.paused = true
	t.check(g9.structures.interact(str(p2.id)), "qa structure opens during wave with prior pause")
	t.check(g9.paused, "qa modal keeps prior pause")
	g9.structures.cancel()
	t.check(g9.paused, "qa close restores prior paused state mid-wave")

func _test_corrupt(t) -> void:
	var g = await t.fresh_game()
	var p := _fixture(g, "cave")
	var id: String = str(p.id)
	g.structures.state(id).depth = 2
	var good: Dictionary = g.serialize()
	var cases := {
		"partial entry without seraph_result": func(d):
			d.world.content[id] = {"used": false, "vanished": false, "depth": 2},
		"depth out of bounds": func(d):
			d.world.content[id].depth = 999,
		"negative rights": func(d):
			d.world.content[id].rights = -1,
		"unknown pending reward": func(d):
			d.world.content[id].pending = [{"kind": "mystery"}],
		"pending rune without item": func(d):
			d.world.content[id].pending = [{"kind": "rune"}],
		"missing entry": func(d):
			d.world.content.erase(id),
		"missing metadata": func(d):
			d.world.content.erase("_structures"),
		"stale used decision": func(d):
			d.world.content[id].used = true
			d.world.content._structures.decision = {"mode": "structure", "poi": id},
		"stale vanished decision": func(d):
			d.world.content[id].vanished = true
			d.world.content._structures.decision = {"mode": "structure", "poi": id},
	}
	for label in cases:
		var corrupt: Dictionary = good.duplicate(true)
		cases[label].call(corrupt)
		var before_save: Dictionary = g.serialize()
		t.check(not g.restore(corrupt), "qa corrupt save rejected: " + label, "check=%s" % str(g.saves.check(corrupt)))
		t.check(g.serialize() == before_save, "qa corrupt restore is atomic: " + label)

func _guard_fixture(g, kind: String) -> String:
	for p in g.map.pois:
		if not g.structures.data().kinds.has(str(p.kind)): continue
		p.kind = kind
		p.seraph = false
		g.world_rt.content.erase(str(p.id))
		g.world_rt.vis.explore(p.cell)
		g.structures.refresh()
		return str(p.id)
	return ""

func _test_guards(g, t) -> void:
	t.context = "structures_qa_guards"
	var id := _guard_fixture(g, "caravan")
	t.check(id != "", "generated POI fixture")
	if id == "":
		return
	var c = g.structures
	c.state(id)
	var good: Dictionary = g.serialize()
	for missing in ["seraph_result", "entry", "metadata"]:
		var corrupt: Dictionary = good.duplicate(true)
		match missing:
			"seraph_result": corrupt.world.content[id].erase("seraph_result")
			"entry": corrupt.world.content.erase(id)
			"metadata": corrupt.world.content.erase("_structures")
		t.check(g.saves.check(corrupt) != "", "reject missing structure save data: " + missing)
		t.check(g.serialize() == good, "validation is read only: " + missing)
	# A legitimate claim receipt remains loadable after consumption.
	c.state(id).pending = [{"kind": "mana", "amount": 17}]
	t.check(c.interact(id) and c.choose(0), "caravan commits real one-time reward")
	t.check(g.saves.check(g.serialize()) == "", "spent receipt remains a valid save")
	t.check(c.choose(0) and not c.is_open(), "receipt closes normally")
	for flag in ["used", "vanished"]:
		var s: Dictionary = c.state(id)
		s.used = flag == "used"
		s.vanished = flag == "vanished"
		# This can arrive in a malformed v9 save; admission must not trust the modal alone.
		c.meta().decision = {"mode": "structure", "poi": id}
		var stale: Dictionary = g.serialize()
		t.check(g.saves.check(stale) != "", "reject stale spent claim in save: " + flag)
		var mana: float = g.mana
		var stones: int = g.stones
		var inv: Array = g.inventory.duplicate(true)
		var arm: Array = g.armory.duplicate(true)
		var history: Array = s.history.duplicate(true)
		t.check(not c.choose(0), "refuse stale spent claim: " + flag)
		t.check(g.mana == mana and g.stones == stones and g.inventory == inv and g.armory == arm and s.history == history, "stale claim grants nothing: " + flag)
		c.meta().decision = {}
		g.message = "QA refusal sentinel"
		t.check(not c.interact(id) and g.message != "QA refusal sentinel" and not g.message.is_empty(), "direct spent interaction explains refusal: " + flag)
	# All structure keys, including dynamically constructed kind/reward/curse keys, exist in both locales.
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/en.json")).ui
	var tr: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/tr.json")).ui
	for key in en:
		if str(key).begins_with("structure_"):
			t.check(tr.has(key) and not str(tr.get(key, "")).is_empty() and not str(en[key]).is_empty(), "EN/TR structure key: " + key)
	for key in tr:
		if str(key).begins_with("structure_"):
			t.check(en.has(key), "TR/EN structure key: " + key)
	for kind in c.data().kinds:
		t.check(en.has("structure_" + kind) and tr.has("structure_" + kind), "dynamic kind key: " + kind)
	for curse in c.data().curses:
		for suffix in ["_name", "_effect"]:
			var key: String = "structure_curse_" + curse + suffix
			t.check(en.has(key) and tr.has(key), "dynamic curse key: " + key)
	# Check every hidden ID across observation and action domains, both before and during a reveal.
	var session = Session.new(g.get_tree())
	session.start(3)
	for reveal in [false, true]:
		if reveal:
			session.game.campaign.run.modifiers.boss_reveal = true
			session.game.structures.after_camp(5)
		var observation: String = JSON.stringify(session.observation())
		for p in session.game.map.pois:
			if session.game.structures.data().kinds.has(str(p.kind)) and not session.game.cell_visible(p.cell):
				t.check(not observation.contains(str(p.id)), "hidden ID absent from full harness view: %s/%s" % [reveal, p.id])
	session.close()
	# Real graft fee and shop transactions exercise curse integration, not just multiplier getters.
	g.structure_run.curses = []
	g.inventory.fill(null)
	g.craft = {"base": t.node("fire", 3), "pending": {"fire_hit": [t.node("ice", 1)]}, "output": null}
	var fee: int = g.craft_fee()
	var price: int = g.rune_cost("fire")
	var limit: int = g.inventory_limit()
	for curse in c.data().curses:
		c.apply_curse(str(curse))
	t.check(g.craft_fee() == roundi(fee * float(c.data().curses.heavy_magic.multiplier)) and g.craft_fee() > 0, "heavy magic changes a real pending graft fee")
	t.check(g.rune_cost("fire") == roundi(price * float(c.data().curses.greed.multiplier)), "greed changes actual rune purchase price")
	t.check(g.inventory_limit() == limit - int(c.data().curses.sealed_bag.locked_slots), "sealed bag reduces admission limit")
	var expected_fee: int = g.craft_fee()
	var expected_price: int = g.rune_cost("fire")
	var saved: Dictionary = g.serialize()
	g._clear_run()
	t.check(g.restore(JSON.parse_string(JSON.stringify(saved))), "all curses and pending graft restore together")
	t.check(g.craft_fee() == expected_fee and g.rune_cost("fire") == expected_price, "restored curses keep actual fees and prices")
	var mana: float = g.mana
	t.check(g.do_craft() and is_equal_approx(g.mana, mana - expected_fee), "post-load graft charges cursed fee exactly once")
	mana = g.mana
	t.check(g.buy_rune("fire") and is_equal_approx(g.mana, mana - expected_price), "post-load purchase charges cursed quote exactly once")
