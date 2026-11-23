extends RefCounted
## VN3-4: the four V2 merchants inside the game (scripts/merchants.gd on scripts/merchant_offers.gd). New runs carry
## the flag, the test runner keeps V1 unless asked. Buying a rune / body single, a K-of-N pack (paid escrow, runes to
## the bag, bodies to the armory), a gambler blank (paid, nothing delivered, no escrow — shown by the reveal ritual),
## the gambler die (QoL 2026-11-19: paid escrow delivered by the same opening ritual), at most two merchants in the
## castle and one per kind, the saved stock and escrow validate and survive a JSON round trip, and the stored seed
## opens the same contents every time (no re-roll). Round 2 adds the merchant header fit contract (both locales,
## recruited and not, castle and V2) so the restock line can never clip at the panel edge again.
const MO := preload("res://scripts/merchant_offers.gd")
const T := preload("res://ui/i18n.gd")


func _merchant(g, id: String, type: String, level := 3) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(id.hash())
	var ident := {"type": type, "level": level, "rarity": "common", "biome": 1}
	var m: Dictionary = {"id": id, "cell": [0, 0], "discovered_wave": 0, "expires_wave": 3, "archetype": str(g.merchants.V2_ARCHETYPE[type]),
		"v2": ident, "joined": false, "offers": g.merchants._v2_offers(id, ident, rng, 0)}
	g.merchants.traveling[id] = m
	return m


func _join(g, id: String) -> void:
	var m: Dictionary = g.merchants.traveling[id]
	m.joined = true
	m["joined_wave"] = 0
	m["restock_wave"] = 2
	m["stock_cycle"] = 0


func run(g, t) -> void:
	t.fresh_merchants_v2 = true
	g = await t.fresh_game()
	t.fresh_merchants_v2 = false
	var ms = g.merchants
	t.check(ms.v2, "a new run meets the V2 merchants")
	g.stones = 5000
	# rune trader: singles in Mana Stones + rune packs
	var rt := _merchant(g, "v2_rt", "rune_trader")
	_join(g, "v2_rt")
	var singles: Array = rt.offers.filter(func(o): return o.type == "rune")
	var packs: Array = rt.offers.filter(func(o): return o.type == "pack")
	t.check(not singles.is_empty() and singles.all(func(o): return o.currency == "stones" and int(o.item.grade) >= 1), "rune trader sells rune singles for Mana Stones", str(singles.size()))
	t.check(not packs.is_empty() and packs.all(func(o): return str(o.pack.kind) == "rune_any" and o.v2.unit == "rune"), "rune trader sells rune packs")
	var before: int = g.stones
	var bag: int = g.store.free_slots()
	var price: int = ms.price_for("v2_rt", singles[0].id)
	t.check(ms.buy_offer("v2_rt", singles[0].id), "buy a rune single", ms.offer_reason("v2_rt", singles[0].id))
	t.check(g.stones == before - price and g.store.free_slots() == bag - 1, "the single costs its price and fills one bag cell", "%d %d" % [before - g.stones, price])
	t.check(not ms.buy_offer("v2_rt", singles[0].id), "a sold single cannot be bought twice")
	var pk: Dictionary = packs[0]
	var first = MO.open(g, pk.v2, rt.v2)
	t.check(str(first) == str(MO.open(g, pk.v2, rt.v2)), "a pack opens the same contents from its seed (no re-roll)")
	t.check(ms.buy_offer("v2_rt", pk.id), "buy a rune pack", ms.offer_reason("v2_rt", pk.id))
	t.check(not ms.pending.is_empty() and ms.pending.options.size() == int(Q().format_by_id(str(pk.v2.format)).n) and int(ms.pending.kept) == MO.picks(pk.v2), "the paid pack waits as escrow: N shown, K kept")
	var blob: Dictionary = JSON.parse_string(JSON.stringify(ms.serialize()))
	t.check(ms.check_blob(blob, g.armory) == "", "saved V2 stock and escrow validate", ms.check_blob(blob, g.armory))
	t.check(not ms.buy_offer("v2_rt", packs[-1].id) or packs.size() == 1, "no second purchase while an escrow is open")
	var opt: Dictionary = ms.pending.options[0].duplicate(true)
	bag = g.store.free_slots()
	t.check(ms.confirm_pack([0]) and ms.pending.is_empty() and g.store.free_slots() == bag - 1, "keeping a rune from the pack fills the bag")
	t.check(g.inventory.any(func(it): return it is Dictionary and str(it.get("rune", "")) == str(opt.rune) and int(it.grade) == int(opt.grade)), "the kept rune is the shown one")
	# tower architect: body single into the armory
	var ta := _merchant(g, "v2_ta", "tower_architect")
	_join(g, "v2_ta")
	var body_offers: Array = ta.offers.filter(func(o): return o.type == "body")
	t.check(not body_offers.is_empty() and body_offers.all(func(o): return Bodies().has(str(o.item.tower))), "tower architect sells tower bodies")
	var free: int = g.armory.count(null)
	t.check(ms.buy_offer("v2_ta", body_offers[0].id) and g.armory.count(null) == free - 1, "a body single goes to the armory", ms.offer_reason("v2_ta", body_offers[0].id))
	# castle: at most two merchants, one per kind
	_merchant(g, "v2_rt2", "rune_trader")
	t.check(ms.recruit_reason("v2_rt2") == "merchant_join_same_type" or not ms.active("v2_rt2"), "one merchant per kind in the castle", ms.recruit_reason("v2_rt2"))
	var gm := _merchant(g, "v2_gm", "gambler")
	t.check(ms.recruit_reason("v2_gm") in ["merchant_join_full", "merchant_hidden"], "at most two merchants join the castle", ms.recruit_reason("v2_gm"))
	_join(g, "v2_gm")
	# gambler: only bets; a blank keeps the payment and delivers nothing
	t.check(gm.offers.all(func(o): return o.type == "pack" and o.v2 is Dictionary), "the gambler sells only bets")
	var bet: Dictionary = gm.offers.filter(func(o): return o.v2.type == "pack")[0]
	var blank_seed := -1
	for s in 400:
		bet.v2.seed = s
		var r = MO.open(g, bet.v2, gm.v2)
		if r is Array and r.is_empty():
			blank_seed = s
			break
	t.check(blank_seed >= 0, "some gambler pack seeds are blank")
	bet.v2.seed = blank_seed
	before = g.stones
	free = g.armory.count(null)
	bag = g.store.free_slots()
	var cost: int = ms.price_for("v2_gm", bet.id)
	t.check(ms.buy_offer("v2_gm", bet.id), "buy a blank gambler pack", ms.offer_reason("v2_gm", bet.id))
	t.check(g.stones == before - cost and ms.pending.is_empty() and not ms.reveal.is_empty() and g.armory.count(null) == free and g.store.free_slots() == bag and bet.sold, "a blank costs the price and gives nothing (no escrow, no refund; the ritual reveal carries it)")
	var die: Array = gm.offers.filter(func(o): return o.v2.type == "die")
	if not die.is_empty():
		var won := -1
		for s in 400:
			die[0].v2.seed = s
			var r = MO.open(g, die[0].v2, gm.v2)
			if r is Array and not r.is_empty():
				won = s
				break
		die[0].v2.seed = won
		var unit: String = str(die[0].v2.unit)
		free = g.armory.count(null)
		bag = g.store.free_slots()
		# QoL 2026-11-19: a won die no longer drops straight into the bag — it becomes the paid escrow and is
		# delivered by the pack opening ritual (ui/pack_stage.gd), exactly like an N→K pack. Test updated for
		# the same intentional change the user asked for.
		t.check(ms.buy_offer("v2_gm", die[0].id) and not ms.pending.is_empty() and ms.pending.options.size() == 1 and int(ms.pending.kept) == 1 and bool(ms.pending.get("die", false)) and g.armory.count(null) == free and g.store.free_slots() == bag, "a won die becomes the paid escrow for the opening ritual", unit)
		var delivered: bool = ms.confirm_pack([0])
		t.check(delivered and (g.store.free_slots() == bag - 1 if unit == "rune" else g.armory.count(null) == free - 1) and ms.pending.is_empty(), "the ritual's keep delivers the die result to the bag / armory", unit)
	# Round 2 (review #1): the merchant header must fit the panel's content width in both locales and every
	# state — identity icon + pager + level seat (112 px) + restock line / join button never push the restock
	# text past the panel edge (the level seat used to starve it into a clipped line).
	var saved_lang: String = T.lang
	g.hud.set_panel_collapsed(false, false, false)
	g.hud.select_tab("shop", false)
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		for id in ["v2_rt", "v2_rt2", "v2_gm", "castle"]:
			g.hud.merchant_panel.show_merchant(id)
			g.hud.merchant_panel.refresh()
			await t.process_frame
			await t.process_frame
			var header: Control = g.hud.merchant_panel.get_node("MerchantContents/MerchantSelector")
			t.check(header.get_combined_minimum_size().x <= g.hud.merchant_panel._contents.size.x + 0.5,
				"the merchant header fits the panel width (%s / %s)" % [lang, id],
				str([header.get_combined_minimum_size().x, g.hud.merchant_panel._contents.size.x]))
	T.load_lang(saved_lang)
	# save → load keeps the flag and the stock
	blob = JSON.parse_string(JSON.stringify(ms.serialize()))
	t.check(ms.check_blob(blob, g.armory) == "", "the whole V2 merchant state validates after a JSON round trip", ms.check_blob(blob, g.armory))
	var copy = preload("res://scripts/merchants.gd").new(g)
	copy.restore(blob)
	t.check(copy.v2 and copy.traveling.has("v2_gm") and copy.traveling.v2_rt.offers.map(func(o): return [o.id, int(o.price), o.sold]) == rt.offers.map(func(o): return [o.id, int(o.price), o.sold]), "restore keeps the V2 flag and the stock (ids, prices, sold)")
	var bad: Dictionary = blob.duplicate(true)
	bad.traveling.v2_rt.v2.type = "wizard"
	t.check(ms.check_blob(bad, g.armory) != "", "a damaged V2 identity is rejected")
	# V1 saves stay V1
	var v1: Dictionary = blob.duplicate(true)
	v1.erase("v2")
	copy.restore(v1)
	t.check(not copy.v2, "a save without the flag stays on V1 merchants")
	t.finish()


static func Q():
	return preload("res://scripts/quality.gd")


static func Bodies():
	return preload("res://scripts/bodies.gd")
