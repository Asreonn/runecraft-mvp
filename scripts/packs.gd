extends RefCounted
## Shop schema is independent from mechanics. Every roll owns a stable stream.
## VN3-2b: pack outputs are v2 tower bodies; the passive pack kinds were removed with the passive system
## (saved blobs still validate via removed_kinds and settle to their Mana Stone value at load).
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = preload("res://scripts/data_override.gd").load_json("res://data/shop_v1.json")
	return _data


## Pack kinds removed with the passive system: never generated or priced any more; the list only lets a saved
## blob that still carries one (paid escrow / sold offer tombstone) validate. Save-migration surface only.
static func removed_kinds() -> Array:
	return (data().get("removed_kinds", []) as Array).duplicate()


## "passive" for a removed kind (its saved options were passive items), "" for unknown, else the live type.
## Save-migration validation only.
static func kind_type(kind: String) -> String:
	if data().kinds.has(kind):
		return str(data().kinds[kind].type)
	return "passive" if removed_kinds().has(kind) else ""


static func valid(pack) -> bool:
	if not pack is Dictionary:
		return false
	var kind := str(pack.get("kind", ""))
	var known: bool = data().kinds.has(kind) or removed_kinds().has(kind)
	return known and data().sizes.has(str(pack.get("size", ""))) and data().quality_weights.has(str(pack.get("quality", "")))


## VN3-2b: every output that used to deliver a legacy class tower (pack option, merchant single, structure
## reward) now delivers a v2 body item: grade = rolled rarity rank + 1; the body is a random OPEN body whose
## fixed rarity matches the rolled rarity, else the nearest lower rarity that has an open body. One shared
## implementation; deterministic from the caller's rng. Returns {} when no body is open at all.
static func roll_body(game, rng: RandomNumberGenerator, rank: int, named_pool: Array = []) -> Dictionary:
	var rarities: Array = Towers.data().rarities.keys()
	var open: Array = game.unlocks.filter("body", Bodies.pool_ids(game), Bodies.rarity) if game.unlocks != null else Bodies.pool_ids(game)
	if not named_pool.is_empty():
		var mapped: Array = named_pool.map(func(id): return str(Bodies.data().legacy_class_map.get(str(id), str(id))))
		open = open.filter(func(id): return str(id) in mapped)
	var grade := clampi(rank + 1, 1, int(Bodies.data().max_grade))
	if game.unlocks != null: grade = game.unlocks.cap_body(grade)      # F4: body grade cap (Grace DT10/DT11)
	var from := clampi(rank, 0, rarities.size() - 1)
	for i in range(from, -1, -1):                    # the rolled rarity first, then the nearest lower rarities
		var pool: Array = open.filter(func(id): return Bodies.rarity(str(id)) == str(rarities[i]))
		if not pool.is_empty():
			return {"tower": str(pool[rng.randi_range(0, pool.size() - 1)]), "grade": grade}
	# Robustness only: nothing open at or below the rolled rarity (no live pool can do this — a common body is
	# open from the start). Deliver the lowest-rarity open body rather than dropping a paid output.
	var rest: Array = open.duplicate()
	rest.sort_custom(func(a, b): return rarities.find(Bodies.rarity(str(a))) < rarities.find(Bodies.rarity(str(b))))
	return {"tower": str(rest[0]), "grade": grade} if not rest.is_empty() else {}


## The Mana Stone value of a removed passive item: the old direct-item quote (base tower cost x quality
## multiplier; the removed kinds' own price multiplier was 1.0, see data note). One quote for the structure
## reward replacement and the old-escrow settle; the v12 save migration keeps its own copy
## (save_system.migrate_bodies_v12).
static func removed_value(item: Dictionary, base_cost: int) -> int:
	var rarities: Array = Towers.data().rarities.keys()
	var tier := clampi(int(item.get("tier", 1)), 1, rarities.size())
	var quality: String = str(rarities[tier - 1])
	return maxi(1, roundi(float(base_cost) * float(data().prices.quality_mult.get(quality, 1.0))))


## Roll a pack's shown options: v2 body items. `game` supplies the run's unlock snapshot; the rolls
## themselves are seeded from (run_seed, serial) as before. Removed kinds generate nothing.
static func generate(game, run_seed: int, serial: int, pack: Dictionary, extra_options: int = 0) -> Array:
	if not valid(pack) or not data().kinds.has(str(pack.kind)):
		return []
	var def: Dictionary = data().kinds[pack.kind]
	var rng := Towers.rng_for(run_seed, serial, 31 + int(str(pack.kind + pack.size + pack.quality).hash()))
	var weights: Array = data().quality_weights[pack.quality][def.type]
	var out := []
	for i in int(data().sizes[pack.size].shown) + maxi(0, extra_options):
		var rank := Towers.weighted(rng, weights)
		var body: Dictionary = roll_body(game, rng, rank, def.get("pool", []) if str(pack.kind) != "tower_any" else [])
		if body.is_empty():
			return []                       # no open body: never promise an undeliverable option
		out.append(body)
	return out


static func price(pack: Dictionary, tower_cost: int) -> int:
	if not valid(pack) or not data().kinds.has(str(pack.kind)):
		return 0
	return roundi(float(tower_cost) * float(data().sizes[pack.size].price_mult) * float(data().prices.quality_mult[pack.quality]))
