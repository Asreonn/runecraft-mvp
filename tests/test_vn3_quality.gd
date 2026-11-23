extends RefCounted
## VN3-3: the Godot quality roll (scripts/quality.gd) matches the Python reference (rules/python/quality.py) on every
## probability table and price (fixture from tools/vn3/quality_parity_fixture.py), and a seeded roll stream follows
## its own probabilities.
const Q := preload("res://scripts/quality.gd")


func run(g, t) -> void:
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/vn3_quality_parity.json"))
	var bad: Array = []
	for row in fx.probs:
		var el: Array = row.get("eligible", [])
		var p = Q.probs(str(row.kind), int(row.level), str(row.bg), str(row.pq), int(row.biome), el, bool(row.gambler))
		if row.p == null or p == null:
			if row.p != p: bad.append(row)
			continue
		for r in 5:
			if absf(float(p[r]) - float(row.p[r])) > 1e-9:
				bad.append(row)
				break
	t.check(bad.is_empty(), "%d probability tables match the Python reference" % fx.probs.size(), str(bad.slice(0, 2)))
	var badp: Array = []
	for row in fx.prices:
		var got: int
		match str(row.what):
			"single": got = Q.price_single(str(row.kind), int(row.rank), str(row.body_rarity))
			"pack": got = Q.price_pack(str(row.kind), str(row.format), str(row.pq))
			_: got = Q.price_pack_gambler(str(row.kind), str(row.format), str(row.pq))
		if got != int(row.price): badp.append([row, got])
	t.check(badp.is_empty(), "%d prices match the Python reference" % fx.prices.size(), str(badp.slice(0, 2)))
	# spec examples (§4, §6)
	t.check(Q.price_pack("rune", "2to1", "common") == 66 and Q.price_pack("tower", "2to1", "common") == 132 and Q.price_pack("artifact", "2to1", "common") == 264, "spec 2→1 prices 66 / 132 / 264")
	t.check(Q.price_pack_gambler("rune", "2to1", "common") == 57 and Q.price_pack_gambler("tower", "2to1", "common") == 113, "spec gambler 2→1 prices 57 / 113")
	t.check(Q.price_single("tower", 2, "rare") == 561, "spec G3 Rare body 561")
	# seeded roll stream follows the table; G5 never outside L5 + biome 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := [0, 0, 0, 0, 0]
	for i in 20000:
		n[Q.roll(rng, "grade", 3, "common")] += 1
	var p3: Array = Q.probs("grade", 3, "common")
	t.check(absf(n[0] / 20000.0 - float(p3[0])) < 0.01 and n[4] == 0, "20000 seeded rolls follow the table, no G5 at L3", str(n))
	t.check(Q.roll(rng, "grade", 5, "common", "common", 1, [0, 0, 0, 0, 0]) == null, "an empty eligible set gives no offer")
	var f := Q.pack_format(rng, 1)
	t.check(str(f.id) == "2to1", "an L1 merchant only offers 2→1 packs")
	t.finish()
