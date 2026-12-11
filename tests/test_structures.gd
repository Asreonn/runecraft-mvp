extends RefCounted
const Session = preload("res://tools/player_session.gd")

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
	t.check(g.saves.check(checked) == "", "structure save validates JSON round trip")
	g._clear_run()
	t.check(g.restore(checked), "structure save restores")

func _unique(items: Array) -> Array:
	var out: Array = []
	for item in items:
		if item not in out: out.append(item)
	return out

func run(g, t) -> void:
	t.context = "structures"
	var c = g.structures
	t.check(c.data().placeholder and c.data().kinds.size() == 7, "one placeholder data registry holds seven structures (5 classic + watchtower + forge)")
	# The save codec normalizes by schema path (REFACTOR-LOAD): a structure state lives at world.content.<id>.
	var normalized: Dictionary = g.saves.ints(JSON.parse_string('{"world":{"content":{"s1":{"seraph_result":0,"paid":true,"rights":2,"depth":1,"pending":[{"amount":3,"item":{"paid":8,"grade":2}}]}}}}'))
	var ns: Dictionary = normalized.world.content.s1
	t.check(ns.paid is bool and ns.paid and ns.pending[0].item.paid is int and ns.pending[0].item.paid == 8 and ns.rights is int and ns.depth is int and ns.pending[0].amount is int, "JSON normalization preserves structure payment flags and integer item prices/counters")
	var original_chance: float = c.data().seraph.win_chance
	c.data().seraph.win_chance = 0.25
	for language in ["en", "tr"]:
		Session.T.load_lang(language)
		t.check(c.seraph_text() == Session.T.t("structure_seraph") and not c.seraph_text().contains("%") and not c.seraph_text().contains("{"), "Seraph risk text hides odds: " + language)
	c.data().seraph.win_chance = original_chance
	Session.T.load_lang(str(g.settings.lang))
	t.check(not c.feature_enabled("seraph") and not c.feature_enabled("boss_reveal"), "artifact features are off by default")
	t.check(g.map.pois.all(func(p): return not p.get("seraph", false)), "default map has no Seraph variants")
	# 2026-11-27: the boss may open its relic offer (every camp warlord has one), never reveal cards
	c.after_camp(5)
	t.check(not (c.is_open() and str(c.meta().decision.get("mode", "")) == "reveal") and (c.meta().bosses.get("5", {}).get("offers", []) as Array).is_empty(), "default boss never opens or consumes reveal cards")
	if c.is_open(): c.cancel()
	c.meta().bosses.clear()
	t.check(c.data().altar.options == ["blessing", "cleanse"], "altar registry offers blessing and cleansing")
	t.check(c.data().cave.depth_costs.size() == 10, "cave has ten data depths")
	for i in range(1, 10): t.check(c.data().cave.depth_costs[i] > c.data().cave.depth_costs[i - 1], "cave price rises at depth %d" % (i + 1))
	g.campaign.run.modifiers = {"seraph": true, "boss_reveal": true}
	t.check(c.feature_enabled("seraph") and c.feature_enabled("boss_reveal"), "one run modifier hook enables both future artifact effects")
	var candidates: Array = c.hidden_candidates()
	t.check(not candidates.is_empty(), "real generated hidden candidates exist")
	g.paused = false
	t.check(c.after_camp(5), "boss opens only a real reveal choice")
	var offered: Array = c.meta().decision.offers.duplicate()
	var valid := offered.size() > 0 and offered.size() <= int(c.data().reveal.offered)
	var kinds: Array = []
	for id in offered:
		var p: Dictionary = c.poi(id)
		valid = valid and not p.is_empty() and not g.cell_visible(p.cell) and not c.state(id).used
		kinds.append(p.kind)
	t.check(valid, "reveal offers real, hidden, unused POIs only")
	if _unique(candidates.map(func(p): return p.kind)).size() >= offered.size():
		t.check(kinds.size() == _unique(kinds).size(), "reveal prefers different types")
	t.check(g.paused and g.time_mult() == 0.0 and not c.cancel(), "mandatory centre decision owns pause")
	var before: float = g.now
	g._process(0.25)
	t.check(g.now == before, "open decision freezes real simulation")
	_save_restore(g, t)
	c = g.structures
	t.check(c.meta().decision.offers == offered and g.paused, "pending boss cards survive load without reroll")
	var target: Dictionary = c.poi(str(offered[0]))
	t.check(c.choose(0) and g.cell_visible(target.cell), "selected real structure and surroundings reveal")
	if c.is_open() and str(c.meta().decision.get("mode", "")) == "artifact": c.cancel()     # the camp relic offer follows
	t.check(not c.after_camp(5), "same boss cannot create another choice")
	for p in c.hidden_candidates():
		t.check(str(p.id) not in offered, "previously shown POIs never return to information pool")
	# Tribe purchases spend stones, including the once-only Seraph risk payment.
	for mode in ["normal", "win", "loss"]:
		var tribe_session = Session.new(g.get_tree())
		tribe_session.start(3)
		var tribe_game = tribe_session.game
		tribe_game.campaign.run.modifiers.seraph = mode != "normal"
		var tribe: Dictionary = _fixture(tribe_game, "tribe", mode != "normal", mode != "loss")
		var tribe_c = tribe_game.structures
		var fee: int = int(tribe_c.data().tribe.stones_cost)
		tribe_game.mana = 999.0; tribe_game.stones = fee - 1
		t.check(tribe_c.interact(str(tribe.id)), "tribe opens with %s feature mode" % mode)
		t.check(not tribe_c.choose(0) and tribe_game.stones == fee - 1 and tribe_game.mana == 999.0 and not tribe_c.state(str(tribe.id)).paid, "tribe refuses low stones atomically despite available mana: " + mode)
		tribe_game.mana = 0.0; tribe_game.stones = fee
		t.check(tribe_c.choose(0) and tribe_game.stones == 0 and tribe_game.mana == 0.0, "tribe pays mana stones with no mana: " + mode)
		if mode == "win":
			t.check(tribe_c.state(str(tribe.id)).paid and tribe_c.state(str(tribe.id)).rights == 2, "winning Seraph tribe pays once before two information rights")
			var first: String = str(tribe_c.state(str(tribe.id)).offers[0])
			t.check(tribe_c.choose(0) and tribe_game.cell_visible(tribe_c.poi(first).cell), "first Seraph tribe reveal commits without a second fee")
			if tribe_c.is_open():
				var second: String = str(tribe_c.state(str(tribe.id)).offers[0])
				t.check(second != first and tribe_c.choose(0) and tribe_game.stones == 0, "second Seraph tribe reveal is distinct and keeps the single stone payment")
		elif mode == "loss":
			t.check(tribe_c.state(str(tribe.id)).vanished and tribe_c.state(str(tribe.id)).history.is_empty(), "losing Seraph tribe gives no reveal")
		else:
			t.check(tribe_c.state(str(tribe.id)).used and not tribe_c.is_open(), "normal tribe is spent after one paid reveal")
		if mode == "normal":
			tribe_game.campaign.run.modifiers.boss_reveal = true
			for hidden_poi in tribe_c.hidden_candidates(): tribe_game.world_rt.vis.explore(hidden_poi.cell)
			tribe_c.after_camp(10)
			t.check(not (tribe_c.is_open() and str(tribe_c.meta().decision.get("mode", "")) == "reveal"), "empty real candidate pool opens no boss reveal screen")
			if tribe_c.is_open(): tribe_c.cancel()
		tribe_session.close()
	# A winning Seraph caravan commits two independent results and survives a reload.
	var p := _fixture(g, "caravan", true)
	t.check(not p.is_empty(), "seed has winning Seraph transaction fixture")
	if not p.is_empty():
		var id: String = p.id
		t.check(c.interact(id) and c.meta().decision.mode == "seraph", "Seraph interaction requires explicit confirmation")
		t.check(c.state(id).seraph_result == "", "hover/open does not roll Seraph")
		t.check(c.choose(0) and c.state(id).seraph_result == "win", "first confirmation rolls seeded win once")
		_save_restore(g,t); c = g.structures
		t.check(c.state(id).seraph_result == "win" and c.state(id).rights == int(c.data().seraph.win_rights), "save/load retains original Seraph result and two rights")
		t.check(c.choose(0), "Seraph caravan grants transaction")
		t.check(c.state(id).history.size() == 1 and c.state(id).history[0].rewards.size() == 2, "Seraph caravan gives two independent results")
		t.check(c.state(id).history[0].rewards == [c._roll_reward(id,"0/2/0"), c._roll_reward(id,"0/2/1")], "caravan rights use independent seeded reward streams, including trap pool")
		c.choose(0)
		t.check(not c.interact(id), "spent caravan cannot be used twice")
	# A losing outcome remains a loss after load and never touches owned rewards.
	p = _fixture(g, "caravan", true, false)
	t.check(not p.is_empty(), "seed has losing Seraph fixture")
	if not p.is_empty():
		var loss_id: String = p.id
		var wallet: float = g.mana
		c.interact(loss_id); c.choose(0)
		t.check(c.state(loss_id).seraph_result == "loss" and c.state(loss_id).vanished and g.mana == wallet, "Seraph loss vanishes and gives nothing")
		_save_restore(g,t); c = g.structures
		t.check(c.state(loss_id).seraph_result == "loss" and c.state(loss_id).history.is_empty(), "reload cannot reroll or reward a vanished Seraph")
		c.choose(0)
	# Resource and item grants are one transaction: full bag preserves mana, rights and escrow.
	p = _fixture(g, "runestone")
	var id: String = p.id
	g.inventory.fill(t.node())
	c.interact(id)
	var mana: float = g.mana
	var stones: int = g.stones
	var held: Array = g.inventory.duplicate(true)
	t.check(not c.choose(2), "full rune inventory refuses reward")
	var reserved: Array = c.state(id).pending.duplicate(true)
	t.check(g.mana == mana and g.stones == stones and g.inventory == held and not c.state(id).used, "full bag refuses atomically without currency/item/rights loss")
	c.cancel()
	_save_restore(g,t); c = g.structures
	t.check(c.state(id).pending == reserved, "reserved reward persists without reroll")
	g.inventory[0] = null
	c.interact(id)
	t.check(c.choose(0) and g.inventory[0] == reserved[0].item, "free a slot and receive exactly reserved item")
	c.choose(0)
	# Crash rule: each paid depth puts its loot in the bag; leaving (or the floor) carries the bag out.
	for depth in c.data().cave.depth_costs.size():
		p = _fixture(g, "cave")
		id = p.id
		var s: Dictionary = c.state(id)
		s.depth = depth
		s.bag = [{"kind":"mana", "amount":5}]
		s.pending = [{"kind":"mana", "amount":17}]
		g.mana = 99999.0
		mana = g.mana
		var cost := float(c.data().cave.depth_costs[depth])
		var floor: bool = depth + 1 >= c.data().cave.depth_costs.size()
		c.interact(id)
		t.check(c.choose(0), "cave depth %d pays" % depth)
		if floor:
			var receipt: Array = c.decision_view().get("rewards", [])
			t.check(receipt.map(func(r): return r.amount) == [5, 17], "last-floor flight receipt contains earlier carried loot")
		t.check(is_equal_approx(g.mana, mana - cost + (22.0 if floor else 0.0)) and s.depth == depth + 1, "cave depth cost charged once; loot waits in the bag until leaving")
		c.choose(0)
		if c.is_open(): t.check(c.cancel(), "cave may leave at depth %d" % (depth + 1))
		t.check(s.used and not c.is_open() and is_equal_approx(g.mana, mana - cost + 22.0) and s.bag.is_empty(), "leaving carries the whole bag out")
	# A trap burns the whole bag (mana, stones and items) and seals the cave; only the step price is paid.
	p = _fixture(g, "cave")
	id = p.id
	var trapped: Dictionary = c.state(id)
	trapped.depth = 3
	trapped.bag = [{"kind":"mana", "amount":40}, {"kind":"stones", "amount":9}, {"kind":"rune", "item":{"rune":"fire", "grade":2, "grafts":{}}}]
	trapped.pending = [{"kind":"trap", "amount":10}]
	g.mana = 5000.0; g.stones = 500
	g.inventory[0] = null   # the bag's rune must fit before the step is allowed
	mana = g.mana; stones = g.stones
	var runes_before: int = g.inv_free_slots()
	c.interact(id)
	t.check(c.choose(0) and trapped.used and trapped.bag.is_empty(), "trap seals the cave and empties the bag")
	t.check(is_equal_approx(g.mana, mana - float(c.data().cave.depth_costs[3])) and g.stones == stones - int(c.data().cave.depth_stones_costs[3]) and g.inv_free_slots() == runes_before, "trap: nothing from the bag reaches the player, only the step is paid")
	c.choose(0)
	t.check(not c.is_open(), "collapse receipt closes the cave")
	# A Seraph cave pays once per depth and bags both results; leaving grants them and its relic token becomes an
	# artifact offer (artifacts are permanent since 2026-11-07, no "coming soon" token record).
	p = _fixture(g, "cave", true)
	id = p.id
	c.interact(id); c.choose(0)
	var cave_state: Dictionary = c.state(id)
	cave_state.pending = [{"kind":"artifact_token"}, {"kind":"mana","amount":17}]
	mana = g.mana
	var relics: int = g.structure_run.artifact_tokens.size()
	t.check(c.choose(0) and cave_state.history[0].rewards.size() == 2 and cave_state.bag.size() == 2, "Seraph cave bags two results at a depth")
	t.check(is_equal_approx(g.mana, mana - float(c.data().cave.depth_costs[0])), "Seraph cave charges once; loot waits")
	_save_restore(g,t); c = g.structures
	t.check(c.state(id).depth == 1 and c.state(id).history.size() == 1 and c.state(id).bag.size() == 2, "paid cave depth and its bag persist before leaving")
	var owned: Array = g.artifacts.ids()
	c.choose(0)   # close the receipt: back on the cave screen
	c.cancel()    # leave: the bag is granted, the relic token opens an artifact offer
	var queued: int = c.state(id).get("artifact_queue", []).size() + (1 if str(c.meta().decision.get("mode", "")) == "artifact" else 0)
	t.check(is_equal_approx(g.mana, mana - float(c.data().cave.depth_costs[0]) + 17) and g.structure_run.artifact_tokens.size() == relics and queued == 1, "leaving grants the bag and turns the relic token into one artifact offer", "queued=%d tokens=%d" % [queued, g.structure_run.artifact_tokens.size()])
	while c.is_open() and str(c.meta().decision.get("mode", "")) == "artifact": c.cancel()   # decline it
	_save_restore(g,t); c = g.structures
	t.check(c.state(id).used and g.structure_run.artifact_tokens.size() == relics and g.artifacts.ids() == owned, "leaving and loading keeps cave loot; a declined offer never invents an artifact", "used=%s owned=%s" % [c.state(id).used, g.artifacts.ids()])
	# A Seraph rune stone keeps two independent player choices.
	p = _fixture(g, "runestone", true)
	id = p.id
	c.interact(id); c.choose(0)
	mana = g.mana; stones = g.stones
	c.choose(0); c.choose(0)
	t.check(not c.state(id).used and c.state(id).rights == 1, "first Seraph stone pick leaves the second right")
	c.choose(1); c.choose(0)
	t.check(c.state(id).used and is_equal_approx(g.mana, mana + float(c.data().rewards.mana.amount)) and g.stones == stones + int(c.data().rewards.stones.amount), "Seraph rune stone permits two distinct resource choices")
	# Altar never consumes inventory or makes its linked curse free under Seraph.
	g.inventory.fill(null)
	g.inventory[0] = t.node("fire",3)
	g.inventory[1] = t.node("ice",3)
	g.structure_run.curses = []
	p = _fixture(g, "altar", true)
	id = p.id
	g.mana = 1234.0; g.stones = 123
	c.interact(id); c.choose(0)
	for n in 2:
		t.check(c.choose(0), "Seraph altar blessing %d commits" % n)
		t.check(g.structure_run.curses.size() == n + 1, "each blessing retains its own curse cost")
		c.choose(0)
	t.check(g.inventory[0].blessed and g.inventory[1].blessed and g.mana == 1234.0 and g.stones == 123, "altar preserves items/currency and blesses separate runes once")
	# Restrict inventory curse before any operation could become invalid.
	g.structure_run.curses = []
	g.inventory[g.inventory_limit() - 1] = t.node()
	t.check("sealed_bag" not in c._curse_candidates(), "unsafe bag curse is excluded rather than deleting owned runes")
	g.inventory.fill(null)
	g.craft.base = t.node()
	t.check("sealed_bag" not in c._curse_candidates(), "bag curse excludes a pending inventory operation")
	g.craft.base = null
	t.check("sealed_bag" in c._curse_candidates(), "bag curse remains available for safe empty slots")
	var old_limit: int = g.inventory_limit()
	c.apply_curse("sealed_bag")
	t.check(g.inventory_limit() == old_limit - int(c.data().curses.sealed_bag.locked_slots), "bag curse participates in shared inventory admission")
	# Corrupt v9 structure payloads are rejected before wallets/items or pause can change.
	var good: Dictionary = g.serialize()
	var cases := {
		"missing rune item": func(d): d.world.content[id].pending = [{"kind":"rune"}],
		"missing resource amount": func(d): d.world.content[id].pending = [{"kind":"mana"}],
		"invalid body": func(d): d.world.content[id].pending = [{"kind":"body","item":{}}],
		"unknown reveal": func(d): d.world.content._structures.decision = {"mode":"reveal","boss":"5","offers":["missing"]},
		"unknown interaction": func(d): d.world.content._structures.decision = {"mode":"structure","poi":"missing"},
		"invalid modifier": func(d): d.run.modifiers.seraph = 1,
		"invalid blessing marker": func(d): d.inventory[0] = {"rune":"fire","grade":1,"grafts":{},"blessed":2},
	}
	for label in cases:
		var corrupt: Dictionary = good.duplicate(true)
		cases[label].call(corrupt)
		t.check(not g.restore(corrupt) and g.serialize() == good, "corrupt structure save refuses atomically: " + label)
	# Existing base save reader may load older versions; new structures start with empty progress.
	var old_save: Dictionary = g.serialize()
	old_save.version = 8; old_save.erase("structure_run"); old_save.world.content = {}
	old_save.erase("artifacts"); old_save.run.carry.artifacts = []   # v8 had only the empty artifact hook
	g._clear_run()
	t.check(g.restore(old_save), "v8 migrates")
	c = g.structures
	t.check(g.structure_run == {"curses": [], "artifact_tokens": []} and c.meta().decision.is_empty() and c.meta().shown.is_empty(), "old save gets empty structure progress without a legacy map rescue")
	t.check(g.mana == old_save.mana and g.stones == old_save.stones, "migration retains all currency")
	# Player adapter is an additive allowlist and hidden candidate coordinates never appear.
	var session = Session.new(g.get_tree())
	session.start(3)
	var player = session.game
	var snapshot: Dictionary = player.serialize()
	var obs: Dictionary = session.observation()
	t.check(player.serialize() == snapshot, "observation never mutates persistent structure state")
	t.check(obs.structures.is_empty(), "fresh player observation exposes no hidden structures")
	var hidden: Dictionary = player.structures.hidden_candidates()[0]
	t.check(not session.apply({"type":"interact_poi","poi":str(hidden.id)}).ok, "harness refuses hidden POI interaction")
	t.check(not session.apply({"type":"choose","index":0,"poi":str(hidden.id)}).ok, "new actions retain strict argument whitelist")
	player.campaign.run.modifiers.boss_reveal = true
	player.structures.after_camp(5)
	obs = session.observation()
	var choice: Dictionary = obs.structure_choice
	t.check(not str(choice).contains(str(hidden.cell)) and not choice.has("poi") and choice.options.all(func(x): return not x.has("poi") and not x.has("cell")), "reveal observation only exposes structure names")
	t.check(not session.apply({"type":"start_wave"}).ok and session.apply({"type":"choose","index":0}).ok, "harness blocks unrelated actions until decision resolves")
	obs = session.observation()
	t.check(obs.structures.size() >= 1 and obs.structures.all(func(x): return player.cell_visible(Vector2i(x.cell[0],x.cell[1])) and x.has("used") and x.has("seraph")), "visible structures expose kind/used/Seraph only after real reveal")
	var image: Dictionary = player.serialize()
	t.check(image.run.modifiers.keys()[0] is StringName and player.saves.check(image) == "", "dot-access run modifier validates in an in-memory save before JSON conversion")
	session.close()
	var again = Session.new(g.get_tree())
	again.start(3,"en", image)
	t.check(again.observation().structures == obs.structures, "player structure observation equals after serialize/load", "before=%s after=%s save_error=%s message=%s" % [str(obs.structures), str(again.observation().structures), again.game.saves.check(image), again.game.message])
	again.close()
	t.finish()
