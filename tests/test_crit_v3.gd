extends RefCounted
## ST3 (2026-11-23) critical hits in the real combat runtime (scripts/crit.gd): one roll per attack (a Ricochet bounce
## chain shares it), per-body base chance / multiplier + Specialization modifiers, native vs graft eligibility (Total
## Crit), per-stack DoT crit records that never mix between towers or stacks, bounded status bonus that never changes a
## threshold, 0 % / 100 % edges, many stacks, and the old-save switch (crit_v1 off = no crits).

const V := preload("res://scripts/dev/vnext_validation.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Crit := preload("res://scripts/crit.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const CS := preload("res://scripts/combat_statuses.gd")


func _mods(entries: Array) -> Object:
	var m = BuildMods.new()
	m.entries = entries
	for e in entries:
		m._stats[str(e.stat)] = true
	return m


func _ctx(g, tid: int, crit: bool, mult := 2.0) -> Dictionary:
	var c: Dictionary = g.combat.ctx_new(tid, 0, null, 1.0)
	c["crit"] = {"aid": "test:%d" % tid, "crit": crit, "mult": mult, "chance": 1.0 if crit else 0.0, "t": g.now}
	return c


func _hit(g, recipe: String, e, ctx: Dictionary) -> float:
	var c: Dictionary = g.rl.compile_recipe(recipe)
	var hp0: float = e.hp
	g.combat.run_event(c.ops, e, e.tile_pos(), ctx)
	return hp0 - e.hp


func run(g, t) -> void:
	t.context = "crit_v3/roll_once"
	g = await t.fresh_game()
	var tw = t.build(g)
	if tw == null:
		t.finish(); return
	var tw2 = t.build(g)
	g.crit_on = true
	g.mods = _mods([{"stat": "crit_chance", "kind": "set", "value": 1.0}])
	V.reset(g)
	var es: Array = V.enemies(g, 5, 6.0, 0.35, 1e7)
	var was: bool = Bodies.instant
	Bodies.instant = true
	tw.configure_body("ricochet", 5)
	tw.set_rune(g.rl.parse("stone3"))
	var r0 := V.stat(g, "crit.roll")
	var a0 := V.stat(g, "crit.applied")
	tw._begin_attack()
	Bodies.attack(tw, es[0], false, 1.0)
	var hits: int = es.filter(func(e): return e.hp < 1e7).size()
	t.check(V.stat(g, "crit.roll") - r0 == 1.0 and hits >= 3, "one attack that bounces over %d enemies rolled the crit exactly once" % hits, str(V.stat(g, "crit.roll") - r0))
	t.check(V.stat(g, "crit.applied") - a0 >= float(hits), "every bounce hit used the same snapshot")
	var aid := str(tw.attack_snap.get("aid", ""))
	tw._begin_attack()
	t.check(str(tw.attack_snap.get("aid", "")) != aid and V.stat(g, "crit.roll") - r0 == 2.0, "the next attack is a new attack id with its own roll")
	Bodies.instant = was

	t.context = "crit_v3/bodies"
	var hb := Crit.base("hunter")
	var eb := Crit.base("executioner")
	var mb := Crit.base("marker")
	t.check(hb.chance != mb.chance and eb.chance > hb.chance and eb.mult > mb.mult, "bodies have their own base chance / multiplier (hunter %.2f, executioner %.2f, marker %.2f)" % [hb.chance, eb.chance, mb.chance])
	tw.configure_body("hunter", 1)
	g.mods = _mods([{"stat": "crit_chance", "kind": "flat", "value": 0.03}, {"stat": "crit_mult", "kind": "flat", "value": 0.35}])
	var v: Dictionary = Crit.values(g, tw)
	t.check(is_equal_approx(float(v.chance), hb.chance + 0.03) and is_equal_approx(float(v.mult), hb.mult + 0.35), "Specialization adds to the body's own values (%.2f / %.2f)" % [v.chance, v.mult])
	g.mods = _mods([{"stat": "crit_chance", "kind": "flat", "value": 5.0}])
	t.check(float(Crit.values(g, tw).chance) == 1.0, "chance is clamped to 100 %")
	g.mods = _mods([{"stat": "crit_chance", "kind": "set", "value": 0.0}])
	var none := 0
	for i in 200:
		tw._begin_attack()
		if bool(tw.attack_snap.get("crit", false)): none += 1
	t.check(none == 0, "0 % never crits over 200 attacks")
	g.mods = _mods([{"stat": "crit_chance", "kind": "set", "value": 1.0}])
	var all := 0
	for i in 200:
		tw._begin_attack()
		if bool(tw.attack_snap.get("crit", false)): all += 1
	t.check(all == 200, "100 % always crits over 200 attacks")
	g.mods = _mods([{"stat": "crit_chance", "kind": "set", "value": 0.25}])
	var some := 0
	for i in 2000:
		tw._begin_attack()
		if bool(tw.attack_snap.get("crit", false)): some += 1
	t.check(some > 400 and some < 600, "25 %% lands near 25 %% over 2000 attacks (%d)" % some)

	t.context = "crit_v3/native_vs_graft"
	g.mods = BuildMods.new()
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.4, 1e7)
	var tid: int = tw.tid
	var normal := _hit(g, "stone3", es[0], _ctx(g, tid, false))
	var crit := _hit(g, "stone3", es[1], _ctx(g, tid, true, 2.0))
	t.check(normal > 0.0 and is_equal_approx(crit, normal * 2.0), "a critical native hit deals ×mult (%.1f vs %.1f)" % [crit, normal])
	V.reset(g)
	es = V.enemies(g, 3, 6.0, 0.4, 1e7)
	var gx0 := V.stat(g, "crit.graft_excluded")
	var gn := _hit(g, "ice2{ice_hit:[stone1]}", es[0], _ctx(g, tid, false))
	var gc := _hit(g, "ice2{ice_hit:[stone1]}", es[1], _ctx(g, tid, true, 2.0))
	var nat_n := _hit(g, "ice2", es[2], _ctx(g, tid, false))
	t.check(V.stat(g, "crit.graft_excluded") > gx0 and gc < gn * 2.0 - 0.01 and gc > gn, "graft ops (depth ≥ 1) do not use the crit by default: only the native part doubles (%.1f → %.1f, native %.1f)" % [gn, gc, nat_n])
	g.mods = _mods([{"stat": "graft_crit", "kind": "flag", "value": true}])
	V.reset(g)
	es = V.enemies(g, 3, 6.0, 0.4, 1e7)
	var gtc := _hit(g, "ice2{ice_hit:[stone1]}", es[0], _ctx(g, tid, true, 2.0))
	t.check(is_equal_approx(gtc, gn * 2.0), "with Total Crit the graft part shares the same snapshot (no new roll): %.1f" % gtc)
	g.mods = BuildMods.new()
	t.check(not Crit.eligible(g, {"depth": 1}, {}) and Crit.eligible(g, {"depth": 0}, {}) and not Crit.eligible(g, {"depth": 0}, {"mini_attack": true}), "without it: native only (a grafted mini summon is not native)")

	t.context = "crit_v3/dot"
	V.reset(g)
	es = V.enemies(g, 1, 6.0, 0.4, 1e7)
	var e = es[0]
	_hit(g, "poison3", e, _ctx(g, tw.tid, true, 2.0))
	_hit(g, "poison3", e, _ctx(g, tw2.tid, false))
	var ka := ""
	var kb := ""
	for k in e.st:
		if str(k).begins_with("poison|t%d|" % tw.tid): ka = str(k)
		if str(k).begins_with("poison|t%d|" % tw2.tid): kb = str(k)
	t.check(ka != "" and kb != "" and ka != kb, "two towers' poison stay two records (source-level accounting)")
	var ma: Array = CS.stack_mults(e.st[ka])
	var mbs: Array = CS.stack_mults(e.st[kb])
	t.check(ma.size() >= 1 and float(ma[0]) == 2.0 and mbs.size() >= 1 and float(mbs[0]) == 1.0, "tower A's critical stack keeps ×2, tower B's normal stack ×1", str([ma, mbs]))
	_hit(g, "poison3", e, _ctx(g, tw.tid, false))
	ma = CS.stack_mults(e.st[ka])
	t.check(ma.has(2.0) and (ma.has(1.0) or ma.size() == 1), "a later normal application from A does not turn A's stacks critical nor erase the crit one", str(ma))
	var dt0 := V.stat(g, "crit.dot_tick")
	var r00 := V.stat(g, "crit.roll")
	V.advance(g, 2.0, 0.25)
	t.check(V.stat(g, "crit.dot_tick") > dt0 and V.stat(g, "crit.roll") == r00, "ticks use the stored multiplier and never roll")
	var rec: Dictionary = e.st[ka]
	t.check(rec.stack_left.size() == CS.stack_mults(rec).size(), "stack timers and multipliers stay aligned after expiry")
	# many stacks
	V.reset(g)
	es = V.enemies(g, 1, 6.0, 0.4, 1e7)
	for i in 300:
		_hit(g, "poison5", es[0], _ctx(g, tw.tid, i % 2 == 0, 1.5))
	var big: Dictionary = V.dot(es[0], "poison")
	var mean: float = CS.stack_crit_mean(big)
	t.check(big.stack_left.size() == CS.stack_mults(big).size() and mean >= 1.0 and mean <= 1.5, "300 applications: aligned records, mean multiplier within [1, 1.5] (%.2f)" % mean)

	t.context = "crit_v3/status"
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.4, 1e7)
	var c_ice: Dictionary = g.rl.compile_recipe("ice2")
	var ctx_n := _ctx(g, tw.tid, false)
	var ctx_c := _ctx(g, tw.tid, true)
	g.combat.run_event(c_ice.ops, es[0], es[0].tile_pos(), ctx_n)
	g.combat.run_event(c_ice.ops, es[1], es[1].tile_pos(), ctx_c)
	var slow_n: Dictionary = V.dot(es[0], "slow")
	var slow_c: Dictionary = V.dot(es[1], "slow")
	var cold_n: Dictionary = V.dot(es[0], "cold")
	var cold_c: Dictionary = V.dot(es[1], "cold")
	if not slow_n.is_empty() and not slow_c.is_empty():
		t.check(float(slow_c.left) > float(slow_n.left) and float(slow_c.left) <= float(slow_n.left) * 1.16, "a critical native slow lasts a little longer (≤ +15 %%): %.2f vs %.2f" % [slow_c.left, slow_n.left])
	else:
		t.check(slow_n.is_empty() and slow_c.is_empty() and not cold_n.is_empty() and not cold_c.is_empty(), "ice2 delivers cold consistently without a native slow")
	if not cold_n.is_empty() and not cold_c.is_empty():
		t.check(int(cold_c.stacks) == int(cold_n.stacks), "crit adds no cold stacks (threshold system untouched)")
	t.check(es[1].stun_until <= g.now and V.stat(g, "freeze") == 0.0, "no automatic freeze from a crit")

	t.context = "crit_v3/save_load"
	# QA claude_st3 #1: the roll id sequence (run seed, tower, crit_serial) continues across a save/load
	for i in 5: tw._begin_attack()
	var serial_before: int = int(tw.crit_serial)
	var tid_saved: int = int(tw.tid)
	var image: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.restore(image), "the run restores")
	var tw_l = null
	for x in g.towers:
		if int(x.tid) == tid_saved: tw_l = x
	t.check(tw_l != null and int(tw_l.crit_serial) == serial_before, "crit_serial survives save/load (%d)" % serial_before)
	if tw_l != null:
		g.crit_on = true
		tw_l._begin_attack()
		t.check(str(tw_l.attack_snap.get("aid", "")) == "%d:%d" % [tid_saved, serial_before + 1], "the next attack after a load continues the roll ids (no repeat of earlier rolls)")
		tw = tw_l

	t.context = "crit_v3/old_saves"
	g.crit_on = false
	tw._begin_attack()
	t.check(tw.attack_snap.is_empty() and tw.root_ctx().get("crit") == null, "crit_v1 off (older save / frozen fixture): no roll, no snapshot")
	t.finish()
