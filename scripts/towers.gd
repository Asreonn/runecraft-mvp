extends RefCounted
## Runtime layer over the immutable rune compiler. Rolls use independent streams, never the world's RNG.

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


static func roll_pack(run_seed: int, serial: int) -> Dictionary:
	var rng := rng_for(run_seed, serial, 3)
	var ids: Array = data().passives.keys()
	return {"passive": ids[rng.randi_range(0, ids.size() - 1)],
		"tier": weighted(rng, data().passive_tier_weights) + 1}


static func is_passive(item) -> bool:
	return item is Dictionary and item.has("passive")


static func passive_ok(item) -> bool:
	if not is_passive(item) or item.has("rune") or item.has("tower") or not data().passives.has(str(item.passive)):
		return false
	var tier = item.get("tier", 0)
	return (tier is int or tier is float) and is_finite(float(tier)) and float(tier) == floorf(float(tier)) and int(tier) >= 1 and int(tier) <= 5


static func same_item(a, b) -> bool:
	if a == null or b == null or is_body(a) or is_body(b) or is_passive(a) != is_passive(b):
		return false
	if is_passive(a):
		return a.passive == b.passive and int(a.tier) == int(b.tier)
	return a.rune == b.rune and int(a.grade) == int(b.grade)


## Duplicate sockets select the strongest tier. Empty slots preserve their index in saves.
static func effective(passives: Array) -> Dictionary:
	var out := {}
	for p in passives:
		if passive_ok(p):
			out[p.passive] = maxi(int(out.get(p.passive, 0)), int(p.tier))
	return out


static func value(passives: Array, id: String, key: String, fallback := 0.0) -> float:
	var tiers := effective(passives)
	if not tiers.has(id):
		return fallback
	var v = data().passives[id][key]
	return float(v[int(tiers[id]) - 1]) if v is Array else float(v)


## Echo boundaries: the attack counts between two Echo attacks for the equipped tier (T3: 5, 4, 5, 4 …; others
## every[tier]). Deterministic from the tower's attack count, which is saved, so a load never yields an early Echo.
static func echo_cycle(passives: Array) -> Array:
	var tiers := effective(passives)
	if not tiers.has("echo"):
		return []
	var def: Dictionary = data().passives.echo
	var tier := int(tiers.echo)
	return def.get("cycle", {}).get(str(tier), [int(def.every[tier - 1])])


static func echo_due(passives: Array, attacks: int) -> bool:
	var cyc := echo_cycle(passives)
	if cyc.is_empty() or attacks <= 0:
		return false
	var total := 0
	for n in cyc:
		total += int(n)
	var r := attacks % total
	var acc := 0
	for n in cyc:
		acc += int(n)
		if r == acc % total:
			return true
	return false


static func walk(ops: Array) -> Array:
	var out := []
	for o in ops:
		out.append(o)
		for children in o.get("slots", {}).values():
			out.append_array(walk(children))
	return out


static func apply(compiled: Dictionary, passives: Array, _cls := "sharpshooter") -> Dictionary:
	var out := compiled.duplicate(true)
	var tiers := effective(passives)
	for id in tiers:
		var tier: int = tiers[id] - 1
		var def: Dictionary = data().passives[id]
		for o in walk(out.get("ops", [])):
			_modify(o, def, tier)
	for o in walk(out.get("ops", [])):
		o.params.erase("_threshold_scaled")
	return out


static func _mul(p: Dictionary, key: String, mult: float) -> void:
	if p.has(key):
		p[key] = float(p[key]) * mult


static func _modify(o: Dictionary, d: Dictionary, i: int) -> void:
	var p: Dictionary = o.params
	var status := str(p.get("status", ""))
	match d.kind:
		"tick":
			if o.family == "ApplyStatus" and status in ["burn", "poison", "bleed"]:
				p["tick_rate"] = 1.0 + float(d.x[i])
		"propagator":
			if o.family in ["ChainTransfer", "Pierce"]:
				var key := "hops" if o.family == "ChainTransfer" else "n"
				p[key] = int(p[key]) + int(d.targets[i])
				_mul(p, "power", float(d.power[i]))
		"control":
			var mult := float(d.mult[i])
			if o.family == "ForceMove":
				_mul(p, "dist", mult)
			if o.family == "ApplyStatus":
				if status in ["slow", "stun"]:
					_mul(p, "dur", mult)
				if status == "slow":
					_mul(p, "pct", mult)
				if status == "cold":
					_mul(p, "freeze", mult)
				if status == "charge":
					_mul(p, "stun", mult)
		"threshold":
			if o.family == "ApplyStatus" and status in ["cold", "charge", "poison", "bleed"]:
				var key: String = {"cold": "threshold", "charge": "max", "poison": "max_stacks", "bleed": "max_int"}[status]
				if p.has(key):
					var old := int(p[key])
					var lowered := maxi(1, old - int(d.minus[i]))
					if status == "poison":
						# user, 2026-11-02: Breaking Point keeps the early poison threshold but no longer lowers the stack
						# cap (the cap stays the compiled max_stacks; the threshold event fires at stack_threshold)
						p["stack_threshold"] = lowered
					else:
						p[key] = lowered
					if lowered != old:
						p["threshold_modified"] = true
				var mult := 1.0 + float(d.bonus[i])
				for k in ["burst", "rupture", "shard_dmg"]:
					_mul(p, k, mult)
				for slot in ["freeze", "nova", "shards", "discharge", "threshold", "rupture"]:
					for child in walk(o.get("slots", {}).get(slot, [])):
						if child.params.get("_threshold_scaled", false):
							continue
						child.params["_threshold_scaled"] = true
						if child.family == "Damage":
							_mul(child.params, "amount", mult)
						for native in child.params.get("native", []):
							if native.family == "Damage":
								_mul(native, "amount", mult)
		"area":
			if o.family in ["AreaImpact", "CreateGroundField"]:
				p.r = float(p.r) + float(d.radius[i])
				if o.family == "CreateGroundField":
					p["expanded"] = float(d.radius[i])
			if o.family == "ApplyStatus" and float(p.get("trail_dps", 0.0)) > 0.0:
				p.trail_r = float(p.trail_r) + float(d.radius[i])
				p["expanded"] = float(d.radius[i])
			_spread_count(str(o.family), p, int(d.fragments[i]))
		"life":
			if p.has("life"):
				var old := float(p.life)
				_mul(p, "life", float(d.mult[i]))
				if p.get("mini", 0) and p.has("icd"):
					p.icd = float(p.icd) + float(p.life) - old


## One spread bonus for all authored propagation counts, including carried native payloads.
## A zero/missing count means the ability is locked: supports must not unlock it.
static func _spread_count(family: String, params: Dictionary, extra: int) -> void:
	var key: String = "hops" if family == "ChainTransfer" else ("n" if family in ["Pierce", "SpawnFragments"] else "")
	if key != "" and int(params.get(key, 0)) > 0:
		params[key] = int(params[key]) + extra
	if int(params.get("shards", 0)) > 0:
		params.shards = int(params.shards) + extra
	for payload in params.get("native", []):
		if payload is Dictionary:
			_spread_count(str(payload.get("family", "")), payload, extra)


static func has_effect(compiled: Dictionary, item: Dictionary) -> bool:
	if not passive_ok(item):
		return false
	var def: Dictionary = data().passives[item.passive]
	var ops := walk(compiled.get("ops", []))
	match def.kind:
		"echo":
			return ops.any(func(o): return int(o.get("depth", 0)) > 0)
		"blood":
			return ops.any(func(o): return o.family == "Damage" or o.params.has("native"))
		"harvest":
			return ops.any(func(o): return o.family == "Damage" or o.params.has("native") or str(o.params.get("status", "")) in ["burn", "poison", "bleed", "charge"])
		"momentum":
			return not ops.is_empty()
	return apply(compiled, [item]) != compiled


static func is_body(item) -> bool:
	return item is Dictionary and item.has("tower")

static func body_ok(item) -> bool:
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
