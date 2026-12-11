extends RefCounted
## Supporter runtime (2026-11-24, plan §3, §5, §6.2). Owned by combat (`combat.support`). A supporter tower never
## attacks; every SUPPORT_REFRESH it acquires its coverage + automatic targets, applies its compiled SupportProgram
## (scripts/support/support_data.gd) and the results are aggregated per attacker tower (ally mode) and per enemy
## (enemy mode). Combat asks only through the small query API below; all damage stays the attacker's:
## - damage_factor(): amp (ally) × vulnerability (enemy) in combat.deal(); the added share is credited `support.<tid>`;
## - patch_params() / status_params(): integer and multiplicative extensions of the attacker's own ops (+1 bounce…);
## - with_grants(): 0→1 light version of a mechanic the attacker lacks (`supporter_generated`);
## - transform_ops(): deep graft inside the parent family's event (Bounce→Crater: the hop lands as a small area);
## - hop_free(): enemy-mode Bounce: a hop from an eligible enemy does not use up a hop (2 in → 2 out);
## - on_direct_hit() / jolt(): event control (Sarsıntı) with merge + combat.control_dur resistance.
## Stacking contract C (data `stack`): amp / vuln add per tag (capped), integer adds add (capped), multipliers take
## the strongest, one grant / transform per family (strongest wins), slow / armor / heal / control strongest.

const SupportData := preload("res://scripts/support/support_data.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Coverage := preload("res://scripts/support/support_coverage.gd")
const DOTS := ["burn", "poison", "bleed"]

var _cb: WeakRef                 # combat owns this runtime; a weak back-reference avoids a RefCounted cycle (leak at exit)
var cb:
	get:
		return _cb.get_ref() if _cb != null else null
var P: Dictionary
var ally: Dictionary = {}        # attacker tid -> record
var enemy: Dictionary = {}       # enemy eid -> record
var view: Dictionary = {}        # supporter tid -> {region, targets: [ids], mode, missing_link}
var state: Dictionary = {}       # supporter tid -> persistent selector state (aim, locks, dwell)
var active := false              # any supporter with a program on the map (hot paths skip everything otherwise)
var sup_tids: Dictionary = {}    # tid -> true for every supporter tower (combat.deal's damage-free invariant)
var _acc := 0.0
var _dirty := true
var _fam_tags: Dictionary = {}   # op family -> mechanic tags (from the operator table)
var _jolt_seen: Dictionary = {}
var _produced: Dictionary = {}  # tower instance id -> compiled program, input tags, body mechanic and output tags


func _init(combat) -> void:
	_cb = weakref(combat)
	P = SupportData.proj()
	var spec: Dictionary = combat.game.spec if combat.game != null and "spec" in combat.game else {}
	if spec.has("runes"):
		for rid in spec.runes:
			for a in spec.runes[rid].abilities:
				var fam := SupportData._family_of(a)
				var row: Dictionary = P.operators.get(str(a.get("v4", {}).get("operator", "")), {})
				if fam != "" and not row.is_empty():
					var t: Array = _fam_tags.get_or_add(fam, [])
					for x in row.get("tags", []):
						if not str(x).begins_with("$") and not x in t:
							t.append(x)


func reset() -> void:
	ally.clear()
	enemy.clear()
	view.clear()
	state.clear()
	sup_tids.clear()
	_jolt_seen.clear()
	_produced.clear()
	_clear_enemy_modifiers()
	_acc = 0.0
	active = false
	_dirty = true


func invalidate() -> void:
	_dirty = true


func mode_changed(tid: int) -> void:
	if state.has(tid):
		state[tid].erase("selection")
	invalidate()


func step(dt: float) -> void:
	_acc += dt
	if _dirty or _acc >= float(P.refresh_s):
		refresh(maxf(_acc, dt))
		_acc = 0.0
		_dirty = false


func _supporters() -> Array:
	var out: Array = []
	for t in cb.game.towers:
		if is_instance_valid(t) and t.role() == "supporter" and not t.support_program.is_empty():
			out.append(t)
	out.sort_custom(func(a, b): return a.tid < b.tid)
	return out


func potency(s) -> float:
	var body: Dictionary = SupportData.bodies().get(s.body_id, {})
	var k := float(body.get("potency", 1.0)) * SupportData.grade_potency(s.body_grade)
	var m = cb.game.get("mods")
	if m != null and m.any("support_potency"):
		k = m.value("support_potency", k, {"body": s.body_id})
	return k * preload("res://scripts/meta/spec_towers.gd").power(cb.game, s)


## Tags an attacker really produces (rune tags, statuses, op families' mechanic tags, its body mechanic).
func produced(t) -> Array:
	var id: int = t.get_instance_id()
	var program: Dictionary = t.compiled
	var rune_tags := SupportData.rune_tags(cb.game.spec, str(t.rune.rune)) if t.rune != null else []
	var mech := Bodies.mechanic(t.body_id) if t.body_id != "" else ""
	var cached: Dictionary = _produced.get(id, {})
	if not cached.is_empty() and is_same(cached.program, program) and cached.rune_tags == rune_tags and cached.mechanic == mech:
		return cached.tags
	var out: Array = rune_tags.duplicate()
	for o in cb.game.rl.walk(program.get("ops", [])):
		for x in _fam_tags.get(str(o.family), []):
			if not x in out: out.append(x)
		var status := str(o.params.get("status", ""))
		if status != "" and not status in out:
			out.append(status)
			if status in DOTS and not "dot" in out: out.append("dot")
	for k in P.body_mechanics:
		if k != "doc" and str(P.body_mechanics[k]) == mech:
			for x in _fam_tags.get(str(k).get_slice(".", 0), []):
				if not x in out: out.append(x)
	_produced[id] = {"program": program, "rune_tags": rune_tags, "mechanic": mech, "tags": out}
	return out


static func _meets(have: Array, want: Array) -> bool:
	if want.is_empty() or "all" in want:
		return true
	for x in want:
		if x in have:
			return true
	return false


func _clear_enemy_modifiers() -> void:
	if cb == null or cb.game == null:
		return
	for e in cb.game.enemies:
		if is_instance_valid(e) and "sup_slow" in e:
			e.sup_slow = 0.0
			e.sup_armor = 0.0
			e.sup_heal = 0.0
			e.sup_control = 0.0



func refresh(dt: float) -> void:
	ally.clear()
	enemy.clear()
	var sups := _supporters()
	active = not sups.is_empty()
	sup_tids.clear()
	for t in cb.game.towers:
		if is_instance_valid(t) and t.role() == "supporter":
			sup_tids[t.tid] = true
	for k in _jolt_seen.keys():
		if cb.game.now - float(_jolt_seen[k]) > 6.0:
			_jolt_seen.erase(k)
	var keep: Dictionary = {}
	for s in sups:
		keep[s.tid] = true
	for k in view.keys():
		if not keep.has(k):
			view.erase(k)
			state.erase(k)
	_clear_enemy_modifiers()
	if not active:
		_produced.clear()
		return
	var now: float = cb.game.now
	var bm = cb.game.get("mods")
	var r_add: float = float(bm.flat("support_radius")) if bm != null and bm.any("support_radius") else 0.0   # ST12
	var ally_pts: Array = []
	var enemy_pts: Array = []
	var attackers := {}
	for t in cb.game.towers:
		if is_instance_valid(t) and t.role() == "attacker":
			ally_pts.append(Coverage.tower_pos(t))
			attackers[t.get_instance_id()] = true
	for id in _produced.keys():
		if not attackers.has(id):
			_produced.erase(id)
	for e in cb.alive():
		enemy_pts.append(Coverage.enemy_pos(e))
	# geometry first for independent providers, then the ones that read other supporters (overlap / triangle)
	var regs: Dictionary = {}
	for pass_i in 2:
		for s in sups:
			var body: Dictionary = SupportData.bodies()[s.body_id]
			var dep := str(body.coverage.provider) in ["overlap", "triangle"]
			if (pass_i == 0) == dep:
				continue
			var others: Array = []
			for o in sups:
				if o != s and regs.has(o.tid):
					others.append({"tower": o, "region": regs[o.tid]})
			if str(body.coverage.provider) == "triangle":
				others = sups.filter(func(o): return o != s).map(func(o): return {"tower": o, "region": regs.get(o.tid, {})})
			var st: Dictionary = state.get_or_add(s.tid, {})
			st["r_add"] = r_add
			regs[s.tid] = Coverage.region(cb.game, s, body, st, s.support_mode, ally_pts if s.support_mode == "ally" else enemy_pts, others, now)
	for s in sups:
		var body: Dictionary = SupportData.bodies()[s.body_id]
		var st: Dictionary = state.get_or_add(s.tid, {})
		var reg: Dictionary = regs[s.tid]
		# Aim hysteresis is shared across modes. Locks, switch delay and dwell
		# belong to this continuous selection of towers OR enemies.
		var key := [s.support_mode, s.body_id]
		if st.get("selection_key") != key or not st.has("selection"):
			st["selection_key"] = key
			st["selection"] = {}
		var targets: Array = Coverage.select(cb.game, s, body, st.selection, s.support_mode, reg, now, dt)
		var k := potency(s)
		var cond: Dictionary = {}
		if str(body.clock.get("kind", "")) == "threshold":
			cond = {"hp_below": float(body.clock.hp_below)}
		view[s.tid] = {"region": reg, "mode": s.support_mode, "missing_link": bool(reg.get("missing_link", false)),
			"targets": targets.map(func(x): return int(x[0].tid) if s.support_mode == "ally" else int(x[0].eid))}
		cb.count("support.refresh.%s" % s.support_mode)
		for x in targets:
			if s.support_mode == "ally":
				_apply_ally(s, x[0], k * float(x[1]), cond)
			else:
				_apply_enemy(s, x[0], k * float(x[1]), cond)
	_finish_enemies()


func _scale(b: Dictionary) -> float:
	return 1.0 if int(b.depth) == 0 else float(P.donor_grade_scale[clampi(int(b.grade), 1, 5) - 1])


## Per-branch eligibility on an attacker: depth 0 always; a graft needs its parent's tags (or a parent that grants them).
func _ally_ok(prog: Dictionary, have: Array) -> Array:
	var ok: Array = []
	for b in prog.branches:
		if int(b.parent) < 0:
			ok.append(true)
			continue
		var par: Dictionary = prog.branches[int(b.parent)]
		var granted := str(par.ally.get("kind", "")) == "extend" and bool(par.ally.get("grant", false)) and int(par.depth) > 0
		ok.append(bool(ok[int(b.parent)]) and (_meets(have, par.tags) or granted))
	return ok


func _rec_ally(tid: int) -> Dictionary:
	if not ally.has(tid):
		ally[tid] = {"amp": [], "ext": {}, "grants": {}, "transforms": {}, "speed": 0.0, "range": 0.0, "patch": {}, "src": {}, "conditional": {}}
	return ally[tid]


func _apply_ally(s, t, k: float, cond: Dictionary) -> void:
	var prog: Dictionary = s.support_program
	var ok := _ally_ok(prog, produced(t))
	var rec := _rec_ally(t.tid)
	rec.src[s.tid] = true
	if not cond.is_empty():
		rec = rec.conditional.get_or_add(s.tid, {"amp": rec.amp, "ext": {}, "grants": {}, "transforms": {}, "speed": 0.0, "range": 0.0, "patch": {}, "cond": cond})
	for i in prog.branches.size():
		if not ok[i]:
			continue
		var b: Dictionary = prog.branches[i]
		var o: Dictionary = b.ally
		var kk := k * _scale(b)
		match str(o.kind):
			"amp":
				rec.amp.append({"tags": o.tags, "pct": float(o.pct) * kk, "sid": s.tid, "cond": cond})
			"speed":
				rec.speed = minf(0.5, float(rec.speed) + float(o.pct) * kk)
			"range":
				rec.range = float(rec.range) + float(o.get("add", 0.0))
			"status_patch":
				var pt: Dictionary = rec.patch.get_or_add(str(o.status), {})
				for key in o.patch:
					pt[key] = float(pt.get(key, 0.0)) + float(o.patch[key]) * minf(kk, 2.0)
			"extend":
				var parent: Dictionary = prog.branches[int(b.parent)] if int(b.parent) >= 0 else {}
				var pfam := str(parent.get("ally", {}).get("family", "")) if int(b.depth) >= 2 else ""
				if pfam != "" and str(parent.ally.get("kind", "")) == "extend" and bool(o.get("grant", false)):
					# deep graft under an extend parent: runs inside the parent family's event (transform)
					_offer(rec.transforms, pfam, _lite_op(s, b, t, "transform"), kk, s.tid)
					cb.count("support.transform.built")
					continue
				var fam := str(o.family)
				var key := "%s|%s" % [fam, str(o.get("status", ""))]
				var e: Dictionary = rec.ext.get_or_add(key, {"add": {}, "mult": {}, "cond": cond, "src": s.tid})
				for pk in o.get("add", {}):
					var step := float(o.add[pk])
					var n := maxi(1, floori(absf(step) * kk / 1.5 + 0.0001)) * signi(int(step))
					e.add[pk] = clampi(int(e.add.get(pk, 0)) + n, -int(P.stack.add_cap), int(P.stack.add_cap))
				for pk in o.get("mult", {}):
					var m := 1.0 + (float(o.mult[pk]) - 1.0) * minf(kk, 2.0)
					e.mult[pk] = maxf(float(e.mult.get(pk, 1.0)), m)
				if bool(o.get("grant", false)) and (int(b.depth) > 0 or bool(o.get("native_grant", false))):
					var g := _lite_op(s, b, t, "grant")
					if g.is_empty(): continue
					for c in prog.branches:
						if int(c.parent) == prog.branches.find(b) and str(c.ally.get("kind", "")) == "extend" and bool(c.ally.get("grant", false)):
							var slot := str(b.get("own_slot", "jump"))
							g.slots.get_or_add(slot, []).append(_lite_op(s, c, t, "transform"))
					var strength := kk
					if bool(o.get("combine", false)) and not g.is_empty():
						strength = float(g.params.get("head_rate", g.params.get("r", 0.0)))
						g["combine_grant"] = true
					_offer(rec.grants, fam, g, strength, s.tid)


func _offer(d: Dictionary, fam: String, op: Dictionary, k: float, sid: int) -> void:
	if op.is_empty():
		return
	if not d.has(fam) or float(d[fam].k) < k:
		d[fam] = {"op": op, "k": k, "sid": sid}


## A light op from the branch's own ability (the donor's graft op, bound at the donor grade): counts capped, power ×.
func _lite_op(s, b: Dictionary, t, why: String) -> Dictionary:
	var a: Dictionary = b.get("def", {})
	var gops: Dictionary = a.get("graft", {}).get("ops", {})
	if gops.is_empty():
		return {}
	var rl = cb.game.rl
	var stats: Dictionary = rl.grade_stats(str(b.rune), int(b.grade))
	var el := str(t.rdef.get("element", "physical")) if t.rune != null else "physical"
	var key: String = gops.keys()[0]
	if str(gops[key].get("family", "")) == "ApplyStatus":
		el = str(rl.spec.runes[str(b.rune)].element)
	var d: Dictionary = rl._bind(gops[key], stats, el)
	var op: Dictionary = rl._make_op(d, "support.%d.%s.%s" % [s.tid, str(b.id), why], {"rune": str(b.rune), "grade": int(b.grade)}, 1, "event", "", "support.%d" % s.tid)
	var pw := float(P.grant.power) if why == "grant" else float(P.transform.share)
	for ck in P.grant.count_keys:
		if op.params.has(ck) and (op.params[ck] is int or op.params[ck] is float):
			op.params[ck] = mini(int(op.params[ck]), int(P.grant.count_cap))
	for pk in ["frac", "power", "pct", "dps", "amount"]:
		if op.params.has(pk) and (op.params[pk] is int or op.params[pk] is float):
			op.params[pk] = float(op.params[pk]) * pw
	if why == "transform" and op.params.has("r"):
		op.params.r = float(op.params.r) * float(P.transform.radius_mult)
	op.erase("every")
	op.params.erase("every")
	op["abilities"] = [str(b.ability)]
	op["support_src"] = s.tid
	op["supporter_generated"] = true
	op["support_kind"] = why
	return op


func _rec_enemy(e) -> Dictionary:
	if not enemy.has(e.eid):
		enemy[e.eid] = {"vuln": [], "slow": 0.0, "armor": 0.0, "heal": 0.0, "control": 0.0, "events": [], "src": {}, "e": e}
	return enemy[e.eid]


func _apply_enemy(s, e, k: float, cond: Dictionary) -> void:
	var prog: Dictionary = s.support_program
	var rec := _rec_enemy(e)
	rec.src[s.tid] = true
	var win := float(P.branch.window_s)
	for i in prog.branches.size():
		var b: Dictionary = prog.branches[i]
		var o: Dictionary = b.enemy
		var kk := k * _scale(b)
		var par: Dictionary = prog.branches[int(b.parent)] if int(b.parent) >= 0 else {}
		# depth 0: no history condition; depth 1: took parent-tag damage within window_s; deep children under an event
		# parent only run inside that parent's event (collected below), never on their own.
		if int(b.depth) >= 2 and str(par.get("enemy", {}).get("kind", "")) in SupportData.ENEMY_EVENT_KINDS:
			continue
		var c := cond.duplicate()
		if int(b.depth) >= 1:
			c["seen"] = par.tags
			c["window"] = win
		var kids: Array = []
		for j in prog.branches.size():
			if int(prog.branches[j].parent) == i:
				kids.append({"kind": str(prog.branches[j].enemy.kind), "o": prog.branches[j].enemy, "k": k * _scale(prog.branches[j]), "id": str(prog.branches[j].id)})
		match str(o.kind):
			"vuln":
				rec.vuln.append({"tags": o.tags, "pct": float(o.pct) * kk, "sid": s.tid, "cond": c})
			"slow", "armor_down", "heal_cut", "control_taken":
				if _cond_ok(c, e):
					var f: String = {"slow": "slow", "armor_down": "armor", "heal_cut": "heal", "control_taken": "control"}[str(o.kind)]
					rec[f] = maxf(float(rec[f]), float(o.pct) * kk)
			"hop_refund", "jolt":
				rec.events.append({"kind": str(o.kind), "sid": s.tid, "cond": c, "k": kk, "kids": kids, "id": str(b.id), "o": o})


func _finish_enemies() -> void:
	var S: Dictionary = P.stack
	for eid in enemy:
		var r: Dictionary = enemy[eid]
		var e = r.e
		if not is_instance_valid(e) or not "sup_slow" in e:
			continue
		e.sup_slow = minf(float(S.slow_cap), float(r.slow))
		e.sup_armor = minf(float(S.armor_cap), float(r.armor))
		e.sup_heal = minf(float(S.heal_cap), float(r.heal))
		e.sup_control = minf(float(S.control_cap), float(r.control))
		if float(r.slow) > 0.0: cb.count("support.enemy.slow")


func _cond_ok(c: Dictionary, e) -> bool:
	if c.is_empty():
		return true
	if c.has("hp_below") and (e == null or e.max_hp <= 0.0 or e.hp / e.max_hp > float(c.hp_below)):
		return false
	if c.has("seen"):
		if e == null or not e.has_meta("sup_seen"):
			return false
		var seen: Dictionary = e.get_meta("sup_seen")
		var ok := false
		for tag in c.seen:
			if tag == "all" or cb.game.now - float(seen.get(tag, -INF)) <= float(c.window):
				ok = true
				break
		if not ok:
			return false
	return true


# ------------------------------------------------------------------ queries (combat hot paths)

func hit_tags(element: String, ctx: Dictionary) -> Array:
	var tags: Array = [element]
	var se := str(ctx.get("source_effect", ""))
	if se != "":
		var s := se.get_slice("|", 0)
		tags.append(s)
		if s in DOTS: tags.append("dot")
	if bool(ctx.get("summon_attack", false)) or bool(ctx.get("mini_attack", false)):
		tags.append("summon")
	return tags


## Damage multiplier for one hit of `ctx.tower` on `e` (amp × vulnerability); credits the added share to supporters.
## Also records which tags `e` was just hit with (enemy-mode branch predicate "took X damage in the last T s").
func damage_factor(e, amount: float, element: String, ctx: Dictionary) -> float:
	var tags := hit_tags(element, ctx)
	var seen: Dictionary = e.get_meta("sup_seen") if e.has_meta("sup_seen") else {}
	for tg in tags:
		seen[tg] = cb.game.now
	e.set_meta("sup_seen", seen)
	var tid := int(ctx.get("tower", -1))
	var amp := 0.0
	var vul := 0.0
	var shares: Dictionary = {}
	if ally.has(tid):
		for a in ally[tid].amp:
			if _meets(tags, a.tags) and _cond_ok(a.cond, e):
				amp += float(a.pct)
				shares[a.sid] = float(shares.get(a.sid, 0.0)) + float(a.pct)
		amp = minf(amp, float(P.stack.amp_cap))
	if enemy.has(e.eid):
		for v in enemy[e.eid].vuln:
			if _meets(tags, v.tags) and _cond_ok(v.cond, e):
				vul += float(v.pct)
				shares[v.sid] = float(shares.get(v.sid, 0.0)) + float(v.pct)
		vul = minf(vul, float(P.stack.vuln_cap))
	var tv := timed_factor(e, tags)
	if tv > 0.0:
		vul = minf(vul + tv, float(P.stack.vuln_cap))
	var dual_mult := 1.0
	var bm = cb.game.get("mods") if cb != null and cb.game != null else null
	if bm != null and ally.has(tid) and (ally[tid].src as Dictionary).size() >= 2 and bm.has_entry("v3_support_dual_bond"):
		dual_mult = float(bm.entry_params("v3_support_dual_bond").get("dmg_mult", 1.15))
		cb.count("v3.support_dual_bond")
	if amp <= 0.0 and vul <= 0.0 and dual_mult == 1.0:
		return 1.0
	var f := (1.0 + amp) * (1.0 + vul) * dual_mult
	var added := amount * (f - 1.0)
	var tot := 0.0
	for sid in shares: tot += float(shares[sid])
	for sid in shares:
		var part := added * float(shares[sid]) / maxf(1e-9, tot)
		cb.count("support.%d" % int(sid), part)
		cb.ledger.support(int(sid), part)
	if amp > 0.0: cb.count("support.amp")
	if vul > 0.0: cb.count("support.vuln")
	return f


func _ext_for(tid: int, fam: String, status: String, target) -> Dictionary:
	var out := {"add": {}, "mult": {}}
	if not ally.has(tid):
		return out
	var key := "%s|%s" % [fam, status]
	for row in _ally_for(tid, target):
		var e: Dictionary = row.ext.get(key, {})
		for k in e.get("add", {}):
			out.add[k] = clampi(int(out.add.get(k, 0)) + int(e.add[k]), -int(P.stack.add_cap), int(P.stack.add_cap))
		for k in e.get("mult", {}):
			out.mult[k] = maxf(float(out.mult.get(k, 1.0)), float(e.mult[k]))
	return out


func _ally_for(tid: int, target) -> Array:
	if not active or not ally.has(tid): return []
	var rec: Dictionary = ally[tid]
	var out := [rec]
	for row in rec.get("conditional", {}).values():
		if _cond_ok(row.cond, target): out.append(row)
	return out


## Propagator / field params with the attacker's support extensions (the dict itself when nothing applies).
func patch_params(p: Dictionary, params: Dictionary, ctx: Dictionary, target = null) -> Dictionary:
	if not active or bool(p.get("supporter_generated", false)):
		return params
	var e := _ext_for(int(ctx.get("tower", -1)), str(p.family), "", target)
	if e.add.is_empty() and e.mult.is_empty():
		return params
	var q: Dictionary = params.duplicate()
	for k in e.add:
		if q.has(k):
			q[k] = maxi(0, int(q[k]) + int(e.add[k]))
	for k in e.mult:
		if q.has(k) and (q[k] is float or q[k] is int):
			q[k] = float(q[k]) * float(e.mult[k])
	cb.count("support.extend.%s" % str(p.family))
	return q


## ApplyStatus params with the attacker's support (status extensions + status patches of transform abilities).
func status_params(o: Dictionary, p: Dictionary, ctx: Dictionary, target = null) -> Dictionary:
	if not active or bool(o.get("supporter_generated", false)):
		return p
	var tid := int(ctx.get("tower", -1))
	if not ally.has(tid):
		return p
	var s := str(p.get("status", ""))
	var e := _ext_for(tid, "ApplyStatus", s, target)
	var pt := {}
	for row in _ally_for(tid, target):
		var patch: Dictionary = row.patch.get(s, {})
		for key in patch: pt[key] = float(pt.get(key, 0.0)) + float(patch[key])
	if e.add.is_empty() and e.mult.is_empty() and pt.is_empty():
		return p
	var q: Dictionary = p.duplicate()
	for k in e.add:
		if q.has(k):
			q[k] = maxi(2 if k in ["threshold", "max"] else 0, int(q[k]) + int(e.add[k]))
	for k in e.mult:
		if q.has(k) and (q[k] is float or q[k] is int):
			q[k] = float(q[k]) * float(e.mult[k])
	for k in pt:
		if k == "extra_max_stacks":
			q[k] = int(q.get(k, 0)) + maxi(1, roundi(float(pt[k])))
		elif k in ["contagion_n", "echo_n", "max_int"]:
			var base := int(q.get(k, 1 if k == "max_int" else 0))
			q[k] = base + maxi(1, roundi(float(pt[k])))
		else:
			q[k] = float(q.get(k, 0.0)) + float(pt[k])
	cb.count("support.status.%s" % s)
	return q


## Root attack event of an attacker: grants for families it does not have yet (0→1).
func with_grants(ops: Array, ctx: Dictionary, target = null) -> Array:
	var tid := int(ctx.get("tower", -1))
	if not active or not ally.has(tid) or int(ctx.get("gen", 0)) != 0 or not bool(ctx.get("direct_hit", false)) or str(ctx.get("source_effect", "")) != "" or ctx.has("support_granted"):
		return ops
	ctx["support_granted"] = true
	var have: Dictionary = {}
	for o in cb.game.rl.walk(ops):
		have[str(o.family) + "|" + str(o.params.get("status", ""))] = true
	var out: Array = ops
	var grants := _best_offers(tid, "grants", target)
	for fam in grants:
		var g: Dictionary = grants[fam]
		var key := str(fam) + "|" + str(g.op.params.get("status", ""))
		if have.has(key) and not bool(g.op.get("combine_grant", false)):
			continue
		if out == ops:
			out = ops.duplicate()
		out.append(g.op)
		cb.count("support.grant.%s" % str(fam))
	return out


## Deep-graft transforms on an attacker's existing op of this family (ran inside that op's event slot).
func transform_ops(p: Dictionary, ctx: Dictionary, target = null) -> Array:
	var tid := int(ctx.get("tower", -1))
	if not active or not ally.has(tid) or bool(p.get("supporter_generated", false)):
		return []
	var t: Dictionary = _best_offers(tid, "transforms", target).get(str(p.family), {})
	if t.is_empty():
		return []
	cb.count("support.transform")
	return [t.op]


func _best_offers(tid: int, field: String, target) -> Dictionary:
	var out := {}
	for row in _ally_for(tid, target):
		for family in row[field]:
			var offer: Dictionary = row[field][family]
			_offer(out, family, offer.op, offer.k, offer.sid)
	return out


func speed_mult(tid: int, target = null) -> float:
	var speed := 0.0
	for row in _ally_for(tid, target): speed += float(row.speed)
	return 1.0 + minf(0.5, speed)


func range_add(tid: int) -> float:
	return float(ally[tid].range) if active and ally.has(tid) else 0.0


## Integer extension of an attacker body's own mechanic (Ricochet bounces, Prism split, Piercer line).
func body_extra(tid: int, mech: String, target = null) -> int:
	if not active or not ally.has(tid):
		return 0
	for k in P.body_mechanics:
		if k != "doc" and str(P.body_mechanics[k]) == mech:
			var fam: String = str(k).get_slice(".", 0)
			var key: String = str(k).get_slice(".", 1)
			var e: Dictionary = _ext_for(tid, fam, "", target)
			if not e.is_empty() and e.add.has(key):
				return int(e.add[key])
	return 0


## Enemy-mode Bounce: an attacker's hop leaving `from` is free when a covering supporter's hop_refund branch accepts
## `from` (its parent predicate). Returns the event record ({} = normal hop). Never creates a hop for a hop-less attack.
func hop_free(from, ctx: Dictionary) -> Dictionary:
	if not active or from == null or not enemy.has(from.eid):
		return {}
	for ev in enemy[from.eid].events:
		if str(ev.kind) == "hop_refund" and _cond_ok(ev.cond, from):
			cb.count("support.hop_refund")
			return ev
	return {}


## Children of an enemy event branch, run on that event's landing target (Bounce → Crater: Sarsıntı on the hop).
func run_event_kids(ev: Dictionary, target, ctx: Dictionary) -> void:
	for kd in ev.get("kids", []):
		if str(kd.kind) == "jolt":
			jolt(target, int(ev.sid), str(ctx.get("hit_uid", "")) + "|" + str(kd.id))
		elif str(kd.kind) == "vuln" and target != null:
			var tl: Array = target.get_meta("sup_timed") if target.has_meta("sup_timed") else []
			tl.append({"tags": kd.o.tags, "pct": float(kd.o.pct) * float(kd.k), "until": cb.game.now + float(P.branch.window_s), "sid": int(ev.sid)})
			target.set_meta("sup_timed", tl)


## First-graft event ops on a covered enemy hit by an attacker's direct hit (e.g. a Stagger / impact branch → Sarsıntı).
func on_direct_hit(e, ctx: Dictionary) -> void:
	if not active or e == null or not enemy.has(e.eid) or not bool(ctx.get("direct_hit", false)) or int(ctx.get("gen", 0)) != 0:
		return
	for ev in enemy[e.eid].events:
		if str(ev.kind) == "jolt" and _cond_ok(ev.cond, e):
			var cd := float(ev.o.get("cooldown_s", 2.5))
			var key := "%d|%d" % [int(e.eid), int(ev.sid)]
			if cb.game.now - float(_jolt_seen.get(key, -INF)) >= cd:
				_jolt_seen[key] = cb.game.now
				if jolt(e, int(ev.sid), str(ctx.get("hit_uid", ""))):
					run_event_kids(ev, e, ctx)


## Sarsıntı (Jolt): a micro stop, then speed eases back over recover_s (enemy.jolt_factor). Merges while the enemy
## is still mostly stopped; the stop goes through combat.control_dur (resistance, cc grace).
func jolt(e, sid: int, uid: String) -> bool:
	if e == null or not e.alive or not "jolt_t0" in e:
		return false
	var dk := "%d|%d|%s" % [int(e.eid), sid, uid]
	if _jolt_seen.has(dk):
		return false
	_jolt_seen[dk] = cb.game.now
	var J: Dictionary = P.jolt
	if e.jolt_factor(cb.game.now) < float(J.merge_below):
		cb.count("support.jolt.merged")
		return false
	var stop: float = cb.control_dur(e, float(J.stop_s))
	if stop <= 0.0:
		cb.count("support.jolt.resisted")
		return false
	e.jolt_t0 = cb.game.now
	e.jolt_stop = stop
	e.jolt_rec = float(J.recover_s) * stop / float(J.stop_s)
	cb.count("support.jolt")
	cb.count("support.jolt.%d" % sid)
	if cb.game.vfx != null and cb.game.vfx.has_method("event"):
		cb.game.vfx.event("support_jolt", e.global_position, "physical")     # placeholder VFX hook (view only)
	return true


func timed_factor(e, tags: Array) -> float:
	if not e.has_meta("sup_timed"):
		return 0.0
	var tl: Array = e.get_meta("sup_timed")
	var v := 0.0
	var keep: Array = []
	for x in tl:
		if float(x.until) >= cb.game.now:
			keep.append(x)
			if _meets(tags, x.tags):
				v += float(x.pct)
	e.set_meta("sup_timed", keep)
	return v
