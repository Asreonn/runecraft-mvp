extends RefCounted
## Runtime layer over the immutable rune compiler. Rolls use independent streams, never the world's RNG.
## VN3-2b: the tower passive system is removed from live play. `is_passive` / `passive_ok` remain ONLY so
## pre-v12 saves validate and migrate (save_system.migrate_bodies_v12 refunds them in Mana Stones); no live
## producer, combat path or UI may create, hold or apply a passive item.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = preload("res://scripts/data_override.gd").load_json("res://data/towers_v1.json")
	return _data


static func rng_for(run_seed: int, serial: int, stream := 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + serial * 104729 + stream * 1000003
	return rng


static func weighted(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += float(w)
	var x := rng.randf() * total
	for i in weights.size():
		x -= float(weights[i])
		if x < 0.0:
			return i
	return weights.size() - 1


static func roll_rarity(run_seed: int, serial: int) -> String:
	return str(data().rarities.keys()[weighted(rng_for(run_seed, serial, 1), data().rarity_weights)])


static func roll_stats(run_seed: int, serial: int, rarity: String) -> Dictionary:
	var rng := rng_for(run_seed, serial, 2)
	var r: Dictionary = data().rarities[rarity]
	var out := {}
	for k in ["attack", "power", "range_add"]:
		out[k] = snappedf(rng.randf_range(float(r[k][0]), float(r[k][1])), 0.01)
	return out


## VN3-2b: passive rolls and the passive program transform (roll_pack / apply / effective / value /
## echo_due / has_effect) were removed with the passive system. Old saves are validated by passive_ok and
## refunded by the v12 migration; nothing generates passives any more.


## Save-migration predicate only: a passive item from a pre-v12 save ({"passive": id, "tier": 1..5}).
static func is_passive(item) -> bool:
	return item is Dictionary and item.has("passive")


## Save-migration validation only (save_system / merchants blob checks).
static func passive_ok(item) -> bool:
	if not is_passive(item) or item.has("rune") or item.has("tower") or not data().passives.has(str(item.passive)):
		return false
	var tier = item.get("tier", 0)
	return (tier is int or tier is float) and is_finite(float(tier)) and float(tier) == floorf(float(tier)) and int(tier) >= 1 and int(tier) <= 5


static func same_item(a, b) -> bool:
	if is_v2_body(a) and is_v2_body(b):
		return str(a.tower) == str(b.tower) and int(a.grade) == int(b.grade)
	if a == null or b == null or is_body(a) or is_body(b) or is_passive(a) != is_passive(b):
		return false
	if is_passive(a):
		# save migration only: two identical legacy passives never combine in live play
		return a.passive == b.passive and int(a.tier) == int(b.tier)
	return a.rune == b.rune and int(a.grade) == int(b.grade)


static func walk(ops: Array) -> Array:
	var out := []
	for o in ops:
		out.append(o)
		for children in o.get("slots", {}).values():
			out.append_array(walk(children))
	return out


## VN3-2b: `apply` (the passive program transform) and `has_effect` were removed with the passive
## system; the compiler output is used as compiled. The walk() helper stays for op traversal.


static func is_body(item) -> bool:
	return item is Dictionary and item.has("tower")

## VN3 body item: {"tower": body_id, "grade": 1..5[, "paid": n]} (data/tower_bodies_v2.json). Rarity is the body's
## fixed property, never stored on the item. Legacy class items ({"tower": class, "rarity", "rolls"}) are still valid
## so pre-v12 saves pass the check; save_system migrates them on load (VN3 K5).
static func is_v2_body(item) -> bool:
	return is_body(item) and item.has("grade") and not item.has("rolls")


static func v2_body_ok(item) -> bool:
	if not is_v2_body(item) or item.has("rune") or item.has("passive") or not preload("res://scripts/bodies.gd").has(str(item.tower)):
		return false
	var gr = item.grade
	if not (gr is int or gr is float) or float(gr) != floorf(float(gr)) or int(gr) < 1 or int(gr) > 5:
		return false
	if item.has("paid"):
		var paid = item.paid
		if not (paid is int or paid is float) or not is_finite(float(paid)) or float(paid) < 0 or floorf(float(paid)) != float(paid):
			return false
	return true


static func body_ok(item) -> bool:
	if is_v2_body(item):
		return v2_body_ok(item)
	if not is_body(item) or item.has("rune") or item.has("passive") or not data().classes.has(str(item.tower)) or not data().rarities.has(str(item.get("rarity", ""))):
		return false
	if item.has("paid"):
		var paid = item.paid
		if not (paid is int or paid is float) or not is_finite(float(paid)) or float(paid) < 0 or floorf(float(paid)) != float(paid):
			return false
	var r = item.get("rolls")
	if not r is Dictionary:
		return false
	var bounds: Dictionary = data().rarities[item.rarity]
	for k in ["attack", "power", "range_add"]:
		var x = r.get(k)
		if not (x is int or x is float) or not is_finite(float(x)):
			return false
		if float(x) < float(bounds[k][0]) - 0.00001 or float(x) > float(bounds[k][1]) + 0.00001 or absf(float(x) - snappedf(float(x), 0.01)) > 0.00001:
			return false
	return true
