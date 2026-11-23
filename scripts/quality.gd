extends RefCounted
## Shared quality roll (VN3-3, 2026-11-18): ONE formula for rune grade, tower body base rarity, body grade and pack
## quality (merchant spec V2 §3). Godot port of rules/python/quality.py (the reference); data/quality_v1.json holds
## every number (provisional). Parity: tests/test_vn3_quality.gd compares probability tables and prices with a fixture
## written by tools/vn3/quality_parity_fixture.py from the Python reference (rolls themselves use each engine's RNG).
##   w[r] = base[kind][r] * bias[bg][r] * (1 + slope*(level-1)*r) * q^r * eligible[r]
## Grade gates: normal offers have no G5 unless level 5 and biome >= 3, and G5 is capped per offer (excess spread over
## G1–G4 in proportion); the gambler never gives G5 and gives G4 only at level >= 4 and biome >= 2.
## An empty eligible set returns null: no offer, never a forced promotion.

const PATH := "res://data/quality_v1.json"
const RANKS := ["common", "uncommon", "rare", "epic", "legendary"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func weights(kind: String, level: int, bg: String, pack_quality := "common", eligible: Array = [], gambler := false, biome := 1) -> Array:
	var d := data()
	var base: Array = d.kinds[kind].base_weights
	var bias: Array = d.background_bias[bg]
	var slope := float(d.level_slope)
	var q := float(d.pack_rarity_roll_q) if kind == "pack_rarity" else float(d.pack_quality[pack_quality].q)
	var w: Array = []
	for r in 5:
		var m := 1.0 if eligible.is_empty() else (1.0 if eligible[r] else 0.0)
		w.append(float(base[r]) * float(bias[r]) * (1.0 + slope * (level - 1) * r) * pow(q, r) * m)
	if kind == "grade":
		if gambler:
			var gates: Dictionary = d.gambler_grade_gates
			w[4] = 0.0
			if level < int(gates.g4_min_level) or biome < int(gates.g4_min_biome):
				w[3] = 0.0
		elif level < int(d.g5.level) or biome < int(d.g5.biome):
			w[4] = 0.0
	return w


## Normalized probabilities after the G5 per-offer cap; null when nothing is eligible.
static func probs(kind: String, level: int, bg: String, pack_quality := "common", biome := 1, eligible: Array = [], gambler := false):
	var w := weights(kind, level, bg, pack_quality, eligible, gambler, biome)
	var total := 0.0
	for x in w:
		total += float(x)
	if total <= 0.0:
		return null
	var p: Array = w.map(func(x): return float(x) / total)
	var cap := float(data().g5.cap_per_offer)
	if kind == "grade" and not gambler and float(p[4]) > cap:
		var rest := float(p[0]) + float(p[1]) + float(p[2]) + float(p[3])
		if rest > 0.0:
			var excess := float(p[4]) - cap
			p[4] = cap
			for r in 4:
				p[r] = float(p[r]) + excess * float(p[r]) / rest
	return p


## One roll: rank 0..4, or null when nothing is eligible. `rng` is a seeded RandomNumberGenerator.
static func roll(rng: RandomNumberGenerator, kind: String, level: int, bg: String, pack_quality := "common", biome := 1, eligible: Array = [], gambler := false):
	var p = probs(kind, level, bg, pack_quality, biome, eligible, gambler)
	if p == null:
		return null
	var x := rng.randf()
	var acc := 0.0
	for r in 5:
		acc += float(p[r])
		if x < acc:
			return r
	for r in range(4, -1, -1):
		if float(p[r]) > 0.0:
			return r
	return 0


static func format_by_id(id: String) -> Dictionary:
	for f in data().formats:
		if str(f.id) == id:
			return f
	return {}


## A pack format N→K for a merchant of this level (per-level frequency table, rows sum to 100).
static func pack_format(rng: RandomNumberGenerator, level: int) -> Dictionary:
	var freqs: Array = data().format_frequencies[str(level)]
	var order: Array = data().format_frequencies_order
	var total := 0.0
	for f in freqs:
		total += float(f)
	var x := rng.randf() * total
	var acc := 0.0
	for i in order.size():
		acc += float(freqs[i])
		if x < acc:
			return format_by_id(str(order[i]))
	return format_by_id(str(order[-1]))


## Direct single price in Mana Stones. `rank` = grade - 1; `body_rarity` only for towers; artifacts have no grade.
static func price_single(kind: String, rank: int, body_rarity := "", markup := 1.0) -> int:
	var d := data()
	var price := float(d.unit_price[kind])
	if kind == "tower":
		price *= float(d.tower_rarity_price_mult[RANKS.find(body_rarity)])
	if kind in ["rune", "tower"]:
		price *= float(d.grade_price_mult[clampi(rank, 0, 4)])
	return ceili(price * markup)


static func _pack_raw(unit_kind: String, format_id: String, pack_quality: String, markup := 1.0) -> float:
	var d := data()
	return float(d.unit_price[unit_kind]) * float(format_by_id(format_id).price_mult) * float(d.pack_quality[pack_quality].price_mult) \
		* float(d.assortment_modifier[unit_kind]) * markup


static func price_pack(unit_kind: String, format_id: String, pack_quality: String, markup := 1.0) -> int:
	return ceili(_pack_raw(unit_kind, format_id, pack_quality, markup))


static func price_pack_gambler(unit_kind: String, format_id: String, pack_quality: String, markup := 1.0) -> int:
	return ceili(_pack_raw(unit_kind, format_id, pack_quality, markup) * float(data().gambler.risk_discount))


# ------------------------------------------------------------------ packs (port of rules/python/quality.py open_pack)

## pool: runes [{item_id}], towers [{item_id, rarity}] (open items only). Returns [items, by_rank, rarity_mask].
static func _pack_pool(kind: String, pool: Array) -> Array:
	if kind == "rune":
		var items: Array = []
		for it in pool:
			if not str(it.item_id) in items: items.append(str(it.item_id))
		return [items, [], []]
	var by_rank: Array = [[], [], [], [], []]
	for it in pool:
		by_rank[RANKS.find(str(it.rarity))].append(str(it.item_id))
	return [[], by_rank, by_rank.map(func(l): return 1 if not l.is_empty() else 0)]


## One candidate. Fixed draw order (determinism contract, same as Python): rune → grade, family; tower → base
## rarity, body of that class, grade.
## F4: grades above the run's cap (Grace Tree) are not drawn at all (mask; [] = all open, same RNG use).
static func grade_mask(grade_cap: int) -> Array:
	if grade_cap >= 5:
		return []
	var m: Array = []
	for r in 5: m.append(r < grade_cap)
	return m


static func _draw(rng: RandomNumberGenerator, kind: String, level: int, bg: String, pq: String, biome: int, gambler: bool, pp: Array, grade_cap := 5) -> Dictionary:
	if kind == "rune":
		var gr = roll(rng, "grade", level, bg, pq, biome, grade_mask(grade_cap), gambler)
		return {"kind": "rune", "item_id": pp[0][rng.randi_range(0, pp[0].size() - 1)], "grade": int(gr) + 1}
	var rr = roll(rng, "tower_base_rarity", level, bg, pq, biome, pp[2], gambler)
	var ids: Array = pp[1][int(rr)]
	var body: String = ids[rng.randi_range(0, ids.size() - 1)]
	var g2 = roll(rng, "grade", level, bg, pq, biome, grade_mask(grade_cap), gambler)
	return {"kind": "tower", "item_id": body, "rarity": RANKS[int(rr)], "grade": int(g2) + 1}


## Open an N→K pack: null = cannot be offered (pool too small / nothing eligible); [] = gambler blank (zero items,
## no refund); else N candidates with no duplicate item+grade.
static func open_pack(rng: RandomNumberGenerator, kind: String, format_id: String, level: int, bg: String, pool: Array, pq := "common", biome := 1, gambler := false, grade_cap := 5):
	var f := format_by_id(format_id)
	var n := int(f.n)
	var pp := _pack_pool(kind, pool)
	var gw := weights("grade", level, bg, pq, grade_mask(grade_cap), gambler, biome)
	var support := 0
	for r in 5:
		if float(gw[r]) > 0.0: support += 1
	if support == 0:
		return null
	var combos := 0
	if kind == "rune":
		combos = pp[0].size() * support
	else:
		var rw := weights("tower_base_rarity", level, bg, pq, pp[2], gambler, biome)
		for r in 5:
			if float(rw[r]) > 0.0: combos += pp[1][r].size()
		combos *= support
	if combos < n:
		return null
	if gambler and rng.randf() < float(data().gambler.blank_chance[str(n)]):
		return []
	var out: Array = []
	var used := {}
	for i in n:
		for attempt in 400:
			var c := _draw(rng, kind, level, bg, pq, biome, gambler, pp, grade_cap)
			var key := "%s|%d" % [c.item_id, c.grade]
			if not used.has(key):
				used[key] = true
				out.append(c)
				break
	return out if out.size() == n else null


## Gambler single die: [] blank (fixed chance), else one auto-won candidate; null = nothing eligible.
static func open_single_die(rng: RandomNumberGenerator, kind: String, level: int, bg: String, pool: Array, biome := 1, grade_cap := 5):
	var pp := _pack_pool(kind, pool)
	if (kind == "rune" and pp[0].is_empty()) or (kind == "tower" and not (pp[2] as Array).has(1)):
		return null
	if rng.randf() < float(data().gambler.single_die[kind].blank):
		return []
	return [_draw(rng, kind, level, bg, "common", biome, true, pp, grade_cap)]
