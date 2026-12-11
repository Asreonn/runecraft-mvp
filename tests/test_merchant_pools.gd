extends RefCounted
const Pools := preload("res://scripts/merchant_pools.gd")
const Merchants := preload("res://scripts/merchants.gd")
const Packs := preload("res://scripts/packs.gd")
const T := preload("res://ui/i18n.gd")

func fixture(g, id: String, archetype: String) -> Dictionary:
	var c: Vector2i = g.map.castle
	var m := {"id": id, "cell": [c.x, c.y], "discovered_wave": g.wave, "expires_wave": g.wave + 3, "archetype": archetype, "joined": false, "offers": Pools.roll(g, id, archetype)}
	g.merchants.traveling[id] = m
	return m

func run(g, t) -> void:
	t.context = "merchant_pools"
	var ms = g.merchants
	var original_seed: int = g.seed_value
	# Compare against the actual public buy/combine operations, rather than a second quote formula.
	for grade in range(1, 6):
		t.fill(g, false)
		g.mana = 99999.0
		g.economy.rune_buys = {"fire": 2.0}
		var item := {"rune": "fire", "grade": grade, "grafts": {}}
		var quote := Pools.rune_quote(g, item)
		var starting_mana: float = g.mana
		var native_ok := true
		for i in int(pow(2, grade - 1)):
			native_ok = g.buy_rune("fire") and native_ok
		for current in range(1, grade):
			var slots := []
			for i in g.inventory.size():
				if g.inventory[i] != null and int(g.inventory[i].grade) == current:
					slots.append(i)
			for i in range(0, slots.size(), 2):
				native_ok = g.combine(slots[i], slots[i + 1]) and native_ok
		t.check(native_ok and starting_mana - g.mana == quote, "G%d rune quote equals real buys plus combines with price growth" % grade)
	t.fill(g, false)
	g.mana = 99999.0
	g.economy.rune_buys = {}
	for archetype in Pools.enabled_ids():
		var cfg := Pools.definition(archetype)
		var bins := [0, 0, 0, 0, 0]
		var kinds_ok := true
		var quotes_ok := true
		for seed_id in 512:
			g.seed_value = seed_id
			var id := "sample_%d" % seed_id
			var rows := Pools.roll(g, id, archetype)
			var counts := {}
			for offer in rows:
				counts[offer.type] = int(counts.get(offer.type, 0)) + 1
				kinds_ok = kinds_ok and cfg.product_mix.has(offer.type)
				var rank: int
				if offer.type == "pack":
					kinds_ok = kinds_ok and (cfg.pack_kinds == "all" or Packs.data().kinds[offer.pack.kind].type == cfg.pack_kinds)
					rank = Pools.QUALITIES.find(offer.pack.quality)
				else:
					# VN3-2b: a v2 body offer carries its grade (rolled rank + 1), never a rarity field.
					rank = int(offer.item.get("grade", 1)) - 1 if offer.type == "body" else int(offer.item.get("tier", offer.item.get("grade", 1))) - 1
				bins[rank] += 1
			kinds_ok = kinds_ok and rows.size() == int(cfg.stock_size) and counts.size() == cfg.product_mix.size() and counts.keys().all(func(kind): return int(counts[kind]) == int(cfg.product_mix[kind]))
			var target := 0
			for old in ms._stock(id, 0, true):
				target += int(old.price)
			var fixed := 0
			var n_packs := 0
			for o in rows:
				if o.currency == "stones" and o.type != "pack": fixed += int(o.price)
				if o.type == "pack": n_packs += 1
			Pools.budget_packs(rows, target)
			var actual := 0
			for offer in rows:
				if offer.currency == "stones": actual += int(offer.price)
			quotes_ok = quotes_ok and (target == actual or fixed + n_packs > target) and rows.all(func(o): return int(o.price) > 0 and (Packs.valid(o.pack) if o.type == "pack" else Merchants._rune_ok(o.item) if o.type == "rune" else true))
		t.check(kinds_ok, str(archetype) + " product/pack pools and stock size across 512 seeds")
		t.check(quotes_ok, str(archetype) + " preserves old consignment stone quote across 512 seeds")
		var weight_sum := 0.0
		for weight in cfg.rarity_weights: weight_sum += float(weight)
		var distribution_ok := true
		for rank in 5:
			var observed := float(bins[rank]) / float(512 * int(cfg.stock_size))
			var expected := float(cfg.rarity_weights[rank]) / weight_sum
			distribution_ok = distribution_ok and absf(observed - expected) < 0.04
		t.check(distribution_ok, str(archetype) + " rarity distribution matches data (3072 rolls)", str(bins))
		print("POOL_SAMPLE %s %s" % [archetype, str(bins)])
	g.seed_value = original_seed
	t.check(not Pools.enabled_ids().has("artifact_keeper") and Pools.enabled_ids(true).has("artifact_keeper") and int(Pools.definition("artifact_keeper").stock_size) == 3, "keeper gated out of standard pools; enabled stock is three")
	var residents: Array[String] = []
	for archetype in Pools.enabled_ids():
		var id: String = "resident_" + archetype
		residents.append(id)
		var m := fixture(g, id, archetype)
		var original: Array = m.offers.duplicate(true)
		var stones: int = g.stones
		t.check(ms.recruit(id) and ms.joined(id) and g.stones == stones - ms.recruit_cost() and m.offers == original, archetype + " paid contract preserves offers and charges stones once")
		var before: Dictionary = g.serialize()
		t.check(not ms.recruit(id) and g.serialize() == before, archetype + " cannot recruit twice")
		g.wave = int(m.restock_wave) - 1
		ms.on_wave_cleared()
		t.check(m.offers == original, archetype + " no early restock")
		m.offers[0].sold = true
		var sold: Dictionary = m.offers[0].duplicate(true)
		var cost := _cost(m.offers)
		var ranks := _ranks(m.offers)
		g.wave = int(m.restock_wave)
		ms.on_wave_cleared()
		t.check(ms.active(id) and m.offers[0] == sold and _cost(m.offers) == cost and _ranks(m.offers) == ranks and m.offers.size() == original.size(), archetype + " restock keeps sold slots, exact prices, quantities and rarity")
		t.check(m.offers[1].id != original[1].id, archetype + " due restock gives unsold offers a new deterministic cycle")
		var stable: Array = m.offers.duplicate(true)
		ms.on_wave_cleared()
		t.check(m.offers == stable, archetype + " duplicate clear does not reroll joined stock")
		g.wave = maxi(g.wave, int(m.expires_wave) + 2)
		t.check(ms.active(id), archetype + " remains in castle past road lifetime")
		g.hud.open_merchant(id)
		var panel = g.hud.merchant_panel
		var RU := preload("res://ui/rune_ui.gd")
		t.check(panel.merchant_id == id and not panel.recruit_button.visible and panel._identity_icon.texture != null and RU.upper_tr(panel.title.text).contains(RU.upper_tr(T.t(cfg_name(archetype)))), archetype + " permanent page has identity and no recruitment button")
		for kind in panel.product_sections:
			t.check(panel.product_sections[kind].visible == m.offers.any(func(o): return Pools.section_for(o) == kind), archetype + " shows only sold product section " + str(kind))
		t.check(panel.buttons.size() == m.offers.size() and panel.find_children("*", "Label", true, false).all(func(label): return not label.text.contains("Leaves after")), archetype + " uses offer cards without footer helper")
	# Buying high-grade runes preserves native costs, price growth and separate bags.
	var rune_m: Dictionary = ms.traveling.resident_runesmith
	var rune: Dictionary = rune_m.offers.filter(func(o): return o.type == "rune")[0]
	rune.sold = false
	t.fill(g, false)
	t.fill_armory(g, true)
	var price: int = ms.price_for("resident_runesmith", rune.id)
	var mana: float = g.mana
	var stones: int = g.stones
	var growth: float = float(g.economy.rune_buys.get(rune.item.rune, 0.0))
	var expected_count := int(pow(2, int(rune.item.grade) - 1))
	t.check(ms.buy_offer("resident_runesmith", rune.id) and g.inventory[0] == rune.item and g.mana == mana - price and g.stones == stones, "rune single uses mana and rune inventory even when armory is full")
	t.check(ms.price_for("resident_runesmith", rune.id) == price and int(rune.price) == price, "sold rune keeps the actual paid quote after price growth")
	t.check(float(g.economy.rune_buys[rune.item.rune]) == growth + expected_count, "high-grade rune charges all underlying G1 price-growth purchases")
	var before: Dictionary = g.serialize()
	t.check(not ms.buy_offer("resident_runesmith", rune.id) and g.serialize() == before, "rune offer cannot be bought twice")
	rune.sold = false
	t.fill(g, true)
	before = g.serialize()
	t.check(ms.offer_reason("resident_runesmith", rune.id) == "merchant_full" and not ms.buy_offer("resident_runesmith", rune.id) and g.serialize() == before, "full rune inventory rejects atomically")
	t.fill(g, false)
	g.mana = 0
	before = g.serialize()
	t.check(ms.offer_reason("resident_runesmith", rune.id) == "merchant_mana" and not ms.buy_offer("resident_runesmith", rune.id) and g.serialize() == before, "insufficient rune mana rejects atomically")
	g.mana = mana
	t.fill_armory(g, false)
	# Recruitment is blocked while paid pack selection is pending, without consuming it.
	var visiting := fixture(g, "pending_visitor", "pack_trader")
	var pack: Dictionary = visiting.offers.filter(func(o): return o.type == "pack")[0]
	t.check(ms.buy_offer("pending_visitor", pack.id), "pending recruitment fixture opens a paid pack")
	before = g.serialize()
	t.check(not ms.recruit("pending_visitor") and g.serialize() == before, "recruitment preserves unresolved pack escrow atomically")
	t.check(ms.confirm_pack([]), "finish fixture escrow")
	var saved: Dictionary = g.serialize()
	t.check(g.saves.check(saved) == "", "joined metadata and rune offers validate")
	var state: Dictionary = ms.serialize()
	g._clear_run()
	t.check(g.restore(JSON.parse_string(JSON.stringify(saved))) and g.merchants.serialize() == state, "all joined pools, cycles, purchases and stock survive JSON save/load")
	ms = g.merchants
	g.hud.open_merchant("resident_runesmith")
	t.check(residents.all(func(id): return g.hud.merchant_panel.merchant_ids().has(id)), "all recruited pages remain reachable after load")
	for field in ["archetype", "joined", "joined_wave", "restock_wave", "stock_cycle"]:
		var bad: Dictionary = saved.duplicate(true)
		bad.merchants.traveling.resident_runesmith[field] = "invalid" if field != "joined" else 1
		before = g.serialize()
		t.check(g.saves.check(bad) != "" and not g.restore(bad) and g.serialize() == before, "invalid recruitment field rejected atomically: " + field)
	# A real old-style visit remains untouched through additive migration and recruitment.
	var legacy: Dictionary = saved.duplicate(true)
	var old: Dictionary = legacy.merchants.traveling.pending_visitor
	old.offers = ms._stock("pending_visitor", 0, true)
	old.offers[0].sold = true
	old.erase("archetype")
	old.erase("joined")
	old.expires_wave = g.wave + 3
	var old_pack: Dictionary = old.offers[0].pack
	legacy.merchants.pending = {"pack": old_pack.duplicate(true), "options": Packs.generate(g, g.seed_value, int(legacy.merchants.serial), old_pack), "kept": int(Packs.data().sizes[old_pack.size].kept), "merchant": "pending_visitor", "offer": old.offers[0].id}
	var legacy_paid: Dictionary = legacy.merchants.pending.duplicate(true)
	var old_offers: Array = old.offers.duplicate(true)
	g._clear_run()
	t.check(g.restore(JSON.parse_string(JSON.stringify(legacy))), "old v7 traveling merchant without recruitment metadata loads")
	ms = g.merchants
	t.check(ms.pending == legacy_paid and ms.confirm_pack([]), "old paid traveling pack options and keep count survive migration")
	t.check(ms.traveling.pending_visitor.offers == old_offers and ms.recruit("pending_visitor") and ms.traveling.pending_visitor.offers == old_offers, "migration and recruitment retain old offers, prices and sold flags")
	# Expired road visitors retain their page and can explicitly pay to join.
	var expired := fixture(g, "expired_fixture", "tower_smith")
	expired.expires_wave = g.wave
	before = g.serialize()
	t.check(ms.recruit("expired_fixture") and not ms.recruit("missing") , "expired road visitor retains a paid page; unknown visitor cannot join")
	# AQ8 supersedes AM18 free auto-join: road time ends, page stays, payment is explicit.
	var leaving := fixture(g, "leaving_fixture", "runesmith")
	leaving.expires_wave = g.wave + 1
	var leaving_offers: Array = leaving.offers.duplicate(true)
	var stones_before: int = g.stones
	g.wave = int(leaving.expires_wave)
	ms.on_wave_cleared()
	t.check(not ms.joined("leaving_fixture") and ms.active("leaving_fixture") and g.stones == stones_before, "expired visitor keeps page without free auto-join")
	t.check(ms.traveling.leaving_fixture.offers.size() == leaving_offers.size(), "unjoined merchant keeps stock until paid recruitment")
	var poor := fixture(g, "poor_fixture", "runesmith")
	g.stones = ms.recruit_cost() - 1
	before = g.serialize()
	t.check(ms.recruit_reason("poor_fixture") == "merchant_stones" and not ms.recruit("poor_fixture") and g.serialize() == before, "insufficient stones never joins or charges")
	g.hud.merchant_panel.merchant_id = "poor_fixture"
	g.hud.merchant_panel.refresh()
	var rbtn: Button = g.hud.merchant_panel.recruit_button
	var cost_lbl: Label = rbtn.find_child("CostLabel", true, false)
	var shown_cost: String = cost_lbl.text if cost_lbl != null else rbtn.text
	t.check(shown_cost.contains(str(ms.recruit_cost())) and rbtn.disabled and rbtn.tooltip_text == T.t("merchant_stones"), "join UI shows exact price and insufficient-stones reason")
	g.stones = ms.recruit_cost()
	t.check(ms.recruit("poor_fixture") and g.stones == 0, "exact joining price succeeds once")
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		t.check(Pools.data().archetypes.values().all(func(cfg): return T.has(str(cfg.name_key))) and T.has("merchant_recruit") and T.has("merchant_restock_in"), "merchant locale parity: " + lang)
	T.load_lang("en")
	t.finish()

func cfg_name(archetype: String) -> String:
	return str(Pools.definition(archetype).name_key)

func _cost(offers: Array) -> int:
	var cost := 0
	for o in offers: cost += int(o.price)
	return cost

func _ranks(offers: Array) -> Array:
	return offers.map(func(o): return str(o.pack.quality) if o.type == "pack" else str(o.item.get("rarity", o.item.get("tier", o.item.get("grade")))))
