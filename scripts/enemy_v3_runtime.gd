extends RefCounted
## Data-keyed enemy behaviours. Presentation cues go through the VFX facade (scripts/vfx/enemy_fx.gd, Claude 4 Dec) —
## display only: every cue is guarded and gameplay never reads it.

const Support := preload("res://scripts/enemy_support.gd")
const Route := preload("res://scripts/world/road_route.gd")

static func _fx(game):
	var v = game.get("vfx")
	return v if v != null and is_instance_valid(v) and v.get("enemy_fx") != null else null


static func step(game, dt: float) -> void:
	for tower in game.towers:
		tower.enemy_slow_attack = 0.0
		tower.enemy_slow_until = -1.0
	# Summons may append actors; newly raised actors start their behaviour next step.
	for e in game.enemies.duplicate():
		if not e.alive or e.leaked: continue
		_apply_tower_aura(game, e, dt)
		_step_summon(game, e, dt)
		_step_tower_pulse(game, e)
	var fx = _fx(game)
	if fx != null:
		for tower in game.towers:                    # Fergus's note wisps follow the slow on / off
			var on := float(tower.enemy_slow_attack) > 0.0
			if on != bool(tower.get_meta("v3_slow_fx", false)):
				tower.set_meta("v3_slow_fx", on)
				fx.tower_slow(tower, on)
	for zone in game.enemy_v3_zones:
		zone.left = float(zone.left) - dt
		for e in game.enemies: e.st.erase("haste|zone_%d" % int(zone.id))
		if float(zone.left) <= 0.0 or str(zone.get("type", "")) != "haste": continue
		for e in game.enemies:
			if not e.alive or e.leaked or _distance_tiles(e.global_position, zone.center) > float(zone.radius): continue
			e.st["haste|zone_%d" % int(zone.id)] = {"left": float(zone.left) + dt, "speed_up": float(zone.value)}
	game.enemy_v3_zones = game.enemy_v3_zones.filter(func(z): return float(z.left) > 0.0)
	for portal in game.enemy_v3_portals: portal.left = float(portal.left) - dt
	game.enemy_v3_portals = game.enemy_v3_portals.filter(func(p): return float(p.left) > 0.0)
	_apply_support_auras(game, dt)


static func _apply_support_auras(game, dt: float) -> void:
	var fx = _fx(game)
	for source in game.enemies:
		var cfg: Dictionary = source.support
		var status := str(cfg.get("type", ""))
		if not source.alive or source.leaked or status not in ["blessed", "marching"]: continue
		if fx != null and not bool(source.v3_state.get("aura_fx", false)):
			source.v3_state["aura_fx"] = true
			fx.enemy_aura(source, status, float(cfg.get("radius", 2.0)))
		for ally in game.enemies:
			if not ally.alive or ally.leaked or _distance_tiles(source.global_position, ally.global_position) > float(cfg.get("radius", 0.0)): continue
			# Per-source timers preserve a stronger departing source for only its own linger.
			# Enemy trait readers and regeneration take the strongest active value, never sum.
			ally.st["%s|%d" % [status, int(source.eid)]] = {
				"left": float(cfg.get("linger", 0.5)) + dt,
				"hp_regen": float(cfg.get("hp_regen", 0.0)),
				"armor_up": float(cfg.get("armor_up", 0.0)),
				"control_resist_up": float(cfg.get("control_resist_up", 0.0)),
				"speed_up": float(cfg.get("speed_up", 0.0))}


## Heal before ordinary status aging, including the last fractional linger step and poison suppression.
static func regenerate(combat, e, dt: float) -> void:
	if not e.alive or e.leaked: return
	var heal := 0.0
	for status in e.st.values():
		heal = maxf(heal, float(status.get("hp_regen", 0.0)) * minf(dt, maxf(0.0, float(status.get("left", 0.0)))))
	if heal <= 0.0: return
	var missing := maxf(0.0, float(e.max_hp) - float(e.hp))
	var amount := float(e.max_hp) * heal
	var actual := minf(missing, amount * (1.0 - Support.heal_suppression(e, combat.game.now)))
	e.hp += actual
	combat.count("support.healed", actual)
	combat.count("support.heal_suppressed", minf(missing, amount) - actual)


static func _apply_tower_aura(game, source, dt: float) -> void:
	var cfg: Dictionary = source.behavior.get("tower_aura", {})
	if cfg.is_empty() or str(cfg.get("type", "")) != "slow_attack": return
	for tower in game.towers:
		if tower.role() == "supporter" or _distance_tiles(source.global_position, tower.global_position) > float(cfg.get("radius", 0.0)): continue
		tower.enemy_slow_attack = maxf(float(tower.enemy_slow_attack), float(cfg.get("value", 0.0)))
		tower.enemy_slow_until = game.now + dt


static func _controlled(source, now: float) -> bool:
	return now < source.frozen_until or now < source.stun_until


static func _step_summon(game, source, dt: float) -> void:
	var cfg: Dictionary = source.behavior.get("summon", {})
	if cfg.is_empty(): return
	var now: float = game.now
	var every := float(cfg.get("every", 6.0))
	if not source.v3_state.has("summon_next_at"): source.v3_state["summon_next_at"] = now + every
	if _controlled(source, now):
		if source.v3_state.has("summon_cast_until"): source.v3_state.summon_cast_until += dt
		return
	if source.v3_state.has("summon_cast_until"):
		if now + 1e-9 < float(source.v3_state.summon_cast_until): return
		for _i in int(cfg.get("count", 1)):
			game.spawn_enemy_v3(str(cfg.get("kind", "normal")), source,
				minf(source.s + float(cfg.get("ahead", 0.3)), _safe_route_end(source)),
				int(source.v3_state.get("generation", 0)), float(source.v3_state.get("root_hp", source.max_hp)))
			var fx = _fx(game)
			if fx != null: fx.raise(game.enemies.back().global_position)
		source.v3_state.erase("summon_cast_until")
		if float(source.v3_state.summon_next_at) <= now: source.v3_state.summon_next_at = now + every
		game.combat.count("enemy.summon", float(cfg.get("count", 1)))
	elif now + 1e-9 >= float(source.v3_state.summon_next_at):
		source.v3_state["summon_cast_until"] = now + float(cfg.get("pause", 1.0))
		source.v3_state["summon_next_at"] = now + every
		var fx = _fx(game)
		if source.has_method("play_clip"): source.play_clip(&"cast")
		if fx != null: fx.cast_pose(source, float(cfg.get("pause", 1.0)))


static func _step_tower_pulse(game, source) -> void:
	var cfg: Dictionary = source.behavior.get("tower_pulse", {})
	if cfg.is_empty() or str(cfg.get("type", "")) != "stop" or _controlled(source, game.now): return
	var next_at := float(source.v3_state.get("tower_pulse_next_at", game.now + float(cfg.get("every", 7.0))))
	source.v3_state["tower_pulse_next_at"] = next_at
	if game.now + 1e-9 < next_at: return
	for tower in game.towers:
		if tower.role() == "supporter": continue
		if _distance_tiles(source.global_position, tower.global_position) <= float(cfg.get("radius", 0.0)):
			tower.enemy_stopped_until = maxf(float(tower.enemy_stopped_until), game.now + float(cfg.get("duration", 1.2)))
			var fx = _fx(game)
			if fx != null: fx.tower_stop(tower, float(cfg.get("duration", 1.2)))
	source.v3_state["tower_pulse_next_at"] = game.now + float(cfg.get("every", 7.0))
	if source.has_method("play_clip"): source.play_clip(&"cast")
	game.combat.count("enemy.tower_stop")


static func on_first_hit(game, e) -> void:
	var cfg: Dictionary = e.behavior.get("on_first_hit", {})
	if cfg.is_empty() or bool(e.v3_state.get("first_hit_used", false)): return
	e.v3_state["first_hit_used"] = true
	e.st["haste|first_hit"] = {"left": float(cfg.get("duration", 3.0)), "speed_up": float(cfg.get("haste", 0.8))}
	game.combat.count("enemy.first_hit_haste")
	var fx = _fx(game)
	if fx != null: fx.first_hit_curl(e)


static func on_death(game, e) -> void:
	if bool(e.v3_state.get("death_used", false)): return
	e.v3_state["death_used"] = true
	var fx = _fx(game)
	if fx != null and bool(e.v3_state.get("aura_fx", false)): fx.enemy_aura_stop(e)
	var child_cfg: Dictionary = e.behavior.get("on_death_children", {})
	var generation := int(e.v3_state.get("generation", 0))
	if fx != null and (not child_cfg.is_empty() or generation > 0):
		fx.split_burst(e.global_position, [1.0, 0.6, 0.35][clampi(generation, 0, 2)])
	if not child_cfg.is_empty() and generation < 2:
		for _i in int(child_cfg.get("count", 0)):
			game.spawn_enemy_v3(str(child_cfg.get("kind", "normal")), e, e.s,
				generation + 1, float(e.v3_state.get("root_hp", e.max_hp)), child_cfg)
		game.combat.count("enemy.split", float(child_cfg.get("count", 0)))
	var zone_cfg: Dictionary = e.behavior.get("on_death_zone", {})
	if not zone_cfg.is_empty():
		game.enemy_v3_zone_seq += 1
		game.enemy_v3_zones.append({"id": game.enemy_v3_zone_seq, "type": str(zone_cfg.get("type", "")),
			"center": Vector2(e.global_position.x, e.global_position.z), "radius": float(zone_cfg.get("radius", 0.0)),
			"left": float(zone_cfg.get("duration", 0.0)), "value": float(zone_cfg.get("value", 0.0))})
		game.combat.count("enemy.death_zone")
		if fx != null: fx.zone(e.global_position, "oil", float(zone_cfg.get("radius", 0.0)), float(zone_cfg.get("duration", 0.0)))
	var portal_cfg: Dictionary = e.behavior.get("on_death_portal", {})
	if not portal_cfg.is_empty():
		var out_s := clampf(e.s + float(portal_cfg.get("ahead", 0.0)), e.s, maxf(e.s, _safe_route_end(e)))
		var portal := {"route": e.path, "in_s": e.s, "out_s": out_s,
			"left": float(portal_cfg.get("duration", 0.0)), "used": {}, "projections": {}}
		if fx != null and e.path != null:
			portal["fx_a"] = e.global_position
			portal["fx_b"] = _route_point(e, out_s)
			fx.portal_pair(portal.fx_a, portal.fx_b, float(portal_cfg.get("duration", 0.0)))
		game.enemy_v3_portals.append(portal)
		game.combat.count("enemy.death_portal")


## Compare the common road from the gate to the portal's current segment. V3 routes on a merged
## trunk can have different curve identities and road IDs even though their suffix is identical.
static func _portal_endpoints(portal: Dictionary, route: Curve3D) -> Vector2:
	if portal.route == route:
		return Vector2(portal.in_s, portal.out_s)
	var source: Curve3D = portal.route
	if not Route.is_network(source) or not Route.is_network(route):
		return Vector2.INF
	var cache: Dictionary = portal.get_or_add("projections", {})
	if not cache.has(route):
		var a: Array = source.get_meta("road_cells")
		var b: Array = route.get_meta("road_cells")
		var from_gate := float(a.size() - 1) - float(portal.in_s)
		var outer := ceili(from_gate - Route.EPS)
		var shared := outer >= 0 and outer < mini(a.size(), b.size())
		for i in range(outer + 1 if shared else 0):
			if a[i] != b[i]:
				shared = false
				break
		var offset := b.size() - a.size()
		cache[route] = Vector2(portal.in_s + offset, portal.out_s + offset) if shared else Vector2.INF
	return cache[route]


## Stop ordinary walking at the nearest IN; skipped road never triggers bleed or natural-walk credit.
static func walking_distance(game, e, distance: float) -> float:
	for portal in game.enemy_v3_portals:
		if float(portal.left) <= 0.0 or portal.used.has(int(e.eid)): continue
		var entry := _portal_endpoints(portal, e.path).x
		if not is_finite(entry): continue
		if e.s <= entry + 1e-6 and e.s + distance >= entry - 1e-6:
			distance = minf(distance, maxf(0.0, entry - e.s))
	return distance


static func after_move(game, e, start_s: float) -> void:
	if not e.alive or e.leaked: return
	for portal in game.enemy_v3_portals:
		if float(portal.left) <= 0.0 or portal.used.has(int(e.eid)): continue
		var points := _portal_endpoints(portal, e.path)
		var entry := points.x
		if not is_finite(entry): continue
		if start_s <= entry + 1e-6 and e.s >= entry - 1e-6:
			portal.used[int(e.eid)] = true
			if points.y <= e.s: continue
			game.lanes.relocate_exact(e, points.y)
			var fx = _fx(game)
			if fx != null and portal.has("fx_a"): fx.portal_jump(e, portal.fx_a, portal.fx_b)
			# Endpoint membership changes, but no swept travel / bleed / road-regeneration.
			if not game.combat.fields.is_empty(): game.combat.membership.moved(e, true)
			if game.world_rt != null: game.world_rt.update_enemy(e)
			game.combat.count("enemy.portal_jump")
			break


## World point of route distance `s` (tiles) on the actor's route (route curves are in world units, 2 per tile).
static func _route_point(e, s: float) -> Vector3:
	var p: Vector3 = e.path.sample_baked(clampf(s * 2.0, 0.0, e.path.get_baked_length()))
	return Vector3(p.x, e.global_position.y, p.z)


static func _safe_route_end(e) -> float:
	if e.path == null: return 1.0e9
	return maxf(0.0, float(e.path.get_baked_length()) * 0.5 - (0.001 if Route.is_network(e.path) else 0.401))


static func _distance_tiles(a, b) -> float:
	var pa: Vector2 = Vector2(a.x, a.z) if typeof(a) == TYPE_VECTOR3 else a
	var pb: Vector2 = Vector2(b.x, b.z) if typeof(b) == TYPE_VECTOR3 else b
	return pa.distance_to(pb) * 0.5
