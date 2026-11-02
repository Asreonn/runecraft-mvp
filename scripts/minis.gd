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


func spawn(o: Dictionary, target, pos: Vector2, ctx: Dictionary) -> void:
	var P: Dictionary = o.params
	var kind: String = KINDS[o.family]
	spawned[kind] = int(spawned.get(kind, 0)) + 1
	var nat: Array = o.slots.get("attack", [])
	var tower := int(ctx.tower)
	var owner = combat.tower_owner(tower)
	var source_power: float = owner.power_mult() if owner != null else 1.0
	var at: Vector3 = target.global_position if target != null and is_instance_valid(target) else Vector3(pos.x * 2.0, 0.0, pos.y * 2.0)
	if kind == "meteor":
		var lead := at
		if target != null and is_instance_valid(target):
			lead = game.path_point(target.s + target.base_speed * target.speed_factor(game.now) * float(P.delay) * 0.9)
		lead = game.cell_world(game.wb.world_to_cell(lead))
		game.vfx.meteor(lead, float(P.delay), func():
			var tp := Vector2(lead.x, lead.z) * 0.5
			combat.run_event(nat, combat.nearest(tp, {}, 0.45), tp, attack_ctx(tower, source_power))
		)
		return
	var m := {"power": source_power, "kind": kind, "tower": tower, "left": float(P.life), "cd": 0.4, "t": null, "nat": nat, "P": P, "bug": null}
	if kind == "golem":
		m.pos = game.cell_world(game.summon_cell(at, false))
		m.node = game.vfx.summon("summons/golem.glb", m.pos, 1.0 * SCALE, tower)
	else:
		m.pos = game.cell_world(game.summon_cell(at))
		m.node = game.vfx.summon("summons/%s.glb" % kind, m.pos, 0.9 * SCALE, tower)
		if kind == "hive":
			m.bpos = m.pos + Vector3(0, 0.6, 0)
			m.bug = game.vfx.summon("summons/bug.glb", m.bpos, 0.8 * SCALE, tower)
	m["pending_birth"] = combat.birth_pending(o, Vector2(m.pos.x, m.pos.z) * 0.5, combat.ctx_new(tower, 0, null, source_power))
	list.append(m)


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
					m.cd = float(P.period) / _speed(int(m.tower))
					var t = combat.nearest(mp, {}, float(P.reach))
					if t != null and game.cell_visible(t.cell()):
						var tid: int = t.get_instance_id()
						var nat: Array = m.nat
						var tower: int = m.tower
						var power: float = m.power
						game.vfx.eruption(m.pos)
						game.vfx.lava_blob(m.pos + Vector3(0, 0.6, 0), t, float(P.flight), func():
							var tt = instance_from_id(tid)
							if tt != null and tt.alive and not tt.leaked:
								combat.run_event(nat, tt, tt.tile_pos(), attack_ctx(tower, power))
						)
			"golem":
				_melee(m, m.pos, 4.0, 0.5, float(P.attack_s), dt)
				m.node.position = m.pos
			"hive":
				_melee(m, m.bpos, 2.5, 0.3, float(P.bite_s), dt)
				m.bug.position = m.bpos + Vector3(0, sin(game.now * 14.0) * 0.05, 0)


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
		m.cd = every / _speed(int(m.tower))
		game.vfx.punch(m.node if m.kind == "golem" else m.bug)
		combat.first_contact(m, t, combat.ctx_new(m.tower, 0, null, float(m.power)))
		combat.run_event(m.nat, t, t.tile_pos(), attack_ctx(m.tower, float(m.power)))


func _remove(m: Dictionary) -> void:
	m["alive"] = false
	m["pending_birth"] = []
	game.vfx.unsummon(m.node)
	if m.bug != null:
		game.vfx.unsummon(m.bug)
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


func _speed(tower: int) -> float:
	var owner = combat.tower_owner(tower)
	return owner.attack_speed() if owner != null else 1.0


func attack_ctx(tower: int, power: float) -> Dictionary:
	var ctx: Dictionary = combat.ctx_new(tower, 0, null, power)
	ctx["mini_attack"] = true
	combat.count("mini_payload.attack")
	return ctx
