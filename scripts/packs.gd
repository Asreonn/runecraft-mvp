extends RefCounted
## Shop schema is independent from mechanics. Every roll owns a stable stream.
const Towers := preload("res://scripts/towers.gd")
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = preload("res://scripts/data_override.gd").load_json("res://data/shop_v1.json")
	return _data

static func valid(pack) -> bool:
	return pack is Dictionary and data().kinds.has(str(pack.get("kind", ""))) and data().sizes.has(str(pack.get("size", ""))) and data().quality_weights.has(str(pack.get("quality", "")))

static func generate(run_seed: int, serial: int, pack: Dictionary, towers: Array = [], extra_options: int = 0) -> Array:
	if not valid(pack):
		return []
	var def: Dictionary = data().kinds[pack.kind]
	var rng := Towers.rng_for(run_seed, serial, 31 + int(str(pack.kind + pack.size + pack.quality).hash()))
	var weights: Array = data().quality_weights[pack.quality][def.type]
	var out := []
	for i in int(data().sizes[pack.size].shown) + maxi(0, extra_options):
		var id: String = str(def.pool[rng.randi_range(0, def.pool.size() - 1)])
		var rank := Towers.weighted(rng, weights)
		if def.type == "passive":
			out.append({"passive": id, "tier": rank + 1})
		else:
			var rarity: String = str(Towers.data().rarities.keys()[rank])
			out.append({"tower": id, "rarity": rarity, "rolls": Towers.roll_stats(run_seed, serial * 17 + i, rarity)})
	if def.type == "passive" and pack.quality in ["rare", "epic", "legendary"] and not towers.is_empty():
		var useful := useful_options(pack, towers)
		if not useful.is_empty() and not out.any(func(item): return towers.any(func(t): return Towers.has_effect(t.compiled, item))):
			var usable_weights: Array = useful.map(func(item): return data().quality_weights[pack.quality].passive[int(item.tier) - 1])
			out[0] = useful[Towers.weighted(rng, usable_weights)].duplicate(true)
	return out

static func price(pack: Dictionary, tower_cost: int) -> int:
	if not valid(pack):
		return 0
	var base: float = float(tower_cost) * (float(data().prices.passive_mult) if data().kinds[pack.kind].type == "passive" else 1.0)
	return roundi(base * float(data().sizes[pack.size].price_mult) * float(data().prices.quality_mult[pack.quality]))


## A rare pack cannot promise an effective passive when every placed tower is empty,
## or its theme has no carrier. Such an offer is disabled before payment, preserving its pool.
static func useful_options(pack: Dictionary, towers: Array) -> Array:
	var out := []
	if not valid(pack) or data().kinds[pack.kind].type != "passive":
		return out
	for id in data().kinds[pack.kind].pool:
		for tier in range(1, 6):
			if float(data().quality_weights[pack.quality].passive[tier - 1]) <= 0.0:
				continue
			var candidate := {"passive": id, "tier": tier}
			if towers.any(func(t): return Towers.has_effect(t.compiled, candidate)):
				out.append(candidate)
	return out
