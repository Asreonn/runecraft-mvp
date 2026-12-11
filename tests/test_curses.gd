extends RefCounted

func run(g, t) -> void:
	t.context = "curses"
	_effects(g, t)
	_round_trip(g, t)
	_cleanse(g, t)
	await _full_belt(t)
	_caves(await t.fresh_game(true), t)
	_legacy(await t.fresh_game(true), t)
	t.finish()


func _effects(g, t) -> void:
	var c = g.structures
	g.inventory.fill(null)
	_merchant_stock(g)
	var merchant_id: String = g.merchants.offers_for("castle")[0].id
	var merchant_price: int = g.merchants.price_for("castle", merchant_id)
	t.check(c.apply_curse("greed") and g.merchants.price_for("castle", merchant_id) == roundi(merchant_price * 1.2), "Greed changes the actual merchant quote")
	var first_slots: Array = g.artifacts.belt_slots()
	t.check(first_slots[0] == "" and first_slots[g.artifacts.slot_limit() - 1] == "greed", "a curse occupies the rightmost unlocked slot on a partial belt")
	g.craft.base = t.node("fire", 3)
	g.craft.pending = {"fire_hit": [t.node("ice", 3)]}
	var graft_fee: int = g.craft_fee()
	t.check(graft_fee > 0 and c.apply_curse("heavy_magic") and g.craft_fee() == roundi(graft_fee * 1.25), "Heavy Magic changes the actual graft quote")
	g.craft.base = null
	g.craft.pending = {}
	var slots: int = g.inventory_limit()
	t.check(c.apply_curse("sealed_bag") and g.inventory_limit() == slots - 4, "Sealed Bag locks four rune inventory cells")
	var max_hp: int = g.castle_max
	t.check(c.apply_curse("fragile_throne") and g.castle_max == roundi(max_hp * 0.8) and g.castle_hp <= g.castle_max, "Fragile Throne reduces maximum HP and clips current HP")
	var regen: float = g.effective_mana_regen()
	t.check(c.apply_curse("dry_spring") and is_equal_approx(g.effective_mana_regen(), regen * 0.8), "Dry Spring changes passive income")
	g.wave_state = "build"
	g.countdown = 10.0
	var mana: float = g.mana
	g._sim_step(0.25)
	t.check(is_equal_approx(g.mana - mana, regen * 0.8 * 0.25), "a real simulation tick pays reduced income")
	t.check(c.apply_curse("short_fuse") and is_equal_approx(g.countdown, 9.75), "Short Fuse leaves a running countdown alone")
	g.wave_state = "fighting"
	g.wave = 1
	g.camps.current_wave = 1
	g._waves(0.0)
	t.check(g.wave_state == "build" and is_equal_approx(g.countdown, 11.25), "Short Fuse applies when the next build countdown starts")
	t.check(c.apply_curse("hungry_crown"), "Hungry Crown enters the run")
	g.camps.current_wave = 5
	g._spawn("boss", 0.0)
	var boss = g.enemies.back()
	mana = g.mana
	var stones: int = g.stones
	g.on_enemy_killed(boss)
	t.check(is_equal_approx(g.mana - mana, boss.mana_reward * 0.5) and g.stones - stones == roundi(boss.stones * 0.5), "Hungry Crown halves actual camp boss currency")
	g._spawn("normal", 0.0)
	var normal = g.enemies.back()
	mana = g.mana
	stones = g.stones
	g.on_enemy_killed(normal)
	t.check(is_equal_approx(g.mana - mana, normal.mana_reward) and g.stones - stones == normal.stones, "ordinary kills keep their currency rewards")
	_merchant_stock(g)
	var stock: Array = g.merchants.offers_for("castle").duplicate(true)
	t.check(stock.size() > 1 and c.apply_curse("thin_stock") and g.merchants.offers_for("castle") == stock.slice(0, stock.size() - 1), "Thin Stock shows one fewer merchant offer")
	t.check(g.merchants.castle.offers == stock, "Thin Stock retains the complete saved stock")
	t.check(not c.apply_curse("thin_stock") and g.artifacts.belt_size() == 8 and g.artifacts.is_full() and not g.artifacts.add("C01"), "eight nonstacking curses occupy the entire belt")
	t.check(not g.artifacts.discard("thin_stock") and g.structure_run.curses.has("thin_stock"), "a curse cannot be discarded")

func _merchant_stock(g) -> void:
	# The castle stall has no generated offers. Use controlled stock in the normal quote path.
	g.merchants.castle.offers = []
	for i in 2:
		g.merchants.castle.offers.append({"id": "curse_test_%d" % i, "type": "pack",
			"pack": {"kind": "tower_any", "size": "small", "quality": "common"},
			"price": 80, "currency": "stones", "sold": false})


func _round_trip(g, t) -> void:
	var blob: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	var corrupted := blob.duplicate(true)
	corrupted.structure_run.curses.append("unknown")
	t.check(g.saves.check(corrupted) == "damaged curses", "save rejects an unknown curse")
	corrupted = blob.duplicate(true)
	corrupted.structure_run.curses.append("thin_stock")
	t.check(g.saves.check(corrupted) == "damaged curses", "save rejects stacks above the data limit")
	g._clear_run()
	t.check(g.restore(blob), "all eight curses validate and restore through JSON")
	t.check(g.serialize().version == blob.version and g.artifacts.belt_ids() == blob.structure_run.curses, "existing save version and belt ownership round-trip")
	t.check(is_equal_approx(g.effective_mana_regen(), g.mana_regen * 0.8) and g.structures.offset("merchant_stock") == -1, "restored curses restore their run effects")


func _cleanse(g, t) -> void:
	var c = g.structures
	var id := _fixture(g, "altar")
	var belt_before: int = g.artifacts.belt_size()
	var max_before: int = g.castle_max
	var hp_before: int = g.castle_hp
	g.wave = 5
	var scaled: int = c.costs("cleanse").stones
	t.check(scaled == 38, "Cleanse cost scales with the existing camp progression")
	g.wave = 0
	g.stones = 29
	t.check(c.interact(id) and c.decision_view().options[0].action == "cleanse" and c.choose(0), "an altar with curses offers a separate Cleanse choice")
	var options: Array = c.decision_view().options
	var throne: int = options.find_custom(func(row): return row.curse == "fragile_throne")
	t.check(options.size() == belt_before and throne >= 0, "Cleanse lists each owned curse")
	t.check(not c.choose(throne) and g.stones == 29, "unaffordable Cleanse keeps stones and curse")
	g.stones = 30
	t.check(c.choose(throne) and g.stones == 0 and not g.structure_run.curses.has("fragile_throne"), "Cleanse removes exactly the chosen curse for 30 stones")
	t.check(g.artifacts.belt_size() == belt_before - 1 and not g.artifacts.is_full(), "Cleanse frees a relic slot immediately")
	t.check(g.castle_max > max_before and g.castle_max == int(g.spec.economy.start.castle_hp) and g.castle_hp == hp_before, "removing Fragile Throne restores only the HP cap")
	t.check(c.choose(0) and not c.is_open() and not c.interact(id), "Cleanse spends the altar right once")


func _full_belt(t) -> void:
	var g = await t.fresh_game(true)
	var c = g.structures
	g.inventory.fill(null)
	g.inventory[0] = t.node("fire", 3)
	var owned := ["R01", "C01", "C02", "C03", "C04", "S01", "S04", "S05"]
	for id in owned:
		t.check(g.artifacts.add(id), "fill relic slot with " + id)
	var id := _fixture(g, "altar")
	t.check(c.interact(id) and c.choose(0), "a full-belt altar blessing commits to replacement")
	var view: Dictionary = c.decision_view()
	t.check(view.archetype == "replace" and view.incoming.has("curse") and view.options.size() == owned.size(), "incoming curse uses the relic replacement panel")
	t.check(not view.cancel and not c.cancel() and not g.artifacts.discard("C01"), "mandatory curse replacement cannot be declined or bypassed")
	t.check(g.structure_run.curses.is_empty() and g.artifacts.ids() == owned, "existing items remain until the replacement commits")
	var incoming: String = view.incoming.curse
	var pending: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.saves.check(pending) == "", "open curse replacement is a valid save")
	var corrupt := pending.duplicate(true)
	corrupt.world.content._structures.decision.curses = ["unknown"]
	t.check(g.saves.check(corrupt) == "damaged curse replacement", "save rejects an unknown incoming curse")
	t.check(c.choose(0) and not g.artifacts.has("R01") and g.artifacts.has("C01"), "player-selected relic is the one destroyed")
	t.check(g.artifacts.belt_ids().back() == incoming and g.artifacts.is_full() and g.inventory[0].blessed, "replacement fills the rightmost slot and keeps the blessing")
	g.hud.refresh()
	var belt_slots: Array = g.hud.get_meta("artifact_slots")
	t.check(belt_slots.back().get_meta("cursed") and str(belt_slots.back().tooltip_fn.call()).contains(c.curse_title(incoming)), "belt uses a cursed slot with a localized hover")
	t.check(c.choose(0) and not c.is_open() and c.state(id).get("artifact_queue", []).is_empty(), "blessing gives no relic offer")
	t.check(g.restore(pending), "saved mandatory replacement restores")
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	t.check(g.artifacts.has("R01") and not g.artifacts.has("C01") and g.structure_run.curses == [incoming], "headless default removes the first lowest-rarity relic")
	g.structures.choose(0)
	var legacy: Dictionary = g.serialize()
	legacy.artifacts.ids = owned.duplicate()
	legacy.run.carry.artifacts = owned.duplicate()
	t.check(g.restore(legacy) and g.artifacts.belt_ids() == owned + [incoming] and g.artifacts.is_full(), "legacy overfilled belt keeps every artifact and curse")
	g.hud.refresh()
	t.check(g.hud.get_meta("artifact_slots").size() == owned.size() + 1, "the overfilled belt exposes its retained slot")
	t.check(g.artifacts.discard("C02") and g.artifacts.is_full() and g.artifacts.belt_size() == owned.size(), "old overflow shrinks through ordinary discards")


func _caves(g, t) -> void:
	var c = g.structures
	g.inventory.fill(null)
	g.mana = 99999.0
	g.stones = 999
	for depth in range(10):
		var pool: Array = c.reward_pool("cave", depth)
		var weights := {}
		for row in pool: weights[row.kind] = int(row.weight)
		t.check(weights.values().reduce(func(a, b): return a + b, 0) == 100, "depth %d keeps weight total at 100" % (depth + 1))
		if depth < 2:
			t.check(weights.get("artifact_token") == 3 and not weights.has("curse") and not weights.has("cursed_cache"), "shallow depth %d retains its legacy token" % (depth + 1))
		else:
			t.check(weights.get("curse") == mini(14, 6 + (depth - 2) * 2) and weights.get("cursed_cache") == 3, "depth %d has the authored curse and cache weights" % (depth + 1))
	var original_seed: int = g.seed_value
	for kind in ["curse", "cursed_cache"]:
		var id := _fixture(g, "cave")
		var state: Dictionary = c.state(id)
		state.depth = 2
		var seed_found := -1
		for seed_value in range(256):
			g.seed_value = seed_value
			if c._roll_reward(id, "2/1/0").kind == kind:
				seed_found = seed_value
				break
		if not t.check(seed_found >= 0 and c._roll_reward(id, "2/1/0").kind == kind, "seeded depth 3 can roll " + kind):
			return
		var curses: int = g.structure_run.curses.size()
		# the warning lives in the descend button's own label (no helper line; effect_fixes text pass, 11 Dec 2026)
		t.check(c.interact(id) and str(c.decision_view().options[0].get("label", "")) == preload("res://ui/i18n.gd").t("structure_descend_risk", {"n": 3}),
			"third descent displays a curse warning before purchase")
		t.check(c.choose(0) and state.history.back().rewards[0].kind == kind and g.structure_run.curses.size() == curses
			and state.bag.any(func(reward): return reward.kind == "curse"), "descent bags the seeded " + kind)
		t.check(c.choose(0) and c.cancel() and g.structure_run.curses.size() == curses + 1,
			"cave receipt continues and leaving settles the bag and its curse")
		if kind == "cursed_cache":
			t.check(c.is_open() and c.meta().decision.get("mode") == "artifact" and not c.meta().decision.ids.is_empty(), "Cursed Cache opens a real relic choice on leaving")
			t.check(c.choose(0) and g.artifacts.ids().size() == 1 and g.structure_run.curses.size() == curses + 1, "cache gives one relic plus one curse")
		g.seed_value = original_seed


func _legacy(g, t) -> void:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/curse_save_v9.json"))
	var valid: String = g.saves.check(fixture)
	t.check(valid == "" and g.restore(fixture), "v9 save fixture with a curse loads", valid)
	t.check(g.artifacts.belt_ids() == ["fragile_throne"] and g.castle_hp == 7 and g.mana == 132.5 and g.stones == 41, "v9 retains curse, current HP, and resources")
	t.check(g.inventory[0] != null and g.inventory[0].rune == "fire" and g.countdown == 8.25, "v9 retains inventory and remaining timer")


func _fixture(g, kind: String) -> String:
	for poi in g.map.pois:
		if not g.structures.data().kinds.has(str(poi.kind)): continue
		poi.kind = kind
		poi.seraph = false
		g.world_rt.content.erase(str(poi.id))
		g.world_rt.vis.explore(poi.cell)
		return str(poi.id)
	return ""
