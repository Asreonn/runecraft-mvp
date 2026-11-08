extends RefCounted
## Generic effect runtime — GDScript twin of runes/mechanics/sim.py, on the real map.
## Ops come from rune_lib.compile_recipe(): Dictionaries {family, params, slots, verb, uid, ...}.
## No rune-pair code: every behaviour is a family/status handler. Distances are in tiles
## (world units / 2). Path "along" movement uses Enemy.s.

const Artifact := preload("res://scripts/artifact_effects.gd")
const Towers := preload("res://scripts/towers.gd")
const PAYLOAD := ["Damage", "ApplyStatus", "ForceMove", "CreateGroundField", "ModifyIncomingDamage", "ManaSiphon"]
const PROPAGATORS := ["ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "MultiImpact"]

var effects
var game                      # game.gd (now, enemies, add_mana, add_stones, vfx)
var BUD: Dictionary
var INTER: Dictionary = {}
var membership
var freeze_reapply_immunity_s := 0.0
var field_policy: Dictionary
var field_event_counts: Dictionary = {}
var fields: Array = []        # Dictionaries
var damage_total := 0.0
var _fid := 0
var damage_real := 0.0         # damage that removed HP (overkill excluded) — mana and DPS use this
var marks_live := 0            # live mana-mark instance accounting
var audit_conv := false        # tests / sandbox: per-enemy real HP vs HP converted to mana ({eid: [real, converted]})
var conv_audit: Dictionary = {}


var v2 := true                 # Rune Mechanics v2 (spec coefficients.model); v1 stays selectable for measurements
var minis                      # decision 16: mini summons + rate-limited (off-carrier) grafts (minis.gd)
var golem_defense
var intent_field_depth := 0
var intent_measure := false
var intent_actors: Dictionary = {}
var intent_deaths: Array = []
var stats: Dictionary = {}     # event counters for tests / tools/sandbox.gd ("freeze", "kill_frozen", "prop.ChainTransfer.hit", ...)


func count(key: String, n := 1.0) -> void:
	stats[key] = float(stats.get(key, 0.0)) + n


func _init(g, spec_dict: Dictionary) -> void:
	game = g
	effects = Artifact.new(self)
	BUD = spec_dict.budgets
	freeze_reapply_immunity_s = float(spec_dict.get("statuses", {}).get("cold", {}).get("reapply_immunity_s", 0.0))
	field_policy = spec_dict.field_events
	membership = preload("res://scripts/field_membership.gd").new(self)
	field_event_counts = membership.counts
	v2 = str(spec_dict.coefficients.get("model", "v1")) == "v2"
	for i in spec_dict.interactions:
		INTER[i.id] = i
	minis = preload("res://scripts/minis.gd").new(self)
	golem_defense = preload("res://scripts/golem_defense.gd").new(self)


func ctx_new(tower_id: int, gen := 0, budget = null, power := 1.0) -> Dictionary:
	return {"gen": gen, "budget": budget if budget != null else {"left": int(BUD.applications_per_root_event)},
		"power": power, "carried": [], "tower": tower_id, "event_damage": 0.0}


func child_ctx(ctx: Dictionary, gen: int, power: float) -> Dictionary:
	return {"gen": gen, "budget": ctx.budget, "power": power, "carried": [], "tower": ctx.tower, "event_damage": 0.0, "mini_attack": ctx.get("mini_attack", false), "intent_origin": ctx.get("intent_origin", "direct"), "intent_uid": ctx.get("intent_uid", "unattributed"), "artifact_repeat": ctx.get("artifact_repeat", false), "artifact_child": ctx.get("artifact_child", false), "artifact_status_mult": ctx.get("artifact_status_mult", 1.0)}


func tower_owner(id: int):
	for t in game.towers:
		if t.tid == id:
			return t
	return null


func tick_rate(tower: int, op: Dictionary) -> float:
	var owner = tower_owner(tower)
	return 1.0 + Towers.value(owner.passives, "swift_decay", "x") if owner != null else float(op.params.get("tick_rate", 1.0))


## Echo repeats graft subtrees once, without multiplying repeats again at every nested slot.
## A host op copy remembers its canonical op (`echo_canon`): a damage-over-time status stores the canonical program
## and only keeps one deferred Echo right (user, 2026-11-02), never the doubled program for its whole life.
func _echo_ops(ops: Array) -> Array:
	var out := []
	for o in ops:
		if int(o.get("depth", 0)) > 0:
			out.append(o)
			out.append(o)
		else:
			var copy: Dictionary = o.duplicate(true)
			copy.erase("echo_canon")
			for key in copy.get("slots", {}):
				copy.slots[key] = _echo_ops(copy.slots[key])
			copy["echo_canon"] = o.get("echo_canon", o)
			out.append(copy)
	return out


## Echo on a DoT application (user, 2026-11-02): one right per status instance for the NEXT natural carrier event
## (burn / poison tick, bleed distance step, the next burn trail drop), alive until this application's own natural
## end. A pending right is not stacked or extended by another Echo application; normal refreshes neither extend nor
## clear it. ICD / budget rejections still use it up.
func _echo_grant(rec: Dictionary, dur: float, trail: bool) -> void:
	var until: float = game.now + dur
	if float(rec.get("echo_until", -1.0)) < game.now:
		rec["echo_until"] = until
		count("echo.deferred_granted")
	if trail and float(rec.get("echo_trail_until", -1.0)) < game.now:
		rec["echo_trail_until"] = until


## Takes the pending right of `key` (a deferred Echo) if it is still alive; expired rights are dropped.
func _echo_take(rec: Dictionary, key := "echo_until") -> bool:
	if not rec.has(key):
		return false
	var ok: bool = game.now <= float(rec[key]) + 1e-6
	rec.erase(key)
	count("echo.deferred_used" if ok else "echo.deferred_expired")
	return ok


func alive() -> Array:
	return game.enemies.filter(func(e): return e.alive and not e.leaked)


func dist_t(a, b) -> float:
	return (a.tile_pos() - b.tile_pos()).length()


func nearest(pos: Vector2, exclude: Dictionary, within: float, prefer := ""):
	var best = null
	var bk := [9, 1e9, 1 << 30]
	for e in game.enemies:                 # same set as alive(), without allocating a filtered copy
		if not e.alive or e.leaked or exclude.has(e.eid):
			continue
		var d: float = (e.tile_pos() - pos).length()
		if d > within:
			continue
		var key := [0 if prefer != "" and e.has(prefer) else 1, d, e.eid]
		if key[0] < bk[0] or (key[0] == bk[0] and (key[1] < bk[1] or (key[1] == bk[1] and key[2] < bk[2]))):
			bk = key
			best = e
	return best


# ------------------------------------------------------------------ events

## Generations a propagator may run below (twin of sim.gen_limit). v2: authored nesting consumes one generation per
## recipe level, so a propagator of depth d gets max_generation + (d - 1), never max_generation_hard or more.
func gen_limit(p: Dictionary) -> int:
	if not v2:
		return int(BUD.max_generation)
	return mini(int(BUD.max_generation) + maxi(0, int(p.get("depth", 0)) - 1), int(BUD.max_generation_hard))


## Generation of a status' later ticks: it spreads only on its first tick.
func no_spread_gen() -> int:
	return int(BUD.max_generation_hard) if v2 else int(BUD.max_generation)


## Classification belongs to one delivery, never to the root budget. Overflow remains a
## shield_hit delivery: HP loss must not unlock its negative-status grafts midway through it.
func _delivery_ctx(ctx: Dictionary, target) -> Dictionary:
	var delivery := ctx.duplicate(false)
	delivery["hit_event"] = "shield_hit" if target.shield > 0.0 else "hp_hit"
	delivery["hit_target"] = target.eid
	return delivery


func _shield_delivery(e, ctx: Dictionary) -> bool:
	return e.shield > 0.0 or (ctx.get("hit_event", "") == "shield_hit" and int(ctx.get("hit_target", -1)) == e.eid)


func run_event(ops: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	ctx = ctx.duplicate(false)
	ctx.artifact_grafts = {}
	ctx.artifact_repeats = []
	ctx.artifact_event_owned = true
	if target != null:
		ctx = _delivery_ctx(ctx, target)
	if ctx.get("echo", false):
		count("echo.requested_event")
		if Towers.walk(ops).any(func(o): return int(o.get("depth", 0)) > 0):
			count("echo.eligible_event")
		ops = _echo_ops(ops)
		ctx = ctx.duplicate(false)
		ctx["echo"] = false
	# Repetitions share the same node ICD as the original. Gate AFTER expansion so Echo
	# cannot admit two simultaneous mini summons / off-carrier effects from one node.
	ctx["artifact_position"] = pos
	ops = minis.gate(ops, ctx)
	if ctx.get("golem_damaged", false) and not ops.is_empty() and int(ctx.budget.left) > 0:
		count("golem.defense_trigger")
	var payload := []
	var props := []
	for o in ops:                           # one pass (was two filtered copies)
		if o.family in PAYLOAD:
			payload.append(o)
		elif o.family in PROPAGATORS:
			props.append(o)
		elif o.params.get("mini", 0):
			graft_trigger(o, target, ctx)
			minis.spawn(o, target, pos, ctx)
	if target != null:
		apply_payload(payload, target, ctx, pos)
	else:
		# A picked delivery belongs to the event position, including events without an actor.
		var positional: Array = payload.filter(func(o): return _positional_field(o, ctx))
		if not positional.is_empty() and int(ctx.budget.left) > 0:
			ctx.budget.left = int(ctx.budget.left) - 1
			for op in positional:
				graft_trigger(op, null, ctx)
				make_field(pos, op, ctx)
	var carry: Array = payload.filter(func(o): return o.family != "CreateGroundField") + ctx.carried
	for p in props:
		if v2 and int(ctx.budget.left) <= 0:
			break                      # the root event budget is spent: nothing downstream could apply anything
		if int(ctx.gen) < gen_limit(p):
			graft_trigger(p, target, ctx)
			var artifact_budget_before := int(ctx.budget.left)
			propagate(p, carry, target, pos, ctx)
			if int(ctx.budget.left) < artifact_budget_before: effects.graft(p, target, ctx)

	effects.flush(ctx)


func _positional_field(o: Dictionary, ctx: Dictionary) -> bool:
	return o.family == "CreateGroundField" and o.params.get("delivery", "") == "event_position" and int(ctx.gen) < int(BUD.max_generation_hard)


func apply_payload(payload: Array, e, ctx: Dictionary, event_pos: Variant = null) -> void:
	var has_positional: bool = payload.any(func(o): return _positional_field(o, ctx))
	if (not e.alive and float(ctx.event_damage) <= 0.0 and not has_positional) or int(ctx.budget.left) <= 0:
		return
	ctx.budget.left = int(ctx.budget.left) - 1
	ctx = _delivery_ctx(ctx, e)
	var refract := _retarget_interaction(payload, e, ctx)
	# The compiler already scheduled this event. A local reaction queue lets a pre-damage threshold
	# emit after the enclosing hit settles, including its actual damage on a lethal hit.
	ctx["converters"] = payload.filter(func(o): return o.family == "ManaSiphon")
	var owns_queue := not ctx.has("reaction_queue")
	if owns_queue:
		ctx["reaction_queue"] = []
		ctx["conv"] = {"real": 0.0}          # HP of this event already turned into mana (each HP converts once)
	var before := damage_real
	var artifact_hit_mult: float = effects.hit_bonus(e, ctx) if payload.any(func(o): return o.family == "Damage") else 1.0
	for o in payload:
		if not e.alive and o.family != "ManaSiphon" and not _positional_field(o, ctx):
			continue
		if _shield_delivery(e, ctx) and o.family in ["ApplyStatus", "ForceMove"]:
			count("shield.blocked_status" if o.family == "ApplyStatus" else "shield.blocked_push")
			continue
		graft_trigger(o, e, ctx)
		if intent_measure: ctx["intent_uid"] = str(o.uid)
		match o.family:
			"Damage":
				deal(e, float(o.params.amount) * float(ctx.power) * artifact_hit_mult, o.params.element, ctx)
			"ApplyStatus":
				apply_status(e, o, ctx)
			"CreateGroundField":
				if o.params.get("delivery", "") != "event_position":
					make_field(e.tile_pos(), o, ctx)
				elif _positional_field(o, ctx):
					# A picked/grafted ability whose own slot is "trail" (e.g. fire_trail) is authored to
					# follow a moving target, not to drop one puddle at the hit point. Generic on the
					# ability's authored slot, not on any rune/element - any future trail-shaped ability
					# gets the same target-follows-with-a-strip behavior for free.
					if str(o.params.get("tick_slot", "")) == "trail" and e.alive:
						_grant_trailing(e, o, ctx)
					else:
						make_field(e.tile_pos() if event_pos == null else event_pos, o, ctx)
			"ForceMove":
				push(e, o, ctx)


	# A reaction (e.g. the freeze of a lethal hit) carries the hit's HP that no converter took yet: its own
	# strongest siphon converts that once (economy: each HP converts once).
	var late = ctx.get("late_conv")
	if late != null and float(late.left) > 0.0:
		var s = strongest_siphon(payload)
		if s != null:
			game.economy.rune_income(float(late.left) * float(s.params.siphon), mana_node_key(int(ctx.tower), s.uid), int(s.grade), int(ctx.tower), e.global_position, "siphon")
			count("conv.hp", float(late.left))
			count("conv.late", float(late.left))
			if audit_conv:
				_audit(e, 0.0, float(late.left))
			late.left = 0.0
	if owns_queue:
		var dealt := damage_real - before
		settle_reactions(ctx, dealt + float(ctx.event_damage), maxf(0.0, dealt - float(ctx.conv.real)))

	if not refract.is_empty():
		propagate(refract, payload.filter(func(o): return o.family != "CreateGroundField"), e, e.tile_pos(), ctx)

	if not ctx.get("artifact_event_owned", false): effects.flush(ctx)


func _retarget_states(carry: Array, ctx: Dictionary) -> Array:
	var out: Array = []
	for id in ctx.budget.get("interaction_retargets", {}):
		if carry.any(func(o): return o.family + ":" + str(o.params.get("element", "")) == INTER[id].on):
			out.append(ctx.budget.interaction_retargets[id])
	return out


func _interaction_target(e, status: String) -> bool:
	return game.now < e.frozen_until if status == "frozen" else e.has(status)


## One mutable allowance per root budget, shared by pierce and all descendant contexts.
func _retarget_interaction(payload: Array, e, ctx: Dictionary) -> Dictionary:
	for row in INTER.values():
		var effect: Dictionary = row.effect
		if not effect.has("retarget"):
			continue
		if not payload.any(func(o): return o.family + ":" + str(o.params.get("element", "")) == row.on):
			continue
		var states: Dictionary = ctx.budget.get("interaction_retargets", {})
		ctx.budget["interaction_retargets"] = states
		if not states.has(row.id):
			states[row.id] = {"left": maxi(0, int(effect.retarget.max_bounces)), "visited": {}, "busy": false}
		var state: Dictionary = states[row.id]
		state.visited[e.eid] = true
		if state.busy or int(state.left) <= 0 or not _interaction_target(e, row.if_target) or int(ctx.gen) >= int(BUD.max_generation_hard):
			return {}
		return {"uid": "interaction:" + str(row.id), "rune": "", "grade": 1, "depth": 0, "abilities": [], "family": "ChainTransfer", "params": {"hops": state.left, "power": clampf(float(effect.retarget.power), 0.0, 1.0), "interaction": row.id, "range": maxf(0.0, float(effect.retarget.range_tiles))}, "slots": {}, "verb": "kırılır"}
	return {}


func _audit(e, real: float, converted: float) -> void:
	var a: Array = conv_audit.get(e.eid, [0.0, 0.0])
	a[0] += real
	a[1] += converted
	conv_audit[e.eid] = a


func strongest_siphon(payload: Array):
	var best = null
	for o in payload:
		if o.family == "ManaSiphon" and (best == null or float(o.params.siphon) > float(best.params.siphon)):
			best = o
	return best


## Grafted ops that just ran, grouped per tower and donor rune family for diagnostics/tools.
## Triggers closer than GRAFT_GROUP_S merge into one recorded burst; no HUD badge drawing (AF1).
const GRAFT_GROUP_S := 0.25
var graft_recent: Dictionary = {}     # tower id -> {rune id: {"t": last trigger, "pop": start of the merged pop, "g": grade}}


func graft_trigger(o: Dictionary, e, ctx: Dictionary) -> void:
	if int(o.get("depth", 0)) <= 0:
		return
	if Artifact.has(game,"E02") and not str(o.get("family", "")) in PROPAGATORS: effects.graft(o, e, ctx)
	count("graft_trigger")
	if intent_measure: count("intent.event.uid." + str(o.uid))
	var tower := int(ctx.get("tower", -1))
	if tower < 0:
		return
	var rid := str(o.get("rune", "mana"))
	var per: Dictionary = graft_recent.get(tower, {})
	var rec = per.get(rid)
	if rec == null:
		rec = {"t": -INF, "pop": -INF, "g": int(o.get("grade", 1))}
		per[rid] = rec
	if game.now - float(rec.t) > GRAFT_GROUP_S:
		rec.pop = game.now                       # a new burst; triggers inside one burst share this pop
		count("graft_burst")
	rec.t = game.now
	rec.g = maxi(int(rec.g), int(o.get("grade", 1)))
	graft_recent[tower] = per


## Every reaction runs at most once; a held queue is owned by the enclosing tick/hit event.
func effect_event(ops: Array, e, ctx: Dictionary) -> void:
	if ops.is_empty():
		return
	if ctx.has("reaction_queue"):
		ctx.reaction_queue.append({"ops": ops, "target": e, "ctx": child_ctx(ctx, ctx.gen, 1.0)})
	else:
		run_event(ops, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))


## `unconverted`: HP of the enclosing hit that no converter took; the first reaction siphon converts it (once).
func settle_reactions(ctx: Dictionary, damage: float, unconverted := 0.0) -> void:
	var pending: Array = ctx.get("reaction_queue", [])
	# Clear before dispatch: child events cannot redeliver this record.
	var events := pending.duplicate(false)
	pending.clear()
	var late := {"left": unconverted}
	for record in events:
		record.ctx.event_damage = damage
		record.ctx["late_conv"] = late
		run_event(record.ops, record.target, record.target.tile_pos(), record.ctx)


## A slot is split by its COMPILED phase; no status/family lookup in runtime scheduling.
func phase_ops(ops: Array, phase: String, before: bool) -> Array:
	return ops.filter(func(o): return (str(o.params.get("event_phase", "")) == phase) == before)


## M03: one record per entity. Consume before dispatch, so even a lethal first contact cannot replay it.
func birth_pending(op: Dictionary, pos: Vector2, ctx: Dictionary) -> Array:
	var ops: Array = op.slots.get("birth", [])
	if ops.is_empty():
		return []
	var delivery: Dictionary = op.params.get("birth_delivery", {})
	var target = nearest(pos, {}, float(delivery.get("radius", 0.3)))
	if target != null:
		count("birth.delivered_at_birth")
		run_event(ops, target, target.tile_pos(), ctx)
		return []
	if delivery.get("target_policy", "") == "first_contact":
		count("birth.pending")
		return ops
	return []


func first_contact(unit: Dictionary, target, ctx: Dictionary) -> void:
	if not unit.get("alive", true) or float(unit.get("left", 1.0)) <= 0.0:
		unit["pending_birth"] = []
		return
	var pending: Array = unit.get("pending_birth", [])
	if pending.is_empty() or target == null or not target.alive or target.leaked:
		return
	unit["pending_birth"] = []
	count("birth.delivered_first_contact")
	run_event(pending, target, target.tile_pos(), ctx)


## One income cap per producing Mana rune node: tower + the node's path in the recipe (uid without the op key),
## so siphon and mark of the same node share it, and equal recipes on different towers do not.
func mana_node_key(tower: int, uid: String) -> String:
	return "%d|%s" % [tower, uid.rsplit(".", true, 1)[0]]


## Each producing node competes once, even when it provides both siphon and mark.
func _converter_candidate(candidates: Dictionary, op: Dictionary, owner: int, pct: float, why: String) -> void:
	var src := mana_node_key(owner, op.uid)
	if not candidates.has(src) or pct > float(candidates[src].pct):
		candidates[src] = {"op": op, "owner": owner, "pct": pct, "why": why, "src": src}


# ------------------------------------------------------------------ damage / death

func intent_actor(e) -> Dictionary:
	if not intent_actors.has(e.eid):
		intent_actors[e.eid] = {"ticks": 0, "burn_ticks": 0, "freezes": 0, "poison_cap": false, "bled_tiles": 0.0}
	return intent_actors[e.eid]


func _resolve_converters(e, real: float, ctx: Dictionary) -> void:
	if real <= 0.0:
		return
	var candidates: Dictionary = {}
	var siphons: Array = ctx.get("converters", [])
	if siphons.is_empty() and ctx.get("converter") != null:
		siphons = [ctx.converter] # compatibility for explicit direct-damage callers
	for op in siphons:
		_converter_candidate(candidates, op, int(ctx.tower), float(op.params.siphon), "siphon")
	for v in e.get_all("mana_mark"):
		_converter_candidate(candidates, v.op, int(v.tower), float(v.op.params.mark_pct), "mark")
	var best = null
	for src in candidates:
		var v: Dictionary = candidates[src]
		v["load"] = game.economy.converter_load(src, int(v.op.grade))
		if best == null or float(v.pct) > float(best.pct) + 1e-12 or (absf(float(v.pct) - float(best.pct)) <= 1e-12 and (float(v.load) < float(best.load) or (float(v.load) == float(best.load) and str(v.src) < str(best.src)))):
			best = v
	if best != null:
		game.economy.rune_income(real * float(best.pct), best.src, int(best.op.grade), int(best.owner), e.global_position, best.why)
		if ctx.has("conv"):
			ctx.conv.real = float(ctx.conv.real) + real
		count("conv.hp", real)
	if audit_conv:
		_audit(e, real, real if best != null else 0.0)


func deal(e, amount: float, element: String, ctx: Dictionary, armor_bypass: float = 0.0) -> void:
	if not e.alive or amount <= 0.0:
		return
	amount *= 1.0 - e.effective_armor() * (1.0 - clampf(armor_bypass, 0.0, 1.0))
	var lit := 0.0
	for v in e.get_all("lit"):
		if float(v.get("left", 1.0)) > 0.0: lit = maxf(lit, float(v.pct))
	amount *= 1.0 + lit
	if element == "electric" and e.has("wet"):
		amount *= float(INTER.wet_conducts.effect.damage_mult)
		if intent_measure: count("intent.wet_electric_bonus")
	damage_total += amount
	count("dmg." + element, amount)
	count("tower.%d" % int(ctx.tower), amount)

	if e.shield > 0.0:
		count("shield_hit")
		var shield_dmg := minf(amount, e.shield)
		count("dmg.shield", shield_dmg)
		count("real.shield", shield_dmg)
		e.shield -= shield_dmg
		e.flash = 0.12
		game.record_damage(int(ctx.tower), shield_dmg)
		game.vfx.damage_number(e, shield_dmg, "shield")
		if e.shield <= 0.0:
			if not e.shield_broken:
				e.shield_broken = true
				count("shield_break")
				game.vfx.burst(e.global_position if e.is_inside_tree() else e.position, "ice", 1.0)
			var overflow := amount - shield_dmg
			if overflow > 0.0:
				count("hp_hit")
				var real := minf(overflow, maxf(e.hp, 0.0))
				count("real." + element, real)
				damage_real += real
				_resolve_converters(e, real, ctx)
				e.hp -= overflow
				game.record_damage(int(ctx.tower), real)
				game.vfx.damage_number(e, overflow, element)
				if e.hp <= 0.0:
					kill(e, ctx)
		return

	count("hp_hit")
	var real := minf(amount, maxf(e.hp, 0.0))       # damage that actually removed HP (no overkill)
	count("real." + element, real)
	if intent_measure:
		count("intent.real.tower.%d" % int(ctx.tower), real)
		count("intent.real.origin." + ("field" if intent_field_depth > 0 else str(ctx.get("intent_origin", "direct"))), real)
		count("intent.real.uid." + str(ctx.get("intent_uid", "unattributed")), real)
	damage_real += real
	_resolve_converters(e, real, ctx)

	e.hp -= amount
	e.flash = 0.12
	game.record_damage(int(ctx.tower), real)
	game.vfx.damage_number(e, amount, element)
	if e.hp <= 0.0:
		kill(e, ctx)


func kill(e, ctx: Dictionary) -> void:
	var artifact_snapshot: Array = effects.snapshot(e) if Artifact.has(game, "E01") or Artifact.has(game, "L05") else []
	e.alive = false
	membership.remove_enemy(e, "died", ctx.budget)
	count("kill")
	if intent_measure:
		var record: Dictionary = intent_actor(e).duplicate()
		record.merge({"eid": e.eid, "s": e.s, "time": game.now, "kind": e.kind})
		intent_deaths.append(record)
	if game.now < e.frozen_until:
		count("kill_frozen")
	game.on_enemy_killed(e)
	var owner = tower_owner(int(ctx.tower))
	if owner != null:
		owner.on_kill()
	# Every death effect is credited to the tower that OWNS it (the freezer, the poisoner, the marker), not to the
	# tower that happened to land the killing blow (damage, Mana caps and DPS stay attributable). Shards and
	# contagion of one death still share ONE application budget, like the reference (parity R3).
	var death_budget = ctx_new(int(ctx.tower), 0).budget
	# frozen-death shards: only when the freezing op carries shards (source authority)
	if game.now < e.frozen_until and e.frozen_by != null and float(e.frozen_by.params.get("shards", 0)) > 0:
		var op = e.frozen_by
		var root := ctx_new(int(e.frozen_tower) if e.frozen_tower >= 0 else int(ctx.tower), 0, death_budget)
		var subs: Array = op.slots.get("shards", [])
		var seek := subs.any(func(x): return x.family == "ChainTransfer")
		var hit := {e.eid: true}
		for i in int(op.params.shards):
			var tgt = nearest(e.tile_pos(), hit, 1.5 if seek else 0.6)
			count("shard")
			if tgt == null:
				count("shard_miss")
				game.vfx.shard(e.global_position, null, i)
				continue
			hit[tgt.eid] = true
			var c := child_ctx(root, 1, 1.0)
			game.vfx.shard(e.global_position, tgt, i)
			deal(tgt, float(op.params.shard_dmg), "ice", c)
			run_event(subs, tgt, tgt.tile_pos(), c)
	# poison contagion
	for v in e.get_all("poison"):
		if float(v.op.params.get("contagion", 0)) > 0:
			var tgt = nearest(e.tile_pos(), {e.eid: true}, 1.5)
			if tgt != null:
				if intent_measure: count("intent.contagion_spread")
				var stacks := maxi(1, ceili(float(v.stacks) * float(v.op.params.contagion)))
				var proot := ctx_new(int(v.tower), 0, death_budget)
				game.vfx.link(e.global_position, tgt.global_position, "poison", "bulaşma")
				apply_status(tgt, v.op, child_ctx(proot, 1, 1.0), stacks)
				run_event(v.op.slots.get("infect", []), tgt, tgt.tile_pos(), child_ctx(proot, 1, 1.0))
	# mana crystal: several marks on one enemy still crystallise once (the best one)
	var cv = null
	for v in e.get_all("mana_mark"):
		if float(v.op.params.get("crystal", 0)) > 0 and (cv == null or float(v.op.params.crystal) > float(cv.op.params.crystal)):
			cv = v
	if cv != null:
		game.add_stones(int(cv.op.params.crystal), e.global_position)
		var subs2: Array = cv.op.slots.get("crystal", [])
		var tgt2 = nearest(e.tile_pos(), {e.eid: true}, 1.0)
		if not subs2.is_empty() and tgt2 != null:
			run_event(subs2, tgt2, tgt2.tile_pos(), child_ctx(ctx_new(int(cv.tower), 0), 1, 1.0))

	effects.death(e, artifact_snapshot, ctx)


# ------------------------------------------------------------------ statuses

func apply_status(e, o: Dictionary, ctx: Dictionary, stacks := 1) -> void:
	if _shield_delivery(e, ctx):
		count("shield.blocked_status")
		return
	o = effects.status_op(o, ctx)
	var p: Dictionary = effects.status_params(o)
	for row in INTER.values():
		if row.on == "ApplyStatus:" + str(p.status) and row.effect.has("pct_mult") and _interaction_target(e, row.if_target):
			p = p.duplicate(true)
			p["pct"] = float(p.get("pct", 0.0)) * float(row.effect.pct_mult)
	var s: String = p.status
	count("status." + s)
	if intent_measure and s == "burn" and ctx.get("intent_chain", false): count("intent.chain_burn_applied")
	if ctx.get("mini_attack", false):
		count("mini_payload.status." + s)
	# Damage-over-time statuses are one instance PER TOWER (two towers with the same recipe both burn / poison /
	# bleed, each with its own clock and credit); utility statuses (slow, wet, shred, blind, lit) keep one
	# instance per recipe node and the strongest wins, so they never multiply.
	var key: String = s + "|" + o.uid
	if s in ["burn", "poison", "bleed", "mana_mark"]:
		key = "%s|t%d|%s" % [s, int(ctx.tower), o.uid]
	var cur = e.st.get(key)
	var artifact_before: int = int(cur.get("stacks", cur.get("int", 0))) if cur else 0
	var now: float = game.now
	# DoT statuses keep the canonical program; an Echo application leaves one deferred right instead (_echo_grant).
	# Immediate events of this application (threshold, rupture) still run the Echo copy `o`.
	var echoed: bool = s in ["burn", "poison", "bleed"] and o.has("echo_canon")
	var canon: Dictionary = o.get("echo_canon", o) if echoed else o
	var app_dur := float(p.get("dur", 0.0))
	match s:
		"burn":
			var dur := float(p.dur)
			if e.has("wet"):
				dur *= float(INTER.wet_douses_burn.effect.duration_mult)
				for k in e.st.keys():
					if k.begins_with("wet|"):
						e.st.erase(k)
				game.vfx.puff(e.global_position, Color(0.9, 0.95, 1.0))
			app_dur = dur
			if cur:
				cur.left = maxf(cur.left, dur)
				cur.dps = maxf(cur.dps, float(p.dps))
				cur.gen = mini(cur.gen, int(ctx.gen))
			else:
				e.st[key] = {"op": canon, "dps": float(p.dps), "left": dur, "rate": tick_rate(int(ctx.tower), o), "next": 1.0 / tick_rate(int(ctx.tower), o), "gen": int(ctx.gen),
					"last_drop_pos": e.tile_pos(), "last_drop_t": now, "tower": ctx.tower, "spread": false}
		"slow", "wet", "shred", "blind", "lit":
			e.st[key] = {"op": o, "pct": float(p.get("pct", 0.0)), "left": float(p.dur),
				"control_resist_down": float(p.get("control_resist_down", 0.0)), "slow_pct": float(p.get("slow_pct", 0.0))}
			var subs: Array = o.slots.get("apply", []) + o.slots.get("lit", [])
			if not subs.is_empty():
				run_event(subs, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
		"mana_mark":
			if not cur:
				marks_live += 1
				game.vfx.mark(e, float(p.r), float(p.dur))
			e.st[key] = {"op": o, "left": float(p.dur), "tower": int(ctx.tower)}
			var ms: Array = o.slots.get("mark", [])
			if not ms.is_empty():
				run_event(ms, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
		"stun":
			if now >= float(e.stun_icd.get(o.uid, -1.0)):
				e.stun_until = maxf(e.stun_until, now + float(p.dur) * e.control_factor())
				e.stun_icd[o.uid] = now + float(p.get("icd", 0.0))
				game.vfx.stun(e)
				var ss: Array = o.slots.get("stun", [])
				if not ss.is_empty():
					run_event(ss, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
		"cold":
			if not cur:
				cur = {"op": o, "stacks": 0, "left": effects.duration(4.0)}
				e.st[key] = cur
			cur.stacks += int(p.per_hit)
			cur.left = effects.duration(4.0)
			var thr := int(p.threshold) - (int(INTER.wet_freezes_faster.effect.threshold_minus) if e.has("wet") else 0)
			if float(p.get("freeze", 0)) > 0 and effects.effective(e, int(cur.stacks)) >= maxi(1, thr):
				cur.stacks = 0
				freeze(e, o, float(p.freeze), ctx, false)
				if float(p.get("nova_r", 0)) > 0:
					game.vfx.area(e.global_position, float(p.nova_r), "ice")
					for n in alive():
						if n != e and dist_t(n, e) <= float(p.nova_r):
							freeze(n, o, float(p.freeze) * 0.5, ctx, true)
							var ns: Array = o.slots.get("nova", [])
							if not ns.is_empty():
								run_event(ns, n, n.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
		"charge":
			if not cur:
				cur = {"op": o, "stacks": 0, "left": effects.duration(4.0)}
				e.st[key] = cur
			cur.stacks += 1
			cur.left = effects.duration(4.0)
			if effects.effective(e, int(cur.stacks)) >= int(p.max):
				count("threshold.charge")
				cur.stacks = 0
				game.vfx.burst(e.global_position, "electric", 1.4)
				deal(e, float(p.burst), "electric", ctx)
				if e.alive and float(p.get("stun", 0)) > 0:
					e.stun_until = maxf(e.stun_until, now + effects.duration(float(p.stun)) * e.control_factor())
				var ds: Array = o.slots.get("discharge", [])
				if not ds.is_empty() and e.alive:
					run_event(ds, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
		"poison":
			var mx := int(p.get("max_stacks", 1))
			var th := mini(mx, int(p.get("stack_threshold", mx)))      # Breaking Point lowers only the threshold
			if cur:
				var was: int = cur.stacks
				cur.stacks = mini(mx, cur.stacks + stacks)
				cur.left = float(p.dur)
				if (th > 1 and was < th and effects.effective(e, int(cur.stacks)) >= th) or (th == 1 and p.get("threshold_modified", false)):
					count("threshold.poison")
					var ts: Array = o.slots.get("threshold", [])
					if not ts.is_empty():
						run_event(ts, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
			else:
				e.st[key] = {"op": canon, "stacks": mini(mx, stacks), "left": float(p.dur), "rate": tick_rate(int(ctx.tower), o), "next": 1.0 / tick_rate(int(ctx.tower), o),
					"gen": int(ctx.gen), "tower": ctx.tower, "spread": false}
				if (p.get("threshold_modified", false) or Artifact.has(game, "L04")) and effects.effective(e, mini(mx, stacks)) >= th:
					count("threshold.poison")
					var ts: Array = o.slots.get("threshold", [])
					if not ts.is_empty():
						run_event(ts, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
		"bleed":
			var mi := int(p.get("max_int", 1))
			if cur:
				var w: int = cur.int
				cur.int = mini(mi, cur.int + 1)
				cur.left = float(p.dur)
				if (mi > 1 and w < mi and effects.effective(e, int(cur.int)) >= mi) or (mi == 1 and p.get("threshold_modified", false)):
					count("threshold.bleed")
					var bs: Array = o.slots.get("threshold", [])
					if not bs.is_empty():
						run_event(bs, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
					if float(p.get("rupture", 0)) > 0:
						cur.int = 1
						if intent_measure: count("intent.rupture")
						game.vfx.burst(e.global_position, "blood", 1.2)
						deal(e, float(p.rupture), "blood", ctx)
						var rs: Array = o.slots.get("rupture", [])
						if not rs.is_empty() and e.alive:
							run_event(rs, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
			else:
				e.st[key] = {"op": canon, "int": 1, "left": float(p.dur), "acc": 0.0, "gen": int(ctx.gen), "tower": ctx.tower}

				if (mi == 1 and p.get("threshold_modified", false)) or (Artifact.has(game, "L04") and effects.effective(e, 1) >= mi):
					count("threshold.bleed")
					var bs: Array = o.slots.get("threshold", [])
					if not bs.is_empty():
						run_event(bs, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
					if float(p.get("rupture", 0)) > 0:
						game.vfx.burst(e.global_position, "blood", 1.2)
						deal(e, float(p.rupture), "blood", ctx)
						var rs: Array = o.slots.get("rupture", [])
						if not rs.is_empty() and e.alive:
							run_event(rs, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
	if intent_measure and s == "poison" and e.st.has(key) and int(e.st[key].stacks) >= int(p.get("max_stacks", 1)):
		intent_actor(e).poison_cap = true
	if echoed and e.st.has(key):
		_echo_grant(e.st[key], app_dur, s == "burn" and float(p.get("trail_dps", 0)) > 0)

	effects.applied(e, o, ctx, artifact_before)

## Shared drop used by movement (distance step) and the standing/frozen timer: same strip, refreshed not stacked
## (add_field merges same-cell/tower/kind pieces), inside the normal field budget.
func _burn_drop_trail(e, v: Dictionary, bp: Dictionary, event_budget = null) -> void:
	v.last_drop_pos = e.tile_pos()
	v.last_drop_t = game.now
	var nat := [{"family": "Damage", "uid": "native.trail", "params": {"amount": float(bp.trail_dps), "element": "fire"}, "slots": {}}]
	var tf := {"pos": e.tile_pos(), "r": float(bp.trail_r), "left": float(bp.trail_dur), "dur": float(bp.trail_dur),
		"native": nat, "subs": v.op.slots.get("trail", []), "gen": v.gen, "kind": "fire_trail",
		"tower": v.tower, "artifact_child": v.get("artifact_child", false), "expand": float(bp.get("expanded", 0.0)), "next_tick": game.now + 0.3}.merged(field_event_data(v.op))
	if v.has("echo_trail_until"):                 # this drop's first field delivery runs its grafts once more
		var until: float = float(v.echo_trail_until)
		v.erase("echo_trail_until")
		if game.now <= until + 1e-6:
			tf["echo_once_until"] = until
		else:
			count("echo.deferred_expired")
	add_field(tf, event_budget)


## A picked ability whose own slot is "trail" (generic authored property, any rune) gives the
## TARGET a trailing condition instead of one field at the hit point: while it lasts, the target
## drops the authored field (make_field reads the op's own r/dur/native/kind/subs - same shape a
## native trail or a stationary field use) behind it by distance, with a standing/frozen timer so
## it never goes cold. Field grafts under the ability's own slot (e.g. fire_trail:[ice3:chill])
## keep applying to whoever stands in any dropped piece, because every drop is the same op.
func _grant_trailing(e, o: Dictionary, ctx: Dictionary) -> void:
	if _shield_delivery(e, ctx):
		count("shield.blocked_status")
		return
	var key: String = "trailing|" + o.uid
	var dur: float = effects.duration(float(o.params.get("dur", 1.0)))
	count("status.trailing")
	var cur = e.st.get(key)
	if cur:
		cur.left = maxf(cur.left, dur)
	else:
		e.st[key] = {"op": o, "left": dur, "last_drop_pos": e.tile_pos(), "last_drop_t": game.now,
			"tower": int(ctx.tower), "gen": int(ctx.gen), "power": float(ctx.power)}
	make_field(e.tile_pos(), o, ctx)  # the first piece lands at the hit point right away


func _trailing_drop(e, v: Dictionary) -> void:
	v.last_drop_pos = e.tile_pos()
	v.last_drop_t = game.now
	make_field(e.tile_pos(), v.op, ctx_new(int(v.tower), int(v.gen), null, float(v.power)))


func freeze(e, o: Dictionary, dur: float, ctx: Dictionary, nova: bool) -> void:
	if _shield_delivery(e, ctx):
		count("shield.blocked_freeze")
		return
	dur = effects.duration(dur) * e.control_factor()
	if freeze_reapply_immunity_s > 0.0 and e.frozen_by != null and game.now < e.frozen_until + freeze_reapply_immunity_s:
		count("freeze.reapply_denied")
		return
	count("freeze_nova" if nova else "freeze")
	if intent_measure: intent_actor(e).freezes += 1
	e.frozen_until = maxf(e.frozen_until, game.now + dur)
	if not Artifact.owned(game).is_empty() or e.has_meta("artifact_frozen_child"):
		e.set_meta("artifact_frozen_child",ctx.get("artifact_child",false) or o.params.get("artifact_child",false))
	e.frozen_by = o
	e.frozen_tower = int(ctx.tower)
	game.vfx.freeze(e, dur)
	var subs: Array = o.slots.get("freeze", [])
	if not subs.is_empty() and not nova:
		# Measurement bug fix (pre-existing): a picked trail-slot ability's field kind is "fire_field"
		# (CreateGroundField.kind), not the element id "fire" - the stat key was never hit, so this
		# counter always read 0 regardless of whether a trail actually opened on freeze.
		var fields_before := float(stats.get("field.created.fire_field", 0))
		effect_event(subs, e, ctx)
		if intent_measure: count("intent.freeze_trail_fields", float(stats.get("field.created.fire_field", 0)) - fields_before)


func tick_statuses(e, dt: float) -> void:
	for key in e.st.keys():
		if not e.st.has(key):
			continue
		var v: Dictionary = e.st[key]
		v.left -= dt
		var s: String = key.get_slice("|", 0)
		if s == "burn":
			var bp: Dictionary = v.op.params
			# Standing still (slow/blocked) or frozen: the enemy isn't moving, so move()'s distance step never
			# fires. Refresh the same strip piece on a short timer instead, so the ground under it keeps burning.
			if float(bp.get("trail_dps", 0)) > 0 and v.get("last_drop_t", null) != null \
					and game.now - float(v.last_drop_t) >= float(bp.trail_dur) * 0.5:
				_burn_drop_trail(e, v, bp)
		elif s == "trailing":
			# Same standing/frozen refresh as a native burn trail, for any picked trail-slot ability.
			if game.now - float(v.last_drop_t) >= float(v.op.params.get("dur", 1.0)) * 0.5:
				_trailing_drop(e, v)
		if s == "burn" or s == "poison":
			var rate := tick_rate(int(v.tower), v.op)
			v.next *= float(v.get("rate", rate)) / rate
			v["rate"] = rate
			v.next -= dt
			while v.next <= 1e-9 and v.left > -dt:          # accelerated clocks may have several due ticks
				count("tick." + s)
				if intent_measure:
					var actor: Dictionary = intent_actor(e)
					actor.ticks += 1
					if s == "burn": actor.burn_ticks += 1
				v.next += 1.0 / rate
				var op: Dictionary = v.op
				var dmg: float
				var el: String
				if s == "burn":
					dmg = v.dps
					el = "fire"
				else:
					dmg = float(op.params.dps) * (1.0 + float(op.params.get("stack_bonus", 0.5)) * (effects.effective(e, int(v.stacks), int(op.params.get("max_stacks", 1)) + int(Artifact.param(game, "L01", "poison_cap_bonus", 0))) - 1))
					el = "poison"
				# a status instance propagates only on its first tick
				var gen: int = v.gen if not v.spread else no_spread_gen()
				v.spread = true
				var root := ctx_new(v.tower, gen)
				root.carried = [op]
				if intent_measure:
					root["intent_origin"] = "dot"
					root["intent_uid"] = str(op.uid)
				root["reaction_queue"] = []
				root["conv"] = {"real": 0.0}
				root["converters"] = op.slots.get("tick", []).filter(func(o): return o.family == "ManaSiphon")
				var subs: Array = op.slots.get("tick", [])
				if _echo_take(v) and not subs.is_empty():
					subs = _echo_ops(subs)                 # the deferred Echo right: this tick's grafts once more
				var pre := phase_ops(subs, "pre_tick_damage", true)
				var post := phase_ops(subs, "pre_tick_damage", false)
				var real0 := damage_real
				if not pre.is_empty():
					count("phase.pre_tick_damage", pre.size())
					run_event(pre, e, e.tile_pos(), root)
				deal(e, dmg, el, root, float(op.params.get("armor_bypass", 0.0)) if s == "poison" else 0.0)
				game.vfx.tick(e, el)
				if e.alive and not post.is_empty():
					run_event(post, e, e.tile_pos(), root)
				settle_reactions(root, damage_real - real0, maxf(0.0, damage_real - real0 - float(root.conv.real)))
				if not e.alive:
					return
				if rate == 1.0:
					break                  # preserve the reference one-tick-per-step contract without Swift Decay
		if v.left <= 0.0 and e.st.has(key):
			if key.begins_with("mana_mark|"):
				marks_live -= 1
			effects.expiring(e, key, v)
			e.st.erase(key)


# ------------------------------------------------------------------ movement

func move(e, dist: float, forced: bool, event_budget = null) -> void:
	if e.navigation != null:
		if forced and e.navigation.has_method("force_advance"):
			dist = e.navigation.force_advance(e, -dist)
		else:
			dist = e.navigation.advance(e, -dist if forced else dist)
	else:
		e.s += -dist if forced else dist
		e.s = maxf(e.s, 0.0)
	e.sync_position()
	if not fields.is_empty():
		membership.moved(e, forced, event_budget)
	# follow-on propagation (chains, fields) must see the post-move position
	for key in e.st.keys():
		if not e.alive or not e.st.has(key):
			continue
		var v: Dictionary = e.st[key]
		if key.begins_with("bleed|"):
			var p: Dictionary = v.op.params
			var dmg: float = float(p.per_tile) * tick_rate(int(v.tower), v.op) * dist * (1.0 + float(p.get("int_step", 0.25)) * (effects.effective(e, int(v.int), int(p.get("max_int", 1))) - 1))
			var c := ctx_new(v.tower, v.gen)
			if intent_measure:
				intent_actor(e).bled_tiles += dist
				c["intent_origin"] = "dot"
				c["intent_uid"] = str(v.op.uid)
			deal(e, dmg, "blood", c)
			v.acc += dist * tick_rate(int(v.tower), v.op)
			while v.acc >= 1.0 and e.alive:
				count("tick.bleed")
				if intent_measure: intent_actor(e).ticks += 1
				v.acc -= 1.0
				game.vfx.tick(e, "blood")
				var subs: Array = v.op.slots.get("move", [])
				if _echo_take(v) and not subs.is_empty():
					subs = _echo_ops(subs)
				if not subs.is_empty():
					run_event(subs, e, e.tile_pos(), c)
		elif key.begins_with("burn|") and not forced:
			var bp: Dictionary = v.op.params
			# Continuous strip while burning: a new piece drops every `trail_r` of travel (step ~= field radius), so
			# the strip reads as one trail, not isolated puddles. `_burn_drop_trail` also covers the standing /
			# frozen case on a short timer so the trail never goes cold under the enemy.
			if float(bp.get("trail_dps", 0)) > 0 and v.get("last_drop_pos", null) != null \
					and (v.last_drop_pos as Vector2).distance_to(e.tile_pos()) >= float(bp.trail_r):
				_burn_drop_trail(e, v, bp, event_budget)
		elif key.begins_with("trailing|") and not forced:
			if (v.last_drop_pos as Vector2).distance_to(e.tile_pos()) >= float(v.op.params.r):
				_trailing_drop(e, v)


func push(e, o: Dictionary, ctx: Dictionary) -> void:
	if _shield_delivery(e, ctx):
		count("shield.blocked_push")
		return
	var subs: Array = o.slots.get("push", [])
	var pre := phase_ops(subs, "before_force_move", true)
	if not pre.is_empty():
		count("phase.before_force_move", pre.size())
		run_event(pre, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))
	if not e.alive:
		return
	var d: float = float(o.params.dist) * minf(1.0, float(ctx.power)) * e.control_factor()
	if e.has("burn"):
		d *= float(INTER.burning_push.effect.dist_mult)
	if game.now < e.frozen_until:
		d *= float(INTER.frozen_pushed_short.effect.dist_mult)
	count("push")
	count("push.with_bleed" if e.has("bleed") else "push.without_bleed")
	game.vfx.push(e)
	move(e, d, true, ctx.budget)
	var post := phase_ops(subs, "before_force_move", false)
	if not post.is_empty() and e.alive:
		run_event(post, e, e.tile_pos(), child_ctx(ctx, ctx.gen, 1.0))


# ------------------------------------------------------------------ fields

## Fields are grid cells: a field covers exactly the cell it was created in (tile_pos space,
## cell centres are integer coordinates). Same kind + same tower on the same cell refreshes instead of stacking.
func _cellv(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x), roundf(p.y))


## Any ground-field producer (including status trails) carries authored lifecycle slots.
func field_event_data(o: Dictionary) -> Dictionary:
	var event_ops: Dictionary = {}
	var event_meta: Dictionary = {}
	var event_entries: Dictionary = {}
	for slot in o.slots:
		var meta: Dictionary = o.get("slot_meta", {}).get(slot, {})
		var carrier: String = str(meta.get("carrier", slot))
		if carrier in ["field_enter", "field_exit"]:
			if not event_ops.has(carrier):
				event_ops[carrier] = []
				event_entries[carrier] = []
			event_entries[carrier].append({"ops": o.slots[slot], "meta": meta})
			event_ops[carrier].append_array(o.slots[slot])
			event_meta[carrier] = meta
	return {"event_ops": event_ops, "event_meta": event_meta, "event_entries": event_entries}


func make_field(pos: Vector2, o: Dictionary, ctx: Dictionary) -> void:
	var p: Dictionary = o.params
	var picked: bool = p.get("delivery", "") == "event_position"
	var tick_slot: String = str(p.get("tick_slot", "field"))
	var tick_carrier: String = str(o.get("slot_meta", {}).get(tick_slot, {}).get("carrier", tick_slot))
	var subs: Array = [] if picked and tick_carrier in ["field_enter", "field_exit"] else o.slots.get(tick_slot, [])
	var nat := []
	for n in p.get("native", []):
		var params: Dictionary = n.duplicate()
		params.erase("family")
		nat.append({"family": n.family, "uid": o.uid + ".native." + n.family, "params": params, "slots": {}})
	add_field({"pos": pos, "r": float(p.r), "left": float(p.dur), "dur": float(p.dur), "native": nat,
		"expand": float(p.get("expanded", 0.0)), "subs": subs,
		"gen": int(ctx.gen), "kind": p.kind, "tower": ctx.tower, "next_tick": game.now,
		"picked": picked, "source": o.uid, "power": float(ctx.power) if picked else 1.0, "artifact_child": ctx.get("artifact_child", false), "artifact_status_mult": ctx.get("artifact_status_mult", 1.0)}.merged(field_event_data(o)), ctx.budget)


func add_field(f: Dictionary, event_budget = null) -> void:
	effects.prepare_field(f)
	f.pos = _cellv(f.pos)
	for x in fields:
		if x.tower == f.tower and x.kind == f.kind and x.pos == f.pos and bool(x.get("artifact_child", false)) == bool(f.get("artifact_child", false)) and (not x.get("picked", false) and not f.get("picked", false) or x.get("source", "") == f.get("source", "")):
			x.left = maxf(x.left, f.left)
			x.dur = maxf(x.dur, f.dur)
			if f.has("echo_once_until") and not x.has("echo_once_until"):
				x["echo_once_until"] = f.echo_once_until
			return
	var mine := fields.filter(func(x): return x.tower == f.tower)
	while mine.size() >= int(BUD.fields_per_tower):
		var old = mine[0]
		fields.remove_at(fields.find(old))
		membership.remove(old, "field_replaced", event_budget)
		game.vfx.field_end(old)
		mine = fields.filter(func(x): return x.tower == f.tower)
	_fid += 1
	f.fid = _fid                       # stable identity: field dictionaries change every tick
	fields.append(f)
	if f.get("picked", false):
		count("field.created." + str(f.kind))
	game.vfx.field_start(f)
	membership.add(f, event_budget)
	effects.extend_field(f, event_budget)


func remove_field_enemy(e, reason: String = "despawned") -> void:
	membership.remove_enemy(e, reason)


func update_fields(dt: float) -> void:
	if fields.is_empty():
		return
	membership.step()
	var touched := {}
	for f in fields.duplicate():
		f.left -= dt
		if f.left <= 0.0:
			fields.remove_at(fields.find(f))
			membership.remove(f, "field_expired")
			game.vfx.field_end(f)
			effects.field_expired(f)
			continue
		if game.now + 0.0001 >= f.next_tick:
			f.next_tick = maxf(f.next_tick, game.now - dt) + 1.0  # keep the overshoot: 1 s ticks at any step
			var picked: bool = bool(f.get("picked", false))
			if picked and int(f.gen) >= int(BUD.max_generation_hard):
				continue
			var batch: Dictionary = {"left": int(BUD.applications_per_root_event)}
			var subs: Array = f.subs
			var echo_once := false
			if f.has("echo_once_until"):              # deferred Echo right of a trail drop: its first delivery only
				if game.now > float(f.echo_once_until) + 1e-6:
					f.erase("echo_once_until")
					count("echo.deferred_expired")
				elif not subs.is_empty():
					subs = _echo_ops(subs)
					echo_once = true
			var delivered := false
			if intent_measure: count("intent.field_tick_batches")
			for e in alive():
				var k := "%d|%s|%d" % [e.eid, f.kind, f.tower]
				if picked:
					k += "|" + str(f.get("source", ""))
				if (_cellv(e.tile_pos()) == f.pos or (float(f.get("expand", 0.0)) > 0.0 and (e.tile_pos() - f.pos).length() <= float(f.r))) and not touched.has(k):
					touched[k] = true
					delivered = true
					count("field.hit")
					if intent_measure: intent_field_depth += 1
					if f.get("artifact_child", false):
						var child: Dictionary = ctx_new(f.tower, int(f.gen), batch, float(f.get("power", 1.0)))
						child.artifact_child = true
						child.artifact_status_mult = f.get("artifact_status_mult", 1.0)
						run_event(f.native + subs, e, e.tile_pos(), child)
					elif picked:
						count("field.picked_tick." + str(f.kind))
						run_event(f.native + subs, e, e.tile_pos(), ctx_new(f.tower, int(f.gen) + 1, batch, float(f.power)))
					else:
						run_event(f.native + subs, e, e.tile_pos(), ctx_new(f.tower, f.gen))
					if intent_measure: intent_field_depth -= 1
			if echo_once and delivered:
				f.erase("echo_once_until")
				count("echo.deferred_used")


# ------------------------------------------------------------------ propagators

func propagate(p: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	var P: Dictionary = p.params
	count("prop.%s.run" % p.family)
	var visited := {}
	if target != null:
		visited[target.eid] = true
	var reaction: Dictionary = ctx.budget.get("interaction_retargets", {}).get(P.get("interaction", ""), {})
	if not reaction.is_empty():
		visited = reaction.visited
		reaction.busy = true
	if p.family == "Pierce":
		for state in _retarget_states(carry, ctx):
			visited.merge(state.visited)
	var origin = target
	# v2: selected enablers merge with each target's carried payload. Remaining nested sub-events
	# run breadth-first, so deep grafts do not consume the stronger hops' budget first.
	var deferred: Array = []
	match p.family:
		"ChainTransfer":
			var cur = target
			for k in range(1, int(P.hops) + 1):
				if cur == null:
					break
				if not reaction.is_empty() and (int(reaction.left) <= 0 or int(ctx.budget.left) <= 0 or not _interaction_target(cur, INTER[P.interaction].if_target)):
					break
				for state in _retarget_states(carry, ctx):
					visited.merge(state.visited)
				var rng: float = float(BUD.chain_range_tiles) * (float(INTER.wet_conducts.effect.chain_range_mult) if cur.has("wet") else 1.0)
				if not reaction.is_empty(): rng = float(P.range)
				var n = nearest(cur.tile_pos(), visited, rng, "wet" if reaction.is_empty() else "")
				if n == null:
					count("prop.ChainTransfer.no_target")
					break
				if not reaction.is_empty():
					reaction.left = int(reaction.left) - 1
					count("interaction." + str(P.interaction) + ".bounce")
				count("prop.ChainTransfer.hit")
				visited[n.eid] = true
				var c := child_ctx(ctx, ctx.gen + 1, float(ctx.power) * pow(float(P.power), k))
				if intent_measure:
					count("intent.chain.tower.%d" % int(ctx.tower))
					c["intent_chain"] = true
				game.vfx.link(cur.global_position, n.global_position, _carry_element(carry), (str(p.get("verb", "")) if str(p.get("verb", "")) != "" else "seker"))
				_transfer(deferred, carry, p.slots.get("jump", []), n, c)
				cur = n
		"Pierce":
			for k in range(1, int(P.n) + 1):
				for state in _retarget_states(carry, ctx):
					visited.merge(state.visited)
				var n = nearest(target.tile_pos() if target != null else pos, visited, 0.9)
				if n == null:
					break
				visited[n.eid] = true
				var c := child_ctx(ctx, ctx.gen + 1, float(ctx.power) * pow(float(P.power), k))
				game.vfx.link(origin.global_position if origin else Vector3(pos.x * 2, 0.6, pos.y * 2), n.global_position, "light", "ışın deler")
				_transfer(deferred, carry, p.slots.get("pierce", []), n, c)
		"AreaImpact":
			var c := child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac))
			if intent_measure: count("intent.impact_batches")
			game.vfx.area(Vector3(pos.x * 2.0, 0.05, pos.y * 2.0), float(P.r), _carry_element(carry))
			for n in alive():
				var inside: bool = (n.tile_pos() - pos).length() <= float(P.r)
				if not inside and not visited.has(n.eid):
					continue
				if intent_measure: count("intent.impact_targets")
				if not visited.has(n.eid):
					count("prop.AreaImpact.hit")
					_transfer(deferred, carry, p.slots.get("area", []), n, c)
				else:
					_sub(deferred, p.slots.get("area", []), n, c)
		"SpawnFragments":
			for i in int(P.n):
				var n = nearest(pos, visited, 1.0)
				if n == null:
					break
				visited[n.eid] = true
				var c := child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac))
				count("prop.SpawnFragments.hit")
				game.vfx.shard(Vector3(pos.x * 2.0, 0.3, pos.y * 2.0), n, i, _carry_element(carry))
				_transfer(deferred, carry, p.slots.get("fragment", []), n, c)
		"MultiImpact":
			for i in int(P.n):
				var sgn := 1.0 if i % 2 == 0 else -1.0
				var off := Vector2(float(P.spread) * sgn * (1 + i / 2), float(P.spread) * 0.5 * -sgn)
				var at := pos + off
				game.vfx.mini_meteor(Vector3(at.x * 2.0, 0.0, at.y * 2.0))
				var n = nearest(at, visited, 0.45)
				if n == null:
					continue
				visited[n.eid] = true
				var c := child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(P.frac))
				_transfer(deferred, carry, p.slots.get("mini", []), n, c)
	if not reaction.is_empty(): reaction.busy = false
	for d in deferred:
		run_event(d[0], d[1], d[1].tile_pos(), d[2])


## A propagated target receives its slot's compiled enablers in the SAME payload application as the
## transferred hit. Other sub-events stay breadth-first; the target still costs one application.
func _transfer(deferred: Array, carry: Array, ops: Array, n, c: Dictionary) -> void:
	var pre: Array = minis.gate(phase_ops(ops, "pre_damage", true), c)
	var post := phase_ops(ops, "pre_damage", false)
	var merged: Array = []
	var i := 0
	var j := 0
	while i < carry.size() or j < pre.size():
		if j >= pre.size() or (i < carry.size() and int(carry[i].params.get("event_order", 1050)) <= int(pre[j].params.event_order)):
			merged.append(carry[i])
			i += 1
		else:
			merged.append(pre[j])
			j += 1
	apply_payload(merged, n, c)
	_sub(deferred, post, n, c)


func _sub(deferred: Array, ops: Array, n, c: Dictionary) -> void:
	if v2:
		deferred.append([ops, n, c])
	else:
		run_event(ops, n, n.tile_pos(), c)


func _carry_element(carry: Array) -> String:
	for o in carry:
		if o.family == "Damage":
			return o.params.element
	for o in carry:
		if o.family == "ApplyStatus":
			return {"burn": "fire", "poison": "poison", "slow": "ice", "cold": "ice", "bleed": "blood", "wet": "water"}.get(o.params.status, "arcane")
	return "electric"
