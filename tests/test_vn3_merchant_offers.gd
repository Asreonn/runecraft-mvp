extends RefCounted
## VN3-4: merchant V2 offer generation (scripts/merchant_offers.gd on scripts/quality.gd). Stock size per level,
## relic dealer only with relics unlocked, gambler sells only bets, packs open from their stored seed (no re-roll),
## gambler packs can be fully blank and never give G5, no locked item in any pack, no duplicate item+grade.
const Pools := preload("res://scripts/merchant_pools.gd")
const MO := preload("res://scripts/merchant_offers.gd")
const Q := preload("res://scripts/quality.gd")


func run(g, t) -> void:
	t.fresh_all_unlocked = false
	g = await t.fresh_game()
	# ST3 (Grace v3): a fresh account meets only the Rune Trader; the others open through Grace GM_* nodes.
	var types0: Array = MO.available_types(g.unlocks)
	t.check(not "relic_dealer" in types0 and "rune_trader" in types0, "no relic dealer while relics are locked", str(types0))
	g.unlocks.apply_unlock("merchant", "tower_architect")
	g.unlocks.apply_unlock("merchant", "gambler")
	g.unlocks.apply_unlock("merchant", "relic_dealer")
	t.check(not "relic_dealer" in MO.available_types(g.unlocks) and MO.available_types(g.unlocks).size() == 3, "relic dealer type alone does not open the dealer while relics are locked")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var size_ok := true
	for level in range(1, 6):
		var ident := {"type": "rune_trader", "level": level, "rarity": "common", "biome": 1}
		var s: Array = MO.stock(g, rng, ident)
		var st: Dictionary = Q.data().stock[str(level)]
		size_ok = size_ok and s.filter(func(o): return o.type == "single").size() == int(st.singles) and s.filter(func(o): return o.type == "pack").size() == int(st.pack_slots)
	t.check(size_ok, "singles and pack slots follow the level table L1–L5")
	var gam: Array = MO.stock(g, rng, {"type": "gambler", "level": 3, "rarity": "common", "biome": 1})
	t.check(gam.all(func(o): return o.type == "die" or (o.type == "pack" and o.gambler)), "the gambler sells only bets")
	# 5→2 never below L5; pack prices match the shared formula
	var fmt_ok := true
	var price_ok := true
	for i in 300:
		var lv := 1 + i % 4
		for o in MO.stock(g, rng, {"type": "tower_architect", "level": lv, "rarity": "rare", "biome": 1}):
			if o.type == "pack":
				fmt_ok = fmt_ok and o.format != "5to2"
				price_ok = price_ok and int(o.price) == Q.price_pack("tower", o.format, o.quality)
	t.check(fmt_ok and price_ok, "no 5→2 below L5; pack prices = quality formula")
	# opening: same seed → same candidates; no locked item; unique; gambler blank / no G5
	var ident := {"type": "tower_architect", "level": 5, "rarity": "legendary", "biome": 3}
	var offer := {"type": "pack", "unit": "tower", "format": "4to2", "quality": "epic", "gambler": false, "seed": 12345}
	var a = MO.open(g, offer, ident)
	var b = MO.open(g, offer, ident)
	t.check(a != null and a == b, "a pack opens to the same candidates from its stored seed (no re-roll)")
	var leak := 0
	var dup := 0
	var blanks := 0
	var g5 := 0
	for i in 600:
		var o := {"type": "pack", "unit": "tower" if i % 2 == 0 else "rune", "format": "3to1", "quality": "legendary", "gambler": i % 3 == 0, "seed": 1000 + i}
		var c = MO.open(g, o, {"type": "x", "level": 5, "rarity": "legendary", "biome": 3})
		if c == null: continue
		if c.is_empty():
			blanks += 1
			continue
		var keys := {}
		for it in c:
			if it.kind == "rune" and not g.unlocks.rune_open(str(it.item_id)): leak += 1
			if it.kind == "tower" and not g.unlocks.body_open(str(it.item_id), str(it.rarity)): leak += 1
			var k := "%s|%d" % [it.item_id, it.grade]
			if keys.has(k): dup += 1
			keys[k] = true
			if o.gambler and int(it.grade) == 5: g5 += 1
	t.check(leak == 0, "600 openings: no locked rune or body", str(leak))
	t.check(dup == 0, "no duplicate item+grade inside a pack", str(dup))
	t.check(blanks > 0 and g5 == 0, "gambler packs can be fully blank and never give G5", "blanks %d g5 %d" % [blanks, g5])
	var die = MO.open(g, {"type": "die", "unit": "rune", "seed": 77}, {"level": 2, "rarity": "common"})
	t.check(die != null and die.size() <= 1, "a single die gives one item or nothing")
	t.check(MO.picks(offer) == 2 and MO.picks({"type": "pack", "format": "2to1"}) == 1, "picks follow N→K")
	# Inject a test rate without setting the live economy to an unmeasured number.
	var old_rate = g.spec.economy.get("mana_per_stone")
	var rune := {"rune": "fire", "grade": 3, "grafts": {}}
	var stock := {"type": "rune", "item": rune, "price": 100, "sold": false, "v2": true}
	g.spec.economy["mana_per_stone"] = 10.0
	t.check(g.economy.merchant_stones(400.0) == 50, "400 mana at a test rate of 10 uses the 25% premium")
	var expected := ceili(float(Pools.rune_quote(g, rune)) / 10.0 * 1.25)
	t.check(g.merchants._raw_price("fixture", stock) == expected, "unsold V2 rune uses its native buy-and-combine quote")
	stock.sold = true
	t.check(g.merchants._raw_price("fixture", stock) == 100, "sold V2 rune retains its recorded receipt")
	var body := {"type": "body", "item": {"tower": "sentinel", "grade": 1}, "price": 100, "sold": false, "v2": true}
	var body_price := ceili(float(g.body_price("sentinel", 1)) * 1.25)
	t.check(g.merchants._raw_price("fixture", body) == body_price, "merchant body is the local quote plus 25 percent")
	body.erase("v2")
	t.check(g.merchants._raw_price("fixture", body) == body_price, "legacy merchant body uses the same premium")
	body.item = {"tower": "focus", "rarity": "uncommon", "rolls": {}}
	var legacy_price := ceili(float(g.body_price("hunter", 2)) * 1.25)
	t.check(g.merchants._raw_price("fixture", body) == legacy_price, "legacy class stock prices against the corresponding local body")
	body.sold = true
	t.check(g.merchants._raw_price("fixture", body) == 100, "paid body keeps its original receipt")
	for kind in ["pack", "die"]:
		t.check(g.merchants._raw_price("fixture", {"type": "pack", "price": 75, "sold": false, "v2": {"type": kind}}) == 75,
			"%s keeps its stone label" % kind)
	t.check(g.merchants._raw_price("fixture", {"type": "artifact", "price": 240, "sold": false}) == 240, "artifact keeps its stone label")

	if old_rate == null:
		g.spec.economy.erase("mana_per_stone")
	else:
		g.spec.economy["mana_per_stone"] = old_rate
	t.fresh_all_unlocked = true
	t.finish()
