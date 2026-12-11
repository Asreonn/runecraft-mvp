extends RefCounted
## VN3-2b: pack kinds are tower-only; their options are v2 body items (grade = rolled rank + 1, nearest
## lower open rarity). The passive kinds (removed_kinds) still validate in saved blobs but generate nothing.
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")

func _pack(kind := "tower_any", size := "small", quality := "common") -> Dictionary:
	return {"kind": kind, "size": size, "quality": quality}


func run(g, t) -> void:
	t.context = "packs"
	var kinds := ["tower_any"]
	for cls in Towers.data().classes:
		kinds.append("tower_" + cls)
	var count_by_size := {"small": [2, 1], "large": [4, 1], "mega": [4, 2]}
	for size in count_by_size:
		t.check(int(Packs.data().sizes[size].shown) == count_by_size[size][0] and int(Packs.data().sizes[size].kept) == count_by_size[size][1], size + " shown and kept axes")
		for kind in kinds:
			for quality in Towers.data().rarities:
				var p := _pack(kind, size, quality)
				var options: Array = Packs.generate(g, 31, 9, p)
				t.check(options.size() == count_by_size[size][0] and options == Packs.generate(g, 31, 9, p), "%s/%s/%s deterministic shown options" % [size, kind, quality])
				var valid := true
				for item in options:
					valid = valid and Towers.v2_body_ok(item) and g.unlocks.body_open(str(item.tower), Bodies.rarity(str(item.tower)))
				t.check(valid, "%s/%s/%s options are open v2 bodies" % [size, kind, quality])
	# Force each rank in turn: the generator reads quality weights independently of size; a forced rank means
	# grade = rank + 1 and a body of exactly that (or a nearest lower open) rarity. Restore shared data after.
	for quality in Towers.data().rarities:
		var saved: Array = Packs.data().quality_weights[quality]["tower"].duplicate()
		for rank in 5:
			var weights := [0, 0, 0, 0, 0]
			weights[rank] = 1
			Packs.data().quality_weights[quality]["tower"] = weights
			var options: Array = Packs.generate(g, 5, 4, _pack("tower_any", "mega", quality))
			var wanted: String = str(Towers.data().rarities.keys()[rank])
			t.check(options.all(func(p): return int(p.grade) == rank + 1 and Towers.data().rarities.keys().find(Bodies.rarity(str(p.tower))) <= rank), "%s one-hot rank %d delivers grade %d at-or-below rarity" % [quality, rank, rank + 1])
		Packs.data().quality_weights[quality]["tower"] = saved
	t.check(Packs.data().kinds.size() == 7 and not Packs.data().kinds.has("rune"), "exactly seven tower kinds and no rune packs")
	t.check(Packs.removed_kinds().size() == 6 and Packs.kind_type("passive_wild") == "passive", "the removed passive kinds are recorded for saved blobs")
	for removed in Packs.removed_kinds():
		t.check(Packs.valid({"kind": removed, "size": "small", "quality": "common"}) and Packs.generate(g, 1, 1, {"kind": removed, "size": "small", "quality": "common"}).is_empty() and Packs.price({"kind": removed, "size": "small", "quality": "common"}, 8) == 0, "%s validates in blobs but never generates or prices" % removed)
	t.check(Packs.data().get("placeholder", false) and Packs.data().prices.get("placeholder", false), "pack prices explicitly placeholders")
	for invalid in [_pack("rune"), _pack("tower_any", "huge"), _pack("tower_any", "small", "mythic")]:
		t.check(Packs.generate(g, 1, 1, invalid).is_empty(), "unknown pack axis refused")
	# The public bot pack flow is the merchant's own offer: pay, escrow, confirm — all v2 bodies.
	t.fill_armory(g, false)
	var offer := {"id": "bot_pack", "type": "pack", "pack": _pack("tower_any", "small", "common"), "price": 4, "currency": "stones", "sold": false}
	g.merchants.castle.offers = [offer]
	var stones: int = g.stones
	var expected: Array = Packs.generate(g, g.seed_value, g.merchants.serial, offer.pack)
	t.check(g.merchants.buy_offer("castle", "bot_pack") and stones - g.stones == 4, "bot pack pays its offer price")
	t.check(g.merchants.confirm_pack([0]) and Towers.v2_body_ok(g.armory[0]) and g.armory[0] == expected[0].merged({"paid": 4}), "escrow delivers the deterministic first option and its cost")
	t.fill_armory(g, true)
	var again := {"id": "bot_pack2", "type": "pack", "pack": _pack("tower_any", "small", "common"), "price": 4, "currency": "stones", "sold": false}
	g.merchants.castle.offers = [again]
	var before: Dictionary = g.serialize()
	var why: String = g.merchants.offer_reason("castle", "bot_pack2")
	var bought2: bool = g.merchants.buy_offer("castle", "bot_pack2")
	var after: Dictionary = g.serialize()
	var diff: Array = before.keys().filter(func(k): return before[k] != after.get(k))
	t.check(why == "merchant_full" and not bought2 and after == before, "full armory pack purchase atomic including serial", "%s %s %s" % [why, bought2, diff])
	t.finish()
