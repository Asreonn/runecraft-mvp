extends RefCounted
## Pack rarity bands (user 9 Dec 2026: "common and rare must not come out of the same pack, so the choice gets harder"):
## every body pack rolls inside its narrow rarity band (data/merchants_v3.json prices.packs.*.rarity_weights), grades come
## from the pack's own grade table, and a size whose band has no open body is not offered.

const Merchants := preload("res://scripts/merchants.gd")
const Bodies := preload("res://scripts/bodies.gd")
const ORDER := ["common", "uncommon", "rare", "epic", "legendary"]


func run(g, t) -> void:
	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run["seed"] = 77
	g.campaign.run["map_index"] = 1
	g.campaign.run["v3"] = {"ledger": []}
	g.seed_value = 77
	g.merchants = Merchants.new(g)
	g.merchants.refresh_castle()
	var bz = g.merchants._bazaar_v3()
	var cfg: Dictionary = bz.cfg().prices.packs
	for size in ["small", "large", "mega"]:
		var pdef: Dictionary = cfg[size]
		var band: Array = pdef.rarity_weights.keys()
		var lo := 99
		var hi := -1
		for r in band:
			lo = mini(lo, ORDER.find(str(r)))
			hi = maxi(hi, ORDER.find(str(r)))
		t.check(not (band.has("common") and band.has("rare")), "%s band never holds common and rare together" % size)
		if not bz.pack_open({"kind": "body", "size": size, "role": "any"}):
			t.check(bz._roll_body_pack_options({"kind": "body", "size": size, "role": "any"}, pdef, 4, RandomNumberGenerator.new()).is_empty(), "%s: a closed band rolls nothing" % size)
			continue
		for seed in 40:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var opts: Array = bz._roll_body_pack_options({"kind": "body", "size": size, "role": "any"}, pdef, 4, rng)
			var ok := opts.size() == 4
			for o in opts:
				var ri := ORDER.find(Bodies.rarity(str(o.tower)))
				ok = ok and ri >= lo and ri <= hi and int(o.grade) >= 1 and int(o.grade) <= 5
			if not ok:
				t.check(false, "%s pack card outside its band" % size, str(opts))
				break
		t.check(true, "%s pack: 40 rolls stay inside %s" % [size, str(band)])
	# artifact chests (user 9 Dec 2026): cheaper than one artifact of the band, dearer with more cards shown
	var apdef: Dictionary = bz._pack_table("artifact").small
	var single := float(bz.cfg().prices.artifacts.common)
	var p2: float = bz._artifact_pack_price(apdef, 2)
	var p3: float = bz._artifact_pack_price(apdef, 3)
	var p4: float = bz._artifact_pack_price(apdef, 4)
	t.check(p2 < p3 and p3 < p4 and p4 < single, "artifact chest: 2 < 3 < 4 cards < one artifact", "%s %s %s / %s" % [p2, p3, p4, single])
	# the gamble: tower and rune chests can roll G5 (past the tree cap)
	t.check(int(cfg.mega.grade_weights[4]) > 0 and int(bz._pack_table("rune").large.grade_weights[4]) > 0, "tower and rune chests can roll G5")
	t.finish()
