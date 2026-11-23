extends RefCounted
## Grafted units (twin of sim.World.spawn_mini / update_minis). Rune Kit vNext (2026-11-09): a grafted summon op
## (params.mini) spawns a REAL unit on every host event - full lifetime, every blob/beetle/slam it was given - with no
## node cooldown and no count cap. Its attacks run slots.attack (the donor's own attack in the host element plus the
## donor's subtree) as fresh events owned by the tower. Power per contact is the compiler's pressure multiplier.
## Visual LOD: beyond UNIT_VISUAL_BUDGET live units new ones are simulated without a model (counted, never dropped).

const SummonRuntime := preload("res://scripts/summon_runtime.gd")
const CombatGeometry := preload("res://scripts/combat_geometry.gd")
const KINDS := {"SummonVolcano": "volcano", "SummonGolem": "golem", "SummonHive": "hive", "MeteorCall": "meteor"}
const SCALE := 0.55                     # grafted units read as smaller copies of the host summons
const UNIT_VISUAL_BUDGET := 160

var _combat: WeakRef                    # combat owns this object; a weak link avoids a RefCounted cycle (leak at exit)
var combat:
	get: return _combat.get_ref()
var game
var list: Array = []                    # {kind, tower, pos (world), left, cd, t, nat, P, node, bug, lineage}
var icd: Dictionary = {}                # kept for tools; vNext never writes a cooldown
var pending_meteors: Dictionary = {}
var owner_epochs: Dictionary = {}        # invalidate delayed attacks when a rune/owner leaves
var spawned: Dictionary = {}            # kind -> count (diagnostics / tests)
var visual_lod := 0                     # units simulated without a model (visual budget exceeded)


func _init(c) -> void:
	_combat = weakref(c)
	game = c.game


## vNext: grafted units and former off-carrier effects are never rate-limited. Kept as the single admission seam.
func gate(ops: Array, _ctx: Dictionary) -> Array:
	return ops


func active_units(tower: int) -> int:
	var n := int(pending_meteors.get(tower, 0))
	for m in list:
		if int(m.tower) == tower:
			n += 1 + m.get("children", []).filter(func(c): return c.get("offspring", false)).size()   # a hive's own swarm is one call
	return n

## Artifact L03 (Legion) keeps its own unit quota; it is an artifact rule, not a rune cap.
func can_spawn(tower: int) -> bool:
	if not combat.Artifact.has(game, "L03"): return true
	return active_units(tower) + combat.effects.summon_units() <= int(combat.Artifact.param(game, "L03", "active_units_per_tower"))

func spawn(o: Dictionary, target, pos: Vector2, ctx: Dictionary) -> bool:
	if not can_spawn(int(ctx.tower)):
		combat.count("mini.blocked_quota")
		return false
	var units: int = combat.effects.summon_units()
	for i in units:
		_spawn_one(o, target, pos, ctx, i)
	return true

func _node(rel: String, at: Vector3, sc: float, tower: int, element := ""):
	if list.size() >= UNIT_VISUAL_BUDGET:
		visual_lod += 1
		combat.count("unit.visual_lod")
		return null
	return game.vfx.summon(rel, at, sc, tower, element)

func _spawn_one(o: Dictionary, target, pos: Vector2, ctx: Dictionary, index: int) -> void:
	var P: Dictionary = o.params
	var kind: String = KINDS[o.family]
	spawned[kind] = int(spawned.get(kind, 0)) + 1
	combat.count("unit.spawn." + kind)
	var nat: Array = o.slots.get("attack", [])
	var tower := int(ctx.tower)
	var epoch: int = int(owner_epochs.get(tower, 0))
	owner_epochs[tower] = epoch
	var element: String = combat.visual_element(o, ctx)
	var source_power: float = float(ctx.power)
	if combat.Artifact.has(game, "L03"):
		source_power *= combat.effects.summon_damage()
	var visual_scale: float = combat.effects.summon_scale() * (1.0 / SCALE if P.get("native_legion", false) else 1.0)
	var at: Vector3 = target.global_position if target != null and is_instance_valid(target) else Vector3(pos.x * 2.0, 0.0, pos.y * 2.0)
	at += Vector3(index * 0.16, 0, index * 0.12)
	var lineage: Dictionary = ctx.get("lineage", {}).duplicate()
	lineage[str(o.uid)] = true
	if kind == "meteor":
		# a meteor call (Legion's native meteor) is one falling meteor, not a standing unit
		pending_meteors[tower] = int(pending_meteors.get(tower, 0)) + 1
		var lead := at
		if target != null and is_instance_valid(target):
			lead = game.path_point(target.s + target.base_speed * target.speed_factor(game.now) * float(P.get("delay", 0.8)) * 0.9)
		lead = game.cell_world(game.wb.world_to_cell(lead))
		var call := {"element": element, "tower": tower, "power": source_power, "lineage": lineage}
		game.vfx.meteor(lead, float(P.get("delay", 0.8)), func():
			if int(owner_epochs.get(tower, 0)) != epoch: return
			pending_meteors[tower] = maxi(0, int(pending_meteors.get(tower, 0)) - 1)
			var tp := Vector2(lead.x, lead.z) * 0.5
			combat.run_event(nat, combat.nearest(tp, {}, SummonRuntime.METEOR_VICTIM_RADIUS), tp, attack_ctx(call))
		, element)
		return
	var m := {"element": element, "power": source_power, "epoch": epoch, "kind": kind, "tower": tower, "left": float(P.get("life", 6.0)), "cd": 0.4,
		"t": null, "nat": nat, "P": P, "bug": null, "op": o, "n": 0, "extra": 0, "children": [], "mark": null,
		"born": game.now, "lineage": lineage, "node": null}
	if kind == "golem":
		m.pos = game.cell_world(game.summon_cell(at, false))
		m.node = _node("summons/golem.glb", m.pos, 1.0 * SCALE * visual_scale, tower, element)
		combat.golem_defense.start(m, P, o.slots.get("incoming", []))
	else:
		m.pos = game.cell_world(game.summon_cell(at))
		m.node = _node("summons/%s.glb" % kind, m.pos, 0.9 * SCALE * visual_scale, tower, element)
		if kind == "hive":
			m.bpos = m.pos + Vector3(0, 0.6, 0)
			m.bug = _node("summons/bug.glb", m.bpos, 0.8 * SCALE * visual_scale, tower, element)
			# a grafted hive brings its whole swarm: one more beetle per extra count
			for b in maxi(0, int(P.get("beetles", 1)) - 1):
				_add_beetle(m, m.bpos + Vector3(0.1 * (b + 1), 0, 0), false)
	if index > 0:
		m.pos += Vector3(index * 0.16, 0, index * 0.12)
		if m.node != null: m.node.position = m.pos
	m["pending_birth"] = combat.birth_pending(o, Vector2(m.pos.x, m.pos.z) * 0.5, combat.ctx_new(tower, 0, null, source_power, element))
	list.append(m)


## Hive Reproduction as a graft (OnKill): a short-lived helper beetle in the host element at the kill position.
## Its own kills never reproduce again (the helper carries the OnKill node in its lineage).
func spawn_helper(o: Dictionary, pos: Vector2, ctx: Dictionary) -> void:
	var P: Dictionary = o.params
	var tower := int(ctx.tower)
	spawned["helper"] = int(spawned.get("helper", 0)) + 1
	combat.count("unit.spawn.helper")
	var at: Vector3 = game.cell_world(game.summon_cell(Vector3(pos.x * 2.0, 0.0, pos.y * 2.0)))
	var lineage: Dictionary = ctx.get("lineage", {}).duplicate()
	var m := {"element": combat.visual_element(o, ctx), "power": float(ctx.power), "epoch": int(owner_epochs.get(tower, 0)), "kind": "helper", "tower": tower,
		"left": float(P.get("life", 4.0)), "cd": 0.0, "t": null, "nat": o.slots.get("attack", []), "P": P, "bug": null,
		"op": o, "n": 0, "extra": 0, "children": [], "mark": null, "born": game.now, "lineage": lineage, "node": null,
		"pos": at, "bpos": at + Vector3(0, 0.6, 0)}
	m.bug = _node("summons/bug.glb", m.bpos, 0.7 * SCALE, tower, str(m.element))
	list.append(m)


func _add_beetle(hive: Dictionary, p: Vector3, offspring: bool) -> void:
	var child: Dictionary = {"element": hive.get("element", "physical"), "power": hive.power, "kind": "hive", "tower": hive.tower, "cd": 0.0, "t": null,
		"nat": hive.nat, "P": hive.P, "op": hive.op, "n": 0, "node": hive.node, "pos": hive.pos,
		"bpos": p, "hive": hive, "offspring": offspring, "lineage": hive.lineage}
	child["bug"] = _node("summons/bug.glb", p, 0.8 * SCALE, hive.tower, str(child.element))
	child["pending_birth"] = combat.birth_pending(hive.op, Vector2(p.x, p.z) * 0.5, combat.ctx_new(int(hive.tower), 0, null, float(hive.power), str(child.element)))
	hive.children.append(child)


static func carry(t: float, dt: float) -> float:
	return SummonRuntime.carry(t, dt)

static func ramp_mult(P: Dictionary, age: float) -> float:
	return SummonRuntime.ramp_mult(P, age)

func step(dt: float) -> void:
	for m in list.duplicate():
		m.left -= dt
		m.cd -= dt
		if m.left <= 0.0:
			_remove(m)
			continue
		var P: Dictionary = m.P
		var mp := Vector2(m.pos.x, m.pos.z) * 0.5
		match m.kind:
			"volcano":
				if m.cd <= 0.0:
					var interval: float = float(P.period) / _speed(int(m.tower)) / ramp_mult(P, game.now - float(m.born)) * combat.aura_interval(int(m.tower), m.pos)
					m.cd = interval + carry(m.cd, dt)
					var near: Array = combat.alive().filter(func(e): return (e.tile_pos() - mp).length() <= float(P.reach) and game.cell_visible(e.cell()))
					near = CombatGeometry.focus_prioritize(near, mp)
					if not near.is_empty():
						if m.node != null: game.vfx.eruption(m.pos, str(m.get("element", "lava")))
						var shared: Dictionary = attack_ctx(m)
						var count: int = maxi(1, int(P.get("blobs", 1)))
						for i in count:
							if combat.intent_measure: combat.count("intent.lava_blobs")
							combat.count("unit.volcano.blob")
							var target = near[i % near.size()]
							var tid: int = target.get_instance_id()
							var ops: Array = m.nat + (m.op.slots.get("extra_blobs", []) if i > 0 else [])
							var epoch := int(m.epoch)
							var tw := int(m.tower)
							if m.node != null:
								game.vfx.lava_blob(m.pos + Vector3(0, 0.6, 0), target, float(P.flight), Callable(), str(m.get("element", "lava")))
							combat.schedule(float(P.flight), func():
								if int(owner_epochs.get(tw, 0)) != epoch: return
								var tt = instance_from_id(tid)
								if tt != null and tt.alive and not tt.leaked:
									combat.run_event(ops, tt, tt.tile_pos(), shared)
							)

			"golem":
				if not combat.golem_defense.step(m, dt, int(m.tower), float(m.power)):
					_remove(m)
					continue
				_melee(m, m.pos, 4.0, 0.5, float(P.attack_s), dt)
				if m.node != null: m.node.position = m.pos
			"hive", "helper":
				if m.kind == "hive" and float(P.get("focus", 0)) > 0:
					var mark = m.mark
					if mark == null or not is_instance_valid(mark) or not mark.alive or mark.leaked:
						mark = combat.nearest(mp, {}, 2.5, "focus")
						m.mark = mark
						if mark != null:
							game.vfx.focus(mark)
							combat.run_event(m.op.slots.get("mark", []), mark, mark.tile_pos(), attack_ctx(m))
				var mother := float(P.get("mother", 0.0))
				for bug in [m] + m.get("children", []).duplicate():
					if bug != m:
						bug.cd -= dt
					if m.mark != null and is_instance_valid(m.mark) and m.mark.alive and not m.mark.leaked:
						bug.t = m.mark
					var every := float(P.get("bite_s", 1.0)) * (mother if mother > 0.0 else 1.0)
					_melee(bug, bug.bpos, 2.5, 0.3, every, dt)
					if bug.bug != null:
						bug.bug.position = bug.bpos + Vector3(0, sin(game.now * 14.0) * 0.05, 0)



## Walk (golem) or fly (beetle) to the nearest enemy and hit it in reach (tiles); positions are world units.
func _melee(m: Dictionary, p: Vector3, within: float, reach: float, every: float, dt: float) -> void:
	var t = m.t
	if t == null or not is_instance_valid(t) or not t.alive or t.leaked:
		t = combat.nearest(Vector2(p.x, p.z) * 0.5, {}, within, "focus")
		m.t = t
	if t == null:
		return
	var tp: Vector3 = t.global_position
	var d := Vector3(tp.x - p.x, 0, tp.z - p.z)
	var reach_w := reach * 2.0
	if d.length() > reach_w * 0.6:
		p += d.normalized() * minf(d.length() - reach_w * 0.5, float(m.P.get("speed", 2.0)) * 2.0 * dt)
	if m.kind == "golem":
		m.pos = p
		if d.length() > 0.05 and m.node != null:
			m.node.rotation.y = atan2(-d.z, d.x)
	else:
		m.bpos = p
	if d.length() <= reach_w and m.cd <= 0.0:
		m.cd = every / _speed(int(m.tower)) * combat.aura_interval(int(m.tower), p) + carry(m.cd, dt)
		_strike(m, t)


## One attack of a unit on `t` (also used by Swarm Relay to grant an immediate extra attack).
func _strike(m: Dictionary, t, relay_ctx: Dictionary = {}) -> void:
	var home: Dictionary = m.get("hive", m)
	game.vfx.punch(m.node if m.kind == "golem" else m.bug)
	var ctx: Dictionary = attack_ctx(home)
	if not relay_ctx.is_empty():
		ctx = _relay_context(relay_ctx, ctx, t)
		combat.first_contact(m, t, ctx)
	else:
		combat.first_contact(m, t, combat.ctx_new(int(home.tower), 0, null, float(home.power), str(home.get("element", ""))))
	var was_alive: bool = t.alive
	m.n = int(m.get("n", 0)) + 1
	var P: Dictionary = home.P
	var slammed: bool = m.kind == "golem" and SummonRuntime.ground_slam(combat, m, m.op, m.nat, t, ctx)
	if not slammed:
		combat.run_event(m.nat, t, t.tile_pos(), ctx)
	if m.kind == "golem" and float(P.get("intercept", 0)) > 0 and t.alive:
		hold(t, float(P.intercept), int(m.tower), str(m.op.get("uid", "")))
	# Swarm Relay: a beetle's first hit lets another beetle of the same hive strike at once.
	if m.kind == "hive" and float(P.get("relay", 0)) > 0 and int(m.n) == 1 and t.alive:
		if not home.get("children", []).is_empty():
			combat.count("unit.hive.relay")
			var extra := attack_ctx(home)
			if not relay_ctx.is_empty():
				extra = _relay_context(relay_ctx, extra, t)
			combat.run_event(m.nat, t, t.tile_pos(), extra)
	# Reproduction: a kill grows the swarm by one beetle; offspring never reproduce again (lineage, T11).
	if (m.kind == "hive") and float(P.get("brood", 0)) > 0 and was_alive and not t.alive and not m.get("offspring", false):
		home.extra = int(home.get("extra", 0)) + 1
		combat.count("unit.hive.reproduce")
		_add_beetle(home, m.bpos, true)


## Golem Intercept: the touched enemy is held (control-resisted) and slowed for a moment.
func hold(t, dur: float, tower := -1, uid := "") -> void:
	var d: float = combat.control_dur(t, dur * t.control_factor())
	if d > 0.0:
		t.stun_until = maxf(t.stun_until, game.now + d)
		t.st["slow|intercept"] = {"op": {"uid": "intercept", "params": {"status": "slow"}}, "pct": 0.3, "left": 1.0}
		combat.count("unit.golem.intercept")
		combat.count("stun.intercept")
		combat.ledger.cc(tower, "stun", d, uid)            # VN3 audit C4: the golem's hold is the tower's control
		combat.ledger.cc(tower, "slow", 1.0, uid)


## Quake Step: from each slam a shock wave walks one tile toward the target (damage + brief stun).
func quake(gp: Vector2, t, length: float, native: Array, ctx: Dictionary, uid := "") -> void:
	var dir: Vector2 = (t.tile_pos() - gp).normalized() if t != null and (t.tile_pos() - gp).length() > 0.01 else Vector2(1, 0)
	var to := gp + dir * length
	game.vfx.area(Vector3(to.x * 2.0, 0.05, to.y * 2.0), 0.4, str(ctx.get("element", "physical")))
	combat.count("unit.golem.quake")
	var quake_uid := uid if uid != "" else str(ctx.get("intent_uid", ""))
	for enemy in combat.alive():
		if combat._seg_dist(enemy.tile_pos(), gp, to) <= 0.4:
			combat.run_event(native, enemy, enemy.tile_pos(), ctx)
			if enemy.alive:
				var qd: float = combat.control_dur(enemy, 0.3 * enemy.control_factor())
				if qd > 0.0:
					enemy.stun_until = maxf(enemy.stun_until, game.now + qd)
					combat.count("stun.quake")
					combat.ledger.cc(int(ctx.tower), "stun", qd, quake_uid)


## Relay support: the nearest live unit of this tower, including native summons.
func unit_near(tower: int, pos: Vector2, within: float):
	var unit := SummonRuntime.ally_unit(combat, tower, pos, within)
	if unit.is_empty():
		return null
	var owner = combat.tower_owner(tower)
	if owner != null and (is_same(unit, owner.entity) or owner.beetles.any(func(b): return is_same(b, unit))):
		return {"native_owner": owner}
	return unit


func relay_attack(m: Dictionary, target, relay_ctx: Dictionary) -> void:
	if m.has("native_owner"):
		var owner = m.native_owner
		var ctx := _relay_context(relay_ctx, owner.root_ctx(), target)
		combat.run_event(owner.hit_ops, target, target.tile_pos(), ctx)
	else:
		_strike(m, target, relay_ctx)


func _relay_context(active: Dictionary, summon: Dictionary, target) -> Dictionary:
	var ctx: Dictionary = combat.child_ctx(active, int(active.gen) + 1, float(summon.power))
	var lineage: Dictionary = ctx.get("lineage", {}).duplicate()
	lineage.merge(summon.get("lineage", {}))
	ctx["lineage"] = lineage
	ctx["element"] = summon.get("element", ctx.element)
	ctx["mini_attack"] = summon.get("mini_attack", false)
	ctx["artifact_status_mult"] = summon.get("artifact_status_mult", 1.0)
	var uid: String = combat.next_hit_uid("relay_strike", target.eid)
	ctx["hit_uid"] = uid
	ctx["valid_hit_uid"] = uid
	return ctx


## Stone Skin as a support graft: guard ALL ally summons of this tower near `pos` (golem/hive/volcano/helper).
func guard_units(tower: int, pos: Vector2, within: float, pct: float, dur: float, reactions: Array = []) -> bool:
	return SummonRuntime.guard_all_allies(combat, tower, pos, within, pct, dur, reactions)


func _remove(m: Dictionary) -> void:
	if m.kind == "golem":
		combat.golem_defense.ended(m)
	m["alive"] = false
	m["pending_birth"] = []
	if m.node != null: game.vfx.unsummon(m.node)
	if m.bug != null:
		game.vfx.unsummon(m.bug)
	for child in m.get("children", []):
		child["alive"] = false
		child["pending_birth"] = []
		child.erase("hive")
		if child.bug != null: game.vfx.unsummon(child.bug)
	m.get("children", []).clear()
	list.erase(m)


## A tower's grafted units leave with its rune (rune change, sell, unsocket).
func clear_owner(tower: int) -> void:
	owner_epochs[tower] = int(owner_epochs.get(tower, 0)) + 1
	pending_meteors.erase(tower)
	for m in list.duplicate():
		if m.tower == tower:
			_remove(m)
	var prefix := "%d|" % tower
	for key in combat.counters.keys():
		if str(key).begins_with(prefix):
			combat.counters.erase(key)
	for key in combat.threshold_counters.keys():
		if str(key).begins_with(prefix):
			combat.threshold_counters.erase(key)
	for key in combat.cadence_ramps.keys():
		if str(key).begins_with(prefix):
			combat.cadence_ramps.erase(key)
	combat.link_graph.erase(tower)
	combat.relay_targets.erase(tower)
	for w in combat.intercept_wards.duplicate():
		if int(w.tower) == tower:
			combat.intercept_wards.erase(w)
	for w in combat.active_waves.duplicate():
		if int(w.tower) == tower:
			combat.active_waves.erase(w)


func clear() -> void:
	for tower in pending_meteors.keys():
		owner_epochs[tower] = int(owner_epochs.get(tower, 0)) + 1
	for tower in owner_epochs.keys():
		owner_epochs[tower] = int(owner_epochs[tower]) + 1
	for m in list.duplicate():
		_remove(m)
	icd.clear()
	pending_meteors.clear()
	combat.threshold_counters.clear()
	combat.link_graph.clear()
	combat.cadence_ramps.clear()
	combat.relay_targets.clear()
	combat.intercept_wards.clear()
	combat.active_waves.clear()


func _speed(tower: int) -> float:
	var owner = combat.tower_owner(tower)
	return owner.attack_speed() if owner != null else 1.0


## `m`: the unit (its lineage keeps its own spawn node from re-running); legacy callers pass (tower, power).
func attack_ctx(m, power = null) -> Dictionary:
	if not m is Dictionary:
		m = {"tower": int(m), "power": float(power), "lineage": {}}
	var ctx: Dictionary = combat.ctx_new(int(m.tower), 0, null, float(m.power))
	ctx["element"] = m.get("element", ctx.element)
	ctx["mini_attack"] = true
	ctx["lineage"] = m.get("lineage", {})
	ctx["artifact_status_mult"] = combat.effects.summon_damage()
	combat.count("mini_payload.attack")
	return ctx
