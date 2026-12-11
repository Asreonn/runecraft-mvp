extends RefCounted
## Source restrictions, statistical rarity distribution and real persistence/transactions.
const A = preload("res://scripts/artifacts.gd")
const Pools = preload("res://scripts/merchant_pools.gd")
const T = preload("res://ui/i18n.gd")

func roundtrip(g, t) -> void:
	var state: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.saves.check(state) == "", "v2 snapshot validates", g.saves.check(state))
	g._clear_run()
	t.check(g.restore(state), "v2 snapshot restores")

func keeper(g, id: String) -> Array:
	var stock: Array = Pools.roll(g, id, "artifact_keeper")
	g.merchants.traveling[id] = {"id": id, "cell": [g.map.castle.x, g.map.castle.y], "discovered_wave": 0, "expires_wave": 100, "archetype": "artifact_keeper", "joined": false, "offers": stock}
	return stock

func run(g, t) -> void:
	var a = g.artifacts
	t.context = "artifacts_v2/sources"
	t.check(not g.structures.has_method("artifacts_enabled") and not g.structures.data().has("artifacts"), "artifacts are permanent: no on/off setting (user 2026-11-07)")
	t.check(A.data().artifacts.keys().filter(func(k): return not bool(A.data().artifacts[k].get("v3_only", false))).size() == 27 + 36 + 5, "22 existing plus five simple plus 36 moved Specialization plus 5 Gameplay V2 artifacts")
	var cases: Array = []
	for source in A.data().sources:
		var cfg: Dictionary = A.source_config(source)
		for depth in maxi(1, cfg.get("by_depth", []).size()): cases.append([source, depth])
	var empirical: Array = []
	for entry in cases:
		var source: String = entry[0]
		var depth: int = entry[1]
		var weights: Dictionary = a.rarity_weights(source, depth)
		var total: float = 0.0
		for w in weights.values(): total += float(w)
		for rarity in weights:
			var pool: Array = A.known_ids().filter(func(id): return source in A.data().artifacts[id].sources and A.data().artifacts[id].rarity == rarity)
			t.check(float(weights[rarity]) <= 0.0 or not pool.is_empty(), "%s/%d/%s positive weight has candidates" % [source, depth, rarity])
		var counts: Dictionary = {}
		var valid: bool = true
		var samples: int = 6000
		for i in samples:
			var offer: Array = a.roll(source, 1, depth)
			if offer.size() != 1: valid = false; break
			var row: Dictionary = A.data().artifacts[offer[0]]
			valid = valid and source in row.sources and float(weights.get(row.rarity, 0)) > 0.0
			counts[row.rarity] = int(counts.get(row.rarity, 0)) + 1
		t.check(valid, "%s/%d never exits source/depth pool" % [source, depth])
		for rarity in weights:
			var expected: float = float(weights[rarity]) / total
			var actual: float = float(counts.get(rarity, 0)) / samples
			t.check(absf(actual - expected) < 0.025, "%s/%d/%s empirical probability" % [source, depth, rarity], "%f versus %f" % [actual, expected])
		empirical.append({"source":source,"depth":depth,"samples":samples,"counts":counts})
	var file = FileAccess.open("res://tests/artifacts/artifacts-v2-distribution.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(empirical, "  ")); file.close()
	t.check(a.roll("unknown").is_empty() and a.roll("boss", 0).is_empty(), "unknown or empty source fails closed")
	for source in A.data().sources:
		var ids: Array = a.roll(source)
		t.check(ids.size() == A.offer_count(source), source + " uses authored offer count")
		var unique: Dictionary = {}
		for id in ids: unique[id] = true
		t.check(ids.size() == unique.size(), source + " has no duplicates")
	t.context = "artifacts_v2/luck"
	var base: Dictionary = a.rarity_weights("boss")
	t.check(a.set_rarity_luck(2.0), "luck setter")
	var lucky: Dictionary = a.rarity_weights("boss")
	t.check(lucky.common < base.common and lucky.epic > base.epic and lucky.legendary == 0, "luck moves up but never unlocks zero Legendary")
	var sum: float = 0.0
	for w in lucky.values(): sum += float(w)
	t.check(is_equal_approx(sum, 100.0), "luck conserves mass")
	t.check(not a.set_rarity_luck(-1.0) and not a.set_rarity_luck(NAN) and not a.set_rarity_luck(INF), "luck rejects invalid values")
	var state: Dictionary = a.serialize()
	var expected: Array = a.roll("boss_final")
	a.restore(JSON.parse_string(JSON.stringify(state)))
	t.check(a.rarity_luck == 2.0 and a.roll("boss_final") == expected, "save reproduces luck and next offer")
	var legacy: Dictionary = state.duplicate(true); legacy.erase("rarity_luck")
	t.check(A.check_blob(legacy), "old v10 artifact block valid without luck")
	a.restore(legacy)
	t.check(a.rarity_luck == 0.0, "old v10 luck defaults to zero")
	for bad in [-1.0, "2", NAN]:
		var broken: Dictionary = state.duplicate(true); broken.rarity_luck = bad
		t.check(not A.check_blob(broken), "invalid saved luck rejected")
	# Source constraints also hold under extreme luck and pool exhaustion.
	a.set_rarity_luck(1000000.0)
	for entry in cases:
		var ids: Array = a.roll(entry[0], 1000, entry[1])
		var weights: Dictionary = a.rarity_weights(entry[0], entry[1])
		t.check(ids.all(func(id): return entry[0] in A.data().artifacts[id].sources and float(weights.get(A.data().artifacts[id].rarity, 0)) > 0.0), str(entry) + " extreme luck keeps restrictions")
	a.restore()
	t.context = "artifacts_v2/simple"
	var tower_limit: int = g.armory_limit("tower")
	# 2026-11-27: S02 no longer duplicates S01 (Charm Bag: a rune per camp boss) — only S01 adds tower cells.
	t.check(a.add("S01") and g.armory_limit("tower") == mini(g.ARMORY_PER_KIND, tower_limit + 4), "S01 tower slots only")
	t.check(a.add("S02") and g.armory_limit("tower") == mini(g.ARMORY_PER_KIND, tower_limit + 4), "S02 adds no armory cells")
	var old_max: int = g.castle_max
	g.castle_hp -= 5
	var old_hp: int = g.castle_hp
	t.check(a.add("S04") and g.castle_max == old_max + 3 and g.castle_hp == old_hp + 3, "S04 grants max and immediate health")
	t.check(a.add("S05") and is_equal_approx(g.effective_mana_regen(), g.mana_regen * 1.1), "S05 multiplies actual regen")
	var mana_before: float = g.mana
	var old_speed: float = g.speed
	g.paused = false; g.speed = 1.0
	g._process(0.25)
	g.paused = true; g.speed = old_speed
	t.check(is_equal_approx(g.mana - mana_before, g.mana_regen * 1.1 * 0.25) and is_equal_approx(g.economy.mana_rate(), g.effective_mana_regen()), "S05 real frame and displayed income agree")
	var limit: int = g.inventory_limit()
	g.structures.apply_curse("sealed_bag")
	t.check(a.add("S03") and g.inventory_limit() == limit and g.structure_run.curses.has("sealed_bag"), "S03 offsets curse without deleting its record")
	var stones: int = g.stones
	var runes_before: int = g.inventory.filter(func(x): return x != null).size()
	var mana_b: float = g.mana
	a.on_boss_defeated(5)
	t.check(g.stones == stones, "S03 grants no fallback while a lock curse exists")
	t.check(g.inventory.filter(func(x): return x != null).size() == runes_before + 1 or (g.inv_free_slots() == 0 and g.mana > mana_b),
		"S02 Charm Bag: a camp boss drops one rune (mana when the bag is full)")
	g.structure_run.curses.clear()
	a.on_boss_defeated(10)
	t.check(g.stones == stones + 1 and not a.on_boss_defeated(10), "S03 fallback stone exactly once per unsealed boss")
	var hp: int = g.castle_hp
	roundtrip(g, t); a = g.artifacts
	t.check(g.castle_max == old_max + 3 and g.castle_hp == hp and g.armory_limit("tower") == tower_limit + 4 and is_equal_approx(g.effective_mana_regen(), g.mana_regen * 1.1), "simple save never doubles heal/unlocks/regen")
	t.check(not a.replace(0, "C01"), "replacement forbidden when ownership is not full")
	for id in ["C01", "C02", "C03"]: a.add(id)
	t.check(a.replace(a.ids().find("S04"), "C04") and g.castle_max == old_max and g.castle_hp <= old_max, "full replacement removes S04 bonus safely")
	t.check(a.replace(a.ids().find("S05"), "R01") and g.effective_mana_regen() == g.mana_regen, "replacing S05 removes regen bonus")
	t.check(a.replace(a.ids().find("S01"), "R02") and g.armory_limit("tower") == tower_limit, "replacing S01 removes its capacity bonus")
	t.check(a.replace(a.ids().find("S02"), "R03") and g.armory_limit("tower") == tower_limit, "replacing S02 changes no capacity")
	t.context = "artifacts_v2/icons-text-ownership"
	var old_lang: String = T.lang          # restore the suite's language, not the (shared, GPU-run-written) settings file
	for language in ["tr", "en"]:
		T.load_lang(language)
		for id in A.known_ids():
			var row: Dictionary = A.data().artifacts[id]
			var icon_ok: bool = FileAccess.file_exists("res://assets/ui/" + row.icon + ".png")
			if str(row.icon).begins_with("f2d:"):    # run v3 sigils (Claude 2026-12-08): published by the 2D Factory
				var key := str(row.icon).trim_prefix("f2d:")
				icon_ok = DirAccess.dir_exists_absolute("res://assets/ui/f2d/%s" % ("icon." + key))
			t.check(icon_ok, id + " existing icon (legacy Penpot export or 2D Factory sigil)")
			for key in [row.name_key, row.desc_key]: t.check(T.t(key) != key and T.t(key) != "", str(key) + "/" + language)
		for key in ["artifact_take", "artifact_decline", "artifact_single_offer", "merchant_artifact_keeper", "merchant_keeper_no_join", "merchant_keeper_line", "artifact_buy", "merchant_artifacts", "merchant_keeper_leave", "merchant_keeper_short"]: t.check(T.t(key) != key, key + "/" + language)
	T.load_lang(old_lang if old_lang != "" else "en")
	g.hud.refresh()
	var sl = g.hud.get_meta("artifact_slots")[0]
	var owned: Array = a.ids()
	t.check(sl.glyph != null and sl.tooltip_fn.is_valid(), "HUD owned cell uses icon and tooltip")
	t.check(sl._get_drag_data(Vector2.ZERO) == null and not sl.can_drop.is_valid() and not sl.on_drop.is_valid() and sl.node == null, "artifact has no drag, swap, sell or discard item payload")
	g.hud.select_tab("shop", false); g.hud.select_tab("craft", false)
	t.check(a.ids() == owned, "HUD tab changes cannot remove artifacts")
	# Use a fresh scene for POI and merchant transaction cases.
	g = await t.fresh_game(); a = g.artifacts
	t.context = "artifacts_v2/single"
	var c = g.structures
	# user 2026-11-27: every camp's warlord offers relics (camps 1-5 "boss" by camp depth, camp 6 "boss_final")
	for wave in [5, 10, 20, 25]:
		t.check(c.after_camp(wave) and c.meta().decision.source == "boss", "camp boss %d offers the boss source" % wave)
		c.cancel()
	t.check(c.after_camp(15) and c.meta().decision.source == "boss", "third camp selects boss source")
	c.cancel()
	t.check(c.after_camp(30) and c.meta().decision.source == "boss_final", "sixth camp selects final source")
	c.cancel()
	var p: Dictionary = {}
	for poi in g.map.pois:
		if poi.kind == "caravan": p = poi; break
	t.check(not p.is_empty(), "map contains caravan fixture")
	g.world_rt.vis.explore(p.cell)
	var id: String = str(p.id)
	c.state(id).pending = [{"kind":"artifact_token"}]
	t.check(c.interact(id) and c.choose(0) and c.choose(0), "caravan opens paid/claimed single offer")
	t.check(c.meta().decision.ids.size() == 1 and c.decision_view().line == T.t("artifact_single_offer"), "single choice has al/bırak presentation")
	const RU := preload("res://ui/rune_ui.gd")
	t.check(g.hud.structure_decision.confirm_button.text == T.t("artifact_take") and g.hud.structure_decision.cancel_button.visible and g.hud.structure_decision.cancel_button.tooltip_text == T.t("artifact_decline") and not g.hud.structure_decision.confirm_button.disabled, "single take is preselected, explicit Al button + top-right X decline")
	roundtrip(g, t); c = g.structures; a = g.artifacts
	var chosen: String = str(c.meta().decision.ids[0])
	t.check(c.choose(0) and a.has(chosen), "single offer survives save and take")
	roundtrip(g, t); c = g.structures
	t.check(not c.interact(id), "taken offer cannot reopen after save")
	c.state(id)["artifact_queue"] = [[chosen]]
	c._open({"mode":"receipt","poi":id,"lines":[]})
	t.check(c.choose(0) and not c.is_open() and c.state(id).artifact_queue.is_empty(), "stale duplicate queue is consumed without reopening completed offer")
	var saved_ownership: Dictionary = a.serialize()
	while not a.is_full():
		for aid in A.known_ids():
			if not a.has(aid): a.add(aid); break
	var single: Array = a.roll("caravan")
	t.check(c._open_artifact(single, "caravan") and c.choose(0) and c.meta().decision.phase == "replace", "full single offer enters explicit replacement")
	roundtrip(g, t); c = g.structures; a = g.artifacts
	t.check(c.choose(0) and a.has(str(single[0])) and a.ids().size() == 8, "saved single replacement retains exactly eight artifacts")
	a.restore(saved_ownership)
	# A separate native caravan grants then permanently declines its only offer.
	for poi in g.map.pois:
		if poi.kind == "cave": p = poi; break
	g.world_rt.vis.explore(p.cell); id = str(p.id)
	c.state(id).depth = c.data().cave.depth_costs.size() - 1
	c.state(id).pending = [{"kind":"artifact_token"}]
	t.check(c.interact(id) and c.choose(0) and c.choose(0), "bottom cave offer opens")
	t.check(c.meta().decision.ids.all(func(aid): return A.data().artifacts[aid].rarity in ["epic","legendary"]), "bottom cave uses bottom rarity table")
	t.check(c.cancel(), "single decline")
	roundtrip(g, t); c = g.structures; a = g.artifacts
	t.check(not c.interact(id) and not c.is_open(), "declined final cave offer cannot reopen after save")
	t.context = "artifacts_v2/keeper"
	var standard: String = Pools.archetype(g.seed_value, "fixed")
	t.check(standard == Pools.archetype(g.seed_value, "fixed", false) and standard != "artifact_keeper", "disabled flag preserves old merchant stream")
	var n: int = 0
	for i in 3000:
		if Pools.archetype(g.seed_value, "keeper" + str(i), true) == "artifact_keeper": n += 1
	t.check(n > 100 and n < 260, "keeper has rare deterministic spawn probability", str(n) + "/3000")
	var stock: Array = keeper(g, "keeper-a")
	t.check(stock.size() == 3 and stock.all(func(o): return o.type == "artifact" and o.currency == "stones"), "keeper shows three real artifacts")
	g.stones = 1000
	t.check(not g.merchants.recruit("keeper-a") and g.stones == 1000 and not g.merchants.joined("keeper-a"), "keeper cannot join or charge recruitment")
	g.hud.merchant_panel.show_merchant("keeper-a")
	t.check(not g.hud.merchant_panel.recruit_button.visible, "keeper UI has no recruit option")
	var o: Dictionary = stock[0]
	var price: int = g.merchants.price_for("keeper-a", o.id)
	t.check(price == int(Pools.definition("artifact_keeper").prices[A.data().artifacts[o.artifact].rarity]), "keeper Epic/Legendary price from data")
	g.stones = price - 1
	t.check(not g.merchants.buy_offer("keeper-a", o.id) and g.stones == price - 1 and not o.sold, "insufficient stones rejects atomically")
	g.stones = 1000
	roundtrip(g, t)
	stock = g.merchants.offers_for("keeper-a"); o = stock[0]
	t.check(g.merchants.buy_offer("keeper-a", o.id) and g.stones == 1000 - price and g.artifacts.has(str(o.artifact)), "keeper pays exactly once and grants artifact")
	t.check(not g.merchants.active("keeper-a") and not g.merchants.buy_offer("keeper-a", stock[1].id), "keeper vanishes and rejects second purchase")
	roundtrip(g, t)
	t.check(not g.merchants.active("keeper-a"), "keeper departure survives save/load")
	stock = keeper(g, "keeper-b")
	t.check(g.merchants.leave("keeper-b") and not g.merchants.active("keeper-b"), "explicit leave consumes unbought keeper")
	roundtrip(g, t)
	t.check(not g.merchants.active("keeper-b"), "unbought departure survives save/load")
	while not g.artifacts.is_full():
		for aid in A.known_ids():
			if not g.artifacts.has(aid): g.artifacts.add(aid); break
	stock = keeper(g, "keeper-full")
	g.stones = 1000
	t.check(g.merchants.open_keeper("keeper-full") and g.structures.choose(0), "full ownership selects keeper replacement")
	var picked: String = str(g.structures.meta().decision.picked)
	price = int(stock[0].price)
	var available: int = g.stones
	g.stones = price - 1
	t.check(not g.structures.choose(0) and g.stones == price - 1 and not g.artifacts.has(picked), "insufficient stones at replacement commit is atomic")
	g.stones = available
	t.check(g.structures.meta().decision.phase == "replace" and g.stones == 1000, "full selection reserves without charging")
	roundtrip(g, t)
	t.check(g.structures.choose(0) and g.artifacts.has(picked) and g.artifacts.ids().size() == 8 and g.stones == 1000 - price, "saved keeper replacement commits ownership and exact price once")
	t.check(not g.merchants.active("keeper-full"), "replacement purchase also departs")
	# Abandonment, cancellation and malformed persistent transactions use native paths.
	stock = keeper(g, "keeper-cancel")
	t.check(g.merchants.open_keeper("keeper-cancel"), "keeper cancel modal opens")
	var keep: Array = g.artifacts.ids()
	stones = g.stones
	t.check(g.structures.choose(0) and g.structures.cancel() and g.structures.meta().decision.phase == "pick", "replacement back preserves keeper selection rights")
	t.check(g.structures.cancel() and not g.merchants.active("keeper-cancel") and g.stones == stones and g.artifacts.ids() == keep, "leave from keeper modal preserves money and artifacts")
	stock = keeper(g, "keeper-ui-leave")
	g.hud.open_merchant("keeper-ui-leave")
	g.hud.close_merchant()
	t.check(not g.merchants.active("keeper-ui-leave"), "closing real merchant UI departs")
	stock = keeper(g, "keeper-ui-cycle")
	g.hud.merchant_panel.show_merchant("keeper-ui-cycle")
	g.hud.merchant_panel.show_merchant("castle")
	t.check(not g.merchants.active("keeper-ui-cycle"), "switching merchants departs")
	stock = keeper(g, "keeper-invalid")
	t.check(g.merchants.open_keeper("keeper-invalid"), "keeper validation fixture")
	var valid: Dictionary = g.serialize()
	for kind in ["missing", "reference", "joined", "price", "duplicate", "double_sale"]:
		var bad: Dictionary = valid.duplicate(true)
		var m: Dictionary = bad.merchants.traveling["keeper-invalid"]
		match kind:
			"missing": bad.world.content._structures.decision.merchant = "missing"
			"reference": bad.world.content._structures.decision.offer_ids[0] = "missing"
			"joined": m.joined = true
			"price": m.offers[0].price = 1
			"duplicate": m.offers[1].artifact = m.offers[0].artifact
			"double_sale": m.offers[0].sold = true; m.offers[1].sold = true; m.departed = true
		t.check(g.saves.check(bad) != "", "invalid keeper " + kind + " rejected before restore")
	g.structures.cancel()
	# Real discovery uses the gated archetype stream, and persists generated stock.
	var discovered: Dictionary = {}
	for poi in g.map.pois:
		if poi.kind == "merchant": discovered = poi; break
	t.check(not discovered.is_empty(), "world has merchant POI")
	var found_id: String = ""
	for i in 3000:
		var candidate: String = "v2-discovery-" + str(i)
		if Pools.archetype(g.seed_value, candidate, true) == "artifact_keeper": found_id = candidate; break
	discovered.id = found_id
	g.world_rt.vis.explore(discovered.cell)
	g.merchants.discover()
	t.check(g.merchants.is_keeper(found_id) and g.merchants.offers_for(found_id).size() == 3, "exploration discovers seeded keeper with persistent stock")
	var same_stock: Array = g.merchants.offers_for(found_id).duplicate(true)
	g.merchants.discover()
	t.check(g.merchants.offers_for(found_id) == same_stock, "rediscovery does not reroll keeper")
	g.merchants.leave(found_id)
	g.merchants.discover()
	t.check(not g.merchants.active(found_id), "rediscovery does not resurrect departed keeper")
	t.finish()
