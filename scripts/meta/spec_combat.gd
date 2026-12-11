extends RefCounted
## Stateless F7 Specialization combat modifiers (fire, poison, crafting, electric chains, tower hit hooks),
## extracted from scripts/combat.gd to sit alongside spec_towers.gd and spec_artifacts.gd.
## Python twin: rules/python/sim.py (fire_*, poison_*, graft_gate, chain_mods, chain_pick).

const SpecTowers := preload("res://scripts/meta/spec_towers.gd")


static func spec_of(cb):
	return cb.game.get("spec_fx") if cb.game != null else null


static func fx(cb, effect_id: String) -> bool:
	var s = spec_of(cb)
	var mods = cb.game.get("mods") if cb.game != null else null
	return (mods != null and mods.flags.has(effect_id)) or (s != null and s.has(effect_id))


static func fxp(cb, effect_id: String, key: String, default: float) -> float:
	var mods = cb.game.get("mods") if cb.game != null else null
	if mods != null and mods.flags.has(effect_id):
		return float(mods.flags[effect_id].get(key, default))
	var s = spec_of(cb)
	return float(s.p(effect_id, key, default)) if s != null else default


# ------------------------------------------------------------------ F7 fire specializations

static func burning(e) -> bool:
	for k in e.st:
		if str(k).begins_with("burn|") and float(e.st[k].get("left", 0.0)) > 0.0:
			return true
	return false


## UF02 ember strike (burning target ×1.15, its burn not refreshed), UF10 opener (first direct fire hit per target ×0.8),
## UF01 heat mark (next fire hit ×1.10). Fire Damage payload hits only — DoT ticks never.
static func fire_hit_mult(cb, e, element: String, ctx: Dictionary) -> float:
	if element != "fire" or spec_of(cb) == null:
		return 1.0
	var m := 1.0
	if fx(cb, "burn.ember_strike") and burning(e):
		m *= fxp(cb, "burn.ember_strike", "hit", 1.15)
		ctx["ember_hit"] = true
		cb.count("burn.ember_strike")
	if fx(cb, "burn.ash_legacy") and bool(ctx.get("direct_hit", false)) and not e.has_meta("uf10_opened"):
		e.set_meta("uf10_opened", true)
		m *= fxp(cb, "burn.ash_legacy", "first_fire_hit", 0.8)
		cb.count("burn.ash_legacy.opener")
	if fx(cb, "burn.heat_mark") and float(e.get_meta("heat_mark_until", -1.0)) >= cb.game.now:
		e.set_meta("heat_mark_until", -1.0)
		m *= fxp(cb, "burn.heat_mark", "fire_hit", 1.1)
		cb.count("burn.heat_mark.hit")
	return m


## UF01: a burning enemy inside a ground field gets a heat mark (mark_s), once per target per per_target_cd_s.
static func heat_mark(cb, e) -> void:
	if not burning(e) or float(e.get_meta("heat_mark_cd", -1.0)) > cb.game.now:
		return
	e.set_meta("heat_mark_until", cb.game.now + fxp(cb, "burn.heat_mark", "mark_s", 2.0))
	e.set_meta("heat_mark_cd", cb.game.now + fxp(cb, "burn.heat_mark", "per_target_cd_s", 4.0))
	cb.count("burn.heat_mark")


## Burn application rules. Returns the duration to use, or < 0 = this application is dropped.
static func burn_fx(cb, e, key: String, cur, p: Dictionary, ctx: Dictionary, dur: float) -> float:
	if cur != null and bool(ctx.get("ember_hit", false)):
		cb.count("burn.ember_strike.no_refresh")
		return -1.0
	if cur == null and fx(cb, "burn.keep_strongest"):
		for k in e.st.keys():
			if str(k).begins_with("burn|") and str(k) != key and float(e.st[k].get("left", 0.0)) > 0.0:
				if float(e.st[k].dps) >= float(p.get("dps", 0.0)):
					cb.count("burn.keep_strongest.kept")
					return -1.0
				e.st.erase(k)
				cb.count("burn.keep_strongest.replaced")
	if cur == null and fx(cb, "burn.first_ignition") and not burning(e) and cb.game.now - float(e.get_meta("burn_seen", -1e9)) >= fxp(cb, "burn.first_ignition", "fresh_s", 5.0):
		dur *= fxp(cb, "burn.first_ignition", "dur", 1.4)
		cb.count("burn.first_ignition")
	if cur == null and fx(cb, "burn.flame_wave"):
		var tw := int(ctx.tower)
		var win := fxp(cb, "burn.flame_wave", "window_s", 3.0)
		var lit_times: Array = (cb.ignite_log.get(tw, []) as Array).filter(func(t): return cb.game.now - float(t) <= win)
		lit_times.append(cb.game.now)
		cb.ignite_log[tw] = lit_times
		if lit_times.size() >= int(fxp(cb, "burn.flame_wave", "ignites", 4)) and cb.game.now >= float(cb.flame_cd.get(tw, -1e9)):
			cb.wide_trail[tw] = true
			cb.flame_cd[tw] = cb.game.now + fxp(cb, "burn.flame_wave", "cd_s", 6.0)
			cb.ignite_log[tw] = []
			cb.count("burn.flame_wave")
	e.set_meta("burn_seen", cb.game.now)
	return dur


## UF07 ash crown (any burning death outside a crown) and UF10 ash legacy (a burn kill: 40 % of the killing burn's dps).
static func fire_death(cb, e, ctx: Dictionary) -> void:
	var any = null
	var killer = null
	for key in e.st.keys():
		if str(key).begins_with("burn|") and float(e.st[key].get("left", 0.0)) > 0.0:
			any = e.st[key]
			if cb._attributed(str(key), e.st[key], ctx): killer = e.st[key]
	if any == null:
		return
	if fx(cb, "burn.ash_crown") and not cb._in_field_kind(e, "ash_crown"):
		var r := fxp(cb, "burn.ash_crown", "radius_tiles", 1.0)
		var d := fxp(cb, "burn.ash_crown", "dur_s", 2.0)
		var factors: Vector2 = cb.CombatFields.field_factors(cb, {"tower": int(any.tower)}, "fire", "ash_crown")
		var base_r := r
		r *= factors.x
		d *= factors.y
		cb.add_field({"pos": e.tile_pos(), "r": r, "vis_base_r": base_r, "left": d, "dur": d, "native": [], "subs": [], "gen": 0, "kind": "ash_crown",
			"tower": int(any.tower), "expand": r, "next_tick": cb.game.now + 0.3})
		cb.count("burn.ash_crown")
	if fx(cb, "burn.ash_legacy") and killer != null:
		var r2 := fxp(cb, "burn.ash_legacy", "radius_tiles", 1.0)
		cb._ash_field(e.tile_pos(), r2, fxp(cb, "burn.ash_legacy", "dur_s", 2.0), float(killer.dps) * fxp(cb, "burn.ash_legacy", "dps_frac", 0.4), int(killer.tower), r2, "burn.ash_legacy")


# ------------------------------------------------------------------ F7 poison specializations

## UP05: an enemy one application away from its poison threshold gets a (display) mark.
static func poison_mark(cb, e, cur: Dictionary, max_st: int) -> void:
	var at := int(cur.stacks) >= max_st - int(fxp(cb, "poison.threshold_mark", "before", 1)) and int(cur.stacks) < max_st
	if at and not bool(e.get_meta("poison_marked", false)):
		e.set_meta("poison_marked", true)
		cb.count("poison.threshold_mark")
		cb.game.vfx.mark(e, 0.35, 1.0)
	elif not at:
		e.set_meta("poison_marked", false)


## UP06 contagious end (half the stacks, min 1, to the nearest enemy) / UP10 plague (full stacks to the 2 nearest).
static func poison_death(cb, e) -> void:
	var plague := fx(cb, "poison.plague")
	if not plague and not fx(cb, "poison.contagious_end"):
		return
	var n := int(fxp(cb, "poison.plague", "targets", 2)) if plague else 1
	var rng := 1.5 if plague else fxp(cb, "poison.contagious_end", "range_tiles", 1.5)
	for key in e.st.keys():
		var v: Dictionary = e.st[key]
		if not str(key).begins_with("poison|") or float(v.get("left", 0.0)) <= 0.0 or bool(v.get("no_spread", false)):
			continue
		var stacks: int = int(v.stacks) if plague else maxi(1, int(floor(float(v.stacks) * fxp(cb, "poison.contagious_end", "frac", 0.5))))
		var hit := {e.eid: true}
		for i in n:
			var tgt = cb.nearest(e.tile_pos(), hit, rng)
			if tgt == null:
				break
			hit[tgt.eid] = true
			cb.apply_status(tgt, v.op, cb.ctx_new(int(v.tower), 0, null, 1.0, str(v.get("element", "poison"))), stacks)
			for nk in tgt.st:
				if str(nk).begins_with("poison|") and int(tgt.st[nk].get("tower", -1)) == int(v.tower):
					tgt.st[nk]["no_spread"] = true
			cb.count("poison.plague" if plague else "poison.contagious_end")
			cb.game.vfx.link(e.global_position, tgt.global_position, str(v.get("element", "poison")), "bulaşma")


# ------------------------------------------------------------------ F7 tower & crafting specializations

## F7 UT04 / UT08 / UT19: per-hit placement bonuses of the hitting tower (scripts/meta/spec_towers.gd).
static func tower_hit_mult(cb, e, ctx: Dictionary) -> float:
	if spec_of(cb) == null or not (fx(cb, "tower.crossfire") or fx(cb, "tower.road_cutter") or fx(cb, "tower.wide_defense")):
		return 1.0
	var tw := int(ctx.get("tower", -1))
	for t in cb.game.towers:
		if is_instance_valid(t) and int(t.tid) == tw:
			return SpecTowers.hit_mult(cb.game, t, e)
	return 1.0


static func has_graft_gate(cb) -> bool:
	return spec_of(cb) != null and (fx(cb, "graft.first_bond") or fx(cb, "graft.repeat_filter") or fx(cb, "graft.second_place"))


static func graft_gate(cb, ops: Array, target, pos: Vector2, ctx: Dictionary) -> Array:
	var keep: Array = []
	var tw := int(ctx.get("tower", -1))
	for o in ops:
		if int(o.get("depth", 0)) <= 0 or target == null or tw < 0:
			keep.append(o)
			continue
		var uid := str(o.get("uid", ""))
		if fx(cb, "graft.first_bond"):
			var dl := int(ctx.delivery)
			var fired: Dictionary = cb.delivery_fired.get(dl, {})
			if fired.has(uid):
				cb.count("graft.first_bond.blocked")
				continue
			fired[uid] = true
			cb.delivery_fired[dl] = fired
			if cb.delivery_fired.size() > 512:
				for old in cb.delivery_fired.keys():
					if int(old) < dl - 256: cb.delivery_fired.erase(old)
			cb.count("graft.first_bond")
			_graft_alone(cb, o, target, pos, ctx, fxp(cb, "graft.first_bond", "power", 1.15), target)
			continue
		var k := "%d|%s|%d" % [tw, uid, int(target.eid)]
		var rec: Dictionary = cb.graft_seen.get(k, {})
		var since: float = cb.game.now - float(rec.get("t", -1e9))
		if fx(cb, "graft.repeat_filter") and since <= fxp(cb, "graft.repeat_filter", "window_s", 0.2):
			rec["credit"] = minf(fxp(cb, "graft.repeat_filter", "cap", 2.0) - 1.0, float(rec.get("credit", 0.0)) + 1.0)
			cb.graft_seen[k] = rec
			cb.count("graft.repeat_filter.merged")
			continue
		if fx(cb, "graft.second_place") and since <= fxp(cb, "graft.second_place", "window_s", 1.0):
			var radius := fxp(cb, "graft.second_place", "range_tiles", 1.5)
			var other = cb.nearest(target.tile_pos(), {target.eid: true}, radius)
			if other != null:
				cb.count("graft.second_place")
				_graft_alone(cb, o, target, other.tile_pos(), ctx, 1.0, other)
				continue
		var mult := 1.0 + float(rec.get("credit", 0.0))
		rec["credit"] = 0.0
		rec["t"] = cb.game.now
		cb.graft_seen[k] = rec
		if cb.graft_seen.size() > 4096:
			cb.graft_seen.clear()
		if mult != 1.0:
			cb.count("graft.repeat_filter.boosted")
			_graft_alone(cb, o, target, pos, ctx, mult, target)
		else:
			keep.append(o)
	return keep


## UC05 delayed warning on a grafted delayed node: returns the extra delay and raises the child context's power.
static func late_graft(cb, p: Dictionary, c: Dictionary) -> float:
	if int(p.get("depth", 0)) <= 0 or not fx(cb, "graft.delayed_warning"):
		return 0.0
	c.power = float(c.power) * fxp(cb, "graft.delayed_warning", "power", 1.15)
	cb.count("graft.delayed_warning")
	return fxp(cb, "graft.delayed_warning", "delay_s", 0.25)


static func _graft_alone(cb, o: Dictionary, target, pos: Vector2, ctx: Dictionary, mult: float, to) -> void:
	var c := ctx.duplicate(false)
	c.power = float(ctx.power) * mult
	c["graft_gated"] = true
	cb.run_event([o], to, to.tile_pos() if to != target else pos, c)


# ------------------------------------------------------------------ F7 chain specializations

static func chain_mods(cb, tower: int) -> Dictionary:
	var m := {"hops_add": 0, "power_mult": 1.0, "power_add": 0.0, "min_hops": 1, "first": 1.0, "decay": 0.0,
		"unhit": 0.0, "unhit_first": false, "no_recent": 0.0, "bridge": 0.0, "seal": 0.0, "range_mult": 1.0}
	var bm = cb.game.get("mods") if tower >= 0 and cb.game != null else null
	if bm != null:                                       # ST3 Extra Link / Storm Web / Long Reach (any chain)
		m.hops_add += int(bm.flat("chain_bounces"))
		m.range_mult = bm.value("chain_range", 1.0)
	if tower < 0 or spec_of(cb) == null:
		return m
	if fx(cb, "chain.spread"):
		m.hops_add += int(fxp(cb, "chain.spread", "hops_add", 1))
		m.power_mult *= fxp(cb, "chain.spread", "hop_power_mult", 0.9)
	if fx(cb, "chain.focus"):
		m.hops_add += int(fxp(cb, "chain.focus", "hops_add", -1))
		m.power_add += fxp(cb, "chain.focus", "hop_power_add", 0.1)
		m.min_hops = maxi(int(m.min_hops), int(fxp(cb, "chain.focus", "min_hops", 1)))
	if fx(cb, "chain.storm_net"):
		m.hops_add += int(fxp(cb, "chain.storm_net", "hops_add", 2))
		m.decay = fxp(cb, "chain.storm_net", "decay_after_2", 0.15)
	if fx(cb, "chain.first_hop"):
		m.first = fxp(cb, "chain.first_hop", "power", 1.1)
	if fx(cb, "chain.prefer_unhit"):
		m.unhit = fxp(cb, "chain.prefer_unhit", "window_s", 1.5)
	if fx(cb, "chain.track_load"):
		m.unhit = maxf(float(m.unhit), fxp(cb, "chain.track_load", "window_s", 3.0))
		m.unhit_first = true
	if fx(cb, "chain.no_recent"):
		m.no_recent = fxp(cb, "chain.no_recent", "window_s", 0.5)
	if fx(cb, "chain.bridge"):
		m.bridge = fxp(cb, "chain.bridge", "range_mult", 1.5)
	if fx(cb, "chain.graft_seal"):
		m.seal = fxp(cb, "chain.graft_seal", "power", 1.25)
	return m


static func _recent(cb, memory: Dictionary, tower: int, window: float) -> Dictionary:
	var out := {}
	for id in memory.get(tower, {}):
		if cb.game.now - float(memory[tower][id]) <= window: out[id] = true
	return out


static func chain_pick(cb, cur, visited: Dictionary, rng: float, prefer: Array, m: Dictionary, k: int, tower: int, state: Dictionary):
	if float(m.no_recent) <= 0.0 and float(m.unhit) <= 0.0 and float(m.bridge) <= 0.0:
		return cb.nearest(cur.tile_pos(), visited, rng, prefer)
	var excl := visited.duplicate()
	if float(m.no_recent) > 0.0:
		excl.merge(_recent(cb, cb.chain_memory, tower, float(m.no_recent)))
	var n = null
	if float(m.unhit) > 0.0 and (k >= 2 or bool(m.unhit_first)):
		var e2 := excl.duplicate()
		e2.merge(_recent(cb, cb.hit_memory, tower, float(m.unhit)))
		n = cb.nearest(cur.tile_pos(), e2, rng, prefer)
		if n != null: cb.count("chain.prefer_unhit")
	if n == null:
		n = cb.nearest(cur.tile_pos(), excl, rng, prefer)
	if n == null and float(m.bridge) > 0.0 and not state.get("bridged", false):
		n = cb.nearest(cur.tile_pos(), excl, rng * float(m.bridge), prefer)
		state["bridged"] = true
		if n != null: cb.count("chain.bridge")
	if n != null and float(m.no_recent) > 0.0:
		if not cb.chain_memory.has(tower): cb.chain_memory[tower] = {}
		cb.chain_memory[tower][n.eid] = cb.game.now
	return n
