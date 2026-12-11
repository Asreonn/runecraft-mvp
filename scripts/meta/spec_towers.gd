extends RefCounted
## Specialization tower placement / count nodes (F7, 2026-11-20). Godot only: they read the 2-D map (castle distance,
## path segments, tower spacing, body types), which the 1-D Python reference does not model (DECISIONS F7 7. parti).
##   UT02 outer line   tower ≥ min_tiles from the castle: +range_add range vs enemies on the first half of the road
##   UT04 road cutter  a tower whose range covers two road segments marks an enemy in the first, +hit in the later one
##   UT08 crossfire    an enemy hit by two towers within window_s: the hit ×hit, per target every cd_s
##   UT11 sibling mark two different bodies within `tiles` share their target choice
##   UT14 command post Resonance aura +aura_add_tiles reach
##   UT15 combined     a different body type within `tiles` → ×power (no stacking)
##   UT16 spread watch towers ≥ min_tiles apart avoid a target another one is already on, when they have an alternative
##   UT17 support band Marker light +extra_s
##   UT19 wide defense ×power vs enemies in the tower's own third of the road
##   UT20 field base   fields of a tower with another tower within `tiles` ×radius
##   UT22 single crown keystone: tower cap = max(min_cap, BASE_CAP × tower_cap_mult), rune power ×rune_mult
##   UT23 distributed  keystone: ≥ far_tiles from every other tower ×far, any tower ≤ near_tiles ×near

const RoadRoute := preload("res://scripts/world/road_route.gd")
const BASE_CAP := 10      # UT22: the game has no tower cap; 10 = provisional reference count (F8 measures it)


static func _fx(game) -> Object:
	return game.get("spec_fx") if game != null else null


static func _has(game, eff: String) -> bool:
	var fx = _fx(game)
	return fx != null and fx.has(eff)


static func _p(game, eff: String, key: String, default: float) -> float:
	return float(_fx(game).p(eff, key, default))


static func dist(a, b) -> float:
	return Vector2(a.cell).distance_to(Vector2(b.cell))


static func castle_tiles(game, t) -> float:
	var w: Vector3 = game.cell_world(t.cell) - game.wb.castle_pos
	return Vector2(w.x, w.z).length() * 0.5


static func road_len(game, route: Curve3D = null) -> float:
	return (game.wb.curve if route == null else route).get_baked_length() * 0.5


static func _enemy_route(e) -> Curve3D:
	return e.path if "path" in e and RoadRoute.is_network(e.path) else null


## Rune power multiplier of the tower from its placement (UT15, UT22, UT23).
static func power(game, t) -> float:
	if _fx(game) == null:
		return 1.0
	var m := 1.0
	if _has(game, "tower.single_crown"):
		m *= _p(game, "tower.single_crown", "rune_mult", 1.35)
	if _has(game, "tower.distributed_realm"):
		var nearest := 1e9
		for o in game.towers:
			if o != t and is_instance_valid(o): nearest = minf(nearest, dist(t, o))
		if nearest <= _p(game, "tower.distributed_realm", "near_tiles", 2.0):
			m *= _p(game, "tower.distributed_realm", "near", 0.9)
		elif nearest >= _p(game, "tower.distributed_realm", "far_tiles", 5.0):
			m *= _p(game, "tower.distributed_realm", "far", 1.15)
	if _has(game, "tower.combined_defense") and str(t.get("body_id")) != "":
		for o in game.towers:
			if o != t and is_instance_valid(o) and str(o.body_id) != "" and str(o.body_id) != str(t.body_id) \
					and dist(t, o) <= _p(game, "tower.combined_defense", "tiles", 2.0):
				m *= _p(game, "tower.combined_defense", "power", 1.08)
				break
	return m


## Per-hit multiplier of tower `t` on enemy `e` (UT04, UT08, UT19). Fire-and-forget counters show in the combat log.
static func hit_mult(game, t, e) -> float:
	if _fx(game) == null or t == null or e == null:
		return 1.0
	var m := 1.0
	var now: float = game.now
	if _has(game, "tower.crossfire"):
		var last_t := int(e.get_meta("xf_tower", -1))
		if last_t >= 0 and last_t != int(t.tid) and now - float(e.get_meta("xf_at", -1e9)) <= _p(game, "tower.crossfire", "window_s", 1.0) \
				and now >= float(e.get_meta("xf_cd", -1e9)):
			m *= _p(game, "tower.crossfire", "hit", 1.1)
			e.set_meta("xf_cd", now + _p(game, "tower.crossfire", "cd_s", 2.0))
			game.combat.count("tower.crossfire")
		e.set_meta("xf_tower", int(t.tid))
		e.set_meta("xf_at", now)
	if _has(game, "tower.road_cutter"):
		var segs: Array = segments(game, t, _enemy_route(e))
		if segs.size() >= 2:
			var i := _segment_of(segs, float(e.s))
			var mk := "rc_%d" % int(t.tid)
			if i == 0:
				e.set_meta(mk, true)
			elif i > 0 and bool(e.get_meta(mk, false)):
				m *= _p(game, "tower.road_cutter", "hit", 1.15)
				game.combat.count("tower.road_cutter")
	if _has(game, "tower.wide_defense"):
		var route := _enemy_route(e)
		var L := road_len(game, route)
		if L > 0.0 and int(clampf(float(e.s) / L * 3.0, 0.0, 2.999)) == int(clampf(_own_s(game, t, route) / L * 3.0, 0.0, 2.999)):
			m *= _p(game, "tower.wide_defense", "power", 1.06)
	return m


## Road position closest to the tower (its "own" place on the road).
static func _own_s(game, t, route: Curve3D = null) -> float:
	if route != null:
		return route.get_closest_offset(game.cell_world(t.cell)) * 0.5
	if t.has_meta("own_s"):
		return float(t.get_meta("own_s"))
	var best := 0.0
	var bd := 1e9
	var s := 0.0
	var L := road_len(game)
	while s <= L:
		var p: Vector3 = game.path_point(s)
		var d := Vector2(p.x * 0.5, -p.z * 0.5).distance_to(Vector2(t.cell))
		if d < bd: bd = d; best = s
		s += 0.5
	t.set_meta("own_s", best)
	return best


## Road intervals [s0, s1] inside the tower's range, in road order (cached per tower).
static func segments(game, t, route: Curve3D = null) -> Array:
	var key := "road_segments" if route == null else "road_segments_%d" % route.get_instance_id()
	var r: float = t.range_tiles()
	var cached = t.get_meta(key, {})
	if cached is Dictionary and is_equal_approx(float(cached.get("range", -1.0)), r):
		return cached.segments
	var out: Array = []
	var L := road_len(game, route)
	var s := 0.0
	var inside := false
	while s <= L:
		var p: Vector3 = RoadRoute.point(route, s) if route != null else game.path_point(s)
		var inn := Vector2(p.x * 0.5, -p.z * 0.5).distance_to(Vector2(t.cell)) <= r
		if inn and not inside: out.append([s, s])
		if inn: out[-1][1] = s
		inside = inn
		s += 0.25
	t.set_meta(key, {"range": r, "segments": out})
	return out


static func _segment_of(segs: Array, s: float) -> int:
	for i in segs.size():
		if s >= float(segs[i][0]) - 0.3 and s <= float(segs[i][1]) + 0.3: return i
	return -1


## Extra range of `t` against `e` (UT02).
static func range_bonus(game, t, e) -> float:
	if not _has(game, "tower.outer_line"):
		return 0.0
	if castle_tiles(game, t) < _p(game, "tower.outer_line", "min_tiles", 6.0) or float(e.s) > road_len(game, _enemy_route(e)) * 0.5:
		return 0.0
	return _p(game, "tower.outer_line", "range_add", 1.0)


## UT11: a neighbouring tower of another body type shares its target when that enemy is in `t`'s range.
static func sibling_target(game, t, tg: Array):
	if not _has(game, "tower.sibling_mark") or str(t.get("body_id")) == "":
		return null
	for o in game.towers:
		if o == t or not is_instance_valid(o) or str(o.body_id) == "" or str(o.body_id) == str(t.body_id): continue
		if dist(t, o) <= _p(game, "tower.sibling_mark", "tiles", 2.0) and o.target != null and is_instance_valid(o.target) and o.target in tg:
			return o.target
	return null


## UT16: enemies a far tower (≥ min_tiles) is already on; `t` avoids them when it has another choice.
static func avoid(game, t) -> Dictionary:
	var out := {}
	if not _has(game, "tower.spread_watch"):
		return out
	for o in game.towers:
		if o != t and is_instance_valid(o) and o.target != null and is_instance_valid(o.target) and dist(t, o) >= _p(game, "tower.spread_watch", "min_tiles", 4.0):
			out[o.target.eid] = true
	return out


## UT20: radius multiplier for a field made by tower `tid`.
static func field_radius(game, tid: int) -> float:
	if not _has(game, "tower.field_base"):
		return 1.0
	var t = null
	for o in game.towers:
		if is_instance_valid(o) and int(o.tid) == tid: t = o
	if t == null:
		return 1.0
	for o in game.towers:
		if o != t and is_instance_valid(o) and dist(t, o) <= _p(game, "tower.field_base", "tiles", 2.0):
			return _p(game, "tower.field_base", "radius", 1.15)
	return 1.0


## UT22: the run's tower cap (-1 = none).
static func cap(game) -> int:
	if not _has(game, "tower.single_crown"):
		return -1
	return maxi(int(_p(game, "tower.single_crown", "min_cap", 3)), int(floor(BASE_CAP * _p(game, "tower.single_crown", "tower_cap_mult", 0.6))))


static func aura_add(game) -> float:
	return _p(game, "tower.command_post", "aura_add_tiles", 1.0) if _has(game, "tower.command_post") else 0.0


static func support_extra(game) -> float:
	return _p(game, "tower.support_band", "extra_s", 1.0) if _has(game, "tower.support_band") else 0.0
