extends RefCounted
## VN3 damage ledger (audit work/vn3_damage_audit/AUDIT.md, fixed 2026-11-19): every hit is recorded once — also a hit
## a shield absorbs without breaking (C1); the rune-family / graft-branch breakdown fills in live play, not only under
## measurement (C2); native payload uids fold into the rune that carries them (C3); ledger totals equal combat's own
## per-tower counters.
const V := preload("res://scripts/dev/vnext_validation.gd")
const L := preload("res://scripts/damage_ledger.gd")


func run(g, t) -> void:
	g = await t.fresh_game()
	var cb = g.combat
	t.check(not cb.intent_measure, "live play: measurement counters off")
	var tw = t.build(g)
	var tid: int = tw.tid
	# C1: shield hits that do not break the shield are recorded
	V.reset(g)
	var es: Array = V.enemies(g, 3, 6.0, 0.4, 1e6)
	var e = es[0]
	e.shield = 1000.0
	cb.ledger.start_wave(1)
	var ctx: Dictionary = cb.ctx_new(tid, 0, null, 1.0)
	for i in 4:
		cb.deal(e, 30.0, "fire", ctx.duplicate())
	var row: Dictionary = cb.ledger.row(tid, "wave")
	t.check(e.shield > 0.0 and int(row.hits) == 4 and is_equal_approx(float(row.total), float(cb.stats.get("tower.%d" % tid, 0.0))), "hits absorbed by an unbroken shield are recorded once each", "%d hits, %s vs %s" % [int(row.hits), row.total, cb.stats.get("tower.%d" % tid, 0.0)])
	# breaking hit with overflow: still exactly one record
	e.shield = 10.0
	var hits0 := int(row.hits)
	cb.deal(e, 30.0, "fire", ctx.duplicate())
	row = cb.ledger.row(tid, "wave")
	t.check(int(row.hits) == hits0 + 1 and is_equal_approx(float(row.total), float(cb.stats.get("tower.%d" % tid, 0.0))), "a breaking hit with overflow is one record and the totals still match")
	# C2: live rune events fill by_rune / by_node
	cb.ledger.start_wave(2)
	var c: Dictionary = g.rl.compile_recipe("fire3{burn:[electric3:chain]}")
	cb.run_event(c.ops, es[1], es[1].tile_pos(), cb.ctx_new(tid, 0, null, 1.0))
	V.advance(g, 3.0, 0.5)
	row = cb.ledger.row(tid, "wave")
	t.check((row.by_rune as Dictionary).has("fire"), "live play fills the per-rune breakdown", str(row.by_rune))
	t.check(not (row.by_rune as Dictionary).has("native") and not (row.by_rune as Dictionary).has(""), "no junk 'native' family", str(row.by_rune))
	# A1: a burn spread by a chain graft on the burn tick is credited to the graft's branch, not only to the burn
	cb.ledger.start_wave(4)
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	var cr: Dictionary = g.rl.compile_recipe("fire5{burn:[electric5:chain]}")
	cb.run_event(cr.ops, es[0], es[0].tile_pos(), cb.ctx_new(tid, 0, null, 1.0))
	V.advance(g, 4.0, 0.5)
	row = cb.ledger.row(tid, "wave")
	t.check(float((row.by_node as Dictionary).get("r.burn0.electric5", 0.0)) > 0.0, "the spread burn's damage is credited to the chain graft's branch", str(row.by_node))
	# C4: crowd control is recorded per tower and per rune family (count + seconds)
	cb.ledger.start_wave(3)
	for i in 4:
		V.hit(g, "ice5", es[2], tid)
	V.hit(g, "water5", es[2], tid)
	row = cb.ledger.row(tid, "wave")
	var cc: Dictionary = row.cc
	t.check(not cc.is_empty() and (cc.has("cold") or cc.has("freeze") or cc.has("slow")), "ice control is recorded in the tower's cc column", str(cc))
	t.check((row.cc_by_rune as Dictionary).has("ice"), "cc is split by rune family", str(row.cc_by_rune))
	var secs := 0.0
	for k in cc: secs += float(cc[k].seconds)
	t.check(secs > 0.0, "cc durations add up", str(secs))
	var blob = JSON.parse_string(JSON.stringify(cb.ledger.serialize()))
	var copy = L.new()
	copy.restore(blob)
	var k1: Array = copy.row(tid, "run").cc.keys(); k1.sort()
	var k2: Array = cb.ledger.row(tid, "run").cc.keys(); k2.sort()
	t.check(k1 == k2 and not k1.is_empty(), "cc survives save and load", "%s vs %s" % [k1, k2])
	# C3: native payload uids fold into their carrier
	t.check(L.split_uid("r.chain0.fire5.wave.native0")[0] == "fire", "a propagator's native payload belongs to its rune")
	t.check(L.split_uid("r.volcano5.pool.native.Damage")[0] == "volcano", "a summon's field payload belongs to its rune")
	t.check(L.split_uid("r.fire5.burn.native.trail")[0] == "fire", "the burn trail belongs to fire")
	t.check(L.split_uid("body.harvest") == ["", ""], "a body mechanic is not a rune family")
	t.finish()
