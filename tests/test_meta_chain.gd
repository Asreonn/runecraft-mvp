extends RefCounted
## F7 (2026-11-20): Specialization electric chain nodes on a tower's own chain (Python twin tests/python/test_meta_chain.py):
##   UE01 prefer enemies this tower has not hit recently (from hop 2) · UE02 first hop ×1.10 · UE03 no jump onto a target
##   chained in the last 0.5 s · UE04 one wider (×1.5) bridge search per chain · UE05 UE01 window 3 s and from hop 1 ·
##   UE06 hops +1, per hop ×0.9 · UE07 hops −1, per-hop falloff +0.10 · UE08 the chain's grafts fire once (first hop) ×1.25
##   · UE10 hops +2, −15 % per hop after the 2nd. Each effect shows in the combat counters.

const V := preload("res://scripts/dev/vnext_validation.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")

var g
var tower


func _setup(t, recipe := "electric3") -> void:
	g = await t.fresh_game()
	tower = t.build(g)
	tower.set_rune(g.rl.parse(recipe))


## Standing enemies along the road, `gap` tiles apart; returns them in road order (es[0] = rear).
func _line(n: int, gap: float, fx := {}) -> Array:
	V.reset(g)
	g.combat.hit_memory.clear()
	g.combat.chain_memory.clear()
	g.combat.stats.clear()
	g.spec_fx = SpecEffects.with(fx)
	return V.enemies(g, n, 8.0, gap)


func _chain(e0) -> Dictionary:
	var es: Array = g.enemies.duplicate()
	var hp0 := {}
	for e in es: hp0[e.eid] = e.hp
	var h0: float = float(g.combat.stats.get("prop.ChainTransfer.hit", 0))
	g.combat.run_event(tower.hit_ops, e0, e0.tile_pos(), tower.root_ctx())
	var dmg: Array = []                        # by road position (each _line spawns new enemy ids)
	var hit: Array = []
	for e in es:
		dmg.append(hp0[e.eid] - e.hp)
		if e.hp < hp0[e.eid]: hit.append(e.eid)
	return {"hops": int(float(g.combat.stats.get("prop.ChainTransfer.hit", 0)) - h0), "hit": hit, "dmg": dmg}


func _base_hops() -> int:
	for o in tower.hit_ops:
		if o.family == "ChainTransfer": return int(o.params.hops)
	return 0


func run(_g, t) -> void:
	t.context = "meta_chain"
	await _setup(t)
	var base := _base_hops()
	var es: Array = _line(10, 0.5)
	t.check(base > 0 and _chain(es[0]).hops == base, "baseline: the chain makes its own hop count (%d)" % base)
	es = _line(10, 0.5, {"chain.spread": {}})
	t.check(_chain(es[0]).hops == base + 1, "UE06: +1 hop")
	es = _line(10, 0.5, {"chain.focus": {}})
	t.check(_chain(es[0]).hops == maxi(1, base - 1), "UE07: −1 hop")
	es = _line(10, 0.5, {"chain.storm_net": {}})
	t.check(_chain(es[0]).hops == base + 2, "UE10: +2 hops")

	es = _line(10, 0.5)
	var d0: Array = _chain(es[0]).dmg
	es = _line(10, 0.5, {"chain.first_hop": {}})
	var d1: Array = _chain(es[0]).dmg
	t.check(absf(d1[1] / d0[1] - 1.1) < 1e-6 and absf(d1[2] - d0[2]) < 1e-6, "UE02: first hop ×1.10, the second unchanged", "%s / %s" % [d1[1], d0[1]])
	es = _line(10, 0.5, {"chain.storm_net": {}})
	var d2: Array = _chain(es[0]).dmg
	t.check(absf(d2[2] - d0[2]) < 1e-6 and absf(d2[3] / d0[3] - 0.85) < 1e-6, "UE10: hop 2 unchanged, hop 3 ×0.85", str([d2[2], d0[2], d2[3], d0[3]]))
	es = _line(10, 0.5, {"chain.spread": {}})
	var d3: Array = _chain(es[0]).dmg
	t.check(absf(d3[1] / d0[1] - 0.9) < 1e-6, "UE06: per-hop power ×0.9 (first hop)", str([d3[1], d0[1]]))

	es = _line(10, 0.3, {"chain.prefer_unhit": {}})
	g.combat.deal(es[2], 1.0, "electric", tower.root_ctx())       # the tower hit enemy 2 a moment ago
	var r: Dictionary = _chain(es[0])
	t.check(es[3].eid in r.hit and int(g.combat.stats.get("chain.prefer_unhit", 0)) >= 1, "UE01: the second hop prefers an enemy the tower has not hit recently", str(r.hit))

	es = _line(10, 0.3, {"chain.prefer_unhit": {}})
	g.combat.deal(es[1], 1.0, "electric", tower.root_ctx())
	r = _chain(es[0])
	t.check(es[1].eid in r.hit, "UE01 alone: the first hop still takes the nearest enemy")
	es = _line(10, 0.3, {"chain.prefer_unhit": {}, "chain.track_load": {}})
	g.combat.deal(es[1], 1.0, "electric", tower.root_ctx())
	r = _chain(es[0])
	t.check(not es[1].eid in r.hit and r.hops == base, "UE05: from the first hop on, a recently hit enemy is passed over", str(r.hit))

	es = _line(10, 0.5, {"chain.no_recent": {}})
	var r1: Dictionary = _chain(es[0])
	var r2: Dictionary = _chain(es[0])
	var overlap: Array = r2.hit.filter(func(id): return id in r1.hit and id != es[0].eid)
	t.check(overlap.is_empty(), "UE03: a second chain right after never jumps onto the first chain's targets", str([r1.hit, r2.hit]))

	var rng := float(g.combat.BUD.chain_range_tiles)
	es = _line(3, rng * 1.3)
	t.check(_chain(es[0]).hops == 0, "beyond chain range: no hop")
	es = _line(3, rng * 1.3, {"chain.bridge": {}})
	t.check(_chain(es[0]).hops == 1 and int(g.combat.stats.get("chain.bridge", 0)) == 1, "UE04: one wider bridge search per chain")

	await _setup(t, "electric4{chain:[fire2:burn]}")
	es = _line(10, 0.5)
	_chain(es[0])
	var burned0: int = g.enemies.filter(func(e): return e.has("burn")).size()
	es = _line(10, 0.5, {"chain.graft_seal": {}})
	_chain(es[0])
	var burned1: int = g.enemies.filter(func(e): return e.has("burn")).size()
	t.check(burned0 > 2 and burned1 <= 2 and int(g.combat.stats.get("chain.graft_seal", 0)) == 1, "UE08: the chain's graft fires once, on the first hop", "%d → %d" % [burned0, burned1])

	for eff in ["chain.prefer_unhit", "chain.first_hop", "chain.no_recent", "chain.bridge", "chain.track_load", "chain.spread", "chain.focus", "chain.graft_seal", "chain.storm_net"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready" % eff)
	t.finish()
