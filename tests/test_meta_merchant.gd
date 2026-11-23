extends RefCounted
## F7 (2026-11-20): Specialization merchant nodes. UM01 Price Memory: the first purchase from each merchant in each wave
## costs 1 Mana Stone less (never below 1); later purchases, other waves and other merchants follow the normal price.
## Godot only (merchant economy has no Python twin).

const SpecEffects := preload("res://scripts/meta/spec_effects.gd")


func _cheapest(g) -> Dictionary:
	var best := {}
	for o in g.merchants.offers_for("castle"):
		if o.sold or str(o.get("currency", "stones")) != "stones" or str(o.type) == "pack": continue
		if best.is_empty() or g.merchants.price_for("castle", str(o.id)) > g.merchants.price_for("castle", str(best.id)): best = o
	return best


func run(_g, t) -> void:
	t.context = "meta_merchant/UM01"
	var g = await t.fresh_game()
	t.fill(g, false)
	g.stones = 9999
	t.fill_armory(g, false)
	for i in 2:      # two plain stone-priced body offers at the always-open castle stall
		g.merchants.castle.offers.append({"id": "um01_test_%d" % i, "type": "body", "item": {"tower": "hunter", "grade": 1}, "price": 6, "currency": "stones", "sold": false})
	var o := _cheapest(g)
	if not t.check(not o.is_empty(), "the castle stall has a stone-priced single offer"):
		t.finish(); return
	var oid := str(o.id)
	g.spec_fx = SpecEffects.new()
	var base: int = g.merchants.price_for("castle", oid)
	g.spec_fx = SpecEffects.with({"merchant.price_memory": {}})
	t.check(g.merchants.first_buy_ready("castle") and g.merchants.price_for("castle", oid) == maxi(1, base - 1), "UM01: the first purchase this wave is 1 stone cheaper (%d → %d)" % [base, g.merchants.price_for("castle", oid)])
	var s0: int = g.stones
	t.check(g.merchants.buy_offer("castle", oid) and s0 - g.stones == maxi(1, base - 1), "…and that price is paid")
	t.check(not g.merchants.first_buy_ready("castle") and int(g.combat.stats.get("merchant.price_memory", 0)) == 1, "UM01: used once per merchant per wave, counted")
	var o2 := _cheapest(g)
	if not o2.is_empty():
		g.spec_fx = SpecEffects.new()
		var b2: int = g.merchants.price_for("castle", str(o2.id))
		g.spec_fx = SpecEffects.with({"merchant.price_memory": {}})
		t.check(g.merchants.price_for("castle", str(o2.id)) == b2, "UM01: the second purchase in the same wave pays the normal price")
	g.wave += 1
	t.check(g.merchants.first_buy_ready("castle"), "UM01: ready again next wave")
	await _reroll(t)
	await _weights(t)
	for eff in ["merchant.price_memory", "merchant.inspect", "merchant.offer_tag", "merchant.see_missing", "merchant.narrow_specialty"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready" % eff)
	t.finish()


## A joined (always active) V2 rune trader for the tests.
func _trader(g, id: String) -> Dictionary:
	var Offers := preload("res://scripts/merchant_offers.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ident: Dictionary = Offers.identity(rng, "rune_trader", 1)
	var m := {"id": id, "cell": [0, 0], "discovered_wave": 0, "expires_wave": 99, "archetype": "runesmith", "v2": ident,
		"joined": true, "offers": g.merchants._v2_offers(id, ident, rng, 0)}
	g.merchants.traveling[id] = m
	return m


func _reroll(t) -> void:
	t.context = "meta_merchant/UM02+UM06"
	var g = await t.fresh_game()
	var m := _trader(g, "um_test")
	var single: Dictionary = {}
	for o in g.merchants.offers_for("um_test"):
		if str(o.type) == "rune" and not o.sold: single = o; break
	if not t.check(not single.is_empty(), "the trader has a single rune offer"):
		return
	g.spec_fx = SpecEffects.new()
	t.check(not g.merchants.reroll_ready("um_test") and not g.merchants.reroll_offer("um_test", str(single.id)), "no UM02: no re-roll")
	g.spec_fx = SpecEffects.with({"merchant.inspect": {}})
	t.check(g.merchants.reroll_ready("um_test") and g.merchants.reroll_offer("um_test", str(single.id)) and int(g.combat.stats.get("merchant.inspect", 0)) == 1, "UM02: one offer is re-rolled on the first visit")
	t.check(not g.merchants.reroll_ready("um_test"), "UM02: once per merchant")
	m = _trader(g, "um_test2")
	g.spec_fx = SpecEffects.with({"merchant.inspect": {}, "merchant.offer_tag": {}})
	var tags: Array = g.merchants.reroll_tags("um_test2")
	var o2: Dictionary = g.merchants.offers_for("um_test2").filter(func(o): return str(o.type) == "rune" and not o.sold)[0]
	t.check(tags.size() == 2 and g.merchants.reroll_offer("um_test2", str(o2.id), str(tags[1])) and str(o2.item.rune) == str(tags[1]), "UM06: the re-roll shows the picked family", str([tags, o2.item]))


func _weights(t) -> void:
	t.context = "meta_merchant/UM10+UM14"
	var g = await t.fresh_game()
	t.fill(g, false)
	var Offers := preload("res://scripts/merchant_offers.gd")
	var count := func(pool: Array, fam: String) -> int: return pool.filter(func(x): return str(x.item_id) == fam).size()
	g.spec_fx = SpecEffects.new()
	var base: Array = Offers.pool(g, "rune")
	t.check(count.call(base, "fire") == 1, "no node: one entry per family")
	g.inventory[0] = {"rune": "fire", "grade": 1, "grafts": {}}
	g.spec_fx = SpecEffects.with({"merchant.see_missing": {}})
	var p10: Array = Offers.pool(g, "rune")
	var other: String = str(base.filter(func(x): return str(x.item_id) != "fire")[0].item_id)
	t.check(count.call(p10, "fire") == 10 and count.call(p10, other) == 15, "UM10: families the player owns no rune of ×1.5")
	g.spec_fx = SpecEffects.with({"merchant.narrow_specialty": {}})
	g.campaign.run["um14_tags"] = [other]
	var p14: Array = Offers.pool(g, "rune")
	t.check(count.call(p14, other) == 16 and count.call(p14, "fire") == 10, "UM14: a chosen tag ×1.6, the others stay")
	g.campaign.run.erase("um14_tags")
	t.check(Offers.specialty_tags(g, Offers.owned_families(g))[0] == "fire", "UM14: default tags = the families the player owns most")
