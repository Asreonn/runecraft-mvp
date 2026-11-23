extends RefCounted
## Generic effect runtime — GDScript twin of runes/mechanics/sim.py, on the real map.
## Ops come from rune_lib.compile_recipe(): Dictionaries {family, params, slots, verb, uid, ...}.
## No rune-pair code: every behaviour is a family/status handler. Distances are in tiles
## (world units / 2). Path "along" movement uses Enemy.s.

const CombatFields := preload("res://scripts/combat_fields.gd")
const CombatPropagators := preload("res://scripts/combat_propagators.gd")
const CombatStatuses := preload("res://scripts/combat_statuses.gd")
const CombatRoutes := preload("res://scripts/combat_routes.gd")
const CombatGeometry := preload("res://scripts/combat_geometry.gd")
const SummonRuntime := preload("res://scripts/summon_runtime.gd")
const SpecCombat := preload("res://scripts/meta/spec_combat.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Artifact := preload("res://scripts/artifact_effects.gd")
const Towers := preload("res://scripts/towers.gd")
const Crit := preload("res://scripts/crit.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const PAYLOAD := ["Damage", "ApplyStatus", "ForceMove", "CreateGroundField", "ModifyIncomingDamage", "ManaSiphon",
	"OnDeath", "OnKill", "Link", "Guard", "ThresholdCounter", "Intercept", "CadenceRamp"]
const PROPAGATORS := ["ChainTransfer", "Pierce", "AreaImpact", "SpawnFragments", "MultiImpact", "Fork", "Line", "Wave",
	"Ring", "Replay", "Volley", "Relay", "MeteorFall", "Aura", "ExpandingRing", "TravelingWave", "ScatteredImpacts",
	"InvokeNativeAttack", "PathGather", "PathStream"]
## Runtime extension registry: family_name -> Callable(combat, enemy, op, ctx, event_pos)
static var custom_payloads: Dictionary = {}
## vNext: no gameplay caps. Budgets/generations stay as dictionary keys (artifacts, field membership) but never bind.
const UNLIMITED := 1 << 40
## Time-ticking damage-over-time statuses share one generic record (stacks with own timers, intensity, transforms).
const TIME_DOTS := ["burn", "poison", "imprint"]
const DOTS := ["burn", "poison", "bleed", "imprint"]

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
var ability_events: Dictionary = {}       # F7 UC01: tower -> {host ability id: events this wave}
var ability_events_last: Dictionary = {}  # F7 UC01: the same for the last finished wave (craft page)
var _delivery_seq := 0              # F7 UC03: one id per delivery (root event), carried by child contexts
var delivery_fired: Dictionary = {} # F7 UC03: delivery -> {graft uid: true}
var graft_seen: Dictionary = {}     # F7 UC07/UC09: "tower|uid|eid" -> {t, credit}
var ignite_log: Dictionary = {}    # F7 UF09: tower -> [times of new ignitions]
var flame_cd: Dictionary = {}      # F7 UF09: tower -> time a new flame wave may trigger
var wide_trail: Dictionary = {}    # F7 UF09: tower -> true = its next trail piece is wide
var hit_memory: Dictionary = {}    # F7 UE01/UE05: tower -> {eid: last time this tower damaged it}
var chain_memory: Dictionary = {}  # F7 UE03: tower -> {eid: last time this tower chained onto it}
var stats: Dictionary = {}     # event counters for tests / tools/sandbox.gd ("freeze", "kill_frozen", "prop.ChainTransfer.hit", ...)
var mana_grades: Dictionary = {}   # spec.runes.mana.grades (base income of a siphon on a damage-free event)
var vnext: Dictionary = {}     # spec.vnext (pressure model, adapters, control resistance)
var scheduled: Array = []      # delayed gameplay events in simulation time: [{at, seq, fn}] (meteors, replays, rings, volleys)
var _sched_seq := 0
var every_contacts: Dictionary = {}
var counters: Dictionary = {}  # "tower|uid[|eid]" -> events seen by an every-n op
var pressure_window: Dictionary = {}   # "tower|node" -> {sec: contacts} realized contacts of one graft node (6 one-second buckets)
var ledger                       # scripts/damage_ledger.gd (game.damage_ledger; a private one for fixture worlds)
var support = null               # Supporter runtime (scripts/support/support_runtime.gd, 2026-11-24)
var support_src: Dictionary = {} # VN3 K3: tower id -> [resonance tower id, aura pct] (support credit, not damage)
var auras: Array = []          # Aura ops: {pos, r, left, tower, mult, uid}
var route_streams: Array = []
var _route_seq := 0
var active_waves: Array = []   # V4 progressive wavefronts (ExpandingRing, TravelingWave) stepped by CombatGeometry
var threshold_counters: Dictionary = {}  # V4 K-V4-05: "tower|uid|eid" -> {count, last_hit_uid}
var link_graph: Dictionary = {}          # V4 K-V4-07: tower -> {eid: {enemy, until, range}}
var cadence_ramps: Dictionary = {}       # V4 K-V4-09: "tower|uid" -> {tower, ramp, step_s, cap, left, age}
var intercept_wards: Array = []          # V4 K-V4-08: [{tower, uid, pos, r, left, hold_dur, held_eids, subs}]
var relay_targets: Dictionary = {}       # V4 K-V4-07: tower -> {eid: {enemy, until}}
var _hit_uid_seq := 0                    # V4 K-V4-06: monotonic unique valid_hit_uid per contact
var crystal_acc: Dictionary = {}       # "tower|node" -> accumulated crystal chance (deterministic, one stone per 1.0)
var tower_wards: Dictionary = {}
var castle_ward := {"until": -1.0, "pct": 0.0}
var meteor_visuals := 0        # live falling-meteor models; beyond the visual budget meteors draw as impact flashes only
const METEOR_VISUAL_BUDGET := 48
var telemetry = null           # dev-mode event log (scripts/dev/telemetry.gd); null = no recording


static func register_payload(family: String, handler: Callable) -> void:
	custom_payloads[family] = handler


static func unregister_payload(family: String) -> void:
	custom_payloads.erase(family)


static func register_propagator(family: String, handler: Callable) -> void:
	CombatPropagators.register_propagator(family, handler)


static func unregister_propagator(family: String) -> void:
	CombatPropagators.unregister_propagator(family)


func count(key: String, n := 1.0) -> void:
	stats[key] = float(stats.get(key, 0.0)) + n


func _init(g, spec_dict: Dictionary) -> void:
	game = g
	# VN3-5c display ledger; fixture worlds (tests, probes) have none, so a null-object takes the records
	ledger = g.damage_ledger if "damage_ledger" in g and g.damage_ledger != null else preload("res://scripts/damage_ledger.gd").new()
	effects = Artifact.new(self)
	BUD = spec_dict.budgets.duplicate(true)
	for key in ["applications_per_root_event", "max_generation", "max_generation_hard", "fields_per_tower"]:
		BUD[key] = UNLIMITED
	vnext = spec_dict.get("vnext", {})
	mana_grades = spec_dict.get("runes", {}).get("mana", {}).get("grades", {})
	freeze_reapply_immunity_s = float(spec_dict.get("statuses", {}).get("cold", {}).get("reapply_immunity_s", 0.0))
	field_policy = spec_dict.field_events
	membership = preload("res://scripts/field_membership.gd").new(self)
	field_event_counts = membership.counts
	v2 = str(spec_dict.coefficients.get("model", "v1")) == "v2"
	for i in spec_dict.interactions:
		INTER[i.id] = i
	minis = preload("res://scripts/minis.gd").new(self)
	golem_defense = preload("res://scripts/golem_defense.gd").new(self)
	support = preload("res://scripts/support/support_runtime.gd").new(self)


## Clear run-owned state while keeping the compiled specification and fixture options.
func reset() -> void:
	if game.vfx.has_method("drop_movers"):
		game.vfx.drop_movers()
	meteor_visuals = 0
	minis.clear()
	minis.owner_epochs.clear()
	minis.spawned.clear()
	minis.visual_lod = 0
	for field in fields:
		game.vfx.field_end(field)
	fields.clear()
	membership.clear()
	for records in [
		field_event_counts, conv_audit, intent_actors, intent_deaths, ability_events,
		ability_events_last, delivery_fired, graft_seen, graft_recent, ignite_log,
		flame_cd, wide_trail, hit_memory, chain_memory, stats, scheduled, counters, every_contacts,
		pressure_window, support_src, auras, active_waves, route_streams, threshold_counters,
		link_graph, cadence_ramps, intercept_wards, relay_targets, crystal_acc, tower_wards,
	]:
		records.clear()
	for e in game.enemies:
		for key in ["contact_receipts", "harvest_receipts", "onkill_claims"]:
			e.remove_meta(key)
	castle_ward = {"until": -1.0, "pct": 0.0}
	support.reset()
	effects = Artifact.new(self)
	damage_total = 0.0
	damage_real = 0.0
	marks_live = 0
	intent_field_depth = 0
	_fid = 0
	_delivery_seq = 0
	_sched_seq = 0
	_hit_uid_seq = 0
	_route_seq = 0


func next_hit_uid(tag: String, eid: int) -> String:
	_hit_uid_seq += 1
	return "%s|%d|%d" % [tag, eid, _hit_uid_seq]


func cadence_mult(tower: int) -> float:
	return CombatStatuses.cadence_mult(self, tower)


## `element` is presentation metadata only. Damage/status rules always read the compiled op.
func ctx_new(tower_id: int, gen := 0, budget = null, power := 1.0, element := "") -> Dictionary:
	if element == "":
		var owner = tower_owner(tower_id)
		element = str(owner.rdef.get("element", "physical")) if owner != null else "physical"
	return {"gen": gen, "budget": budget if budget != null else {"left": UNLIMITED},
		"element": element, "power": power, "carried": [], "tower": tower_id, "event_damage": 0.0, "lineage": {}, "propagation_lineage": {}, "hit_uid": "", "valid_hit_uid": ""}


## Resolve a visual colour without writing anything into compiler ops or changing rule inputs.
func visual_element(o: Dictionary, ctx: Dictionary = {}, fallback := "physical") -> String:
	var element := str(o.get("params", {}).get("element", ""))
	return element if element != "" else str(ctx.get("element", fallback))


## `lineage`: trigger nodes already run in this event lineage (vNext semantic loop guard, never a count cap).
func child_ctx(ctx: Dictionary, gen: int, power: float) -> Dictionary:
	return {"gen": gen, "budget": ctx.budget, "power": power, "carried": [], "tower": ctx.tower, "event_damage": 0.0, "element": ctx.get("element", "physical"), "mini_attack": ctx.get("mini_attack", false), "intent_origin": ctx.get("intent_origin", "direct"), "intent_uid": ctx.get("intent_uid", "unattributed"), "artifact_repeat": ctx.get("artifact_repeat", false), "artifact_child": ctx.get("artifact_child", false), "artifact_status_mult": ctx.get("artifact_status_mult", 1.0), "lineage": ctx.get("lineage", {}), "propagation_lineage": ctx.get("propagation_lineage", {}), "dir": ctx.get("dir", Vector2.ZERO), "source_effect": ctx.get("source_effect", ""), "source_target_eid": ctx.get("source_target_eid", -1), "intent_via": ctx.get("intent_via", ""), "delivery": ctx.get("delivery", -1), "hit_uid": ctx.get("hit_uid", ""), "valid_hit_uid": ctx.get("valid_hit_uid", ""), "path_s": ctx.get("path_s", null), "route_id": ctx.get("route_id", ""), "route_seed_eid": ctx.get("route_seed_eid", -1), "route_payload": ctx.get("route_payload", []), "route_defer_membership": ctx.get("route_defer_membership", false), "crit": ctx.get("crit", {}), "summon_attack": ctx.get("summon_attack", false)}


## Lineage guard: a trigger node (propagator, spawner, replay, spread...) never re-runs inside its own lineage.
func lineage_blocked(o: Dictionary, ctx: Dictionary) -> bool:
	if ctx.get("lineage", {}).has(str(o.get("uid", ""))):
		count("lineage.blocked")
		return true
	return false


func with_lineage(ctx: Dictionary, uid: String) -> Dictionary:
	var lin: Dictionary = ctx.get("lineage", {}).duplicate()
	lin[uid] = true
	ctx["lineage"] = lin
	return ctx


func tower_owner(id: int):
	for t in game.towers:
		if t.tid == id:
			return t
	return null


## Tick rate of a time DoT (1 s base; op params may raise it). VN3-2b: the swift-decay passive multiplier
## is gone with the passive system; only the compiled op's own tick_rate applies.
func tick_rate(_tower: int, op: Dictionary) -> float:
	var r := float(op.params.get("tick_rate", 1.0))
	var m = game.get("mods")
	if m != null and m.any("dot_tick_rate"):
		r = m.value("dot_tick_rate", r, {"status": str(op.params.get("status", "")), "rune": str(op.get("rune", ""))})     # ST3 Tick Mastery
	return r


# ------------------------------------------------------------------ ST3 build modifiers (scripts/meta/build_mods.gd)

## Damage factor of a hit / tick from the run's Specialization build (1.0 without one).
func mods_damage(op: Dictionary, ctx: Dictionary, dot: bool) -> float:
	var m = game.get("mods")
	if m == null or not m.any("damage"):
		return 1.0
	return m.value("damage", 1.0, BuildMods.op_ctx(op, ctx, dot))


## Status params patched by the build (status / DoT duration, extra DoT stacks, threshold steps) and by a critical
## native application (slightly longer control). Returns `p` itself when nothing applies (no copy on the hot path).
func mods_status_params(o: Dictionary, p: Dictionary, ctx: Dictionary) -> Dictionary:
	var m = game.get("mods")
	var crit_live := Crit.enabled(game) and ctx.get("crit", {}) is Dictionary and bool(ctx.get("crit", {}).get("crit", false))
	if (m == null or m.entries.is_empty()) and not crit_live:
		return support.status_params(o, p, ctx) if support.active else p
	var s := str(p.get("status", ""))
	var c := {"status": s, "element": str(p.get("element", visual_element(o, ctx))), "rune": str(o.get("rune", "")),
		"native": int(o.get("depth", 0)) == 0 and not bool(ctx.get("mini_attack", false)), "dot": s in CombatStatuses.DOTS}
	var q: Dictionary = p.duplicate()
	if s in CombatStatuses.DOTS:
		if m != null and q.has("dur"): q.dur = float(q.dur) * m.value("dot_duration", 1.0, c)
		if m != null: q["extra_max_stacks"] = int(q.get("extra_max_stacks", 0)) + int(m.flat("dot_max_stacks", c))
	else:
		if q.has("dur"):
			var f: float = m.value("status_duration", 1.0, c) if m != null else 1.0
			q.dur = float(q.dur) * f * Crit.status_dur_mult(game, o, ctx, s)
		if s == "cold" and q.has("threshold"):
			q.threshold = mods_threshold(int(q.threshold), "cold", o, ctx, int(q.get("per_hit", 1)))
		elif s == "charge" and q.has("max"):
			q.max = mods_threshold(int(q.max), "charge", o, ctx)
	return support.status_params(o, q, ctx) if support.active else q


const AREA_FAMILIES := ["AreaImpact", "Ring", "ExpandingRing", "TravelingWave", "ScatteredImpacts", "MeteorFall", "Wave"]

## Area propagator params with the build's area_radius applied to `r` (the params dict itself when none applies).
func mods_area_params(p: Dictionary) -> Dictionary:
	var P: Dictionary = p.params
	var m = game.get("mods")
	if m == null or not m.any("area_radius") or not p.family in AREA_FAMILIES or not P.has("r"):
		return P
	var f: float = m.value("area_radius", 1.0, {"rune": str(p.get("rune", "")), "family": str(p.family)})
	if f == 1.0:
		return P
	var q: Dictionary = P.duplicate()
	q.r = float(P.r) * f
	count("mods.area_radius")
	return q


## A threshold lowered by Threshold Master / Ice Enforcer / Overload: never below 2 and never reachable by one hit.
func mods_threshold(thr: int, status: String, o: Dictionary, ctx: Dictionary, per_hit := 1) -> int:
	var m = game.get("mods")
	if m == null or not m.any("threshold_reduce"):
		return thr
	var k := int(m.flat("threshold_reduce", {"status": status, "element": str(o.get("params", {}).get("element", "")), "rune": str(o.get("rune", ""))}))
	if k <= 0:
		return thr
	var lowered := mini(thr, maxi(thr - k, maxi(2, per_hit + 1)))
	if lowered < thr: count("mods.threshold." + status)
	return lowered


## VN3-2b: the passive Echo delivery (op doubling via `ctx.echo`, `_echo_ops`, the deferred DoT rights
## `_echo_grant` / `_echo_take` and the `echo_canon` canonical-program bookkeeping) was removed with the
## passive system. The rune-side "echo" death slot (vNext) and the Bell body's own echo are unrelated and stay.


func alive() -> Array:
	return game.enemies.filter(func(e): return e.alive and not e.leaked)


func dist_t(a, b) -> float:
	return (a.tile_pos() - b.tile_pos()).length()


## `prefer`: a status name or a priority list (vNext: conductive > wet > focus for chains); preferred first, then
## nearest, then enemy id (deterministic).
func nearest(pos: Vector2, exclude: Dictionary, within: float, prefer: Variant = ""):
	var best = null
	var bk := [9, 1e9, 1 << 30]
	var plist: Array = prefer if prefer is Array else ([prefer] if str(prefer) != "" else [])
	for e in game.enemies:                 # same set as alive(), without allocating a filtered copy
		if not e.alive or e.leaked or exclude.has(e.eid):
			continue
		var d: float = (e.tile_pos() - pos).length()
		if d > within:
			continue
		var rank := plist.size()
		for i in plist.size():
			if e.has(str(plist[i])):
				rank = i
				break
		var key := [rank, d, e.eid]
		if key[0] < bk[0] or (key[0] == bk[0] and (key[1] < bk[1] or (key[1] == bk[1] and key[2] < bk[2]))):
			bk = key
			best = e
	return best


# ------------------------------------------------------------------ events

## Generations a propagator may run below (twin of sim.gen_limit). v2: authored nesting consumes one generation per
## recipe level, so a propagator of depth d gets max_generation + (d - 1), never max_generation_hard or more.
## vNext: generations are informational only; propagation depth is bounded by the recipe tree + lineage.
func gen_limit(_p: Dictionary) -> int:
	return UNLIMITED


func no_spread_gen() -> int:
	return UNLIMITED


## Classification belongs to one delivery, never to the root budget. Overflow remains a
## shield_hit delivery: HP loss must not unlock its negative-status grafts midway through it.
func _delivery_ctx(ctx: Dictionary, target) -> Dictionary:
	var delivery := ctx.duplicate(false)
	if ctx.get("route_contact", false) and int(ctx.get("hit_target", -1)) == int(target.eid) and ctx.has("hit_event"):
		return delivery
	delivery["hit_event"] = "shield_hit" if target.shield > 0.0 else "hp_hit"
	delivery["hit_target"] = target.eid
	return delivery


func _shield_delivery(e, ctx: Dictionary) -> bool:
	return e.shield > 0.0 or (ctx.get("hit_event", "") == "shield_hit" and int(ctx.get("hit_target", -1)) == e.eid)


func run_event(ops: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	ctx = ctx.duplicate(false)
	CombatRoutes.capture(self, target, pos, ctx)
	ctx.artifact_grafts = {}
	ctx.artifact_repeats = []
	ctx.artifact_event_owned = true
	if not ctx.has("lineage"):
		ctx["lineage"] = {}
	if target != null:
		ctx = _delivery_ctx(ctx, target)
	ctx["artifact_position"] = pos
	ops = minis.gate(ops, ctx)
	if int(ctx.get("delivery", -1)) < 0:
		_delivery_seq += 1
		ctx["delivery"] = _delivery_seq
	if str(ctx.get("valid_hit_uid", "")) == "":
		var uid := next_hit_uid("event", target.eid if target != null else -1)
		ctx["hit_uid"] = uid
		ctx["valid_hit_uid"] = uid
	if not ctx.get("graft_gated", false) and SpecCombat.has_graft_gate(self):
		ops = SpecCombat.graft_gate(self, ops, target, pos, ctx)
	if int(ctx.get("tower", -1)) >= 0 and _fx("craft.event_reader"):
		var per: Dictionary = ability_events.get(int(ctx.tower), {})
		for o in ops:
			if int(o.get("depth", 0)) == 0:
				for ab in o.get("abilities", []):
					per[str(ab)] = int(per.get(str(ab), 0)) + 1
		ability_events[int(ctx.tower)] = per
	if ctx.get("golem_damaged", false) and not ops.is_empty():
		count("golem.defense_trigger")
	if support.active:
		ops = support.with_grants(ops, ctx)        # supporter 0→1 grants on an attacker's root attack event
		if target != null:
			support.on_direct_hit(target, ctx)
	ctx["event_ops"] = ops
	var payload := []
	var props := []
	for o in ops:                           # one pass (was two filtered copies)
		if o.family in PAYLOAD or custom_payloads.has(o.family):
			payload.append(o)
		elif o.family in PROPAGATORS or CombatPropagators.has_custom(o.family):
			props.append(o)
		elif o.params.get("mini", 0):
			# vNext: a grafted summon spawns on EVERY event, full lifetime, no node cooldown (lineage only).
			if lineage_blocked(o, ctx):
				continue
			if minis.spawn(o, target, pos, ctx):
				graft_trigger(o, target, ctx)
				_log("spawn", o, ctx, target)
	var local_carry: Array = payload.filter(func(o): return o.family not in ["CreateGroundField", "OnDeath", "OnKill", "Link", "Guard", "Intercept", "CadenceRamp"])
	var carry: Array = local_carry + ctx.carried
	ctx["route_payload"] = CombatRoutes.filter_carry(carry)
	ctx["replay_payload"] = local_carry + ctx.get("replay_delivery", [])
	ctx["_event_carry"] = carry
	if target != null:
		apply_payload(payload, target, ctx, pos)
	else:
		# A picked delivery belongs to the event position, including events without an actor.
		for op in payload:
			if _positional_field(op, ctx):
				graft_trigger(op, null, ctx)
				make_field(pos, op, ctx)
			elif op.family == "Intercept":
				graft_trigger(op, null, ctx)
				CombatStatuses.apply_intercept(self, op, pos, ctx)
			elif op.family == "Guard":
				graft_trigger(op, null, ctx)
				CombatStatuses.guard(self, op, pos, ctx)
			elif op.family == "CadenceRamp":
				graft_trigger(op, null, ctx)
				CombatStatuses.apply_cadence_ramp(self, op, pos, ctx)
	for p in props:
		if lineage_blocked(p, ctx):
			continue
		graft_trigger(p, target, ctx)
		var artifact_budget_before := int(ctx.budget.left)
		propagate(p, carry, target, pos, ctx)
		if int(ctx.budget.left) < artifact_budget_before: effects.graft(p, target, ctx)

	effects.flush(ctx)


func _positional_field(o: Dictionary, _ctx: Dictionary) -> bool:
	return o.family == "CreateGroundField" and (o.params.get("delivery", "") == "event_position" or o.params.has("route_flow"))


func _target_independent(o: Dictionary, ctx: Dictionary) -> bool:
	return o.family in ["Guard", "Intercept", "CadenceRamp", "Aura"] or _positional_field(o, ctx)


func apply_payload(payload: Array, e, ctx: Dictionary, event_pos: Variant = null) -> void:
	var has_positional: bool = payload.any(func(o): return _target_independent(o, ctx))
	var killed_here: bool = int(ctx.get("killed_target", -1)) == int(e.eid) and payload.any(func(o): return o.family == "OnKill")
	if not e.alive and float(ctx.event_damage) <= 0.0 and not has_positional and not killed_here:
		return
	ctx.budget.left = int(ctx.budget.left) - 1
	ctx = ctx.duplicate(false)
	CombatRoutes.capture(self, e, e.tile_pos() if event_pos == null else event_pos, ctx)
	ctx = _delivery_ctx(ctx, e)
	var refract := _retarget_interaction(payload, e, ctx)
	# The compiler already scheduled this event. A local reaction queue lets a pre-damage threshold
	# emit after the enclosing hit settles, including its actual damage on a lethal hit.
	ctx["converters"] = payload.filter(func(o): return o.family == "ManaSiphon")
	# Kill attribution (vNext): statuses delivered by this event own a death caused by this event.
	var applied: Dictionary = ctx.get("event_statuses", {}).duplicate()
	for o in payload:
		if o.family == "ApplyStatus":
			applied[str(o.uid)] = true
	ctx["event_statuses"] = applied
	var owns_queue := not ctx.has("reaction_queue")
	if owns_queue:
		ctx["reaction_queue"] = []
		ctx["conv"] = {"real": 0.0}          # HP of this event already turned into mana (each HP converts once)
	var before := damage_real
	var was_alive: bool = e.alive
	var artifact_hit_mult: float = effects.hit_bonus(e, ctx) if payload.any(func(o): return o.family == "Damage") else 1.0
	var after_ops: Array = []
	var route_power_base := float(ctx.power)
	for o in payload:
		if ctx.has("route_carry_scale"):
			var source_node := str(ctx.get("route_carry_node", ""))
			var payload_node := str(o.params.get("pressure", {}).get("node", ""))
			ctx.power = route_power_base * (1.0 if source_node != "" and payload_node == source_node else float(ctx.route_carry_scale))
		if not e.alive and o.family not in ["ManaSiphon", "OnKill", "Link"] and not _target_independent(o, ctx):
			continue
		if _shield_delivery(e, ctx) and o.family in ["ApplyStatus", "ForceMove"]:
			count("shield.blocked_status" if o.family == "ApplyStatus" else "shield.blocked_push")
			continue
		graft_trigger(o, e, ctx)
		ctx["intent_uid"] = str(o.uid)      # VN3 audit C2: the damage ledger's rune / graft-branch attribution (always)
		match o.family:
			"Damage":
				# ST3: build damage modifiers (op context) and the attack's crit snapshot (native ops; graft only with Total Crit)
				deal(e, float(o.params.amount) * float(ctx.power) * artifact_hit_mult * pressure_hit(o, ctx) * _fire_hit_mult(e, str(o.params.element), ctx) * _tower_hit_mult(e, ctx) * mods_damage(o, ctx, false) * Crit.hit_mult(game, o, ctx), o.params.element, ctx, float(o.params.get("armor_bypass", 0.0)))
			"ApplyStatus":
				apply_status(e, o, ctx)
			"CreateGroundField":
				if o.params.has("route_flow"):
					if not lineage_blocked(o, ctx):
						make_field(e.tile_pos() if event_pos == null else event_pos, o, ctx)
				elif o.params.get("delivery", "") != "event_position":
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
			"OnDeath":
				_watch_death(e, o, ctx)
			"Guard":
				CombatStatuses.guard(self, o, e.tile_pos() if event_pos == null else event_pos, ctx)
			"ThresholdCounter":
				CombatStatuses.threshold_counter(self, e, o, ctx)
			"Intercept":
				CombatStatuses.apply_intercept(self, o, e.tile_pos() if event_pos == null else event_pos, ctx)
			"CadenceRamp":
				CombatStatuses.apply_cadence_ramp(self, o, e.tile_pos() if event_pos == null else event_pos, ctx, e)
			"OnKill", "Link":
				after_ops.append(o)
			_:
				var custom: Callable = custom_payloads.get(o.family, Callable())
				if custom.is_valid():
					custom.call(self, e, o, ctx, event_pos)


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
	var dealt := damage_real - before
	# Base mana (user 2026-11-19: "mana gibi şeylerin base'i olsun, effect tetiklenince base mana kazandırsın"):
	# a Mana Siphon on an effect event that deals no damage (status applied, threshold, push, bleed step — host
	# carry) earns its node's base income per trigger: siphon x the Mana rune's own hit at that grade, through
	# the same per-second income budget as every converter.
	if ctx.get("host_carry", false) and dealt <= 0.0:
		var bs = strongest_siphon(payload)
		if bs != null:
			var base := siphon_base(bs)
			if base > 0.0:
				game.economy.rune_income(base, mana_node_key(int(ctx.tower), bs.uid), int(bs.grade), int(ctx.tower), e.global_position, "siphon")
				count("conv.base", base)
	for o in after_ops:
		if lineage_blocked(o, ctx):
			continue
		if o.family == "OnKill" and (was_alive or int(ctx.get("killed_target", -1)) == int(e.eid)) and not e.alive:
			var claims: Dictionary = e.get_meta("onkill_claims", {}) if e.has_meta("onkill_claims") else {}
			var claim_key := "%d|%s" % [int(ctx.tower), str(o.uid)]
			if claims.has(claim_key):
				continue
			claims[claim_key] = true
			e.set_meta("onkill_claims", claims)
			count("onkill.trigger")
			_log("reproduce", o, ctx, e)
			if bool(o.params.get("child_event", false)):
				var ev_carry: Array = ctx.get("_event_carry", payload)
				CombatStatuses.on_kill_brood(self, e, o, ctx, ev_carry)
			else:
				minis.spawn_helper(o, e.tile_pos(), with_lineage(child_ctx(ctx, ctx.gen, float(ctx.power)), str(o.uid)))
		elif o.family == "Link" and (dealt + float(ctx.get("event_damage", 0.0)) + float(ctx.get("link_damage", 0.0))) > 0.0:
			_link(e, o, dealt + float(ctx.get("event_damage", 0.0)) + float(ctx.get("link_damage", 0.0)), ctx)
		elif o.family == "Link" and ctx.get("host_carry", false) and not ctx.get("carried", []).is_empty():
			_link(e, o, 0.0, ctx, ctx.carried)      # a damage-free effect event: the bond passes on the effect
	if owns_queue:
		settle_reactions(ctx, dealt + float(ctx.event_damage), maxf(0.0, dealt - float(ctx.conv.real)))

	if not refract.is_empty():
		propagate(refract, payload.filter(func(o): return o.family != "CreateGroundField"), e, e.tile_pos(), ctx)

	if not ctx.get("artifact_event_owned", false): effects.flush(ctx)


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


## Base income of a Mana Siphon on a damage-free effect event: siphon x the Mana rune's hit at the op's grade.
func siphon_base(op: Dictionary) -> float:
	var g: Dictionary = mana_grades.get(str(clampi(int(op.get("grade", 1)), 1, 5)), {})
	return float(op.params.get("siphon", 0.0)) * float(g.get("hit", 0.0))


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
	if Artifact.has(game,"E02") and not (str(o.get("family", "")) in PROPAGATORS or CombatPropagators.has_custom(str(o.get("family", "")))): effects.graft(o, e, ctx)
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
func effect_event(ops: Array, e, ctx: Dictionary, carry: Array = []) -> void:
	if ops.is_empty():
		return
	var c := child_ctx(ctx, ctx.gen, 1.0)
	c["carried"] = carry
	if ctx.has("reaction_queue"):
		ctx.reaction_queue.append({"ops": ops, "target": e, "ctx": c})
	else:
		run_event(ops, e, e.tile_pos(), c)


## vNext host carry (VN3 research G1, 2026-11-19): an effect event without a payload of its own (a status being
## applied, a mark, a stun, a threshold discharge, a freeze, a bleed step, a push) carries the effect that fired it,
## exactly like a DoT tick carries its status — so a spreader grafted there spreads that effect instead of
## spreading nothing. The lineage guard keeps a graft node from re-running inside its own lineage.
func host_ctx(ctx: Dictionary, op: Dictionary) -> Dictionary:
	var c := child_ctx(ctx, ctx.gen, 1.0)
	c["carried"] = [op]
	c["replay_delivery"] = [op]
	c["element"] = visual_element(op, ctx)
	c["host_carry"] = true                    # a status-only area keeps its own chill next to the carried effect
	return c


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
	# Presentation receipt only: a bare G1 kill also needs its element after the hit context is gone.
	e.set_meta("vfx_last_element", element)
	if support.active and support.sup_tids.has(int(ctx.get("tower", -1))):
		count("support.invariant.blocked_damage", amount)       # a supporter never deals damage (plan §1.2)
		return
	amount *= 1.0 - e.effective_armor() * (1.0 - clampf(armor_bypass, 0.0, 1.0))
	if support.active:
		amount *= support.damage_factor(e, amount, element, ctx)   # ally amp × enemy vulnerability; share credited support.<tid>
	var lit := 0.0
	var lit_by = null
	for v in e.get_all("lit"):
		if float(v.get("left", 1.0)) > 0.0 and float(v.pct) > lit:
			lit = float(v.pct)
			lit_by = v
	amount *= 1.0 + lit
	amount *= CombatStatuses.consume_prime(self, e, element, int(ctx.tower))
	if element == "electric" and e.has("wet"):
		amount *= float(INTER.wet_conducts.effect.damage_mult)
		if intent_measure: count("intent.wet_electric_bonus")
	# vNext imprint adapter: the owning tower's damage on an imprinted target grows with its stacks / intensity.
	var amp := _imprint_amp(e, int(ctx.tower))
	if amp > 0.0:
		amount *= 1.0 + amp
	if element == "fire" and _fx("burn.ash_crown") and _in_field_kind(e, "ash_crown"):
		amount *= _fxp("burn.ash_crown", "fire_taken", 1.1)       # UF07: fire taken inside an ash crown
		count("burn.ash_crown.hit")
	if int(ctx.tower) >= 0 and (_fx("chain.prefer_unhit") or _fx("chain.track_load")):
		if not hit_memory.has(int(ctx.tower)): hit_memory[int(ctx.tower)] = {}
		hit_memory[int(ctx.tower)][e.eid] = game.now
	# VN3 source split (K1) and support credit (K3): body vs rune damage per tower; Marker / Resonance get the share
	# their support added, counted apart from their own damage.
	count("src.%s.%d" % [str(ctx.get("src", "rune")), int(ctx.tower)], amount)
	if lit_by != null and str(lit_by.get("op", {}).get("uid", "")).begins_with("body.") and int(lit_by.get("tower", -1)) != int(ctx.tower):
		count("support.%d" % int(lit_by.tower), amount * lit / (1.0 + lit))
		ledger.support(int(lit_by.tower), amount * lit / (1.0 + lit))
	if support_src.has(int(ctx.tower)):
		var s: Array = support_src[int(ctx.tower)]
		count("support.%d" % int(s[0]), amount * float(s[1]) / (1.0 + float(s[1])))
		ledger.support(int(s[0]), amount * float(s[1]) / (1.0 + float(s[1])))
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
				count("shield_break")             # the break effect is the VFX monitor's shield/break layers (no ice placeholder)
			var overflow := amount - shield_dmg
			if overflow <= 0.0:
				ledger.record(int(ctx.tower), amount, shield_dmg, element, ctx)
			if overflow > 0.0:
				count("hp_hit")
				var real := minf(overflow, maxf(e.hp, 0.0))
				count("real." + element, real)
				damage_real += real
				_resolve_converters(e, real, ctx)
				_harvest(e, real, ctx)
				e.hp -= overflow
				game.record_damage(int(ctx.tower), real)
				ledger.record(int(ctx.tower), amount, shield_dmg + real, element, ctx)
				game.vfx.damage_number(e, overflow, element)
				if e.hp <= 0.0:
					kill(e, ctx)
		else:
			# VN3 audit C1: a hit the shield absorbs without breaking is still the tower's damage (exactly one record
			# per hit; the breaking hit records above)
			ledger.record(int(ctx.tower), amount, shield_dmg, element, ctx)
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
	_harvest(e, real, ctx)

	e.hp -= amount
	e.flash = 0.12
	game.record_damage(int(ctx.tower), real)
	ledger.record(int(ctx.tower), amount, real, element, ctx)
	game.vfx.damage_number(e, amount, element)
	if e.hp <= 0.0:
		kill(e, ctx)


func kill(e, ctx: Dictionary) -> void:
	var artifact_snapshot: Array = effects.snapshot(e) if Artifact.has(game, "E01") or Artifact.has(game, "L05") else []
	e.alive = false
	membership.remove_enemy(e, "died", ctx.budget)
	CombatStatuses.forget_target(self, e)
	count("kill")
	if intent_measure:
		var record: Dictionary = intent_actor(e).duplicate()
		record.merge({"eid": e.eid, "s": e.s, "time": game.now, "kind": e.kind})
		intent_deaths.append(record)
	if game.now < e.frozen_until:
		count("kill_frozen")
	game.on_enemy_killed(e)
	ledger.kill(int(ctx.get("tower", -1)))
	Bodies.on_death(game, e, ctx)
	# Every death effect is credited to the tower that OWNS it (the freezer, the poisoner, the marker), not to the
	# tower that happened to land the killing blow (damage, Mana caps and DPS stay attributable). Shards and
	# contagion of one death still share ONE application budget, like the reference (parity R3).
	var death_budget = ctx_new(int(ctx.tower), 0).budget
	# frozen-death shards: only when the freezing op carries shards (source authority)
	if game.now < e.frozen_until and e.frozen_by != null and float(e.frozen_by.params.get("shards", 0)) > 0:
		var op = e.frozen_by
		var root := ctx_new(int(e.frozen_tower) if e.frozen_tower >= 0 else int(ctx.tower), 0, death_budget, 1.0, visual_element(op, {}, "ice"))
		root["intent_uid"] = str(op.uid)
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
	# vNext death mechanics, generic over every status record: contagion / echo (spread on death), crystallize
	# (mana stone potential, one reward identity per enemy) and death watches (OnDeath). Spread copies start new
	# lineages but keep their owner; a host status spreads only when the death is attributed to it (marks: any death).
	var crystal_best = null
	var spreads: Array = []
	var echoes: Array = []
	var watches: Array = []
	for key in e.st.keys():
		var v: Dictionary = e.st[key]
		if float(v.get("left", 0.0)) <= 0.0 or not v.has("op"):
			continue
		var s := str(key.get_slice("|", 0))
		var p: Dictionary = v.op.params
		var mark := s == "mana_mark"
		var owned := mark or _attributed(key, v, ctx) or int(v.get("tower", -999)) == int(ctx.get("tower", -998))
		if s == "death_watch":
			watches.append(v)
			continue
		if int(p.get("contagion_n", 0)) > 0 and owned:
			spreads.append([key, v])
		if int(p.get("echo_n", 0)) > 0 and owned:
			echoes.append([key, v])
		if float(p.get("crystal_chance", 0.0)) > 0.0 and owned and (crystal_best == null or float(p.crystal_chance) > float(crystal_best.op.params.crystal_chance)):
			crystal_best = v
	if _spec() != null:
		_fire_death(e, ctx)
		_poison_death(e)
	for pair in spreads:
		CombatStatuses.spread_on_death(self, e, pair[0], pair[1])
	for pair in echoes:
		CombatStatuses.echo_on_death(self, e, pair[0], pair[1])
	for v in watches:
		var w: Dictionary = v.op
		count("death_watch.trigger")
		var wc := with_lineage(ctx_new(int(v.tower), 0, death_budget, float(v.get("power", 1.0)), str(v.get("element", ""))), str(w.uid))
		run_event(w.slots.get("then", []), null, e.tile_pos(), wc)
	if crystal_best != null:
		var ckey := "%d|%s" % [int(crystal_best.tower), str(crystal_best.op.get("node", crystal_best.op.uid))]
		crystal_acc[ckey] = float(crystal_acc.get(ckey, 0.0)) + float(crystal_best.op.params.crystal_chance)
		count("crystal.chance", float(crystal_best.op.params.crystal_chance))
		if float(crystal_acc[ckey]) >= 1.0 - 1e-9:
			crystal_acc[ckey] = float(crystal_acc[ckey]) - 1.0
			count("crystal.stone")
			game.add_stones(1, e.global_position)
			var subs2: Array = crystal_best.op.slots.get("crystal", [])
			var tgt2 = nearest(e.tile_pos(), {e.eid: true}, 1.0)
			if not subs2.is_empty() and tgt2 != null:
				run_event(subs2, tgt2, tgt2.tile_pos(), child_ctx(ctx_new(int(crystal_best.tower), 0, null, 1.0, str(crystal_best.get("element", "arcane"))), 1, 1.0))

	effects.death(e, artifact_snapshot, ctx)


# ------------------------------------------------------------------ statuses (delegated to scripts/combat_statuses.gd)

func apply_status(e, o: Dictionary, ctx: Dictionary, stacks := 1) -> void:
	CombatStatuses.apply_status(self, e, o, ctx, stacks)

func _apply_dot(e, key: String, cur, o: Dictionary, p: Dictionary, ctx: Dictionary, stacks: int) -> float:
	return CombatStatuses.apply_dot(self, e, key, cur, o, p, ctx, stacks)

func dot_threshold_at(_p: Dictionary, max_st: int) -> int:
	return max_st

func dot_max_stacks(p: Dictionary) -> int:
	return CombatStatuses.dot_max_stacks(p)

func dot_element(p: Dictionary) -> String:
	return CombatStatuses.dot_element(p)

func dot_interval(v: Dictionary) -> float:
	return CombatStatuses.dot_interval(v)

func _max_left(v: Dictionary) -> float:
	return CombatStatuses.max_left(v)

func _dot_threshold(e, v: Dictionary, ctx: Dictionary) -> void:
	CombatStatuses.dot_threshold(self, e, v, ctx)

func _dot_intensify(e, v: Dictionary, ctx: Dictionary) -> void:
	CombatStatuses.dot_intensify(self, e, v, ctx)

func _rupture(e, v: Dictionary, ctx: Dictionary) -> void:
	CombatStatuses.rupture(self, e, v, ctx)

## Shared drop used by movement (distance step) and the standing/frozen timer: same strip, refreshed not stacked
## (add_field merges same-cell/tower/kind pieces).
func _burn_drop_trail(e, v: Dictionary, bp: Dictionary, event_budget = null) -> void:
	v.last_drop_pos = e.tile_pos()
	v.last_drop_t = game.now
	var nat := [{"family": "Damage", "uid": str(v.op.get("uid", "r")) + ".native.trail", "params": {"amount": float(bp.trail_dps), "element": str(v.get("element", "fire"))}, "slots": {}}]
	var tf := {"pos": e.tile_pos(), "r": float(bp.trail_r), "left": float(bp.trail_dur), "dur": float(bp.trail_dur),
		"native": nat, "subs": v.op.slots.get("trail", []), "gen": v.gen, "kind": "fire_trail",
		"element": str(v.get("element", "fire")), "tower": v.tower, "artifact_child": v.get("artifact_child", false), "expand": float(bp.get("expanded", 0.0)), "next_tick": game.now + 0.3}.merged(field_event_data(v.op))
	if wide_trail.get(int(v.tower), false):       # F7 UF09 flame wave: this piece is wide
		wide_trail.erase(int(v.tower))
		tf.r = float(tf.r) * _fxp("burn.flame_wave", "trail_radius", 1.5)
		tf.expand = float(tf.r)
		count("burn.flame_wave.trail")
	add_field(tf, event_budget)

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
			"tower": int(ctx.tower), "gen": int(ctx.gen), "power": float(ctx.power), "element": visual_element(o, ctx)}
	make_field(e.tile_pos(), o, ctx)  # the first piece lands at the hit point right away

func _trailing_drop(e, v: Dictionary) -> void:
	v.last_drop_pos = e.tile_pos()
	v.last_drop_t = game.now
	make_field(e.tile_pos(), v.op, ctx_new(int(v.tower), int(v.gen), null, float(v.power), str(v.get("element", ""))))

func freeze(e, o: Dictionary, dur: float, ctx: Dictionary, nova: bool) -> void:
	CombatStatuses.freeze(self, e, o, dur, ctx, nova)

func control_dur(e, d: float) -> float:
	if "sup_control" in e and float(e.sup_control) > 0.0 and d > 0.0:
		d *= 1.0 + float(e.sup_control)              # enemy-mode supporter: control lasts longer on it (before resistance)
	return CombatStatuses.control_dur(self, e, d)

func tick_statuses(e, dt: float) -> void:
	CombatStatuses.tick_statuses(self, e, dt)

func _dot_tick(e, key: String, v: Dictionary) -> void:
	CombatStatuses.dot_tick(self, e, key, v)


# ------------------------------------------------------------------ movement

func move(e, dist: float, forced: bool, event_budget = null) -> void:
	var start_s: float = e.s
	if e.navigation != null:
		if forced and e.navigation.has_method("force_advance"):
			dist = e.navigation.force_advance(e, -dist)
		else:
			dist = e.navigation.advance(e, -dist if forced else dist)
	else:
		e.s += -dist if forced else dist
		e.s = maxf(e.s, 0.0)
	if not forced:
		CombatRoutes.regenerate(self, e, maxf(0.0, e.s - start_s))
	_after_move(e, dist, forced, event_budget)


func move_route(e, delta_s: float, ctx: Dictionary) -> float:
	return CombatRoutes.move_route(self, e, delta_s, ctx)


func _after_move(e, dist: float, forced: bool, event_budget = null, route_ctx: Dictionary = {}) -> void:
	e.sync_position()
	if not fields.is_empty():
		membership.moved(e, forced, event_budget, bool(route_ctx.get("route_defer_membership", false)))
	# follow-on propagation (chains, fields) must see the post-move position
	for key in e.st.keys():
		if not e.alive or not e.st.has(key):
			continue
		var v: Dictionary = e.st[key]
		if key.begins_with("bleed|"):
			var p: Dictionary = v.op.params
			var c := ctx_new(int(v.tower), int(v.gen), null, event_power(int(v.tower)), str(v.get("element", "")))
			c["source_effect"] = key
			c["source_target_eid"] = int(e.eid)
			c["propagation_lineage"] = v.get("propagation_lineage", {}).duplicate()
			c.lineage.merge(c.propagation_lineage)
			if not route_ctx.is_empty():
				c.lineage.merge(route_ctx.get("lineage", {}))
				c.propagation_lineage.merge(route_ctx.get("propagation_lineage", {}))
				c.budget = route_ctx.budget
				c.delivery = route_ctx.get("delivery", -1)
				c["hit_uid"] = route_ctx.get("hit_uid", "")
			else:
				c["hit_uid"] = next_hit_uid("bleed", e.eid)
			c["valid_hit_uid"] = c.hit_uid
			var dmg: float = float(v.per_tile) * tick_rate(int(v.tower), v.op) * dist * int(v.stacks) * (1.0 + float(p.get("int_step", 0.25)) * (effects.effective(e, int(v.int), int(p.get("max_int", 1))) - 1))
			c["intent_uid"] = str(v.op.uid)
			c["intent_via"] = str(v.get("via", ""))
			if intent_measure:
				intent_actor(e).bled_tiles += dist
				c["intent_origin"] = "dot"
			var before := damage_real
			deal(e, dmg * pressure_hit(v.op, c), str(v.element), c)
			if float(p.get("link_pct", 0.0)) > 0.0 and damage_real > before:
				_link(e, {"uid": str(v.op.uid) + ".native.link", "params": {"pct": float(p.link_pct), "range": float(p.get("link_range", 1.5)), "element": str(v.element), "status_peer": "bleed"}}, damage_real - before, c)
			v.acc += dist * tick_rate(int(v.tower), v.op)
			while v.acc >= 1.0 and e.alive and e.st.has(key):
				count("tick.bleed")
				if intent_measure: intent_actor(e).ticks += 1
				v.acc -= 1.0
				game.vfx.tick(e, str(v.element))
				var subs: Array = v.op.slots.get("move", [])
				if not subs.is_empty():
					var mc: Dictionary = c.duplicate(false)
					mc["carried"] = [v.op]                 # host carry: a bleed step spreads the bleed
					run_event(subs, e, e.tile_pos(), mc)
				_dot_intensify(e, v, c)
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
		# Open Wound (Blood G3, native or transform): walking keeps any DoT unit of this status open longer.
		if e.st.has(key) and key.get_slice("|", 0) in DOTS and float(v.op.params.get("wound_ext", 0.0)) > 0.0 and not forced:
			v.wacc = float(v.get("wacc", 0.0)) + dist
			while float(v.wacc) >= 1.0:
				v.wacc = float(v.wacc) - 1.0
				for i in v.stack_left.size():
					v.stack_left[i] = float(v.stack_left[i]) + float(v.op.params.wound_ext)
				v.left = _max_left(v)
				count("wound.extend")
				var ws: Array = v.op.slots.get("wound", [])
				if not ws.is_empty():
					run_event(ws, e, e.tile_pos(), ctx_new(int(v.tower), int(v.gen), null, 1.0, str(v.get("element", ""))))


func push(e, o: Dictionary, ctx: Dictionary) -> void:
	if _shield_delivery(e, ctx):
		count("shield.blocked_push")
		return
	var subs: Array = o.slots.get("push", [])
	var pre := phase_ops(subs, "before_force_move", true)
	if not pre.is_empty():
		count("phase.before_force_move", pre.size())
		run_event(pre, e, e.tile_pos(), host_ctx(ctx, o))
	if not e.alive:
		return
	var d: float = float(o.params.dist) * minf(1.0, float(ctx.power)) * e.control_factor()
	if e.has("burn"):
		d *= float(INTER.burning_push.effect.dist_mult)
	if game.now < e.frozen_until:
		d *= float(INTER.frozen_pushed_short.effect.dist_mult)
	count("push")
	ledger.cc(int(ctx.tower), "push", 0.0, str(o.get("uid", "")))
	count("push.with_bleed" if e.has("bleed") else "push.without_bleed")
	game.vfx.push(e)
	move(e, d, true, ctx.budget)
	var post := phase_ops(subs, "before_force_move", false)
	if not post.is_empty() and e.alive:
		run_event(post, e, e.tile_pos(), host_ctx(ctx, o))


# ------------------------------------------------------------------ fields (delegated to scripts/combat_fields.gd)

func _cellv(p: Vector2) -> Vector2:
	return CombatFields.cellv(p)

func field_event_data(o: Dictionary) -> Dictionary:
	return CombatFields.field_event_data(o)

func make_field(pos: Vector2, o: Dictionary, ctx: Dictionary) -> void:
	CombatFields.make_field(self, pos, o, ctx)

func add_field(f: Dictionary, event_budget = null) -> void:
	CombatFields.add_field(self, f, event_budget)

func remove_field_enemy(e, reason: String = "despawned") -> void:
	CombatFields.remove_field_enemy(self, e, reason)
	CombatStatuses.forget_target(self, e)

func update_fields(dt: float) -> void:
	CombatFields.update_fields(self, dt)

func _in_field_kind(e, kind: String) -> bool:
	return CombatFields.in_field_kind(self, e, kind)

func _native_amount(f: Dictionary) -> float:
	return CombatFields.native_amount(f)

func _ash_field(pos: Vector2, r: float, dur: float, dps: float, tower: int, expand: float, why: String) -> void:
	CombatFields.ash_field(self, pos, r, dur, dps, tower, expand, why)


# ------------------------------------------------------------------ F7 specializations (delegated to scripts/meta/spec_combat.gd)

func _burning(e) -> bool:
	return SpecCombat.burning(e)

func _fire_hit_mult(e, element: String, ctx: Dictionary) -> float:
	return SpecCombat.fire_hit_mult(self, e, element, ctx)

func _burn_fx(e, key: String, cur, p: Dictionary, ctx: Dictionary, dur: float) -> float:
	return SpecCombat.burn_fx(self, e, key, cur, p, ctx, dur)

func _poison_mark(e, cur: Dictionary, max_st: int) -> void:
	SpecCombat.poison_mark(self, e, cur, max_st)

func _poison_death(e) -> void:
	SpecCombat.poison_death(self, e)

func _fire_death(e, ctx: Dictionary) -> void:
	SpecCombat.fire_death(self, e, ctx)

func _tower_hit_mult(e, ctx: Dictionary) -> float:
	return SpecCombat.tower_hit_mult(self, e, ctx)

func _spec():
	return SpecCombat.spec_of(self)

func _fx(effect_id: String) -> bool:
	return SpecCombat.fx(self, effect_id)

func _fxp(effect_id: String, key: String, default: float) -> float:
	return SpecCombat.fxp(self, effect_id, key, default)

func chain_mods(tower: int) -> Dictionary:
	return SpecCombat.chain_mods(self, tower)


# ------------------------------------------------------------------ propagators (delegated to scripts/combat_propagators.gd)

func propagate(p: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	CombatPropagators.propagate(self, p, carry, target, pos, ctx)

func _seg_dist(q: Vector2, a: Vector2, b: Vector2) -> float:
	return CombatPropagators.seg_dist(q, a, b)

func _epoch(tower: int) -> int:
	return int(minis.owner_epochs.get(tower, 0))


## Delayed gameplay events run in simulation time from the combat step (never from VFX callbacks).
func schedule(delay: float, fn: Callable) -> void:
	_sched_seq += 1
	scheduled.append({"at": game.now + maxf(0.0, delay), "seq": _sched_seq, "fn": fn})


func step_scheduled(dt := 0.0) -> void:
	if not auras.is_empty():
		for a in auras.duplicate():
			a.left = float(a.left) - dt
			if float(a.left) <= 0.0:
				auras.erase(a)
	if not active_waves.is_empty():
		CombatGeometry.step_waves(self, dt)
	CombatRoutes.step_streams(self, dt)
	CombatStatuses.step(self, dt)
	if scheduled.is_empty():
		return
	var due: Array = []
	var keep: Array = []
	for s in scheduled:
		if float(s.at) <= game.now + 1e-9:
			due.append(s)
		else:
			keep.append(s)
	if due.is_empty():
		return
	scheduled = keep
	due.sort_custom(func(a, b): return float(a.at) < float(b.at) or (float(a.at) == float(b.at) and int(a.seq) < int(b.seq)))
	for s in due:
		s.fn.call()


func area_targets_now(r: float) -> float:
	return 1.0 + float(vnext.get("pressure", {}).get("crowd_density", 0.6)) * PI * r * r


## Realized pressure (vNext §2.2): contacts of one graft node in the last window_s. When reality exceeds the
## compiled projection, per-contact power falls further by (R_real / R_projected)^-alpha. Counts never change.
func pressure_hit(o: Dictionary, ctx: Dictionary) -> float:
	var pr: Dictionary = o.get("params", {}).get("pressure", {})
	if pr.is_empty() or float(pr.get("n0", 0.0)) <= 0.0 or not bool(vnext.get("pressure", {}).get("realized_window", false)):
		return 1.0
	if ctx.has("route_pressure_nodes"):
		var node_key := "%d|%s" % [int(ctx.tower), str(pr.get("node", ""))]
		if not ctx.route_pressure_nodes.has(node_key):
			pressure_count(o, ctx, 1.0)
			ctx.route_pressure_nodes[node_key] = true
	elif not ctx.get("pressure_counted", false):
		pressure_count(o, ctx, 1.0)
	if ctx.get("route_pressure_applied", {}).has(str(pr.get("node", ""))):
		return 1.0
	var real := pressure_realized(int(ctx.tower), str(pr.get("node", "")))
	var n0 := float(pr.n0)
	var proj := maxf(1.0, float(pr.n) / n0)
	var now_r := maxf(1.0, real / n0)
	if now_r <= proj:
		return 1.0
	return pow(now_r / proj, -float(vnext.pressure.alpha))


func pressure_count(o: Dictionary, ctx: Dictionary, n: float) -> void:
	var pr: Dictionary = o.get("params", {}).get("pressure", {})
	if pr.is_empty():
		return
	var key := "%d|%s" % [int(ctx.tower), str(pr.get("node", ""))]
	var sec := int(floor(game.now))
	var w: Dictionary = pressure_window.get(key, {})
	w[sec] = float(w.get(sec, 0.0)) + n
	if w.size() > 8:
		for k in w.keys():
			if int(k) < sec - 6:
				w.erase(k)
	pressure_window[key] = w
	count("pressure.contacts", n)


func pressure_realized(tower: int, node: String) -> float:
	var w: Dictionary = pressure_window.get("%d|%s" % [tower, node], {})
	var sec := int(floor(game.now))
	var total := 0.0
	for k in w:
		if int(k) > sec - int(vnext.get("pressure", {}).get("window_s", 6.0)):
			total += float(w[k])
	return total


func _imprint_amp(e, tower: int) -> float:
	var amp := 0.0
	for key in e.st:
		if not str(key).begins_with("imprint|t%d|" % tower):
			continue
		var v: Dictionary = e.st[key]
		if int(v.get("stacks", 0)) <= 0:
			continue
		amp += float(v.op.params.get("amp", 0.0)) * float(int(v.stacks) - 1 + int(v.get("int", 1)) - 1)
	return amp


## Units in an ally aura attack faster. A tower inherits that cadence when no unit qualified.
func aura_interval(tower: int, wpos: Vector3, tower_fallback := false) -> float:
	var tp := Vector2(wpos.x, wpos.z) * 0.5
	var best := 1.0
	for a in auras:
		if int(a.tower) != tower or float(a.left) <= 0.0:
			continue
		if tower_fallback:
			if a.get("tower_fallback", false):
				best = minf(best, float(a.mult))
		elif (tp - a.pos).length() <= float(a.r):
			best = minf(best, float(a.mult))
	return best


func _harvest(e, real: float, ctx: Dictionary) -> void:
	if real <= 0.0 or not e.has("harvest"):
		return
	var uid := str(ctx.get("valid_hit_uid", ""))
	var receipts: Dictionary = e.get_meta("harvest_receipts", {})
	if uid != "" and receipts.has(uid):
		return
	var best_key := ""
	var best_mana := -INF
	for key in e.st:
		if not str(key).begins_with("harvest|"):
			continue
		var mark: Dictionary = e.st[key]
		if float(mark.left) <= 0.0 or (uid != "" and mark.get("applied_hit_uid", "") == uid):
			continue
		var p: Dictionary = mark.op.params
		var payout := float(p.get("mana", 0.0)) * float(p.get("pressure", {}).get("econ", 1.0))
		if payout > best_mana or (payout == best_mana and str(key) < best_key):
			best_key = str(key)
			best_mana = payout
	if best_key == "":
		return
	var mark: Dictionary = e.st[best_key]
	e.st.erase(best_key)
	if uid != "":
		receipts[uid] = true
		e.set_meta("harvest_receipts", receipts)
	count("harvest.mana", best_mana)
	game.add_mana(best_mana, e.global_position, "harvest")
	var children: Array = mark.op.slots.get("harvest", [])
	if not children.is_empty() and e.alive:
		run_event(children, e, e.tile_pos(), ctx_new(int(mark.tower), 0, null, 1.0, str(mark.get("element", ""))))


func _attributed(key: String, v: Dictionary, ctx: Dictionary) -> bool:
	if str(ctx.get("source_effect", "")) == key:
		return true
	return ctx.get("event_statuses", {}).has(str(v.op.get("uid", "")))


func _spread_on_death(e, key: String, v: Dictionary) -> void:
	CombatStatuses.spread_on_death(self, e, key, v)


func _watch_death(e, o: Dictionary, ctx: Dictionary) -> void:
	var key := "death_watch|t%d|%s" % [int(ctx.tower), str(o.uid)]
	var cur = e.st.get(key)
	if cur:
		cur.left = maxf(float(cur.left), float(o.params.get("dur", 3.0)))
	else:
		e.st[key] = {"op": o, "left": float(o.params.get("dur", 3.0)), "tower": int(ctx.tower), "power": float(ctx.power), "element": visual_element(o, ctx)}
	count("status.death_watch")


## Arterial Link: part of the damage this event dealt to `e` is reflected onto a nearby other target, preferring
## one that carries a status from the same tower (bleed natively). One reflection per event, never chained.
## Link (bond): reflects a share of the delivery's damage to the nearest enemy this tower has linked. On a damage-free
## effect event (status applied, threshold, push, bleed step) there is no damage to reflect, so the bond passes the
## EFFECT itself (the push, the slow, the stun) to that enemy instead (user 2026-11-20: "Link hasar değil CC'yi de
## aktarabilir"); its own grafts stay with the original, so the bond never re-triggers.
func _link(e, o: Dictionary, dealt: float, ctx: Dictionary, effect: Array = []) -> void:
	var P: Dictionary = o.params
	if ctx.get("lineage", {}).has(str(o.uid)):
		return
	var peer := str(P.get("status_peer", ""))
	var best = null
	var bk := [9, 1e9, 1 << 30]
	for n in game.enemies:
		if n == e or not n.alive or n.leaked:
			continue
		var d: float = (n.tile_pos() - e.tile_pos()).length()
		if d > float(P.get("range", 1.5)):
			continue
		var linked := false
		for k in n.st:
			if (peer.is_empty() or str(k).begins_with(peer + "|")) and str(k).contains("|t%d|" % int(ctx.tower)):
				linked = true
				break
		var key := [0 if linked else 1, d, n.eid]
		if key < bk:
			bk = key
			best = n
	if best == null:
		count("link.no_target")
		return
	game.vfx.link(e.global_position, best.global_position, str(P.get("element", "blood")), "bağ")
	var lc := with_lineage(child_ctx(ctx, ctx.gen + 1, 1.0), str(o.uid))
	lc["intent_uid"] = str(o.uid)
	lc["intent_via"] = ""
	if dealt <= 0.0 and not effect.is_empty():
		var copies: Array = []
		for x in effect:
			var c: Dictionary = x.duplicate(false)
			c.slots = {}
			copies.append(c)
		count("link.effect")
		apply_payload(copies, best, lc)
	else:
		var amount := dealt * float(P.get("pct", 0.35)) * float(P.get("scale", 1.0))
		count("link.reflect", amount)
		deal(best, amount, str(P.get("element", "blood")), lc)
	var ls: Array = o.get("slots", {}).get("link", [])
	if not ls.is_empty() and best.alive:
		run_event(ls, best, best.tile_pos(), lc)


func _guard(o: Dictionary, pos: Vector2, ctx: Dictionary) -> void:
	CombatStatuses.guard(self, o, pos, ctx)


## Dev-mode telemetry hook (scripts/dev/telemetry.gd). Never changes combat.
func _log(kind: String, o: Dictionary, ctx: Dictionary, target) -> void:
	if telemetry != null:
		telemetry.record(kind, o, ctx, target, game.now)


## Runtime power of a tower's natural events (spec "scale" pace x tower class/rolls): sub-events of DoT ticks use it,
## so a meteor grafted on a burn tick hits like a meteor grafted on a hit (the tick's own damage never reads it).
## VN3 research B2 (2026-11-19): the body is the rune's multiplier ("rün vuruşuna çarpan"), and a DoT is the rune's
## damage too — its ticks scale with the body's rune_mult like the hit does. Legacy class towers keep 1.0 (their
## power never applied to DoTs; frozen fixtures stay identical). Runtime-only: the Python reference has no bodies.
func dot_body_mult(tower: int) -> float:
	var owner = tower_owner(tower)
	if owner == null or not ("body_id" in owner) or str(owner.body_id) == "":
		return 1.0
	return float(owner.power_mult())


func event_power(tower: int) -> float:
	var owner = tower_owner(tower)
	return game.pace("hit_damage") * (owner.power_mult() if owner != null else 1.0)
