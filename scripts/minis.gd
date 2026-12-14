extends RefCounted
## Grafted units (twin of sim.World.spawn_mini / update_minis). Rune Kit vNext (2026-11-09): a grafted summon op
## (params.mini) spawns a REAL unit on every host event - full lifetime, every blob/beetle/slam it was given - with no
## node cooldown and no count cap. Its attacks run slots.attack (the donor's own attack in the host element plus the
## donor's subtree) as fresh events owned by the tower. Power per contact is the compiler's pressure multiplier.
## Visual LOD: cap full nodes, then use the VFX crowd. Beyond both tiers units keep fighting without a model.

const RoadRoute := preload("res://scripts/world/road_route.gd")
const SummonRuntime := preload("res://scripts/summon_runtime.gd")
const CombatGeometry := preload("res://scripts/combat_geometry.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")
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
var visual_lod := 0                     # units simulated without a model (both visual tiers occupied)
var _full_visuals := 0                   # includes hive bodies, beetles and helpers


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
			# User decision 30 Nov (Claude's recommendation): every attacking body counts — the hive, its swarm beetles
			# and hatched offspring alike, as in rules/python/sim.py. A hive of 3 beetles is 4 units, not 1.
			n += 1 + m.get("children", []).size()
	return n

## Artifact L03 (Legion) keeps its own unit quota; it is an artifact rule, not a rune cap.
func can_spawn(tower: int, bodies: int = -1) -> bool:
	if not combat.Artifact.has(game, "L03"): return true
	return active_units(tower) + (combat.effects.summon_units() if bodies < 0 else bodies) <= int(combat.Artifact.param(game, "L03", "active_units_per_tower"))

func spawn_bodies(o: Dictionary) -> int:
	if str(o.get("family", "")) != "SummonHive":
		return 1
	var bm = game.get("mods") if game != null else null
	if bm != null and bm.has_entry("v3_hive_giant_beetle", {"rune": "hive"}):
		return maxi(1, int(bm.entry_params("v3_hive_giant_beetle", {"rune": "hive"}).get("count", 1)))
	return maxi(1, int(o.params.get("beetles", 1)) + V3Artifacts.hive_beetle_bonus(game))


func spawn(o: Dictionary, target, pos: Vector2, ctx: Dictionary) -> bool:
	if not can_spawn(int(ctx.tower), combat.effects.summon_units() * spawn_bodies(o)):
		combat.count("mini.blocked_quota")
		return false
	var units: int = combat.effects.summon_units()
	for i in units:
		_spawn_one(o, target, pos, ctx, i)
	return true

func _node(m: Dictionary, rel: String, at: Vector3, sc: float, beetle := false) -> Node3D:
	if _full_visuals < UNIT_VISUAL_BUDGET:
		_full_visuals += 1
		return game.vfx.summon(rel, at, sc, int(m.tower), str(m.element))
	var id: int = game.vfx.crowd_add(rel, at, sc, 0.0, str(m.element))
	m["bug_crowd" if beetle else "crowd"] = id
	# A crowd body has no model node, but uses the exact same approved health display.
	if not beetle and m.kind in ["golem", "hive"]:
		var anchor: Node3D = Node3D.new()
		anchor.name = "SummonHealthAnchor"
		game.vfx.add_child(anchor)
		anchor.position = at
		anchor.scale = game.vfx._summon_scale(rel, sc)
		m["health_node"] = anchor
	if id < 0:
		visual_lod += 1
		combat.count("unit.visual_lod")
	return null


func _move_visual(node: Node3D, id: int, pos: Vector3, yaw := 0.0) -> void:
	if node != null:
		node.position = pos
	elif id >= 0:
		game.vfx.crowd_move(id, pos, yaw)


func _remove_visual(node: Node3D, id: int) -> void:
	if node != null:
		_full_visuals -= 1
		game.vfx.unsummon(node)
	elif id >= 0:
		game.vfx.crowd_remove(id)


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
		var aim = V3Artifacts.meteor_target(combat, target, Vector2(at.x, at.z) * 0.5)
		if aim != null and is_instance_valid(aim):
			lead = RoadRoute.actor_point(game, aim, aim.s + aim.base_speed * aim.speed_factor(game.now) * float(P.get("delay", 0.8)) * 0.9)
		lead = game.cell_world(game.wb.world_to_cell(lead))
		var call := {"element": element, "tower": tower, "power": source_power, "lineage": lineage,
			"non_decompressive": ctx.get("non_decompressive", false)}
		var radius: float = SummonRuntime.METEOR_VICTIM_RADIUS * combat.area_radius_factor("meteor", "MeteorFall")
		game.vfx.meteor(lead, float(P.get("delay", 0.8)), Callable(), element, radius, tower)   # L4: view only
		combat.schedule(float(P.get("delay", 0.8)), func():
			if int(owner_epochs.get(tower, 0)) != epoch: return
			pending_meteors[tower] = maxi(0, int(pending_meteors.get(tower, 0)) - 1)
			var tp := Vector2(lead.x, lead.z) * 0.5
			var impact_ctx := attack_ctx(call)
			combat.run_event(nat, combat.nearest(tp, {}, radius), tp, impact_ctx)
			V3Artifacts.on_meteor_impact(combat, tp, nat, impact_ctx, tower)
		)
		return
	var m := {"element": element, "power": source_power, "epoch": epoch, "kind": kind, "tower": tower, "left": float(P.get("life", 6.0)), "cd": 0.4,
		"t": null, "nat": nat, "P": P, "bug": null, "op": o, "n": 0, "extra": 0, "children": [], "mark": null,
		"born": game.now, "lineage": lineage, "node": null, "non_decompressive": ctx.get("non_decompressive", false)}
	if kind == "golem":
		m.pos = game.cell_world(game.summon_cell(at, false))
		m.node = _node(m, "summons/golem.glb", m.pos, 1.0 * SCALE * visual_scale)
		combat.golem_defense.start(m, P, o.slots.get("incoming", []), o.slots.get("intercept", []))
	else:
		m.pos = game.cell_world(game.summon_cell(at))
		m.node = _node(m, "summons/%s.glb" % kind, m.pos, 0.9 * SCALE * visual_scale)
		if kind == "hive":
			var bm_h = game.get("mods") if game != null else null
			var giant: bool = bm_h != null and bool(bm_h.has_entry("v3_hive_giant_beetle", {"rune": "hive"}))
			var giant_p: Dictionary = bm_h.entry_params("v3_hive_giant_beetle", {"rune": "hive"}) if giant else {}
			if giant:
				m["max_hp"] = float(game.spec.summon_decay.hive_hp) * float(giant_p.get("hp_mult", 4.0))
			SummonRuntime.start_decay(m, game.spec, float(P.life))
			game.vfx.summon_health(m.get("health_node", m.node), 1.0, false)
			combat.ability_sound(o, null, Vector2(m.pos.x, m.pos.z) * 0.5, ctx, "command")
			m.bpos = m.pos + Vector3(0, 0.6, 0)
			# HIVE_KEY giant beetle looks giant (×4 HP/damage; effect audit 11 Dec 2026: it spawned at normal size)
			m["giant"] = giant
			m["beetle_scale"] = 0.8 * SCALE * visual_scale * (float(giant_p.get("scale", 1.6)) if giant else 1.0)
			m.bug = _node(m, "summons/bug.glb", m.bpos, m.beetle_scale, true)
			# a grafted hive brings its whole swarm: one more beetle per extra count
			var total_b := maxi(1, int(giant_p.get("count", 1))) if giant else int(P.get("beetles", 1)) + V3Artifacts.hive_beetle_bonus(game)
			for b in maxi(0, total_b - 1):
				_add_beetle(m, m.bpos + Vector3(0.1 * (b + 1), 0, 0), false)
	if index > 0:
		m.pos += Vector3(index * 0.16, 0, index * 0.12)
		_move_visual(m.node, m.get("crowd", -1), m.pos)
	m["pending_birth"] = combat.birth_pending(o, Vector2(m.pos.x, m.pos.z) * 0.5, combat.ctx_new(tower, 0, null, source_power, element))
	list.append(m)


## Hive Reproduction as a graft (OnKill): a short-lived helper beetle in the host element at the kill position.
## Its own kills never reproduce again (the helper carries the OnKill node in its lineage).
func spawn_helper(o: Dictionary, pos: Vector2, ctx: Dictionary) -> void:
	if not can_spawn(int(ctx.tower), 1):
		combat.count("mini.blocked_quota")
		return
	var P: Dictionary = o.params
	var tower := int(ctx.tower)
	spawned["helper"] = int(spawned.get("helper", 0)) + 1
	combat.count("unit.spawn.helper")
	var at: Vector3 = game.cell_world(game.summon_cell(Vector3(pos.x * 2.0, 0.0, pos.y * 2.0)))
	var lineage: Dictionary = ctx.get("lineage", {}).duplicate()
	var m := {"element": combat.visual_element(o, ctx), "power": float(ctx.power), "epoch": int(owner_epochs.get(tower, 0)), "kind": "helper", "tower": tower,
		"left": float(P.get("life", 4.0)), "cd": 0.0, "t": null, "nat": o.slots.get("attack", []), "P": P, "bug": null,
		"op": o, "n": 0, "extra": 0, "children": [], "mark": null, "born": game.now, "lineage": lineage, "node": null,
		"pos": at, "bpos": at + Vector3(0, 0.6, 0), "non_decompressive": ctx.get("non_decompressive", false)}
	m.bug = _node(m, "summons/bug.glb", m.bpos, 0.7 * SCALE * combat.effects.summon_scale(), true)
	list.append(m)


func _add_beetle(hive: Dictionary, p: Vector3, offspring: bool) -> void:
	var child: Dictionary = {"element": hive.get("element", "physical"), "power": hive.power, "kind": "hive", "tower": hive.tower, "cd": 0.0, "t": null,
		"nat": hive.nat, "P": hive.P, "op": hive.op, "n": 0, "node": hive.node, "pos": hive.pos,
		"bpos": p, "hive": hive, "offspring": offspring, "lineage": hive.lineage, "non_decompressive": hive.get("non_decompressive", false)}
	child["bug"] = _node(child, "summons/bug.glb", p, float(hive.beetle_scale), true)
	child["pending_birth"] = combat.birth_pending(hive.op, Vector2(p.x, p.z) * 0.5, combat.ctx_new(int(hive.tower), 0, null, float(hive.power), str(child.element)))
	hive.children.append(child)


static func carry(t: float, dt: float) -> float:
	return SummonRuntime.carry(t, dt)

static func ramp_mult(P: Dictionary, age: float) -> float:
	return SummonRuntime.ramp_mult(P, age)

func volcano_params() -> Dictionary:
	var mods = game.get("mods")
	return mods.entry_params("v3_volcano_permanent", {"rune": "volcano"}) if mods != null else {}


func step(dt: float) -> void:
	if list.is_empty():
		return
	for m in list.duplicate():
		var alive: bool
		if m.kind == "golem":
			alive = combat.golem_defense.decay(m, dt)
		elif m.kind == "hive":
			alive = SummonRuntime.decay(m, dt)
			game.vfx.summon_health(m.get("health_node", m.node), float(m.hp) / float(m.max_hp), false)
		else:
			if m.kind != "volcano" or volcano_params().is_empty():
				m.left -= dt
			alive = m.left > 0.0
		m.cd -= dt
		if not alive:
			_remove(m)
			continue
		var P: Dictionary = m.P
		var mp := Vector2(m.pos.x, m.pos.z) * 0.5
		match m.kind:
			"volcano":
				if m.cd <= 0.0:
					var interval: float = float(P.period) * float(volcano_params().get("period_mult", 1.0)) / _speed(int(m.tower)) / ramp_mult(P, game.now - float(m.born)) * combat.aura_interval(int(m.tower), m.pos)
					m.cd = interval + carry(m.cd, dt)
					var reach_sq := float(P.reach) * float(P.reach)
					var near: Array = []
					for e in combat.game.enemies:
						if e.alive and not e.leaked and e.tile_pos().distance_squared_to(mp) <= reach_sq and game.cell_visible(e.cell()):
							near.append(e)
					near = CombatGeometry.focus_prioritize(near, mp)
					if not near.is_empty():
						var visible_summon: bool = m.node != null or int(m.get("crowd", -1)) >= 0
						if visible_summon: game.vfx.eruption(m.pos, str(m.get("element", "lava")))
						var shared: Dictionary = attack_ctx(m)
						var bm_mv = game.get("mods") if game != null else null
						var count: int = maxi(1, int(P.get("blobs", 1))) + (int(bm_mv.flat("v3_volcano_extra_splash", {"rune": "volcano"})) if bm_mv != null and bm_mv.any("v3_volcano_extra_splash") else 0)
						if count > 1:
							combat.ability_sound(m.op, near[0], mp, shared, "extra_blobs")
						if ramp_mult(P, game.now - float(m.born)) > 1.0:
							combat.ability_sound(m.op, near[0], mp, shared, "ramp")
						for i in count:
							if combat.intent_measure: combat.count("intent.lava_blobs")
							combat.count("unit.volcano.blob")
							var target = near[i % near.size()]
							var tid: int = target.get_instance_id()
							var ops: Array = m.nat + (m.op.slots.get("extra_blobs", []) if i > 0 else [])
							var epoch := int(m.epoch)
							var tw := int(m.tower)
							if visible_summon:
								game.vfx.lava_blob(m.pos + Vector3(0, 0.6, 0), target, float(P.flight), Callable(), str(m.get("element", "lava")), tw)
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
				_move_visual(m.node, m.get("crowd", -1), m.pos, m.get("crowd_yaw", 0.0))
			"hive", "helper":
				var bm_mh = game.get("mods") if game != null else null
				var force_focus: bool = m.kind == "hive" and bm_mh != null and bool(bm_mh.has_entry("v3_hive_swarm_focus", {"rune": "hive"}))
				if m.kind == "hive" and (float(P.get("focus", 0)) > 0 or force_focus):
					var mark = m.mark
					if mark == null or not is_instance_valid(mark) or not mark.alive or mark.leaked:
						mark = combat.nearest(mp, {}, 2.5, "focus")
						m.mark = mark
						if mark != null:
							game.vfx.focus(mark)
							combat.ability_sound(m.op, mark, mark.tile_pos(), {"tower": m.tower}, "mark")
							combat.run_event(m.op.slots.get("mark", []), mark, mark.tile_pos(), attack_ctx(m))
				var mother := float(P.get("mother", 0.0))
				var every := float(P.get("bite_s", 1.0)) * (mother if mother > 0.0 else 1.0)
				var has_mark: bool = m.mark != null and is_instance_valid(m.mark) and m.mark.alive and not m.mark.leaked
				if has_mark:
					m.t = m.mark
				_melee(m, m.bpos, 2.5, 0.3, every, dt)
				var bob := Vector3(0, sin(game.now * 14.0) * 0.05, 0)
				_move_visual(m.bug, m.get("bug_crowd", -1), m.bpos + bob)
				var children: Array = m.get("children", [])
				if not children.is_empty():
					for bug in children.duplicate():
						bug.cd -= dt
						if has_mark:
							bug.t = m.mark
						_melee(bug, bug.bpos, 2.5, 0.3, every, dt)
						_move_visual(bug.bug, bug.get("bug_crowd", -1), bug.bpos + bob)
		if m.has("health_node"):
			m.health_node.position = m.pos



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
		var step_w := minf(d.length() - reach_w * 0.5, float(m.P.get("speed", 2.0)) * 2.0 * dt)
		p += d.normalized() * step_w
		if m.kind == "golem":
			var acc := float(m.get("v3_walk_acc", 0.0)) + step_w * 0.5
			if acc >= 1.0:
				var whole := floori(acc)
				m["v3_walk_acc"] = acc - float(whole)
				V3Artifacts.on_golem_step(combat, m, Vector2(p.x, p.z) * 0.5, int(m.tower), whole)
			else:
				m["v3_walk_acc"] = acc
	if m.kind == "golem":
		m.pos = p
		if d.length() > 0.05:
			if m.node != null:
				m.node.rotation.y = atan2(-d.z, d.x)
			elif int(m.get("crowd", -1)) >= 0:
				m["crowd_yaw"] = VoxelSnap.quarter(atan2(-d.z, d.x))
	else:
		m.bpos = p
	if d.length() <= reach_w and m.cd <= 0.0:
		m.cd = every / _speed(int(m.tower)) * combat.aura_interval(int(m.tower), p) + carry(m.cd, dt)
		_strike(m, t)


## One attack of a unit on `t` (also used by Swarm Relay to grant an immediate extra attack).
func _strike(m: Dictionary, t, relay_ctx: Dictionary = {}) -> void:
	var home: Dictionary = m.get("hive", m)
	var golem: bool = m.kind == "golem"
	var node: Node3D = m.node if golem else m.bug
	if node != null:
		game.vfx.punch(node)
	elif int(m.get("crowd" if golem else "bug_crowd", -1)) >= 0:
		game.vfx.punch_at(m.pos if golem else m.bpos, m.get("crowd_yaw", 0.0))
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
		var origin: Vector2 = SummonRuntime.unit_tile_pos(m) if m.kind == "golem" or not relay_ctx.is_empty() else t.tile_pos()
		combat.run_event(m.nat, t, origin, ctx)
	if m.kind == "golem" and float(P.get("intercept", 0)) > 0 and t.alive:
		hold(t, float(P.intercept), int(m.tower), str(m.op.get("uid", "")), m.op, m, float(ctx.power))
	# Swarm Relay: a beetle's first hit lets another beetle of the same hive strike at once.
	if m.kind == "hive" and float(P.get("relay", 0)) > 0 and int(m.n) == 1 and t.alive:
		if not home.get("children", []).is_empty():
			combat.count("unit.hive.relay")
			combat.ability_sound(home.op, t, t.tile_pos(), ctx, "relay")
			var extra := attack_ctx(home)
			if not relay_ctx.is_empty():
				extra = _relay_context(relay_ctx, extra, t)
			var origin: Vector2 = SummonRuntime.unit_tile_pos(m) if not relay_ctx.is_empty() else t.tile_pos()
			combat.run_event(m.nat, t, origin, extra)
	# Reproduction: a kill grows the swarm by one beetle; offspring never reproduce again (lineage, T11).
	if (m.kind == "hive") and float(P.get("brood", 0)) > 0 and was_alive and not t.alive and not home.get("giant", false) and not m.get("offspring", false) and can_spawn(int(m.tower), 1):
		home.extra = int(home.get("extra", 0)) + 1
		combat.count("unit.hive.reproduce")
		combat.ability_sound(home.op, t, t.tile_pos(), ctx, "birth")
		_add_beetle(home, m.bpos, true)


## Golem Intercept: the touched enemy is held (control-resisted) and slowed for a moment.
func hold(t, dur: float, tower := -1, uid := "", source := {}, state := {}, power := 1.0) -> void:
	var d: float = combat.stun_dur(t, dur, source)
	if d > 0.0:
		t.stun_until = maxf(t.stun_until, game.now + d)
		t.st["slow|intercept"] = {"op": {"uid": "intercept", "params": {"status": "slow"}}, "pct": 0.3, "left": 1.0}
		combat.ability_sound(source, t, t.tile_pos(), {"tower": tower}, "intercept")
		combat.count("unit.golem.intercept")
		combat.count("stun.intercept")
		combat.ledger.cc(tower, "stun", d, uid)            # VN3 audit C4: the golem's hold is the tower's control
		combat.ledger.cc(tower, "slow", 1.0, uid)
		if not state.is_empty():
			combat.golem_defense.react(state, t, tower, power, source.get("slots", {}).get("intercept", []))


## Quake Step: from each slam a shock wave walks one tile toward the target (damage + brief stun).
func quake(gp: Vector2, t, length: float, native: Array, ctx: Dictionary, uid := "") -> void:
	var dir: Vector2 = (t.tile_pos() - gp).normalized() if t != null and (t.tile_pos() - gp).length() > 0.01 else Vector2(1, 0)
	var to := gp + dir * length
	game.vfx.area(Vector3(to.x * 2.0, 0.05, to.y * 2.0), 0.4, str(ctx.get("element", "physical")))
	combat.count("unit.golem.quake")
	var quake_uid := uid if uid != "" else str(ctx.get("intent_uid", ""))
	for enemy in combat.alive():
		if combat._seg_dist(enemy.tile_pos(), gp, to) <= 0.4:
			var hit: Dictionary = combat.child_ctx(ctx, int(ctx.gen), float(ctx.power))
			var contact_uid: String = combat.next_hit_uid("quake", int(enemy.eid))
			hit["hit_uid"] = contact_uid
			hit["valid_hit_uid"] = contact_uid
			combat.run_event(native, enemy, gp, hit)
			if enemy.alive:
				var qd: float = combat.stun_dur(enemy, 0.3, {}, hit)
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
		return {"native_owner": owner, "unit": unit}
	return unit


func relay_attack(m: Dictionary, target, relay_ctx: Dictionary) -> void:
	if m.has("native_owner"):
		var owner = m.native_owner
		var unit: Dictionary = m.get("unit", owner.entity if owner.entity != null else {})
		if not SummonRuntime.unit_live(unit):
			return
		var ctx := _relay_context(relay_ctx, owner.root_ctx(), target)
		var origin := SummonRuntime.unit_tile_pos(unit)
		var attack_ops: Array = owner.hit_ops.duplicate()
		for op in owner.summon.slots.get("attack", []):
			if not attack_ops.any(func(existing): return str(existing.get("uid", "")) == str(op.get("uid", ""))):
				attack_ops.append(op)
		combat.run_event(attack_ops, target, origin, ctx)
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
	if m.has("health_node"):
		m.health_node.free()
		m.erase("health_node")
	_remove_visual(m.node, m.get("crowd", -1))
	_remove_visual(m.bug, m.get("bug_crowd", -1))
	for child in m.get("children", []):
		child["alive"] = false
		child["pending_birth"] = []
		child.erase("hive")
		_remove_visual(child.bug, child.get("bug_crowd", -1))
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
	ctx["non_decompressive"] = m.get("non_decompressive", false)
	ctx["lineage"] = m.get("lineage", {})
	ctx["artifact_status_mult"] = combat.effects.summon_damage()
	combat.count("mini_payload.attack")
	return ctx
