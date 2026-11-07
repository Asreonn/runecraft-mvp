extends RefCounted
## Provisional finite consignments. No mechanics or income tuning lives here.
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")
const QUALITIES := ["common", "uncommon", "rare", "epic", "legendary"]
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = preload("res://scripts/data_override.gd").load_json("res://data/merchants_v1.json")
	return _data

static func enabled_ids(include_artifacts: bool = false) -> Array:
	return data().archetypes.keys().filter(func(id): return data().archetypes[id].enabled and (include_artifacts or not data().archetypes[id].get("requires_artifacts", false)))

static func archetype(run_seed: int, id: String, allow_keeper: bool = false) -> String:
	if allow_keeper and bool(definition("artifact_keeper").enabled) and Towers.rng_for(run_seed, int(id.hash()), 89).randf() < float(definition("artifact_keeper").spawn_chance): return "artifact_keeper"
	var ids := enabled_ids()
	return str(ids[Towers.rng_for(run_seed, int(id.hash()), 71).randi_range(0, ids.size() - 1)])

static func definition(id: String) -> Dictionary:
	return data().archetypes.get(id, data().archetypes.castle)

## Largest-remainder allocation turns product weights into a bounded stock mix,
## then shuffles slots. A specialist always has its defining products.
static func kinds(cfg: Dictionary, rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	var weights: Dictionary = cfg.product_mix
	var total := 0.0
	for weight in weights.values():
		total += float(weight)
	var fractions := []
	for kind in weights:
		var exact := float(cfg.stock_size) * float(weights[kind]) / total
		for i in floori(exact):
			out.append(str(kind))
		fractions.append({"kind": str(kind), "fraction": exact - floorf(exact)})
	fractions.sort_custom(func(a, b): return a.fraction > b.fraction)
	for i in int(cfg.stock_size) - out.size():
		out.append(fractions[i % fractions.size()].kind)
	# Explicit minima survive later weight edits; never depend on lucky seeds.
	var minimum: Dictionary = cfg.get("single_guarantee", {})
	for kind in minimum:
		while out.count(kind) < int(minimum[kind]):
			var replaced := false
			for i in out.size():
				if out.count(out[i]) > int(minimum.get(out[i], 0)):
					out[i] = str(kind)
					replaced = true
					break
			assert(replaced, "Merchant single guarantees exceed stock size")
			if not replaced:
				break
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var old := out[i]
		out[i] = out[j]
		out[j] = old
	return out

static func roll(game, id: String, archetype_id: String, cycle: int = 0) -> Array:
	var cfg := definition(archetype_id)
	if archetype_id == "artifact_keeper":
		var stock: Array = []
		for aid in game.artifacts.roll("keeper"):
			var rarity: String = str(preload("res://scripts/artifacts.gd").data().artifacts[aid].rarity)
			stock.append({"id": "%s_artifact_%d" % [id, stock.size()], "type": "artifact", "artifact": aid, "sold": false, "currency": "stones", "price": int(cfg.prices[rarity])})
		return stock
	var rng := Towers.rng_for(game.seed_value, int(id.hash()) + cycle * 7919, 73)
	var out := []
	for kind in kinds(cfg, rng):
		out.append(roll_offer(game, id, cfg, kind, rng, out.size(), cycle))
	return out

static func roll_offer(game, id: String, cfg: Dictionary, kind: String, rng: RandomNumberGenerator, slot: int, cycle: int) -> Dictionary:
	var rank := Towers.weighted(rng, cfg.rarity_weights)
	var quality: String = QUALITIES[rank]
	var offer := {"id": "%s_pool_%d_%d" % [id, cycle, slot], "type": kind, "sold": false, "currency": "stones", "price": 0}
	var base: int = game.economy.tower_cost(0, false)
	match kind:
		"pack":
			var pool: Array = Packs.data().kinds.keys().filter(func(k): return cfg.pack_kinds == "all" or Packs.data().kinds[k].type == cfg.pack_kinds)
			var sizes: Array = Packs.data().traveling.sizes
			offer["pack"] = {"kind": str(pool[rng.randi_range(0, pool.size() - 1)]), "size": str(sizes[rng.randi_range(0, sizes.size() - 1)]), "quality": quality}
			offer.price = Packs.price(offer.pack, base)
		"body":
			var classes: Array = Towers.data().classes.keys()
			offer["item"] = {"tower": str(classes[rng.randi_range(0, classes.size() - 1)]), "rarity": quality, "rolls": Towers.roll_stats(game.seed_value, int(id.hash()) + slot + cycle * 7919, quality)}
			offer.price = roundi(base * float(Packs.data().prices.quality_mult[quality]))
		"passive":
			var passives: Array = Towers.data().passives.keys()
			offer["item"] = {"passive": str(passives[rng.randi_range(0, passives.size() - 1)]), "tier": rank + 1}
			offer.price = roundi(base * float(Packs.data().prices.passive_mult) * float(Packs.data().prices.quality_mult[quality]))
		"rune":
			var runes: Array = game.spec.runes.keys()
			offer["item"] = {"rune": str(runes[rng.randi_range(0, runes.size() - 1)]), "grade": rank + 1, "grafts": {}}
			offer.currency = "mana"
			offer.price = rune_quote(game, offer.item)
	offer.price = maxi(1, roundi(float(offer.price) * float(cfg.price_modifiers.get(kind, 1.0))))
	return offer

## Exactly the native buy/combine quote, including price growth and combine fees.
## No discount or mana-growth bypass for buying a high-grade rune in one slot.
static func rune_quote(game, item: Dictionary) -> int:
	var count := int(pow(2, int(item.grade) - 1))
	var k := float(game.economy.rune_buys.get(item.rune, 0.0))
	var shop: Dictionary = game.spec.economy.shop
	var base := float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[item.rune].buy])
	var price := 0
	for i in count:
		price += roundi(base * minf(pow(float(shop.rune_price_growth), k + i), float(shop.rune_price_max_mult)))
	for grade in range(1, int(item.grade)):
		price += int(game.spec.economy.combine.fee_mana_per_target_grade_minus_1) * grade * int(pow(2, int(item.grade) - grade - 1))
	return price

## Keep the old visit's aggregate stone quote exactly. Only pack prices absorb
## the changed mix; native direct-item prices and the mana economy stay intact.
static func budget_packs(stock: Array, target: int) -> void:
	var fixed := 0
	var packs := []
	var pack_sum := 0
	for offer in stock:
		if offer.currency != "stones":
			continue
		if offer.type == "pack":
			packs.append(offer)
			pack_sum += int(offer.price)
		else:
			fixed += int(offer.price)
	var budget := target - fixed
	if packs.is_empty() or budget < packs.size():
		return
	var remaining := budget - packs.size()
	var used := 0
	for offer in packs:
		var amount := floori(float(remaining) * float(offer.price) / float(pack_sum))
		offer.price = 1 + amount
		used += amount
	for i in remaining - used:
		packs[i % packs.size()].price += 1

## tower_any is any tower class, never a passive. passive_wild is any passive,
## never a tower or an active rune. Both pools keep their authored contents.
static func section_for(offer: Dictionary) -> String:
	match str(offer.type):
		"rune", "passive": return "rune"
		"body": return "body"
		"artifact": return "artifact"
		"pack": return "tower_pack" if str(offer.pack.kind).begins_with("tower_") else "rune_pack"
	return ""

## Additive migration of old pack/passive-only consignments. Preserve every old
## id, item, sold flag, quote and paid escrow; a mana single leaves stone quota
## exactly unchanged. Existing body/rune singles (even sold) need no migration.
static func migrate_singles(game, id: String, archetype_id: String, stock: Array) -> void:
	var cfg := definition(archetype_id)
	if not cfg.has("legacy_single") or stock.any(func(o): return o.type in ["rune", "body"]):
		return
	var rng := Towers.rng_for(game.seed_value, int(id.hash()), 83)
	var offer := roll_offer(game, id, cfg, str(cfg.legacy_single), rng, stock.size(), 0)
	offer.id = id + "_single_v1"
	# Offer ids are opaque; keep migration collision-free even in edited saves.
	while stock.any(func(o): return str(o.id) == str(offer.id)):
		offer.id += "_"
	stock.append(offer)
