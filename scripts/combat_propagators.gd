extends RefCounted
## Stateless combat propagator dispatcher and per-family handlers extracted from scripts/combat.gd.
## Supports data-driven extension via register_propagator(family, handler) without modifying the core switch.

const SpecCombat := preload("res://scripts/meta/spec_combat.gd")
const CombatRoutes := preload("res://scripts/combat_routes.gd")
const CombatGeometry := preload("res://scripts/combat_geometry.gd")
const CombatStatuses := preload("res://scripts/combat_statuses.gd")
const SummonRuntime := preload("res://scripts/summon_runtime.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")

## Extension registry: family_name -> Callable(cb, p, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
static var custom_handlers: Dictionary = {}


static func register_propagator(family: String, handler: Callable) -> void:
	custom_handlers[family] = handler


static func unregister_propagator(family: String) -> void:
	custom_handlers.erase(family)


static func has_custom(family: String) -> bool:
	return custom_handlers.has(family)


static func propagate(cb, p: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	var P: Dictionary = cb.mods_area_params(p)          # ST3 Area Architecture: radius ×build (same dict when no modifier)
	if cb.support != null and cb.support.active:
		P = cb.support.patch_params(p, P, ctx, target)   # supporter extensions (+1 hop / fork / pierce, ×radius…)
	if not every_due(cb, p, target, ctx):
		return
	cb.ability_sound(p, target, pos, ctx)
	ctx = ctx.duplicate(false)
	ctx["intent_via"] = str(p.get("uid", ""))
	cb.count("prop.%s.run" % p.family)
	cb._log("trigger", p, ctx, target)
	var scale := float(P.get("scale", 1.0))
	var relay_reentered: bool = str(p.family) == "Relay" and bool(ctx.get("lineage", {}).has(str(p.get("uid", ""))))
	ctx = cb.with_lineage(ctx.duplicate(false), str(p.get("uid", "")))
	if bool(P.get("impact_group", false)):
		ctx["impact_group_uid"] = cb.next_hit_uid("impact_group", int(target.eid) if target != null else -1) + "|" + str(p.get("uid", ""))
		ctx["impact_group_seen"] = {}
	if str(ctx.get("source_effect", "")) != "" or p.family in ["ExpandingRing", "TravelingWave", "ScatteredImpacts", "PathGather", "PathStream"] or (p.family == "AreaImpact" and str(P.get("shape", "")) != ""):
		var plin: Dictionary = ctx.get("propagation_lineage", {}).duplicate()
		plin[str(p.get("uid", ""))] = true
		ctx["propagation_lineage"] = plin
	var visited := {}
	if target != null:
		visited[target.eid] = true
	var reaction: Dictionary = ctx.budget.get("interaction_retargets", {}).get(P.get("interaction", ""), {})
	if not reaction.is_empty():
		visited = reaction.visited
		reaction.busy = true
	if p.family == "Pierce":
		for state in retarget_states(cb, carry, ctx):
			visited.merge(state.visited)
	var tx: Array = cb.support.transform_ops(p, ctx, target) if cb.support != null and cb.support.active else []
	var tx_slot: String = {"Pierce": "pierce", "MeteorFall": "impact", "PathGather": "gather",
		"PathStream": "pass", "InvokeNativeAttack": "attack", "MultiImpact": "mini"}.get(p.family, "")
	if not tx.is_empty() and tx_slot != "":
		p = p.duplicate(false)
		p.slots = p.slots.duplicate(false)
		p.slots[tx_slot] = p.slots.get(tx_slot, []) + tx
	var natives := build_natives(p)
	var subs := slot_children(p)
	if tx_slot == "" and p.family != "ChainTransfer":
		subs += tx
	var deferred: Array = []
	var el := carry_element(carry, natives, ctx)
	match p.family:
		"PathGather":
			CombatRoutes.gather(cb, p, target, pos, ctx, scale)
		"PathStream":
			CombatRoutes.stream(cb, p, carry, target, pos, ctx, scale)
		"ChainTransfer":
			_chain_transfer(cb, p, P, carry, target, ctx, deferred, visited, reaction, el, scale)
		"Pierce":
			CombatGeometry.pierce_v4(cb, p, P, carry, target, pos, ctx, deferred, visited, natives, scale, el)
		"AreaImpact":
			if bool(P.get("statuses_only", false)):
				_area_impact(cb, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
			else:
				CombatGeometry.area_impact_v4(cb, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
		"ExpandingRing":
			CombatGeometry.expanding_ring(cb, p, P, carry, target, pos, ctx, natives, subs, el, scale)
		"TravelingWave":
			CombatGeometry.traveling_wave(cb, p, P, carry, target, pos, ctx, natives, subs, el, scale)
		"ScatteredImpacts":
			CombatGeometry.scattered_impacts(cb, p, P, carry, target, pos, ctx, natives, subs, el, scale)
		"InvokeNativeAttack":
			_invoke_native_attack(cb, p, target, pos, ctx)
		"SpawnFragments":
			_spawn_fragments(cb, p, P, carry, pos, ctx, deferred, visited, natives, subs, el, scale)
		"MultiImpact":
			_multi_impact(cb, p, P, carry, pos, ctx, deferred, visited, scale)
		"Fork":
			if bool(P.get("angle_split", false)):
				CombatGeometry.angle_split_fork(cb, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
			else:
				_fork(cb, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
		"Line", "Wave":
			_line_or_wave(cb, p, P, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
		"Ring":
			_ring(cb, p, P, carry, pos, ctx, natives, subs, el, scale)
		"Replay":
			_replay(cb, p, P, target, pos, ctx, subs, el, scale)
		"Volley":
			_volley(cb, P, carry, pos, ctx, natives, subs, scale)
		"Relay":
			if relay_reentered:
				cb.count("relay.lineage_blocked")
			else:
				_relay(cb, P, carry, target, pos, ctx, natives, subs, el, scale)
		"MeteorFall":
			_meteor_fall(cb, p, natives, target, pos, ctx)
		"Aura":
			CombatStatuses.apply_aura(cb, p, pos, ctx)
			if not subs.is_empty():
				var ac: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power))
				ac["intent_via"] = ""
				cb.run_event(subs, target, pos, ac)
		_:
			var custom: Callable = custom_handlers.get(p.family, Callable())
			if custom.is_valid():
				custom.call(cb, p, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale)
	if not reaction.is_empty(): reaction.busy = false
	run_deferred(cb, deferred)


# ------------------------------------------------------------------ per-family propagator handlers

static func _chain_transfer(cb, p: Dictionary, P: Dictionary, carry: Array, target, ctx: Dictionary,
		deferred: Array, visited: Dictionary, reaction: Dictionary, el: String, scale: float) -> void:
	var cur = target
	var first_target = target
	var last_hop_target = null
	var m: Dictionary = SpecCombat.chain_mods(cb, int(ctx.tower) if reaction.is_empty() else -1)
	var bm = cb.game.get("mods") if cb.game != null else null
	var fctx := {"element": el, "rune": str(p.get("rune", ""))}
	var hops := int(P.hops)
	if hops > 0 and int(m.hops_add) != 0:
		hops = maxi(int(m.min_hops), hops + int(m.hops_add))
	if reaction.is_empty() and hops > 0 and bm != null and bm.any("v3_chain_bounces_mult"):
		hops = maxi(1, roundi(bm.value("v3_chain_bounces_mult", float(hops), fctx)))
	var base := float(P.power)
	if float(m.power_mult) != 1.0 or float(m.power_add) != 0.0:
		base = clampf(base * float(m.power_mult) + float(m.power_add), 0.0, 1.0)
	if reaction.is_empty() and bm != null and bm.any("v3_chain_hop_power"):
		base = clampf(bm.value("v3_chain_hop_power", base, fctx), 0.05, 1.5)
	if reaction.is_empty() and V3Artifacts.has(cb.game, "V3S_STORM_SEED"):
		base = maxf(0.05, 1.0 - (1.0 - base) * 1.2)
	var cp_mult: float = float(bm.value("v3_chain_pierce_power", 1.0, fctx)) if reaction.is_empty() and bm != null and bm.any("v3_chain_pierce_power") else 1.0
	var cstate := {}
	var left := hops
	var k := 0
	var refunds := 0
	var tx: Array = cb.support.transform_ops(p, ctx, target) if reaction.is_empty() and cb.support != null and cb.support.active else []
	while left > 0:
		k += 1
		if cur == null:
			break
		if not reaction.is_empty() and (int(reaction.left) <= 0 or not cb._interaction_target(cur, cb.INTER[P.interaction].if_target)):
			break
		for state in retarget_states(cb, carry, ctx):
			visited.merge(state.visited)
		var rng: float = float(cb.BUD.chain_range_tiles) * (float(cb.INTER.wet_conducts.effect.chain_range_mult) if cur.has("wet") else 1.0) * float(m.get("range_mult", 1.0))
		if not reaction.is_empty(): rng = float(P.range)
		var n = null
		if reaction.is_empty():
			n = _chain_pick(cb, cur, visited, rng, m, k, int(ctx.tower), cstate)
		else:
			n = cb.nearest(cur.tile_pos(), visited, rng, [])
		if n == null:
			cb.count("prop.ChainTransfer.no_target")
			break
		if not reaction.is_empty():
			reaction.left = int(reaction.left) - 1
			cb.count("interaction." + str(P.interaction) + ".bounce")
		cb.count("prop.ChainTransfer.hit")
		visited[n.eid] = true
		last_hop_target = n
		# enemy-mode supporter Bounce: a hop leaving an eligible enemy keeps its right (2 in → 2 out); never a new hop
		var free: Dictionary = cb.support.hop_free(cur, ctx) if reaction.is_empty() and cb.support != null and cb.support.active and refunds < int(cb.support.P.stack.refund_cap_per_chain) else {}
		if free.is_empty():
			left -= 1
		else:
			refunds += 1
		var hop: float = pow(base, k) * (float(m.first) if k == 1 else 1.0) * (pow(1.0 - float(m.decay), k - 2) if k > 2 else 1.0) * cp_mult
		var c: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * scale * hop)
		c = contact_ctx(cb, c, "chain", n.eid)
		c["dir"] = (n.tile_pos() - cur.tile_pos()).normalized()
		if cb.intent_measure:
			cb.count("intent.chain.tower.%d" % int(ctx.tower))
			c["intent_chain"] = true
		cb.game.vfx.link(cur.global_position, n.global_position, el, (str(p.get("verb", "")) if str(p.get("verb", "")) != "" else "seker"))
		var jump: Array = p.slots.get("jump", [])
		if not tx.is_empty():
			jump = jump + tx
		if not free.is_empty():
			cb.support.run_event_kids(free, n, c)
		if float(m.seal) > 0.0 and not jump.is_empty():
			var landed := transfer(cb, deferred, carry, [], n, c)
			if k == 1:
				var cs: Dictionary = landed.duplicate(false)
				cs["power"] = float(c.power) * float(m.seal)
				transfer(cb, deferred, carry, jump, n, cs, false)
				cb.count("chain.graft_seal")
		else:
			transfer(cb, deferred, carry, jump, n, c)
		V3Artifacts.on_chain_hit(cb, n, p, c)
		# ELECTRIC_N1 (v3_chain_first_fork): first hop forks to additional targets.
		if k == 1 and reaction.is_empty() and bm != null and bm.has_entry("v3_chain_first_fork", fctx):
			var fork_n := maxi(1, int(bm.entry_params("v3_chain_first_fork", fctx).get("targets", 2)))
			for _fi in range(fork_n - 1):
				var fn = _chain_pick(cb, cur, visited, rng, m, 1, int(ctx.tower), cstate)
				if fn == null:
					break
				visited[fn.eid] = true
				cb.count("prop.ChainTransfer.hit")
				cb.count("v3.chain_first_fork")
				var fc: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * scale * hop)
				fc = contact_ctx(cb, fc, "chain", fn.eid)
				fc["dir"] = (fn.tile_pos() - cur.tile_pos()).normalized()
				cb.game.vfx.link(cur.global_position, fn.global_position, el, "çatal ark")
				transfer(cb, deferred, carry, jump, fn, fc)
				V3Artifacts.on_chain_hit(cb, fn, p, fc)
		cur = n
	# V3_ECHO_ARC: the last bounce returns to the first target.
	if reaction.is_empty() and V3Artifacts.has(cb.game, "V3_ECHO_ARC") and last_hop_target != null and first_target != null \
			and is_instance_valid(first_target) and first_target.alive and not first_target.leaked and last_hop_target != first_target:
		var ek := k + 1
		var ehop: float = pow(base, ek) * (pow(1.0 - float(m.decay), ek - 2) if ek > 2 else 1.0) * cp_mult
		var ec: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * scale * ehop)
		ec = contact_ctx(cb, ec, "chain", first_target.eid)
		ec["dir"] = (first_target.tile_pos() - last_hop_target.tile_pos()).normalized()
		cb.count("prop.ChainTransfer.hit")
		cb.count("v3.echo_arc")
		cb.game.vfx.link(last_hop_target.global_position, first_target.global_position, el, "yankı")
		var ejump: Array = p.slots.get("jump", [])
		if not tx.is_empty():
			ejump = ejump + tx
		transfer(cb, deferred, carry, ejump, first_target, ec)
		V3Artifacts.on_chain_hit(cb, first_target, p, ec)


static func _chain_pick(cb, cur, visited: Dictionary, rng: float, mods: Dictionary, hop: int, tower: int, state: Dictionary):
	var excluded := visited
	var remember := float(mods.no_recent) > 0.0
	if remember:
		excluded = visited.merged(SpecCombat._recent(cb, cb.chain_memory, tower, float(mods.no_recent)))
	var peer = CombatStatuses.link_peers(cb, tower, cur, excluded)
	if peer == null:
		return SpecCombat.chain_pick(cb, cur, visited, rng, ["conductive", "wet", "focus"], mods, hop, tower, state)
	if remember:
		if not cb.chain_memory.has(tower):
			cb.chain_memory[tower] = {}
		cb.chain_memory[tower][peer.eid] = cb.game.now
	cb.count("chain.link_graph")
	return peer


static func _area_impact(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary,
		deferred: Array, visited: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var c: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac) * scale)
	if cb.intent_measure: cb.count("intent.impact_batches")
	var area_ab := str(p.abilities[0]) if not p.get("abilities", []).is_empty() else ""
	cb.game.vfx.area(Vector3(pos.x * 2.0, 0.05, pos.y * 2.0), float(P.r), el, int(p.get("grade", 1)), area_ab)
	var area_carry: Array = carry if float(P.frac) > 0.0 or P.get("carry_status", false) else []
	if P.get("statuses_only", false):
		area_carry = status_copies(carry, float(P.get("status_dur_mult", 1.0)), str(P.get("fallback_status", "")), p, bool(ctx.get("host_carry", false)))
	for n in cb.alive():
		var inside: bool = (n.tile_pos() - pos).length() <= float(P.r)
		if not inside and not visited.has(n.eid):
			continue
		if cb.intent_measure: cb.count("intent.impact_targets")
		if not visited.has(n.eid):
			cb.count("prop.AreaImpact.hit")
			transfer(cb, deferred, area_carry, subs, n, contact_ctx(cb, c, "area", n.eid), true, natives, ctx)
		else:
			var sc := c.duplicate(false)
			sc["intent_via"] = ""
			sub(cb, deferred, subs, n, sc)
			if target != null and n == target and not natives.is_empty():
				deliver_natives(cb, natives, n, ctx)


static func _spawn_fragments(cb, p: Dictionary, P: Dictionary, carry: Array, pos: Vector2, ctx: Dictionary,
		deferred: Array, visited: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var radial := bool(P.get("radial", false))
	var bm = cb.game.get("mods") if cb.game != null else null
	var count := int(P.n) + (int(bm.flat("v3_stone_fragments_add", {"rune": str(p.get("rune", ""))})) if bm != null and bm.any("v3_stone_fragments_add") else 0)
	for i in count:
		cb.count("fragment")
		var n = fragment_target(cb, pos, visited, i, count, radial)
		if n == null:
			cb.count("prop.SpawnFragments.miss")
			cb.game.vfx.shard(Vector3(pos.x * 2.0, 0.3, pos.y * 2.0), null, i, el)
			continue
		visited[n.eid] = true
		var c: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac) * scale)
		cb.count("prop.SpawnFragments.hit")
		cb.game.vfx.shard(Vector3(pos.x * 2.0, 0.3, pos.y * 2.0), n, i, el)
		transfer(cb, deferred, carry, subs, n, contact_ctx(cb, c, "fragment", n.eid), true, natives, ctx)


static func _multi_impact(cb, p: Dictionary, P: Dictionary, carry: Array, pos: Vector2, ctx: Dictionary,
		deferred: Array, visited: Dictionary, scale: float) -> void:
	for i in int(P.n):
		var sgn := 1.0 if i % 2 == 0 else -1.0
		var off := Vector2(float(P.spread) * sgn * (1 + i / 2), float(P.spread) * 0.5 * -sgn)
		var at := pos + off
		cb.game.vfx.mini_meteor(Vector3(at.x * 2.0, 0.0, at.y * 2.0))
		cb.count("meteor.mini_impact")
		var n = cb.nearest(at, visited, 0.45)
		if n == null:
			continue
		visited[n.eid] = true
		var c: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac) * scale)
		transfer(cb, deferred, carry, p.slots.get("mini", []), n, contact_ctx(cb, c, "mini_impact", n.eid))


static func _fork(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary,
		deferred: Array, visited: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var from: Vector2 = target.tile_pos() if target != null else pos
	var fork_ab := str(p.abilities[0]) if not p.get("abilities", []).is_empty() else ""
	var fork_fx_played := false
	for i in int(P.k):
		cb.count("fork.branch")
		var n = cb.nearest(from, visited, float(P.get("range", 1.5)), ["focus", "conductive"])
		if n == null:
			cb.count("prop.Fork.miss")
			continue
		visited[n.eid] = true
		var c: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac) * scale)
		c = contact_ctx(cb, c, "fork", n.eid)
		c["dir"] = (n.tile_pos() - from).normalized()
		cb.count("prop.Fork.hit")
		var origin_w: Vector3 = target.global_position if target != null else Vector3(from.x * 2, 0.6, from.y * 2)
		if not fork_fx_played and not fork_ab.is_empty() and cb.game.vfx.has_method("ability_fx"):
			fork_fx_played = cb.game.vfx.ability_fx(fork_ab, origin_w, el, int(p.get("grade", 1)))
		cb.game.vfx.link(origin_w, n.global_position, el, "çatal")
		var fork_carry: Array = carry if float(P.frac) > 0.0 or P.get("carry_status", false) else []
		if float(P.frac) <= 0.0 and P.get("carry_status", false):
			fork_carry = carry.filter(func(o): return o.family == "ApplyStatus")
		transfer(cb, deferred, fork_carry, subs, n, c, true, natives, ctx)


static func _line_or_wave(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary,
		deferred: Array, visited: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var dir := event_dir(cb, ctx, target, pos)
	var from2: Vector2 = target.tile_pos() if target != null else pos
	var to := from2 + dir * float(P.length)
	cb.game.vfx.link(Vector3(from2.x * 2.0, 0.15, from2.y * 2.0), Vector3(to.x * 2.0, 0.15, to.y * 2.0), el, "çatlak")             # crack / wave follow the carried element too
	if p.family == "Wave":
		cb.game.vfx.area(Vector3(to.x * 2.0, 0.05, to.y * 2.0), float(P.width), el, int(p.get("grade", 1)))
	var c: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac) * scale)
	for n in cb.alive():
		if visited.has(n.eid):
			continue
		if seg_dist(n.tile_pos(), from2, to) <= float(P.width):
			visited[n.eid] = true
			cb.count("prop.%s.hit" % p.family)
			transfer(cb, deferred, carry, subs, n, contact_ctx(cb, c, "line_wave", n.eid), true, natives, ctx)
			if p.family == "Wave" and float(P.get("stun", 0.0)) > 0.0 and n.alive:
				var wsd: float = cb.control_dur(n, float(P.stun) * n.control_factor())
				n.stun_until = maxf(n.stun_until, cb.game.now + wsd)
				cb.count("stun.wave")
				if wsd > 0.0:
					cb.ledger.cc(int(ctx.tower), "stun", wsd, str(p.get("uid", "")))


static func _ring(cb, p: Dictionary, P: Dictionary, carry: Array, pos: Vector2, ctx: Dictionary,
		natives: Array, subs: Array, el: String, scale: float) -> void:
	var epoch: int = cb._epoch(int(ctx.tower))
	var rc: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac) * scale)
	var ring_carry := carry.duplicate()
	var tw := int(ctx.tower)
	var ring_delay: float = float(P.delay) + SpecCombat.late_graft(cb, p, rc)
	cb.count("ring.scheduled")
	cb.schedule(ring_delay, func():
		if cb._epoch(tw) != epoch: return
		cb.count("ring.fire")
		var area_ab := str(p.abilities[0]) if not p.get("abilities", []).is_empty() else ""
		cb.game.vfx.area(Vector3(pos.x * 2.0, 0.05, pos.y * 2.0), float(P.r), el, int(p.get("grade", 1)), area_ab)
		var later: Array = []
		for n in cb.alive():
			if (n.tile_pos() - pos).length() <= float(P.r):
				cb.count("prop.Ring.hit")
				transfer(cb, later, ring_carry, subs, n, contact_ctx(cb, rc, "ring", n.eid), true, natives, rc)
		run_deferred(cb, later)
	)


static func _replay(cb, p: Dictionary, P: Dictionary, target, pos: Vector2, ctx: Dictionary,
		subs: Array, el: String, scale: float) -> void:
	var epoch2: int = cb._epoch(int(ctx.tower))
	var rc2: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac) * scale)
	var ops2: Array = ctx.get("replay_payload", []) + [p] + subs
	var tw2 := int(ctx.tower)
	var tid: int = target.get_instance_id() if target != null else 0
	var replay_delay: float = float(P.delay) + SpecCombat.late_graft(cb, p, rc2)
	cb.count("replay.scheduled")
	cb.schedule(replay_delay, func():
		if cb._epoch(tw2) != epoch2: return
		var tt = instance_from_id(tid) if tid != 0 else null
		var victim = tt if tt != null and is_instance_valid(tt) and tt.alive and not tt.leaked and (tt.tile_pos() - pos).length() <= 1.2 else cb.nearest(pos, {}, 0.6)
		cb.count("replay.fire")
		cb.game.vfx.area(Vector3(pos.x * 2.0, 0.05, pos.y * 2.0), 0.4, el)
		if victim != null:
			cb.run_event(ops2, victim, victim.tile_pos(), contact_ctx(cb, rc2, "replay", victim.eid))
	)


static func _volley(cb, P: Dictionary, carry: Array, pos: Vector2, ctx: Dictionary, natives: Array, subs: Array, scale: float) -> void:
	var candidates: Array = cb.alive().filter(func(e): return (e.tile_pos() - pos).length() <= float(P.get("range", 2.0)))
	var near := CombatGeometry.focus_prioritize(candidates, pos)
	var shot_carry := carry if P.get("carry_host", false) else []
	var tw3 := int(ctx.tower)
	var epoch3: int = cb._epoch(tw3)
	for i in int(P.n):
		cb.count("volley.shot")
		if near.is_empty():
			cb.count("prop.Volley.miss")
			continue
		var tgt = near[i % near.size()]
		var tid3: int = tgt.get_instance_id()
		var vc: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)) * scale)
		cb.game.vfx.lava_blob(Vector3(pos.x * 2.0, 0.6, pos.y * 2.0), tgt, 0.4, Callable())
		cb.schedule(0.4, func():
			if cb._epoch(tw3) != epoch3: return
			var tt = instance_from_id(tid3)
			if tt != null and is_instance_valid(tt) and tt.alive and not tt.leaked:
				cb.count("prop.Volley.hit")
				var deferred: Array = []
				transfer(cb, deferred, shot_carry, subs, tt, contact_ctx(cb, vc, "volley", tt.eid), true, natives, vc)
				run_deferred(cb, deferred)
		)


static func _invoke_native_attack(cb, p: Dictionary, target, pos: Vector2, ctx: Dictionary) -> void:
	var attack_ops: Array = p.slots.get("attack", [])
	if attack_ops.is_empty():
		return
	cb.count("native_attack.invoke")
	var nc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power))
	nc["element"] = cb.visual_element(p, ctx)
	nc["carried"] = []
	nc["intent_via"] = ""
	var uid: String = cb.next_hit_uid("native_attack", target.eid if target != null else -1)
	nc["hit_uid"] = uid
	nc["valid_hit_uid"] = uid
	var at: Vector2 = target.tile_pos() if target != null and is_instance_valid(target) and target.alive else pos
	cb.run_event(attack_ops, target, at, nc)


static func _relay(cb, P: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	if target == null or not target.alive or target.leaked:
		return
	var tw := int(ctx.tower)
	var radius := float(P.get("range", 3.0))
	var unit = cb.minis.unit_near(tw, pos, radius)
	var rc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power))
	if unit != null:
		cb.count("relay.unit")
		pos = SummonRuntime.unit_tile_pos(unit.get("unit", unit))
		cb.minis.relay_attack(unit, target, ctx)
	elif P.has("network_ttl"):
		CombatStatuses.record_relay_target(cb, tw, target, float(P.network_ttl))
		var peer = CombatStatuses.relay_pick(cb, tw, target, pos, radius)
		var receiver = peer if peer != null else target
		var at: Vector2 = peer.tile_pos() if peer != null else pos
		if peer != null:
			cb.game.vfx.link(target.global_position, peer.global_position, el, "aktarım")
		cb.count("relay.network")
		rc.power = float(rc.power) * float(P.get("frac", 0.75)) * scale
		cb.run_event(carry + natives + subs, receiver, at, contact_ctx(cb, rc, "relay", receiver.eid))
		return
	else:
		cb.count("relay.helper")
		deliver_natives(cb, natives, target, rc)
	if not subs.is_empty() and target.alive:
		var rsc := rc.duplicate(false)
		rsc["intent_via"] = ""
		cb.run_event(subs, target, pos, rsc)


static func _meteor_fall(cb, p: Dictionary, _natives: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	var P: Dictionary = p.params
	var impact: Array = p.slots.get("impact", [])
	var tw := int(ctx.tower)
	var epoch: int = cb._epoch(tw)
	var mc: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.get("frac", 1.0)))
	mc["element"] = cb.visual_element(p, ctx, "impact")
	var fall_delay: float = float(P.delay) + SpecCombat.late_graft(cb, p, mc)
	var aim_target = target
	var bm_mt = cb.game.get("mods") if cb.game != null else null
	if bm_mt != null and bm_mt.has_entry("v3_meteor_densest_target", {"rune": "meteor"}):
		var best_e = null
		var best_c := -1
		var alive_list: Array = cb.alive()
		for cand in alive_list:
			if (cand.tile_pos() - pos).length() > 4.0: continue
			var cnt := 0
			for other in alive_list:
				if (other.tile_pos() - cand.tile_pos()).length() <= 1.2:
					cnt += 1
			if cnt > best_c:
				best_c = cnt
				best_e = cand
		if best_e != null:
			aim_target = best_e
			cb.count("v3.meteor_densest_target")
	var base: Vector2 = SummonRuntime.meteor_lead_tile(cb.game, aim_target, pos, fall_delay)
	for i in int(P.n):
		var ang := TAU * float(i) / maxf(1.0, float(P.n)) + float(int(ctx.tower) % 7) * 0.37
		var dist := float(P.get("spread", 0.0)) * (0.5 if int(P.n) <= 2 else 0.5 + 0.5 * float(i / 2))
		var off := Vector2(cos(ang), sin(ang)) * dist
		var at := base + off
		cb.count("meteor.graft.scheduled")
		cb.pressure_count(p, ctx, cb.area_targets_now(SummonRuntime.METEOR_VICTIM_RADIUS))
		var vis: bool = cb.meteor_visuals < cb.METEOR_VISUAL_BUDGET
		var w := Vector3(at.x * 2.0, 0.0, at.y * 2.0)
		if vis:
			cb.meteor_visuals += 1
			cb.game.vfx.meteor(w, fall_delay, func(): pass, str(mc.element))
		cb.schedule(fall_delay, func():
			if vis:
				cb.meteor_visuals = maxi(0, cb.meteor_visuals - 1)
			if cb._epoch(tw) != epoch:
				cb.count("meteor.graft.cancelled")
				return
			cb.game.vfx.mini_meteor(w, str(mc.element))
			var victim = cb.nearest(at, {}, SummonRuntime.METEOR_VICTIM_RADIUS)
			cb.count("meteor.graft.impact" if victim != null else "meteor.graft.miss")
			var lc := mc.duplicate(false)
			lc["pressure_counted"] = true
			var muid: String = cb.next_hit_uid("meteor", victim.eid if victim != null else -1)
			lc["hit_uid"] = muid
			lc["valid_hit_uid"] = muid
			cb.run_event(impact, victim, at, lc)
			V3Artifacts.on_meteor_impact(cb, at, impact, lc, tw)
		)


# ------------------------------------------------------------------ shared propagation helpers

static func contact_ctx(cb, ctx: Dictionary, tag: String, eid: int) -> Dictionary:
	var contact := ctx.duplicate(false)
	var uid: String = cb.next_hit_uid(tag, eid)
	contact["hit_uid"] = uid
	contact["valid_hit_uid"] = uid
	return contact


static func retarget_states(cb, carry: Array, ctx: Dictionary) -> Array:
	var out: Array = []
	for id in ctx.budget.get("interaction_retargets", {}):
		if carry.any(func(o): return o.family + ":" + str(o.params.get("element", "")) == cb.INTER[id].on):
			out.append(ctx.budget.interaction_retargets[id])
	return out


static func transfer(cb, deferred: Array, carry: Array, ops: Array, n, c: Dictionary, apply_carry := true,
		natives: Array = [], native_parent: Dictionary = {}) -> Dictionary:
	c = c.duplicate(false)
	if not cb.admit_impact_contact(c, n):
		return c
	var pre: Array = cb.minis.gate(cb.phase_ops(ops, "pre_damage", true), c)
	var post: Array = cb.phase_ops(ops, "pre_damage", false)
	var merged: Array = []
	var src: Array = carry if apply_carry else []
	var i := 0
	var j := 0
	while i < src.size() or j < pre.size():
		if j >= pre.size() or (i < src.size() and int(src[i].params.get("event_order", 1050)) <= int(pre[j].params.get("event_order", 1050))):
			merged.append(src[i])
			i += 1
		else:
			merged.append(pre[j])
			j += 1
	var was_alive: bool = n.alive
	var at: Vector2 = n.tile_pos()
	var real0: float = cb.damage_real
	if not merged.is_empty():
		cb.apply_payload(merged, n, c, at)
	var cc := c.duplicate(false)
	cc["carried"] = carry
	cc["replay_delivery"] = c.get("replay_delivery", []) + merged
	if not natives.is_empty() and n.alive:
		var nc: Dictionary = cb.child_ctx(native_parent, int(native_parent.gen) + 1, float(native_parent.power))
		nc["impact_group_uid"] = ""
		nc["impact_group_seen"] = {}
		nc["hit_uid"] = c.get("hit_uid", "")
		nc["valid_hit_uid"] = c.get("valid_hit_uid", "")
		cb.apply_payload(natives, n, nc, at)
		cc.replay_delivery += natives
	var dealt_here: float = cb.damage_real - real0
	if dealt_here > 0.0:
		cc["link_damage"] = dealt_here
	cc["intent_via"] = ""
	if was_alive and not n.alive:
		cc["killed_target"] = int(n.eid)
	sub(cb, deferred, post, n, cc, at)
	return cc


static func sub(cb, deferred: Array, ops: Array, n, c: Dictionary, event_pos = null) -> void:
	if ops.is_empty():
		return
	var at: Vector2 = n.tile_pos() if event_pos == null else event_pos
	if cb.v2:
		deferred.append([ops, n, c, at])
	else:
		cb.run_event(ops, n, at, c)


static func run_deferred(cb, deferred: Array) -> void:
	for d in deferred:
		if is_instance_valid(d[1]):
			cb.run_event(d[0], d[1], d[3] if d.size() > 3 else d[1].tile_pos(), d[2])


static func carry_element(carry: Array, natives: Array = [], ctx: Dictionary = {}) -> String:
	for o in natives + carry:
		if o.family == "Damage":
			return o.params.element
	# V4 transforms can put any host element on a status (e.g. a water-coloured burn).
	# Authored status names are only a legacy fallback, never an override of runtime colour.
	for o in carry:
		if o.family == "ApplyStatus" and str(o.params.get("element", "")) != "":
			return str(o.params.element)
	if str(ctx.get("element", "")) != "":
		return str(ctx.element)
	for o in carry:
		if o.family == "ApplyStatus":
			return {"burn": "fire", "poison": "poison", "slow": "ice", "cold": "ice", "bleed": "blood", "wet": "water"}.get(o.params.status, str(o.params.get("element", "arcane")))
	return "electric"


static func slot_children(p: Dictionary) -> Array:
	var out: Array = []
	for slot in p.slots:
		if slot in ["attack", "impact", "then", "incoming"]:
			continue
		out.append_array(p.slots[slot])
	return out


static func build_natives(p: Dictionary) -> Array:
	var out: Array = []
	var i := 0
	for n in p.params.get("native", []):
		var params: Dictionary = n.duplicate()
		params.erase("family")
		if p.params.has("pressure"):
			params["pressure"] = p.params.pressure
		out.append({"family": n.family, "uid": str(p.uid) + ".native%d" % i, "params": params, "slots": {}, "depth": p.get("depth", 0), "rune": p.get("rune", ""), "grade": p.get("grade", 1)})
		i += 1
	return out


static func deliver_natives(cb, natives: Array, n, ctx: Dictionary) -> void:
	if natives.is_empty() or n == null or not n.alive:
		return
	cb.apply_payload(natives, n, cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power)))


static func status_copies(carry: Array, dur_mult: float, fallback: String, p: Dictionary, host_carry := false) -> Array:
	var out: Array = []
	for o in carry:
		if o.family != "ApplyStatus":
			continue
		var c: Dictionary = o.duplicate(false)
		c.params = o.params.duplicate()
		if c.params.has("dur"):
			c.params.dur = float(c.params.dur) * dur_mult
		c.slots = {}
		out.append(c)
	if fallback == "slow" and (out.is_empty() or (host_carry and not out.any(func(x): return str(x.params.get("status", "")) == "slow"))):
		out.append({"family": "ApplyStatus", "uid": str(p.uid) + ".native.chill", "params": {"status": "slow", "pct": 0.3, "dur": 1.5}, "slots": {}, "depth": p.get("depth", 0)})
	return out


static func every_due(cb, p: Dictionary, target, ctx: Dictionary) -> bool:
	var n := int(p.params.get("every", 0))
	if n <= 1:
		return true
	var key := "%d|%s" % [int(ctx.tower), str(p.uid)]
	if str(p.params.get("every_scope", "node")) == "target" and target != null:
		key += "|%d" % int(target.eid)
	var uid := str(ctx.get("valid_hit_uid", ""))
	if uid != "":
		var seen: Dictionary = cb.every_contacts.get_or_add(key, {})
		if seen.has(uid):
			return false
		seen[uid] = true
	cb.counters[key] = int(cb.counters.get(key, 0)) + 1
	if int(cb.counters[key]) % n != 0:
		cb.count("every.wait")
		return false
	cb.count("every.fire")
	return true


static func fragment_target(cb, pos: Vector2, visited: Dictionary, i: int, n: int, radial: bool):
	if not radial:
		return cb.nearest(pos, visited, 1.0, "focus")
	var best = null
	var bk := [9, 1e9, 1 << 30]
	var a0 := TAU * float(i) / float(maxi(1, n))
	for e in cb.game.enemies:
		if not e.alive or e.leaked or visited.has(e.eid):
			continue
		var d: Vector2 = e.tile_pos() - pos
		var dl := d.length()
		if dl > 1.2 or dl < 1e-4:
			continue
		var da := absf(wrapf(d.angle() - a0, -PI, PI))
		if da > PI / float(maxi(1, n)) + 1e-6:
			continue
		var rank := 0 if e.has("focus") else 1
		if rank < bk[0] or (rank == bk[0] and (dl < bk[1] or (dl == bk[1] and e.eid < bk[2]))):
			bk = [rank, dl, e.eid]
			best = e
	return best if best != null else cb.nearest(pos, visited, 1.0, "focus")


static func event_dir(cb, ctx: Dictionary, target, pos: Vector2) -> Vector2:
	var d: Vector2 = ctx.get("dir", Vector2.ZERO)
	if d.length() > 0.01:
		return d.normalized()
	var owner = cb.tower_owner(int(ctx.tower))
	var at: Vector2 = target.tile_pos() if target != null else pos
	if owner != null:
		var tp := Vector2(owner.cell.x, -owner.cell.y)
		var dd := at - tp
		if dd.length() > 0.01:
			return dd.normalized()
	return Vector2(1, 0)


static func seg_dist(q: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((q - a).dot(ab) / maxf(1e-6, ab.length_squared()), 0.0, 1.0)
	return (a + ab * t - q).length()
