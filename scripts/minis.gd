extends RefCounted
## Decision 16 runtime (twin of sim.World.gate / spawn_mini / update_minis): rate-limited grafts and mini summons.
## A grafted summon op (params.mini) spawns a small, short-lived summon at the event's target; its attacks run
## slots.attack (allowed compiled donor effects + grafts) as fresh root events owned by the tower. Off-carrier ops
## (params.off_carrier) and mini summons run at most once per cooldown per tower and graft node.

const KINDS := {"SummonVolcano": "volcano", "SummonGolem": "golem", "SummonHive": "hive", "MeteorCall": "meteor"}
const SCALE := 0.55                     # mini summons read as small copies of the host summons

var _combat: WeakRef                    # combat owns this object; a weak link avoids a RefCounted cycle (leak at exit)
var combat:
	get: return _combat.get_ref()
var game
var list: Array = []                    # {kind, tower, pos (world), left, cd, t, nat, P, node, bug}
var icd: Dictionary = {}                # "tower|uid" -> sim time the op may run again
var pending_meteors: Dictionary = {}
var spawned: Dictionary = {}            # kind -> count (diagnostics / tests)


func _init(c) -> void:
	_combat = weakref(c)
	game = c.game


## Drop the rate-limited ops that are still cooling down for this tower; start the cooldown of the others.
func gate(ops: Array, ctx: Dictionary) -> Array:
	var out = null
	for i in ops.size():
		var o: Dictionary = ops[i]
		var p: Dictionary = o.params
		if p.get("mini", 0) and int(ctx.budget.left) <= 0 and (combat.Artifact.has(game,"E02") or combat.Artifact.has(game,"L03")):
			if out == null: out = ops.slice(0,i)
			continue
		var cd := float(p.get("off_carrier", 0.0))
		if cd <= 0.0 and p.get("mini", 0):
			cd = float(p.icd)
		if cd > 0.0:
			if out == null:
				out = ops.slice(0, i)
			var key := "%d|%s" % [int(ctx.tower), o.uid]
			if game.now + 1e-9 < float(icd.get(key, -1.0)):
				combat.count("icd.blocked_mini" if p.get("mini", 0) else "icd.blocked_off_carrier")
				continue
			icd[key] = game.now + cd
		if out != null:
			out.append(o)
	return ops if out == null else out


func active_units(tower: int) -> int:
	var n := int(pending_meteors.get(tower, 0))
	for m in list:
		if int(m.tower) == tower: n += 1 + m.get("children", []).size()
	return n

func can_spawn(tower: int) -> bool:
	if not combat.Artifact.has(game, "L03"): return true
	return active_units(tower) + combat.effects.summon_units() <= int(combat.Artifact.param(game, "L03", "active_units_per_tower"))

func spawn(o: Dictionary, target, pos: Vector2, ctx: Dictionary) -> void:
	if not can_spawn(int(ctx.tower)): return
	var units: int = combat.effects.summon_units()
	for i in units:
		_spawn_one(o, target, pos, ctx, i)

func _spawn_one(o: Dictionary, target, pos: Vector2, ctx: Dictionary, index: int) -> void:
	var P: Dictionary = o.params
	var kind: String = KINDS[o.family]
	spawned[kind] = int(spawned.get(kind, 0)) + 1
	var nat: Array = o.slots.get("attack", [])
	var tower := int(ctx.tower)
	var owner = combat.tower_owner(tower)
	var source_power: float = owner.power_mult() if owner != null else 1.0
	if combat.Artifact.has(game, "L03"):
		source_power = (float(ctx.power) if P.get("native_legion", false) else source_power) * combat.effects.summon_damage()
	var visual_scale: float = combat.effects.summon_scale() * (1.0 / SCALE if P.get("native_legion", false) else 1.0)
	var at: Vector3 = target.global_position if target != null and is_instance_valid(target) else Vector3(pos.x * 2.0, 0.0, pos.y * 2.0)
	at += Vector3(index * 0.16, 0, index * 0.12)
	if kind == "meteor":
		pending_meteors[tower] = int(pending_meteors.get(tower, 0)) + 1
		var lead := at
		if target != null and is_instance_valid(target):
			lead = game.path_point(target.s + target.base_speed * target.speed_factor(game.now) * float(P.delay) * 0.9)
		lead = game.cell_world(game.wb.world_to_cell(lead))
		game.vfx.meteor(lead, float(P.delay), func():
			pending_meteors[tower] = maxi(0, int(pending_meteors.get(tower, 0)) - 1)
			if not game.towers.has(owner) and owner != null: return
			var tp := Vector2(lead.x, lead.z) * 0.5
			combat.run_event(nat, combat.nearest(tp, {}, 0.45), tp, attack_ctx(tower, source_power))
		)
		return
	var m := {"power": source_power, "kind": kind, "tower": tower, "left": float(P.life), "cd": 0.4, "t": null, "nat": nat, "P": P, "bug": null, "op": o, "n": 0, "extra": 0, "children": [], "mark": null}
	if kind == "golem":
		m.pos = game.cell_world(game.summon_cell(at, false))
		m.node = game.vfx.summon("summons/golem.glb", m.pos, 1.0 * SCALE * visual_scale, tower)
		combat.golem_defense.start(m, P, o.slots.get("incoming", []))
	else:
		m.pos = game.cell_world(game.summon_cell(at))
		m.node = game.vfx.summon("summons/%s.glb" % kind, m.pos, 0.9 * SCALE * visual_scale, tower)
		if kind == "hive":
			m.bpos = m.pos + Vector3(0, 0.6, 0)
			m.bug = game.vfx.summon("summons/bug.glb", m.bpos, 0.8 * SCALE * visual_scale, tower)
	if index > 0:
		m.pos += Vector3(index * 0.16, 0, index * 0.12)
		m.node.position = m.pos
	m["pending_birth"] = combat.birth_pending(o, Vector2(m.pos.x, m.pos.z) * 0.5, combat.ctx_new(tower, 0, null, source_power))
	list.append(m)



## Leftover of a cooldown that ran out: the overshoot inside this step when it crossed zero
## now, or half a step when it had already been waiting (the trigger came somewhere inside
## the step). Attack rates then do not depend on the simulation step.
static func carry(t: float, dt: float) -> float:
	return t if t > -dt else -0.5 * dt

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
					m.cd = float(P.period) / _speed(int(m.tower)) + carry(m.cd, dt)
					var near: Array = combat.alive().filter(func(e): return (e.tile_pos() - mp).length() <= float(P.reach) and game.cell_visible(e.cell()))
					near.sort_custom(func(a, b): return (a.tile_pos() - mp).length() < (b.tile_pos() - mp).length())
					if not P.get("picked", 0):
						var original = combat.nearest(mp, {}, float(P.reach))
						near = [original] if original != null and game.cell_visible(original.cell()) else []
					if not near.is_empty():
						game.vfx.eruption(m.pos)
						var shared: Dictionary = attack_ctx(m.tower, float(m.power))
						var count: int = int(P.get("blobs", 1)) if P.get("picked", 0) else 1
						for i in count:
							if combat.intent_measure: combat.count("intent.lava_blobs")
							var target = near[i % near.size()]
							var tid: int = target.get_instance_id()
							var ops: Array = m.nat + (m.op.slots.get("extra_blobs", []) if i > 0 else [])
							game.vfx.lava_blob(m.pos + Vector3(0, 0.6, 0), target, float(P.flight), func():
								var tt = instance_from_id(tid)
								if tt != null and tt.alive and not tt.leaked:
									combat.run_event(ops, tt, tt.tile_pos(), shared)
							)

			"golem":
				if not combat.golem_defense.step(m, dt, int(m.tower), float(m.power)):
					_remove(m)
					continue
				_melee(m, m.pos, 4.0, 0.5, float(P.attack_s), dt)
				m.node.position = m.pos
			"hive":
				if P.get("picked", 0) and float(P.get("focus", 0)) > 0:
					var mark = m.mark
					if mark == null or not is_instance_valid(mark) or not mark.alive or mark.leaked:
						mark = combat.nearest(mp, {}, 2.5)
						m.mark = mark
						if mark != null:
							game.vfx.focus(mark)
							combat.run_event(m.op.slots.get("mark", []), mark, mark.tile_pos(), attack_ctx(m.tower, float(m.power)))
				for bug in [m] + m.children.duplicate():
					if bug != m:
						bug.cd -= dt
					if m.mark != null and is_instance_valid(m.mark) and m.mark.alive and not m.mark.leaked:
						bug.t = m.mark
					_melee(bug, bug.bpos, 2.5, 0.3, float(P.bite_s), dt)
					bug.bug.position = bug.bpos + Vector3(0, sin(game.now * 14.0) * 0.05, 0)



## Walk (golem) or fly (beetle) to the nearest enemy and hit it in reach (tiles); positions are world units.
func _melee(m: Dictionary, p: Vector3, within: float, reach: float, every: float, dt: float) -> void:
	var t = m.t
	if t == null or not is_instance_valid(t) or not t.alive or t.leaked:
		t = combat.nearest(Vector2(p.x, p.z) * 0.5, {}, within)
		m.t = t
	if t == null:
		return
	var tp: Vector3 = t.global_position
	var d := Vector3(tp.x - p.x, 0, tp.z - p.z)
	var reach_w := reach * 2.0
	if d.length() > reach_w * 0.6:
		p += d.normalized() * minf(d.length() - reach_w * 0.5, float(m.P.speed) * 2.0 * dt)
	if m.kind == "golem":
		m.pos = p
		if d.length() > 0.05:
			m.node.rotation.y = atan2(-d.z, d.x)
	else:
		m.bpos = p
	if d.length() <= reach_w and m.cd <= 0.0:
		m.cd = every / _speed(int(m.tower)) + carry(m.cd, dt)
		game.vfx.punch(m.node if m.kind == "golem" else m.bug)
		combat.first_contact(m, t, combat.ctx_new(m.tower, 0, null, float(m.power)))
		var ctx: Dictionary = attack_ctx(m.tower, float(m.power))
		var was_alive: bool = t.alive
		m.n += 1
		if m.kind == "golem" and m.P.get("picked", 0) and float(m.P.get("slam_r", 0)) > 0 and int(m.P.get("slam_every", 0)) > 0 and m.n % int(m.P.slam_every) == 0:
			var native: Array = m.nat.filter(func(o): return o.family == "Damage" and o.depth == m.op.depth)
			var gp: Vector2 = Vector2(m.pos.x, m.pos.z) * 0.5
			game.vfx.area(m.pos, float(m.P.slam_r), "physical")
			for enemy in combat.alive():
				if (enemy.tile_pos() - gp).length() <= float(m.P.slam_r):
					combat.run_event(native + m.op.slots.get("slam", []), enemy, enemy.tile_pos(), ctx)
		else:
			combat.run_event(m.nat, t, t.tile_pos(), ctx)
		if m.kind == "hive" and m.P.get("picked", 0) and float(m.P.get("brood", 0)) > 0 and was_alive and not t.alive:
			var hive: Dictionary = m.get("hive", m)
			if int(hive.extra) < int(game.spec.budgets.extra_beetles_from_brood):
				hive.extra += 1
				var child: Dictionary = {"power": m.power, "kind": "hive", "tower": m.tower, "cd": 0.0, "t": null,
					"nat": m.nat, "P": m.P, "op": m.op, "n": 0, "node": hive.node, "pos": hive.pos,
					"bpos": p, "hive": hive}
				child["bug"] = game.vfx.summon("summons/bug.glb", p, 0.8 * SCALE, m.tower)
				child["pending_birth"] = combat.birth_pending(m.op, Vector2(p.x, p.z) * 0.5, ctx)
				hive.children.append(child)



func _remove(m: Dictionary) -> void:
	if m.kind == "golem":
		combat.golem_defense.ended(m)
	m["alive"] = false
	m["pending_birth"] = []
	game.vfx.unsummon(m.node)
	if m.bug != null:
		game.vfx.unsummon(m.bug)
	for child in m.get("children", []):
		child["pending_birth"] = []
		child.erase("hive")
		game.vfx.unsummon(child.bug)
	m.get("children", []).clear()
	list.erase(m)


## A tower's mini summons leave with its rune (rune change, sell, unsocket).
func clear_owner(tower: int) -> void:
	for m in list.duplicate():
		if m.tower == tower:
			_remove(m)


func clear() -> void:
	for m in list.duplicate():
		_remove(m)
	icd.clear()
	pending_meteors.clear()


func _speed(tower: int) -> float:
	var owner = combat.tower_owner(tower)
	return owner.attack_speed() if owner != null else 1.0


func attack_ctx(tower: int, power: float) -> Dictionary:
	var ctx: Dictionary = combat.ctx_new(tower, 0, null, power)
	ctx["mini_attack"] = true
	ctx["artifact_status_mult"] = combat.effects.summon_damage()
	combat.count("mini_payload.attack")
	return ctx
