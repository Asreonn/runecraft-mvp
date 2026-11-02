extends RefCounted
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")

func _pack(kind := "passive_wild", size := "small", quality := "common") -> Dictionary:
	return {"kind": kind, "size": size, "quality": quality}

func run(g, t) -> void:
	t.context = "packs"
	var kinds := ["passive_tempo", "passive_affliction", "passive_spread", "passive_duration", "passive_harvest", "passive_wild", "tower_any"]
	for cls in Towers.data().classes:
		kinds.append("tower_" + cls)
	var count_by_size := {"small": [2, 1], "large": [4, 1], "mega": [4, 2]}
	for size in count_by_size:
		t.check(int(Packs.data().sizes[size].shown) == count_by_size[size][0] and int(Packs.data().sizes[size].kept) == count_by_size[size][1], size + " shown and kept axes")
		for kind in kinds:
			for quality in Towers.data().rarities:
				var p := _pack(kind, size, quality)
				var options: Array = Packs.generate(31, 9, p)
				t.check(options.size() == count_by_size[size][0] and options == Packs.generate(31, 9, p), "%s/%s/%s deterministic shown options" % [size, kind, quality])
				var valid := true
				for item in options:
					if kind.begins_with("passive_"):
						valid = valid and Towers.passive_ok(item) and item.passive in Packs.data().kinds[kind].pool
					else:
						valid = valid and Towers.data().classes.has(str(item.get("tower", ""))) and Towers.data().rarities.has(str(item.get("rarity", "")))
						if kind != "tower_any":
							valid = valid and str(item.get("tower", "")) == kind.trim_prefix("tower_")
				t.check(valid, "%s/%s/%s pool identities valid" % [size, kind, quality])
	# Force each rank in turn: generator must read quality weights, independently
	# of size and pack family. Restore shared data before any game operation.
	for quality in Towers.data().rarities:
		for family in ["passive", "tower"]:
			var saved: Array = Packs.data().quality_weights[quality][family].duplicate()
			for rank in 5:
				var weights := [0, 0, 0, 0, 0]
				weights[rank] = 1
				Packs.data().quality_weights[quality][family] = weights
				var options: Array = Packs.generate(5, 4, _pack("passive_wild" if family == "passive" else "tower_any", "mega", quality))
				var wanted: String = str(Towers.data().rarities.keys()[rank])
				t.check(options.all(func(p): return int(p.tier) == rank + 1 if family == "passive" else p.rarity == wanted), "%s %s one-hot rank %d" % [quality, family, rank])
			Packs.data().quality_weights[quality][family] = saved
	t.check(Packs.data().kinds.size() == 13 and not Packs.data().kinds.has("rune"), "exactly thirteen kinds and no rune packs")
	t.check(Packs.data().get("placeholder", false) and Packs.data().prices.get("placeholder", false), "pack prices explicitly placeholders")
	for invalid in [_pack("rune"), _pack("passive_wild", "huge"), _pack("passive_wild", "small", "mythic")]:
		t.check(Packs.generate(1, 1, invalid).is_empty(), "unknown pack axis refused")
	var tower = t.build(g)
	if tower != null:
		tower.set_rune(t.node("fire", 3))
		for quality in ["rare", "epic", "legendary"]:
			for serial in 20:
				var options: Array = Packs.generate(g.seed_value, serial, _pack("passive_wild", "small", quality), [tower])
				t.check(options.any(func(p): return Towers.has_effect(tower.compiled, p)), "%s serial %d guarantees useful passive" % [quality, serial])
	if tower != null:
		tower.set_rune(null)
		g.merchants.castle.offers = [{"id": "no_carrier", "type": "pack", "pack": _pack("passive_duration", "small", "rare"), "price": 4, "currency": "stones", "sold": false}]
		var before_no_carrier: Dictionary = g.serialize()
		t.check(g.merchants.offer_reason("castle", "no_carrier") == "merchant_no_effect" and not g.merchants.buy_offer("castle", "no_carrier") and g.serialize() == before_no_carrier, "impossible themed guarantee disables offer before payment")
	t.fill_armory(g, false)
	var pack := _pack()
	var expected: Array = Packs.generate(g.seed_value, g.passive_pack_serial, pack)
	var mana: float = g.mana
	var stones: int = g.stones
	var stone_cost: int = g.passive_pack_cost()
	t.check(g.buy_passive_pack() and g.armory[0] == expected[0], "bot API keeps first castle small wild option")
	t.check(g.mana == mana and stones - g.stones == stone_cost, "compatibility pack charges only mana stone")
	t.fill_armory(g, true)
	var before: Dictionary = g.serialize()
	t.check(not g.buy_passive_pack() and g.serialize() == before, "full bot purchase atomic including serial")
	t.finish()
