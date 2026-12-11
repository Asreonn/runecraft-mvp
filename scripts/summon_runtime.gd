extends RefCounted
## Stateless summon & meteor runtime helpers unifying scripts/tower.gd and scripts/minis.gd (R-4).
## Zero member variables, zero preload cycles, zero rune-pair branches.

const RoadRoute := preload("res://scripts/world/road_route.gd")
const METEOR_VICTIM_RADIUS := 0.45


## Durability is one HP pool: passive wear bypasses incoming-damage reductions and reactions.
static func decay_seconds(spec: Dictionary, life: float) -> float:
	return life * float(spec.summon_decay.stretch)


static func start_decay(state: Dictionary, spec: Dictionary, life: float) -> void:
	state.erase("left")
	state["max_hp"] = float(state.get("max_hp", spec.summon_decay.hive_hp))
	state["hp"] = state.max_hp
	state["decay_per_s"] = float(state.max_hp) / decay_seconds(spec, life)
	state["alive"] = true


static func decay(state: Dictionary, dt: float) -> bool:
	state.hp = maxf(0.0, float(state.hp) - float(state.decay_per_s) * dt)
	# Snap only floating-point residue at the zero boundary, never a gameplay timer.
	if float(state.hp) <= float(state.max_hp) * 1e-10:
		state.hp = 0.0
		state.alive = false
	return bool(state.alive)


## Leftover of a cooldown that ran out: the overshoot inside this step when it crossed zero
## now, or half a step when it had already been waiting. Attack rates stay independent of dt.
static func carry(t: float, dt: float) -> float:
	return t if t > -dt else -0.5 * dt


## Volcano ramp (Heating Crater): +ramp attack rate per `ramp_every` seconds alive.
static func ramp_mult(P: Dictionary, age: float) -> float:
	var r := float(P.get("ramp", 0.0))
	if r <= 0.0:
		return 1.0
	return 1.0 + r * floor(age / maxf(0.1, float(P.get("ramp_every", 2.0))))


## Predict a moving target's tile position ahead by `delay * 0.9` seconds for meteor landings.
static func meteor_lead_tile(game, target, fallback_pos: Vector2, delay: float) -> Vector2:
	if target == null or not is_instance_valid(target) or not target.alive:
		return fallback_pos
	var base: Vector2 = target.tile_pos()
	var ahead: float = target.base_speed * target.speed_factor(game.now) * delay * 0.9
	if ahead > 0.0:
		var now_p: Vector3 = RoadRoute.actor_point(game, target, target.s)
		var lead_p: Vector3 = RoadRoute.actor_point(game, target, target.s + ahead)
		base += Vector2(lead_p.x - now_p.x, lead_p.z - now_p.z) * 0.5
	return base


static func unit_live(unit: Dictionary) -> bool:
	return not unit.is_empty() and unit.get("alive", true) and float(unit.get("left", INF)) > 0.0


static func unit_tile_pos(unit: Dictionary) -> Vector2:
	var world_pos: Vector3 = unit.get("bpos", unit.pos)
	return Vector2(world_pos.x, world_pos.z) * 0.5


static func owner_units(cb, tower: int) -> Array:
	var units: Array = []
	for mini in cb.minis.list:
		if int(mini.tower) == tower and unit_live(mini):
			units.append(mini)
			units.append_array(mini.get("children", []).filter(unit_live))
	var owner = cb.tower_owner(tower)
	if owner != null and owner.entity != null and unit_live(owner.entity):
		units.append(owner.entity)
		units.append_array(owner.beetles.filter(unit_live))
	return units


static func ally_unit(cb, tower: int, pos: Vector2, within: float) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := within
	for unit in owner_units(cb, tower):
		var distance := unit_tile_pos(unit).distance_to(pos)
		if distance <= best_distance and (best.is_empty() or distance < best_distance):
			best = unit
			best_distance = distance
	return best


static func refresh_ward(ward: Dictionary, pct: float, until: float, now: float, reactions: Array = []) -> Dictionary:
	var previous_until := float(ward.get("until", -INF))
	var previous_pct := float(ward.get("pct", 0.0)) if now < previous_until else 0.0
	return {"pct": maxf(previous_pct, pct), "until": maxf(previous_until, until), "reactions": reactions}


## K-V4-08: Guard all nearby live summons owned by the tower.
static func guard_all_allies(cb, tower: int, pos: Vector2, within: float, pct: float, dur: float, reactions: Array = []) -> bool:
	var any := false
	var now: float = cb.game.now
	for unit in owner_units(cb, tower):
		if unit_tile_pos(unit).distance_to(pos) <= within:
			unit["guard"] = refresh_ward(unit.get("guard", {}), pct, now + dur, now, reactions)
			any = true
	return any


## A native or grafted Ground Slam replaces every authored Nth punch.
static func ground_slam(cb, unit: Dictionary, summon: Dictionary, attack: Array, target, ctx: Dictionary) -> bool:
	var params: Dictionary = summon.params
	var every := int(params.get("slam_every", 0))
	var radius := float(params.get("slam_r", 0.0))
	if every <= 0 or radius <= 0.0 or int(unit.n) % every != 0:
		return false
	var pos := unit_tile_pos(unit)
	var stagger := float(params.get("slam_stagger_dur", 0.0))
	var grounded_only := bool(params.get("slam_grounded_only", false))
	var damage := attack.filter(func(o): return o.family == "Damage" and int(o.depth) == int(summon.depth))
	var ops: Array = damage + summon.slots.get("slam", [])
	cb.game.vfx.area(unit.pos, radius, str(damage[0].params.get("element", "physical")) if not damage.is_empty() else str(ctx.get("element", "physical")), int(summon.get("grade", 1)))
	cb.count("unit.golem.slam")
	cb.ability_sound(summon, target, pos, ctx, "slam")
	for enemy in cb.alive():
		if not enemy.alive or enemy.leaked or (grounded_only and enemy.get("airborne") == true) or enemy.tile_pos().distance_to(pos) > radius:
			continue
		var hit: Dictionary = cb.child_ctx(ctx, int(ctx.gen), float(ctx.power))
		var uid: String = cb.next_hit_uid("ground_slam", enemy.eid)
		hit["hit_uid"] = uid
		hit["valid_hit_uid"] = uid
		cb.run_event(ops, enemy, pos, hit)
		if stagger > 0.0 and enemy.alive:
			var admitted: float = cb.control_dur(enemy, stagger * enemy.control_factor())
			if admitted > 0.0:
				enemy.stun_until = maxf(enemy.stun_until, cb.game.now + admitted)
				cb.count("stun.ground_slam")
				cb.ledger.cc(int(ctx.tower), "stun", admitted, str(summon.uid))
	var quake := float(params.get("quake", 0.0))
	if quake > 0.0:
		cb.ability_sound(summon, target, pos, ctx, "quake")
		cb.minis.quake(pos, target, quake, damage + summon.slots.get("quake", []), ctx, str(summon.uid))
	return true
