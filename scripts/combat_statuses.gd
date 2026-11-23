extends RefCounted
## Stateless Crafting Engine V4 status, DoT, threshold-counter, death-differentiation,
## link-graph, cadence-ramp and ally-ward runtime extracted from scripts/combat.gd (R-1).
## Zero member variables, zero preload cycles, zero rune-pair branches.

const SpecCombat := preload("res://scripts/meta/spec_combat.gd")
const Artifact := preload("res://scripts/artifact_effects.gd")
const SummonRuntime := preload("res://scripts/summon_runtime.gd")
const Crit := preload("res://scripts/crit.gd")

const TIME_DOTS := ["burn", "poison", "imprint"]
const DOTS := ["burn", "poison", "bleed", "imprint"]


# ------------------------------------------------------------------ status application

static func apply_status(cb, e, o: Dictionary, ctx: Dictionary, stacks := 1) -> void:
	if cb._shield_delivery(e, ctx):
		cb.count("shield.blocked_status")
		return
	o = cb.effects.status_op(o, ctx)
	var p: Dictionary = cb.mods_status_params(o, cb.effects.status_params(o), ctx)     # ST3 build modifiers + crit duration
	for row in cb.INTER.values():
		if row.on == "ApplyStatus:" + str(p.status) and row.effect.has("pct_mult") and cb._interaction_target(e, row.if_target):
			p = p.duplicate(true)
			p["pct"] = float(p.get("pct", 0.0)) * float(row.effect.pct_mult)
	var s: String = p.status
	var key: String = s + "|" + o.uid
	if s in DOTS or s in ["mana_mark", "harvest", "focus", "prime"]:
		key = "%s|t%d|%s" % [s, int(ctx.tower), o.uid]
	var hit_uid := str(ctx.get("valid_hit_uid", ctx.get("hit_uid", "")))
	if s in ["cold", "charge"] and contact_seen(e, key, hit_uid):
		cb.count("threshold.deduped")
		return
	cb.count("status." + s)
	if cb.intent_measure and s == "burn" and ctx.get("intent_chain", false):
		cb.count("intent.chain_burn_applied")
	if ctx.get("mini_attack", false):
		cb.count("mini_payload.status." + s)
	var cur = e.st.get(key)
	var artifact_before: int = int(cur.get("stacks", cur.get("int", 0))) if cur else 0
	var now: float = cb.game.now
	var app_dur := float(p.get("dur", 0.0))
	if s in ["slow", "wet", "shred", "blind", "lit", "conductive", "cold", "prime"]:
		cb.ledger.cc(int(ctx.tower), s, app_dur, str(o.get("uid", "")))
	match s:
		"burn", "poison", "bleed", "imprint":
			app_dur = apply_dot(cb, e, key, cur, o, p, ctx, stacks)
		"prime":
			# K-V4-03: generic PrimeStatus in host element; never sets Wet or cross-element Wet interactions.
			e.st[key] = {
				"op": o,
				"left": float(p.get("dur", 3.0)),
				"prime_bonus": float(p.get("prime_bonus", 0.25)),
				"consume_on_hit": bool(p.get("consume_on_hit", true)),
				"element": str(p.get("element", "")),
				"tower": int(ctx.tower),
			}
			var ps: Array = o.slots.get("apply", [])
			if not ps.is_empty():
				cb.run_event(ps, e, e.tile_pos(), cb.host_ctx(ctx, o))
		"slow", "wet", "shred", "blind", "lit", "conductive":
			e.st[key] = {
				"op": o,
				"pct": float(p.get("pct", 0.0)),
				"left": float(p.dur),
				"control_resist_down": float(p.get("control_resist_down", 0.0)),
				"slow_pct": float(p.get("slow_pct", 0.0)),
				"support_down": float(p.get("support_down", 0.0)),
				"tower": int(ctx.tower), "element": cb.visual_element(o, ctx),
			}
			if s == "conductive" and bool(p.get("link_graph", false)):
				register_link_node(cb, int(ctx.tower), e, str(o.uid), float(p.dur), float(p.get("link_range", 2.5)))
			var subs: Array = o.slots.get("apply", []) + o.slots.get("lit", []) + o.slots.get("conduct", [])
			if not subs.is_empty():
				cb.run_event(subs, e, e.tile_pos(), cb.host_ctx(ctx, o))
		"focus", "harvest":
			e.st[key] = {"op": o, "left": float(p.dur), "tower": int(ctx.tower), "power": float(ctx.power), "element": cb.visual_element(o, ctx)}
			if s == "harvest":
				e.st[key]["applied_hit_uid"] = hit_uid
			var fs: Array = o.slots.get("mark", [])
			if s == "focus" and not fs.is_empty():
				cb.run_event(fs, e, e.tile_pos(), cb.host_ctx(ctx, o))
			if s == "focus":
				cb.game.vfx.focus(e)
		"mana_mark":
			if not cur:
				cb.marks_live += 1
				cb.game.vfx.mark(e, float(p.r), float(p.dur), cb.visual_element(o, ctx, "arcane"))
				e.st[key] = {"op": o, "left": float(p.dur), "tower": int(ctx.tower), "element": cb.visual_element(o, ctx, "arcane")}
			else:
				cur.left = maxf(float(cur.left), float(p.dur))
			var ms: Array = o.slots.get("mark", [])
			if not ms.is_empty():
				cb.run_event(ms, e, e.tile_pos(), cb.host_ctx(ctx, o))
		"stun":
			var sd := control_dur(cb, e, float(p.dur) * e.control_factor())
			if sd > 0.0:
				e.stun_until = maxf(e.stun_until, now + sd)
				cb.game.vfx.stun(e)
				cb.count("stun")
				cb.ledger.cc(int(ctx.tower), "stun", sd, str(o.get("uid", "")))
				var ss: Array = o.slots.get("stun", [])
				if not ss.is_empty():
					cb.run_event(ss, e, e.tile_pos(), cb.host_ctx(ctx, o))
		"cold":
			if not cur:
				cur = {"op": o, "stacks": 0, "left": cb.effects.duration(4.0)}
				e.st[key] = cur
			cur.stacks += int(p.per_hit)
			cur.left = cb.effects.duration(4.0)
			var thr := int(p.threshold) - (int(cb.INTER.wet_freezes_faster.effect.threshold_minus) if e.has("wet") else 0)
			if float(p.get("freeze", 0)) > 0 and cb.effects.effective(e, int(cur.stacks)) >= maxi(1, thr):
				cur.stacks = 0
				freeze(cb, e, o, float(p.freeze), ctx, false)
				if float(p.get("nova_r", 0)) > 0:
					cb.game.vfx.area(e.global_position, float(p.nova_r), "ice")
					for n in cb.alive():
						if n != e and cb.dist_t(n, e) <= float(p.nova_r):
							freeze(cb, n, o, float(p.freeze) * 0.5, ctx, true)
							var ns: Array = o.slots.get("nova", [])
							if not ns.is_empty():
								cb.run_event(ns, n, n.tile_pos(), cb.child_ctx(ctx, ctx.gen, 1.0))
		"charge":
			if not cur:
				cur = {"op": o, "stacks": 0, "left": cb.effects.duration(4.0)}
				e.st[key] = cur
			cur.stacks += 1
			cur.left = cb.effects.duration(4.0)
			if cb.effects.effective(e, int(cur.stacks)) >= int(p.max):
				cb.count("threshold.charge")
				cur.stacks = 0
				var el := str(p.get("element", "electric"))
				cb.game.vfx.burst(e.global_position, el, 1.4)
				cb.deal(e, float(p.burst) * cb.pressure_hit(o, ctx) * Crit.hit_mult(cb.game, o, ctx) * cb.mods_damage(o, ctx, false), el, ctx)
				if e.alive and float(p.get("stun", 0)) > 0:
					var dsd := control_dur(cb, e, cb.effects.duration(float(p.stun)) * e.control_factor())
					if dsd > 0.0:
						e.stun_until = maxf(e.stun_until, now + dsd)
						cb.count("stun.discharge")
						cb.ledger.cc(int(ctx.tower), "stun", dsd, str(o.get("uid", "")))
				var ds: Array = o.slots.get("discharge", [])
				if not ds.is_empty() and e.alive:
					cb.run_event(ds, e, e.tile_pos(), cb.host_ctx(ctx, o))
	if cb.intent_measure and s == "poison" and e.st.has(key) and int(e.st[key].stacks) >= int(p.get("max_stacks", 1)):
		cb.intent_actor(e).poison_cap = true
	cb.effects.applied(e, o, ctx, artifact_before)


## K-V4-03: consume strongest active PrimeStatus on damage delivery, returning 1.0 + prime_bonus.
static func consume_prime(cb, e, element: String, tower: int) -> float:
	var best_key := ""
	var best_bonus := 0.0
	var consume := true
	for k in e.st.keys():
		if not str(k).begins_with("prime|"):
			continue
		var v: Dictionary = e.st[k]
		if float(v.get("left", 0.0)) <= 0.0 or v.element != element or int(v.tower) != tower:
			continue
		var b := float(v.get("prime_bonus", 0.25))
		if b > best_bonus or (b == best_bonus and str(k) > best_key):
			best_bonus = b
			best_key = str(k)
			consume = bool(v.get("consume_on_hit", true))
	if best_key == "":
		return 1.0
	cb.count("prime.consume")
	if consume:
		e.st.erase(best_key)
	return 1.0 + best_bonus


static func contact_seen(e, key: String, uid: String) -> bool:
	if uid == "":
		return false
	var receipts: Dictionary = e.get_meta("contact_receipts", {})
	var seen: Dictionary = receipts.get_or_add(key, {})
	if seen.has(uid):
		return true
	seen[uid] = true
	e.set_meta("contact_receipts", receipts)
	return false


## K-V4-05: generic ThresholdCounter payload (e.g. Blood G4 Rupture on non-DoT/utility hosts).
static func threshold_counter(cb, e, o: Dictionary, ctx: Dictionary) -> void:
	if not e.alive:
		return
	var p: Dictionary = o.params
	var key := "%d|%s|%d" % [int(ctx.tower), str(o.uid), int(e.eid)]
	var rec: Dictionary = cb.threshold_counters.get(key, {"count": 0})
	var hit_uid := str(ctx.get("valid_hit_uid", ctx.get("hit_uid", "")))
	if contact_seen(e, "counter|" + key, hit_uid):
		cb.count("threshold.deduped")
		return
	rec["count"] = int(rec.get("count", 0)) + 1
	var thr := maxi(1, int(p.get("threshold", 3)))
	thr = cb.mods_threshold(thr, "counter", o, ctx)          # ST3 Threshold Master (never below 2)
	if int(rec.count) >= thr:
		rec.count = 0
		cb.threshold_counters[key] = rec
		cb.count("threshold.counter")
		if str(p.get("counter_kind", "")) == "rupture":
			cb.count("rupture")
			if cb.intent_measure:
				cb.count("intent.rupture")
		var el := str(p.get("element", "arcane"))
		cb.game.vfx.burst(e.global_position, el, 1.2)
		cb.deal(e, float(p.get("burst", 0.0)) * cb.pressure_hit(o, ctx) * Crit.hit_mult(cb.game, o, ctx) * cb.mods_damage(o, ctx, false), el, ctx)
		var rs: Array = o.slots.get("rupture", [])
		if not rs.is_empty() and e.alive:
			cb.run_event(rs, e, e.tile_pos(), cb.child_ctx(ctx, ctx.gen, 1.0))
	else:
		cb.threshold_counters[key] = rec


# ------------------------------------------------------------------ generic DoT records

static func apply_dot(cb, e, key: String, cur, o: Dictionary, p: Dictionary, ctx: Dictionary, stacks: int) -> float:
	# A DoT tick's propagated carry must never self-refresh/resurrect its own origin or ping-pong refresh an existing copy of the same DoT.
	if str(ctx.get("source_effect", "")) == key and (int(ctx.get("source_target_eid", -1)) == int(e.eid) or (cur != null and not ctx.get("propagation_lineage", {}).is_empty())):
		return 0.0
	var s: String = p.status
	var dur := float(p.get("dur", 3.0))
	if s == "burn" and cb._spec() != null:
		var fire: float = cb._burn_fx(e, key, cur, p, ctx, dur)
		if fire < 0.0:
			return 0.0
		dur = fire
	if s == "burn" and e.has("wet"):
		dur *= float(cb.INTER.wet_douses_burn.effect.duration_mult)
		for k in e.st.keys():
			if k.begins_with("wet|"):
				e.st.erase(k)
		cb.game.vfx.puff(e.global_position, Color(0.9, 0.95, 1.0))
	var max_st := dot_max_stacks(p)
	var add := maxi(1, stacks)
	var sm: float = Crit.stack_mult(cb.game, o, ctx) if Crit.enabled(cb.game) else 1.0     # ST3: this application's crit
	if cur == null:
		var n := mini(max_st, add)
		var timers: Array = []
		var mults: Array = []
		for i in n:
			timers.append(dur)
			mults.append(sm)
		cur = {
			"op": o, "dps": float(p.get("dps", 0.0)), "per_tile": float(p.get("per_tile", 0.0)), "stack_left": timers,
			"stacks": n, "left": dur, "int": 1, "rate": cb.tick_rate(int(ctx.tower), o), "gen": int(ctx.gen), "tower": int(ctx.tower),
			"spread": false, "ticks": 0, "acc": 0.0, "wacc": 0.0, "age": 0.0, "last_drop_pos": e.tile_pos(), "last_drop_t": cb.game.now,
			"element": dot_element(p), "power": 1.0,
			"propagation_lineage": ctx.get("propagation_lineage", {}).duplicate(),
		}
		# ST3 fields only when they matter: records of crit-free / modifier-free runs stay byte-identical to before
		if sm != 1.0: cur["stack_mult"] = mults
		if max_st != dot_max_stacks(o.params): cur["max_st"] = max_st
		if str(ctx.get("intent_via", "")) != "":
			cur["via"] = str(ctx.intent_via)
		cur["next"] = dot_interval(cur)
		e.st[key] = cur
		var th0 := max_st
		if max_st > 1 and ((th0 > 1 and cb.effects.effective(e, n) >= th0) or (Artifact.has(cb.game, "L04") and cb.effects.effective(e, n) >= th0)):
			dot_threshold(cb, e, cur, ctx)
		if s == "poison" and cb._fx("poison.threshold_mark"):
			cb._poison_mark(e, cur, max_st)
		return dur
	var was: int = cur.stack_left.size()
	var track: bool = cur.has("stack_mult") or sm != 1.0
	var mults: Array = stack_mults(cur) if track else []
	if max_st != dot_max_stacks(o.params) or cur.has("max_st"): cur["max_st"] = maxi(int(cur.get("max_st", 1)), max_st)
	for i in add:
		if cur.stack_left.size() < max_st:
			cur.stack_left.append(dur)
			if track: mults.append(sm)
		elif max_st == 1:
			if track and dur >= float(cur.stack_left[0]):
				mults[0] = sm          # the newer application owns the refreshed stack (its crit or not)
			cur.stack_left[0] = maxf(float(cur.stack_left[0]), dur)
		elif float(p.get("persist", 0.0)) > 0.0:
			var oldest := 0
			for j in cur.stack_left.size():
				if float(cur.stack_left[j]) < float(cur.stack_left[oldest]):
					oldest = j
			cur.stack_left[oldest] = minf(dur, float(cur.stack_left[oldest]) + float(p.persist) * dur)
			if track: mults[oldest] = maxf(float(mults[oldest]), sm)
			cb.count("dot.persist")
			var rs: Array = o.slots.get("refresh", [])
			if not rs.is_empty():
				cb.run_event(rs, e, e.tile_pos(), cb.child_ctx(ctx, ctx.gen, 1.0))
		elif s == "poison" and cb._fx("poison.intensify") and int(cur.get("spec_int_add", 0)) < int(cb._fxp("poison.intensify", "max_add", 2)):
			cur["spec_int_add"] = int(cur.get("spec_int_add", 0)) + 1
			cur.int = int(cur.int) + 1
			cb.count("poison.intensify")
		else:
			cb.count("dot.capped")
	if track: cur["stack_mult"] = mults
	cur.dps = maxf(float(cur.dps), float(p.get("dps", 0.0)))
	cur.per_tile = maxf(float(cur.per_tile), float(p.get("per_tile", 0.0)))
	cur.gen = mini(int(cur.gen), int(ctx.gen))
	# An independent application clears ancestor wave/splash propagation locks; copied statuses stay locked against re-centering.
	var prev_plin: Dictionary = cur.get("propagation_lineage", {})
	var next_plin: Dictionary = ctx.get("propagation_lineage", {})
	var inter_plin: Dictionary = {}
	for k in prev_plin:
		if next_plin.has(k):
			inter_plin[k] = true
	cur["propagation_lineage"] = inter_plin
	cur.stacks = cur.stack_left.size()
	cur.left = max_left(cur)
	var th := max_st
	if th > 1 and was < th and cb.effects.effective(e, int(cur.stacks)) >= th:
		dot_threshold(cb, e, cur, ctx)
	if s == "poison" and cb._fx("poison.threshold_mark"):
		cb._poison_mark(e, cur, max_st)
	return dur


static func dot_max_stacks(p: Dictionary) -> int:
	return maxi(1, int(p.get("max_stacks", 1)) + int(p.get("extra_max_stacks", 0)))


## ST3: per-stack crit multipliers, always the same length as stack_left (1.0 = a normal stack). Records without a crit
## stack carry no list at all (returned virtually, not written).
static func stack_mults(v: Dictionary) -> Array:
	var n: int = (v.stack_left as Array).size()
	if not v.get("stack_mult") is Array:
		var ones: Array = []
		ones.resize(n)
		ones.fill(1.0)
		return ones
	var m: Array = v.stack_mult
	while m.size() < n: m.append(1.0)
	if m.size() > n: m = m.slice(0, n)
	v["stack_mult"] = m
	return m


## Mean stored multiplier of the stacks that tick (exactly 1.0 without crits).
static func stack_crit_mean(v: Dictionary) -> float:
	if not v.get("stack_mult") is Array:
		return 1.0
	var m := stack_mults(v)
	if m.is_empty():
		return 1.0
	var s := 0.0
	for x in m: s += float(x)
	return s / float(m.size())


static func dot_element(p: Dictionary) -> String:
	if p.has("element") and str(p.element) != "":
		return str(p.element)
	return {"burn": "fire", "poison": "poison", "bleed": "blood"}.get(str(p.status), "arcane")


static func dot_interval(v: Dictionary) -> float:
	var p: Dictionary = v.op.params
	var accel := float(p.get("accel", 1.0))
	if accel <= 0.0:
		accel = 1.0
	var iv := float(p.get("interval", 1.0)) / maxf(0.01, float(v.get("rate", 1.0))) * pow(accel, maxi(0, int(v.stacks) - 1))
	var cr := float(p.get("cadence_ramp", 0.0))
	if cr > 0.0:
		var steps: float = floorf(float(v.get("age", 0.0)) / maxf(0.1, float(p.get("cadence_step_s", 2.0))))
		var speed_up := 1.0 + minf(float(p.get("cadence_cap", 0.6)), cr * steps)
		iv /= maxf(1.0, speed_up)
	return maxf(0.05, iv)


static func max_left(v: Dictionary) -> float:
	var m := 0.0
	for x in v.stack_left:
		m = maxf(m, float(x))
	return m


static func dot_threshold(cb, e, v: Dictionary, ctx: Dictionary) -> void:
	cb.count("threshold." + str(v.op.params.status))
	var ts: Array = v.op.slots.get("threshold", [])
	if not ts.is_empty():
		cb.run_event(ts, e, e.tile_pos(), cb.child_ctx(ctx, ctx.gen, 1.0))


static func dot_intensify(cb, e, v: Dictionary, ctx: Dictionary) -> void:
	var p: Dictionary = v.op.params
	var mi := int(p.get("max_int", 1))
	if mi > 1:
		var was := int(v.int)
		v.int = mini(mi, int(v.int) + 1)
		if was < mi and cb.effects.effective(e, int(v.int)) >= mi:
			cb.count("threshold.intensity")
			var bs: Array = v.op.slots.get("threshold", []) if str(p.status) == "bleed" else []
			if not bs.is_empty():
				cb.run_event(bs, e, e.tile_pos(), cb.child_ctx(ctx, ctx.gen, 1.0))
			if float(p.get("rupture", 0)) > 0:
				rupture(cb, e, v, ctx)
	elif float(p.get("rupture", 0)) > 0 and int(p.get("rupture_every", 0)) > 0:
		v["rcount"] = int(v.get("rcount", 0)) + 1
		if int(v.rcount) % int(p.rupture_every) == 0:
			rupture(cb, e, v, ctx)


static func rupture(cb, e, v: Dictionary, ctx: Dictionary) -> void:
	var p: Dictionary = v.op.params
	v.int = 1
	cb.count("rupture")
	if cb.intent_measure:
		cb.count("intent.rupture")
	cb.game.vfx.burst(e.global_position, str(v.get("element", "blood")), 1.2)
	cb.deal(e, float(p.rupture) * cb.pressure_hit(v.op, ctx), str(v.get("element", "blood")), ctx)
	var rs: Array = v.op.slots.get("rupture", [])
	if not rs.is_empty() and e.alive:
		cb.run_event(rs, e, e.tile_pos(), cb.child_ctx(ctx, ctx.gen, 1.0))


# ------------------------------------------------------------------ freeze / CC resistance

static func freeze(cb, e, o: Dictionary, dur: float, ctx: Dictionary, nova: bool) -> void:
	if cb._shield_delivery(e, ctx):
		cb.count("shield.blocked_freeze")
		return
	dur = cb.effects.duration(dur) * e.control_factor()
	if cb.freeze_reapply_immunity_s > 0.0 and e.frozen_by != null and cb.game.now < e.frozen_until + cb.freeze_reapply_immunity_s:
		cb.count("freeze.reapply_denied")
		return
	dur = control_dur(cb, e, dur)
	if dur <= 0.0:
		return
	cb.count("freeze_nova" if nova else "freeze")
	cb.ledger.cc(int(ctx.tower), "freeze", dur, str(o.get("uid", "")))
	if cb.intent_measure:
		cb.intent_actor(e).freezes += 1
	e.frozen_until = maxf(e.frozen_until, cb.game.now + dur)
	if not Artifact.owned(cb.game).is_empty() or e.has_meta("artifact_frozen_child"):
		e.set_meta("artifact_frozen_child", ctx.get("artifact_child", false) or o.params.get("artifact_child", false))
	e.frozen_by = o
	e.frozen_tower = int(ctx.tower)
	cb.game.vfx.freeze(e, dur)
	var subs: Array = o.slots.get("freeze", [])
	if not subs.is_empty() and not nova:
		var fields_before := float(cb.stats.get("field.created.fire_field", 0))
		cb.effect_event(subs, e, ctx, [o])
		if cb.intent_measure:
			cb.count("intent.freeze_trail_fields", float(cb.stats.get("field.created.fire_field", 0)) - fields_before)


static func control_dur(cb, e, d: float) -> float:
	var c: Dictionary = cb.vnext.get("control", {})
	if c.is_empty() or d <= 0.0:
		return d
	var grace_until: float = float(e.get_meta("cc_grace_until", -INF)) if e.has_meta("cc_grace_until") else -INF
	if cb.game.now < grace_until:
		cb.count("control.resisted", d)
		return 0.0
	var base: float = float(c.boss_base) if str(e.kind) == "boss" else 0.0
	var res: float = float(e.get_meta("cc_res", base)) if e.has_meta("cc_res") else base
	if cb.game.now - float(e.get_meta("cc_last", -INF)) > float(c.decay_after_s):
		res = base
	var eff := d * (1.0 - res)
	var next_res := minf(float(c.resist_max), res + float(c.resist_per_s) * eff)
	e.set_meta("cc_res", next_res)
	e.set_meta("cc_last", cb.game.now)
	if next_res >= float(c.resist_max) - 1e-6:
		# K-V4-06: once CC resistance saturates, guarantee a brief unstoppable recovery window after current CC ends.
		var end_t := maxf(cb.game.now + eff, maxf(float(e.stun_until), float(e.frozen_until)))
		e.set_meta("cc_grace_until", end_t + 0.5)
		e.set_meta("cc_res", base)
	cb.count("control.resisted", d - eff)
	return eff


# ------------------------------------------------------------------ ticking

static func tick_statuses(cb, e, dt: float) -> void:
	for key in e.st.keys():
		if not e.st.has(key):
			continue
		var v: Dictionary = e.st[key]
		var s: String = key.get_slice("|", 0)
		if not s in DOTS:
			v.left -= dt
		else:
			v["age"] = float(v.get("age", 0.0)) + dt
		if s == "burn":
			var bp: Dictionary = v.op.params
			if float(bp.get("trail_dps", 0)) > 0 and v.get("last_drop_t", null) != null and v.left > 0.0 \
					and cb.game.now - float(v.last_drop_t) >= float(bp.trail_dur) * 0.5:
				cb._burn_drop_trail(e, v, bp)
		elif s == "trailing":
			if cb.game.now - float(v.last_drop_t) >= float(v.op.params.get("dur", 1.0)) * 0.5:
				cb._trailing_drop(e, v)
		if s in TIME_DOTS and int(v.stacks) > 0:
			var rate: float = cb.tick_rate(int(v.tower), v.op)
			v.next *= float(v.get("rate", rate)) / rate
			v["rate"] = rate
			v.next -= dt
			var guard := 0
			while v.next <= 1e-9 and int(v.stacks) > 0 and guard < 64:
				guard += 1
				v.next += dot_interval(v)
				dot_tick(cb, e, key, v)
				if not e.alive:
					return
				if dot_interval(v) >= 1.0 - 1e-9 and rate == 1.0:
					break
		if s in DOTS and e.st.has(key):
			var kept: Array = []
			var kept_m: Array = []
			var track: bool = v.get("stack_mult") is Array
			var ms: Array = stack_mults(v) if track else []
			for i in v.stack_left.size():
				var x = v.stack_left[i]
				if float(x) - dt > 1e-6:
					kept.append(float(x) - dt)
					if track: kept_m.append(ms[i])
			if kept.is_empty():
				v.left = 0.0
			else:
				v.stack_left = kept
				if track: v["stack_mult"] = kept_m
				v.stacks = kept.size()
				v.left = max_left(v)
		if (v.left <= 0.0 or (s in DOTS and int(v.stacks) <= 0)) and e.st.has(key):
			if key.begins_with("mana_mark|"):
				cb.marks_live -= 1
			cb.effects.expiring(e, key, v)
			e.st.erase(key)


static func dot_tick(cb, e, key: String, v: Dictionary) -> void:
	var s: String = key.get_slice("|", 0)
	cb.count("tick." + s)
	if s == "burn":
		e.set_meta("burn_seen", cb.game.now)
	v.ticks = int(v.get("ticks", 0)) + 1
	if cb.intent_measure:
		var actor: Dictionary = cb.intent_actor(e)
		actor.ticks += 1
		if s == "burn":
			actor.burn_ticks += 1
	var op: Dictionary = v.op
	var p: Dictionary = op.params
	var root: Dictionary = cb.ctx_new(int(v.tower), int(v.gen), null, cb.event_power(int(v.tower)), str(v.get("element", "")))
	root.carried = [op]
	root["hit_uid"] = cb.next_hit_uid("tick", int(e.eid))
	root["valid_hit_uid"] = root.hit_uid
	root["source_effect"] = key
	root["source_target_eid"] = int(e.eid)
	var plin: Dictionary = v.get("propagation_lineage", {}).duplicate()
	root["propagation_lineage"] = plin
	for pk in plin:
		root.lineage[pk] = true
	root["intent_uid"] = str(op.uid)
	root["intent_via"] = str(v.get("via", ""))
	if cb.intent_measure:
		root["intent_origin"] = "dot"
	root["reaction_queue"] = []
	root["conv"] = {"real": 0.0}
	root["converters"] = op.slots.get("tick", []).filter(func(o): return o.family == "ManaSiphon")
	var subs: Array = op.slots.get("tick", [])
	if s == "poison" and not subs.is_empty() and cb._fx("poison.clock"):
		if cb.game.now < float(e.get_meta("poison_clock_until", -1.0)):
			subs = []
			cb.count("poison.clock.skipped")
		else:
			e.set_meta("poison_clock_until", cb.game.now + cb._fxp("poison.clock", "cd_s", 0.5))
			root.power = float(root.power) * cb._fxp("poison.clock", "power", 1.2)
			cb.count("poison.clock")
	var pre: Array = cb.phase_ops(subs, "pre_tick_damage", true)
	var post: Array = cb.phase_ops(subs, "pre_tick_damage", false)
	var real0: float = cb.damage_real
	if not pre.is_empty():
		cb.count("phase.pre_tick_damage", pre.size())
		cb.run_event(pre, e, e.tile_pos(), root)
	var cap_st: int = maxi(dot_max_stacks(p), int(v.get("max_st", 0)))     # ST3: build extra stacks live in the record
	var stacks: int = cb.effects.effective(e, int(v.stacks), cap_st + (int(Artifact.param(cb.game, "L01", "poison_cap_bonus", 0)) if s == "poison" else 0))
	var dmg: float = float(v.dps) * float(stacks) * (1.0 + float(p.get("int_step", 0.25)) * (int(v.int) - 1))
	var cm := stack_crit_mean(v)
	if cm != 1.0:
		dmg *= cm
		cb.count("crit.dot_tick")
	dmg *= cb.mods_damage(op, root, true)
	if s == "poison" and cb._fx("poison.plague"):
		dmg *= cb._fxp("poison.plague", "tick_mult", 0.8)
	var tick_alive: bool = e.alive
	if dmg > 0.0:
		var amount: float = dmg * cb.pressure_hit(op, root) * cb.dot_body_mult(int(v.tower))
		var bypass := float(p.get("armor_bypass", 0.0))
		root["replay_delivery"] = [{
			"family": "Damage", "uid": str(op.uid) + ".native.tick", "slots": {},
			"params": {"amount": amount / maxf(1e-9, float(root.power)), "element": v.element, "armor_bypass": bypass},
		}]
		cb.deal(e, amount, str(v.element), root, bypass)
	if tick_alive and not e.alive:
		root["killed_target"] = int(e.eid)
	root["link_damage"] = cb.damage_real - real0
	cb._log("tick", op, root, e)
	cb.game.vfx.tick(e, str(v.element))
	if not post.is_empty() and (e.alive or tick_alive):
		cb.run_event(post, e, e.tile_pos(), root)
	cb.settle_reactions(root, cb.damage_real - real0, maxf(0.0, cb.damage_real - real0 - float(root.conv.real)))
	if e.alive and e.st.has(key):
		dot_intensify(cb, e, v, root)


# ------------------------------------------------------------------ 3-way death differentiation (K-V4-04)

## Poison G4 Contagion: transfers remaining stacks and remaining duration directly to nearby targets.
static func spread_on_death(cb, e, key: String, v: Dictionary) -> void:
	var p: Dictionary = v.op.params
	var n := int(p.get("contagion_n", 0))
	var rng := float(p.get("contagion_range", 1.5))
	var hit := {e.eid: true}
	var s := str(key.get_slice("|", 0))
	for i in n:
		var tgt = cb.nearest(e.tile_pos(), hit, rng, "focus")
		if tgt == null:
			cb.count("contagion.no_target")
			break
		hit[tgt.eid] = true
		cb.count("contagion.spread." + s)
		if cb.intent_measure:
			cb.count("intent.contagion_spread")
		cb.game.vfx.link(e.global_position, tgt.global_position, str(v.get("element", "poison")), "bulaşma")
		var cctx: Dictionary = cb.ctx_new(int(v.tower), 0, null, 1.0, str(v.get("element", "")))
		copy_death_status(cb, tgt, key, v, false)
		var inf_subs: Array = v.op.slots.get("infect", [])
		if not inf_subs.is_empty() and tgt.alive:
			cb.run_event(inf_subs, tgt, tgt.tile_pos(), cb.child_ctx(cctx, 1, 1.0))


## Mana G4 Mana Echo: applies a FRESH 1-stack, FULL-duration host status/mark to nearby targets.
static func echo_on_death(cb, e, key: String, v: Dictionary) -> void:
	var p: Dictionary = v.op.params
	var n := int(p.get("echo_n", 0))
	var rng := float(p.get("echo_range", 1.2))
	var hit := {e.eid: true}
	var s := str(key.get_slice("|", 0))
	for i in n:
		var tgt = cb.nearest(e.tile_pos(), hit, rng, "focus")
		if tgt == null:
			cb.count("echo.no_target")
			break
		hit[tgt.eid] = true
		cb.count("echo.spread." + s)
		cb.count("contagion.spread." + s)
		cb.game.vfx.link(e.global_position, tgt.global_position, str(v.get("element", "arcane")), "yankı")
		var cctx: Dictionary = cb.ctx_new(int(v.tower), 0, null, 1.0, str(v.get("element", "")))
		copy_death_status(cb, tgt, key, v, true)
		var echo_subs: Array = v.op.slots.get("echo", [])
		if not echo_subs.is_empty() and tgt.alive:
			cb.run_event(echo_subs, tgt, tgt.tile_pos(), cb.child_ctx(cctx, 1, 1.0))


static func copy_death_status(cb, target, key: String, source: Dictionary, fresh: bool) -> void:
	if target.shield > 0.0:
		return
	var params: Dictionary = source.op.params
	var duration := float(params.get("dur", 3.0)) if fresh else float(source.left)
	var current = target.st.get(key)
	if current != null and not fresh:
		if source.has("stack_left"):
			if current.get("stack_mult") is Array or source.get("stack_mult") is Array:
				var pairs: Array = []
				var cm: Array = stack_mults(current)
				var sm: Array = stack_mults(source)
				for i in current.stack_left.size(): pairs.append([float(current.stack_left[i]), float(cm[i])])
				for i in source.stack_left.size(): pairs.append([float(source.stack_left[i]), float(sm[i])])
				pairs.sort_custom(func(a, b): return a[0] > b[0])
				pairs = pairs.slice(0, dot_max_stacks(params))
				current.stack_left = pairs.map(func(x): return x[0])
				current["stack_mult"] = pairs.map(func(x): return x[1])
			else:
				var timers: Array = current.stack_left + source.stack_left
				timers.sort()
				timers.reverse()
				current.stack_left = timers.slice(0, dot_max_stacks(params))
			current.stacks = current.stack_left.size()
			current.left = max_left(current)
		else:
			current.left = maxf(float(current.left), duration)
		return
	if current == null and key.begins_with("mana_mark|"):
		cb.marks_live += 1
		cb.game.vfx.mark(target, float(params.get("r", 1.0)), duration, str(source.get("element", "arcane")))
	var record := source.duplicate(false)
	record.left = duration
	if record.has("stacks") and fresh:
		record.stacks = 1
	if record.has("stack_left"):
		record.stack_left = [duration] if fresh else source.stack_left.duplicate()
		if not fresh and source.get("stack_mult") is Array:
			record["stack_mult"] = stack_mults(source).duplicate()
		else:
			record.erase("stack_mult")
		record.merge({
			"ticks": 0, "acc": 0.0, "wacc": 0.0, "rcount": 0, "age": 0.0,
			"last_drop_pos": target.tile_pos(), "last_drop_t": cb.game.now,
		}, true)
		record.erase("spec_int_add")
		if fresh:
			record.int = 1
		record.next = dot_interval(record)
	target.st[key] = record


## Hive G2 Brood Mode A (child_event=true): emits 1 child host event on kill without spawning a helper beetle.
static func on_kill_brood(cb, e, o: Dictionary, ctx: Dictionary, carry: Array) -> void:
	var p: Dictionary = o.params
	var rng := float(p.get("range", 1.5))
	var frac := float(p.get("frac", 0.8)) * float(p.get("scale", 1.0))
	cb.count("onkill.child_event")
	var nxt = cb.nearest(e.tile_pos(), {e.eid: true}, rng, "focus")
	var child_c: Dictionary = cb.with_lineage(cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power) * frac), str(o.uid))
	child_c["hit_uid"] = cb.next_hit_uid("brood", nxt.eid if nxt != null else -1)
	child_c["valid_hit_uid"] = child_c["hit_uid"]
	var birth_subs: Array = o.slots.get("birth", [])
	if nxt != null:
		var clean_carry: Array = []
		for x in carry:
			if x.family not in ["OnKill", "OnDeath", "CreateGroundField", "Guard", "Intercept"]:
				clean_carry.append(x)
		if not clean_carry.is_empty():
			cb.apply_payload(clean_carry, nxt, child_c)
		if not birth_subs.is_empty() and nxt.alive:
			cb.run_event(birth_subs, nxt, nxt.tile_pos(), child_c)
	elif not birth_subs.is_empty():
		cb.run_event(birth_subs, null, e.tile_pos(), child_c)


# ------------------------------------------------------------------ TargetLinkGraph, Relay, CadenceRamp, Intercept, Guard

static func register_link_node(cb, tower: int, e, uid: String, dur: float, link_range: float) -> void:
	var graph: Dictionary = cb.link_graph.get_or_add(tower, {})
	var entry: Dictionary = graph.get_or_add(int(e.eid), {"enemy": weakref(e), "sources": {}})
	entry.sources[uid] = {"until": cb.game.now + dur, "range": link_range}
	cb.count("link_graph.mark")


static func link_radius(entry: Dictionary, now: float) -> float:
	var radius := 0.0
	for source in entry.get("sources", {}).values():
		if float(source.until) > now:
			radius = maxf(radius, float(source.range))
	return radius


static func link_peers(cb, tower: int, from_enemy, visited: Dictionary):
	if from_enemy == null or not cb.link_graph.has(tower):
		return null
	var graph: Dictionary = cb.link_graph[tower]
	var origin_r := link_radius(graph.get(int(from_enemy.eid), {}), cb.game.now)
	if origin_r <= 0.0:
		return null
	var origin: Vector2 = from_enemy.tile_pos()
	var best = null
	var best_key := [1e9, 1 << 30]
	for eid in graph:
		if visited.has(eid):
			continue
		var entry: Dictionary = graph[eid]
		var radius := minf(origin_r, link_radius(entry, cb.game.now))
		var cand = entry.enemy.get_ref()
		if radius <= 0.0 or cand == null or not cand.alive or cand.leaked:
			continue
		var d: float = (cand.tile_pos() - origin).length()
		if d <= radius and (d < best_key[0] or (d == best_key[0] and int(cand.eid) < int(best_key[1]))):
			best_key = [d, int(cand.eid)]
			best = cand
	return best


static func record_relay_target(cb, tower: int, e, ttl: float) -> void:
	if e == null or not e.alive or e.leaked:
		return
	var network: Dictionary = cb.relay_targets.get_or_add(tower, {})
	network[int(e.eid)] = {"enemy": weakref(e), "until": cb.game.now + ttl}


static func relay_pick(cb, tower: int, current, pos: Vector2, max_range: float):
	var net: Dictionary = cb.relay_targets.get(tower, {})
	var best = null
	var best_key := [9, 1e9, 1 << 30]
	for cand in cb.alive():
		if cand == current:
			continue
		var d: float = (cand.tile_pos() - pos).length()
		if d > max_range:
			continue
		var owned_focus: bool = cand.get_all("focus").any(func(mark):
			return int(mark.tower) == tower and float(mark.left) > 0.0)
		if not owned_focus and float(net.get(int(cand.eid), {}).get("until", -INF)) <= cb.game.now:
			continue
		var rank := 0 if cand.has("focus") else 1
		if rank < best_key[0] or (rank == best_key[0] and (d < best_key[1] or (d == best_key[1] and int(cand.eid) < int(best_key[2])))):
			best_key = [rank, d, int(cand.eid)]
			best = cand
	return best


static func apply_cadence_ramp(cb, o: Dictionary, pos: Vector2, ctx: Dictionary, target = null) -> void:
	var p: Dictionary = o.params
	var tw := int(ctx.tower)
	var key := "%d|%s" % [tw, str(o.uid)]
	var cur: Dictionary = cb.cadence_ramps.get(key, {})
	var dur := float(p.get("dur", 3.0))
	if cur.is_empty():
		cb.cadence_ramps[key] = {
			"tower": tw, "op": o, "element": cb.visual_element(o, ctx),
			"ramp": float(p.get("ramp", 0.0)),
			"step_s": maxf(0.01, float(p.get("step_s", 2.0))),
			"cap": float(p.get("cap", 0.6)),
			"left": dur, "age": 0.0,
			"pos": pos, "target": weakref(target) if target != null else null,
		}
	else:
		cur.left = maxf(float(cur.left), dur)
		cur.pos = pos
		cur.target = weakref(target) if target != null else null
	cb.count("cadence_ramp.apply")


static func cadence_bonus(rec: Dictionary) -> float:
	var steps := floorf((float(rec.age) + 1e-9) / float(rec.step_s))
	return minf(float(rec.cap), float(rec.ramp) * steps)


static func cadence_mult(cb, tower: int) -> float:
	var bonus := 0.0
	for rec in cb.cadence_ramps.values():
		if int(rec.tower) == tower and float(rec.left) > 0.0:
			bonus = maxf(bonus, cadence_bonus(rec))
	return 1.0 + bonus


static func ally_anchor(cb, tower: int, pos: Vector2, radius: float) -> Dictionary:
	var unit := SummonRuntime.ally_unit(cb, tower, pos, radius)
	if not unit.is_empty():
		return {"unit": unit}
	var owner = cb.tower_owner(tower)
	return {"tower": weakref(owner)} if owner != null else {"pos": pos}


static func anchor_pos(anchor: Dictionary) -> Variant:
	if anchor.has("unit"):
		return SummonRuntime.unit_tile_pos(anchor.unit) if SummonRuntime.unit_live(anchor.unit) else null
	if anchor.has("tower"):
		var owner = anchor.tower.get_ref()
		if owner == null or owner.is_queued_for_deletion():
			return null
		return Vector2(owner.position.x, owner.position.z) * 0.5
	return anchor.pos


static func apply_aura(cb, o: Dictionary, pos: Vector2, ctx: Dictionary) -> void:
	var p: Dictionary = o.params
	var r := float(p.get("r", 1.0))
	var anchor := ally_anchor(cb, int(ctx.tower), pos, r) if p.get("ally_only", false) else {"pos": pos}
	var record := {
		"pos": anchor_pos(anchor), "r": r, "left": float(p.get("dur", 3.0)),
		"tower": int(ctx.tower), "mult": float(p.get("mult", 1.0)), "uid": str(o.uid),
		"tower_fallback": bool(p.get("ally_only", false)) and not anchor.has("unit"),
	}
	if p.get("dedupe_by_uid", false):
		for aura in cb.auras:
			if int(aura.tower) == int(ctx.tower) and aura.uid == o.uid:
				aura.merge(record, true)
				cb.count("aura.refresh")
				return
	cb.auras.append(record)
	cb.count("aura.start")


static func apply_intercept(cb, o: Dictionary, pos: Vector2, ctx: Dictionary) -> void:
	var p: Dictionary = o.params
	var tw := int(ctx.tower)
	var anchor := ally_anchor(cb, tw, pos, float(p.get("range", 3.0)))
	cb.count("intercept.anchor.summon" if anchor.has("unit") else ("intercept.anchor.tower" if anchor.has("tower") else "intercept.anchor.pos"))
	var record := {
		"tower": tw, "uid": str(o.uid), "anchor": anchor,
		"r": float(p.get("r", 0.8)), "left": float(p.get("dur", 2.5)),
		"hold_dur": float(p.get("hold_dur", 0.4)), "held_eids": {},
		"subs": o.slots.get("intercept", []), "element": cb.visual_element(o, ctx),
	}
	for ward in cb.intercept_wards:
		if int(ward.tower) == tw and ward.uid == o.uid:
			var old: Dictionary = ward.anchor
			var same_unit := anchor.has("unit") and old.has("unit") and is_same(anchor.unit, old.unit)
			var same_tower: bool = anchor.has("tower") and old.has("tower") and anchor.tower.get_ref() == old.tower.get_ref()
			if same_unit or same_tower or (anchor.has("pos") and anchor == old):
				record.held_eids = ward.held_eids
			ward.merge(record, true)
			cb.count("intercept.refresh")
			return
	cb.intercept_wards.append(record)
	cb.count("intercept.ward")


static func guard(cb, o: Dictionary, pos: Vector2, ctx: Dictionary) -> void:
	var p: Dictionary = o.params
	var tower := int(ctx.tower)
	var pct := float(p.pct)
	var until: float = cb.game.now + float(p.dur)
	var children: Array = o.get("slots", {}).get("defense", [])
	if SummonRuntime.guard_all_allies(cb, tower, pos, float(p.get("range", 3.0)), pct, float(p.dur), children):
		cb.count("guard.unit")
	elif cb.tower_owner(tower) != null:
		cb.tower_wards[tower] = SummonRuntime.refresh_ward(cb.tower_wards.get(tower, {}), pct, until, cb.game.now, children)
		cb.count("guard.tower")
	else:
		cb.castle_ward = SummonRuntime.refresh_ward(cb.castle_ward, pct, until, cb.game.now)
		cb.count("guard.castle")


static func forget_target(cb, e) -> void:
	e.remove_meta("contact_receipts")
	e.remove_meta("harvest_receipts")
	var suffix := "|%d" % int(e.eid)
	for records in [cb.threshold_counters, cb.counters, cb.every_contacts]:
		for key in records.keys():
			if str(key).get_slice_count("|") >= 3 and str(key).ends_with(suffix):
				records.erase(key)
	for graphs in [cb.link_graph, cb.relay_targets]:
		for graph in graphs.values():
			graph.erase(int(e.eid))
	for ward in cb.intercept_wards:
		ward.held_eids.erase(int(e.eid))


static func step(cb, dt: float) -> void:
	if dt <= 0.0:
		return
	for tw in cb.link_graph.keys():
		var graph: Dictionary = cb.link_graph[tw]
		for eid in graph.keys():
			var entry: Dictionary = graph[eid]
			var cand = entry.enemy.get_ref()
			for uid in entry.sources.keys():
				if float(entry.sources[uid].until) <= cb.game.now:
					entry.sources.erase(uid)
			if entry.sources.is_empty() or cand == null or not cand.alive or cand.leaked:
				graph.erase(eid)
		if graph.is_empty():
			cb.link_graph.erase(tw)
	for tw in cb.relay_targets.keys():
		var net: Dictionary = cb.relay_targets[tw]
		for eid in net.keys():
			var entry: Dictionary = net[eid]
			var cand = entry.enemy.get_ref()
			if float(entry.until) <= cb.game.now or cand == null or not cand.alive or cand.leaked:
				net.erase(eid)
		if net.is_empty():
			cb.relay_targets.erase(tw)
	for key in cb.tower_wards.keys():
		if float(cb.tower_wards[key].until) <= cb.game.now:
			cb.tower_wards.erase(key)
	for key in cb.cadence_ramps.keys():
		var rec: Dictionary = cb.cadence_ramps[key]
		var before := cadence_bonus(rec)
		rec.left = float(rec.left) - dt
		rec.age = float(rec.age) + dt
		if float(rec.left) <= 1e-9:
			cb.cadence_ramps.erase(key)
		elif cadence_bonus(rec) > before:
			var children: Array = rec.op.slots.get("ramp", [])
			if not children.is_empty():
				var target = rec.target.get_ref() if rec.target != null else null
				if target != null and (not target.alive or target.leaked):
					target = null
				cb.run_event(children, target, rec.pos, cb.ctx_new(int(rec.tower), 0, null, 1.0, str(rec.get("element", ""))))
	for ward in cb.intercept_wards.duplicate():
		ward.left = float(ward.left) - dt
		var pos = anchor_pos(ward.anchor)
		if float(ward.left) <= 0.0 or pos == null:
			ward.held_eids.clear()
			cb.intercept_wards.erase(ward)
			continue
		for e in cb.alive():
			if (e.tile_pos() - pos).length() > float(ward.r):
				ward.held_eids.erase(e.eid)
				continue
			if ward.held_eids.has(e.eid):
				continue
			ward.held_eids[e.eid] = true
			var duration := control_dur(cb, e, float(ward.hold_dur) * e.control_factor())
			if duration > 0.0:
				e.stun_until = maxf(e.stun_until, cb.game.now + duration)
				cb.count("intercept.hold")
				cb.ledger.cc(int(ward.tower), "stun", duration, str(ward.uid))
				if not ward.subs.is_empty():
					cb.run_event(ward.subs, e, e.tile_pos(), cb.ctx_new(int(ward.tower), 1, null, 1.0, str(ward.get("element", ""))))
