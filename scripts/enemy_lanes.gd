extends RefCounted
## Runtime navigation only. `s` remains centre-route distance in tiles, including forced moves.
## One-tile paths fit three 0.16-tile-spaced lanes; model footprints stay within the tile union.
const RoadRoute := preload("res://scripts/world/road_route.gd")
const PerfS := preload("res://scripts/perf_sections.gd")
const COUNT := 3
const OFFSET := 0.16
const MIN_GAP := 0.16
const MODEL_SCALE := 0.28
const CORNER_RADIUS := 0.4
const RADII := {"normal": 0.062, "fast": 0.053, "brute": 0.088, "boss": 0.126}
const STEERING_PER_BUCKET := 12
const CORE_RATIO := 0.65 # 35% of each radius may interpenetrate, never the centres
const MAX_OFFSET := 0.282 # existing largest rank envelope, inside the one-tile path
const CORE_CELL := 0.4 # world units; swept local grid bounds dense work
const CORE_BUCKET_LIMIT := 24 # >19 valid cores/cell: packing area bound at minimum radius
const WALK_STEP := 0.025
const LATERAL_PER_TILE := 1.0
## CPU (3 Dec, user: "the biggest FPS drop is a big wave moving at 3×"): a jammed actor re-runs the tangent-corridor
## search at most every CORRIDOR_RETRY_STEPS simulation steps (it was every 0.025-tile sub-step, the dominant cost of
## dense crowds: ~28 corridors × every body in their cells). Between searches it keeps its last flow target.
const CORRIDOR_RETRY_STEPS := 1        # 1 = every step (exact original); the swept walker now runs only near bends
## An actor with no other body within this route gap / world radius moves its whole step at once (exactly the result of
## the sub-stepped loop when nothing can block it).
const ISOLATION_GAP := 2.0

var game
var curve: Curve3D
var corners: Array = []
var corner_at: Dictionary = {}
var _corners: Dictionary = {}
var serial := 0
var rank_serial := 0
# Optional invariant observer, dormant during gameplay and CPU measurements.
var motion_observer := Callable()

# Step-local route broad phase. Clearance is cosmetic/admission advice, never a motion veto.
# Outside game._process (fixtures, direct spawns and VFX callbacks), use the live scan.
var _indexed := false
var _route_buckets: Dictionary = {}
var _rank_members: Dictionary = {}
var _bucket_slots: Dictionary = {}
var _cores: Dictionary = {}
var _core_slots: Dictionary = {}
var _core_keys: Dictionary = {}
var _step_index := 0

func begin_step() -> void:
	_step_index += 1
	_route_buckets.clear()
	_rank_members.clear()
	_bucket_slots.clear()
	_cores.clear(); _core_slots.clear(); _core_keys.clear()
	for e in game.enemies:
		if not e.alive or e.leaked:
			continue
		var bucket = _route_bucket(e.s, _actor_curve(e))
		if not _route_buckets.has(bucket): _route_buckets[bucket] = []
		_bucket_slots[e] = _route_buckets[bucket].size()
		_route_buckets[bucket].append(e)
		_core_insert(e)
		if e.has_meta("army_rank"):
			var rank: int = int(e.get_meta("army_rank"))
			if not _rank_members.has(rank): _rank_members[rank] = []
			_rank_members[rank].append(e)
	_indexed = true

func end_step() -> void:
	_indexed = false
	_route_buckets.clear()
	_rank_members.clear()
	_bucket_slots.clear()
	_cores.clear(); _core_slots.clear(); _core_keys.clear()


## Dynamic children/summons can arrive after begin_step built the navigation index.
func register(e) -> void:
	if not _indexed or _bucket_slots.has(e): return
	var bucket = _route_bucket(e.s, _actor_curve(e))
	if not _route_buckets.has(bucket): _route_buckets[bucket] = []
	_bucket_slots[e] = _route_buckets[bucket].size()
	_route_buckets[bucket].append(e)
	_core_insert(e)


## Portals move the endpoint exactly. They do not sweep cores, shove neighbours or traverse fields.
func relocate_exact(e, destination: float) -> void:
	register(e)
	var start: float = e.s
	_detach_rank(e)
	e.s = _route_limit(e, destination)
	e.sync_position()
	_relocate(e, start)

func _relocate(e, previous_s: float) -> void:
	if _indexed: _core_relocate(e)
	if not _indexed:
		return
	var route := _actor_curve(e)
	var before = _route_bucket(previous_s, route)
	var bucket = _route_bucket(e.s, route)
	if before == bucket:
		return
	var old: Array = _route_buckets[before]
	var slot: int = _bucket_slots[e]
	var last = old.back()
	old[slot] = last
	_bucket_slots[last] = slot
	old.pop_back()
	if not _route_buckets.has(bucket): _route_buckets[bucket] = []
	_bucket_slots[e] = _route_buckets[bucket].size()
	_route_buckets[bucket].append(e)

func _actor_curve(actor) -> Curve3D:
	return actor.path if "path" in actor and RoadRoute.is_network(actor.path) else curve


func _route_bucket(s: float, route: Curve3D) -> Variant:
	if RoadRoute.is_network(route):
		return Vector2i(int(route.get_meta("road")), floori(s - float(route.point_count - 1)))
	return floori(s)


func _near_route(s: float, per_bucket: int = 0, route: Curve3D = null) -> Array:
	if not _indexed:
		return game.enemies
	var candidates: Array = []
	route = curve if route == null else route
	var network := RoadRoute.is_network(route)
	var offset := float(route.point_count - 1) if network else 0.0
	for bucket in range(floori(s - offset - 1.5), floori(s - offset + 1.5) + 1):
		var key: Variant = Vector2i(int(route.get_meta("road")), bucket) if network else bucket
		var actors: Array = _route_buckets.get(key, [])
		if network and per_bucket > 0:
			var p := RoadRoute.point(route, s)
			actors = actors.filter(func(other): return other.position.distance_squared_to(p) <= 16.0)
		candidates.append_array(actors if per_bucket == 0 else actors.slice(0, per_bucket))
	return candidates


func _route_gap(other, s: float, route: Curve3D) -> float:
	var other_route := _actor_curve(other)
	if other_route == route or not RoadRoute.is_network(route):
		return absf(float(other.s) - s)
	var projected := RoadRoute.project(other_route, float(other.s), route)
	return absf(projected - s)


func _route_limit(e, s: float) -> float:
	var route := _actor_curve(e)
	if RoadRoute.is_network(route):
		return clampf(s, maxf(0.0, float(e.spawn_s)), route.get_baked_length() * 0.5)
	return maxf(0.0, s)


## A whole rank leaves together. The small lateral clearance lets sequential movement
## turn through a corner without adjacent circumscribed footprints pinning one another.
static func rank_offset(kind: String) -> float:
	return maxf(OFFSET + 0.01, radius(kind) * 2.0 + 0.03)


## Stable per-enemy lateral offset within the one-tile path envelope so groups do not walk on identical rails.
static func natural_lateral(e, base_offset: float) -> float:
	var jitter: float = float(e.get("lateral_jitter")) if e != null and e.get("lateral_jitter") != null else 0.0
	return clampf(base_offset + jitter, -MAX_OFFSET, MAX_OFFSET)

var _last_blocker = null
var _last_blocker_s := -1.0

func admit_rank(kind: String, count: int, s: float, route: Curve3D = null) -> Array:
	route = curve if route == null else route
	var slots: Array = [0] if count == 1 else ([-1, 1] if count == 2 else [-1, 0, 1])
	var free := true
	var candidate := {"kind": kind}
	for slot in slots:
		var p := position_on(s, float(slot) * rank_offset(kind), route)
		if not _motion_clear(candidate, p, p):
			free = false
			break
	if free:
		_last_blocker = null
		_last_blocker_s = -1.0
		return slots

	var closest_other = null
	var closest_dist := 999.0
	for other in _near_route(s, 0, route):
		if not other.alive or other.leaked:
			continue
		var d := _route_gap(other, s, route)
		if d <= 1.5:
			if d < closest_dist:
				closest_dist = d
				closest_other = other

	if closest_other != null:
		if closest_other.frozen_until > game.now or closest_other.st.has("stun") or closest_other.speed_factor(game.now) <= 0.05:
			_last_blocker = null
			_last_blocker_s = -1.0
			return slots
		if _last_blocker == closest_other and closest_other.s <= _last_blocker_s + 0.0001:
			_last_blocker = null
			_last_blocker_s = -1.0
			return slots
		_last_blocker = closest_other
		_last_blocker_s = closest_other.s
		return []

	return slots

## Release a frozen gate beside its occupied rows, never at an existing centre.
## Runtime ranks use this before spawning; low-level fixtures may still build overlaps.
func rank_entry(kind: String, slots: Array, entry: float, route: Curve3D = null) -> float:
	var candidate := {"kind": kind}
	for row in range(game.enemies.size()+1):
		var at := entry + row * 0.2
		var free := true
		for slot in slots:
			var p := position_on(at,float(slot)*rank_offset(kind),route)
			if not _motion_clear(candidate,p,p): free = false; break
		if free: return at
	return entry # unreachable: each occupied row contains at least one existing actor

func _init(g) -> void:
	game = g
	curve = g.wb.curve
	corner_at = _build_corners(curve)
	corners = corner_at.values()
	_corners[curve] = corner_at


func _build_corners(route: Curve3D) -> Dictionary:
	var distance := 0.0
	var by_offset: Dictionary = {}
	for i in range(1, route.point_count - 1):
		var p := route.get_point_position(i)
		var incoming := p - route.get_point_position(i - 1)
		var outgoing := route.get_point_position(i + 1) - p
		distance += incoming.length() * 0.5
		if incoming.normalized().dot(outgoing.normalized()) < 0.99:
			by_offset[roundi(distance)] = {"s": distance, "p": p, "a": incoming.normalized(), "b": outgoing.normalized()}
	return by_offset


# position_at is pure for one route. Movement, sync and the visual refresh ask for the
# same point in a row; a one-entry memo returns the identical vector.
var _memo_s := NAN
var _memo_offset := NAN
var _memo_p := Vector3.ZERO
var _memo_curve: Curve3D

func position_at(s: float, offset: float) -> Vector3:
	return _sample_position(s, offset, curve)


func position_on(s: float, offset: float, route: Curve3D) -> Vector3:
	if route == null or route == curve:
		return position_at(s, offset)
	return _sample_position(s, offset, route)


func _sample_position(s: float, offset: float, route: Curve3D) -> Vector3:
	if s == _memo_s and offset == _memo_offset and route == _memo_curve:
		return _memo_p
	_memo_curve = route
	_memo_p = _position_at(s, offset, route)
	_memo_s = s
	_memo_offset = offset
	return _memo_p

func _position_at(s: float, offset: float, route: Curve3D) -> Vector3:
	if not _corners.has(route):
		_corners[route] = _build_corners(route)
	var route_corners: Dictionary = _corners[route]
	var p := RoadRoute.point(route, s)
	var tangent := route.sample_baked(clampf(s * 2.0 + 0.04, 0.0, route.get_baked_length())) - route.sample_baked(maxf(0.0, s * 2.0 - 0.04))
	# Classic's diagonal apron entry gives every bend a fractional distance. Its
	# smoothing window can cross a rounded bucket boundary; inspect both neighbours.
	var bucket := roundi(s)
	for key in range(bucket - 1, bucket + 2):
		if not route_corners.has(key): continue
		var c: Dictionary = route_corners[key]
		if absf(s - float(c.s)) >= CORNER_RADIUS:
			continue
		var t := clampf((s - float(c.s) + CORNER_RADIUS) / (2.0 * CORNER_RADIUS), 0.0, 1.0)
		var a: Vector3 = c.p - c.a * CORNER_RADIUS * 2.0
		var b: Vector3 = c.p + c.b * CORNER_RADIUS * 2.0
		p = a.lerp(c.p, t).lerp(c.p.lerp(b, t), t)
		tangent = (c.p - a).lerp(b - c.p, t)
		break
	tangent = tangent.normalized()
	return p + Vector3(-tangent.z, 0.0, tangent.x) * offset * 2.0

static func radius(kind: String) -> float:
	# Circumscribed footprints of the existing GLBs, including the boss's 1.15 source scale.
	return RADII.get(kind, 0.10)

static func gap(a, b) -> float:
	return maxf(MIN_GAP, radius(a.kind) + radius(b.kind) + 0.02)

func clear_at(e, s: float, offset: float) -> bool:
	var route := _actor_curve(e)
	var p := position_on(s, offset, route)
	var own_radius := radius(e.kind)
	for other in _near_route(s, 0, route):
		if (e is Object and other == e) or not other.alive or other.leaked or other.navigation == null:
			continue
		if _route_gap(other, s, route) > 1.5:
			continue
		var separation := (maxf(MIN_GAP, own_radius + radius(other.kind) + 0.02) - 0.00001) * 2.0
		if Vector2(p.x - other.position.x, p.z - other.position.z).length_squared() < separation * separation:
			return false
	return true

## Prefer a free entry lane; when all are occupied, release with temporary overlap.
func admission(kind: String, s: float, route: Curve3D = null) -> int:
	var offsets := [0] if kind == "boss" else [-1, 0, 1, 0]
	for i in offsets.size():
		var lane: int = offsets[(serial + i) % offsets.size()]
		var candidate := {"kind": kind}
		var p := position_on(s, lane * OFFSET, route)
		var free := true
		for e in game.enemies:
			if e.alive and not e.leaked and e.navigation != null and Vector2(p.x - e.position.x, p.z - e.position.z).length() * 0.5 < gap(candidate, e):
				free = false
				break
		if free:
			serial += 1
			return lane
	var lane: int = offsets[serial % offsets.size()]
	serial += 1
	return lane

static func core_gap(a, b) -> float:
	return (radius(a.kind) + radius(b.kind)) * CORE_RATIO

func _core_insert(e) -> void:
	var p := position_on(e.s, e.lateral_offset, _actor_curve(e))
	var key := Vector2i(floori(p.x / CORE_CELL), floori(p.z / CORE_CELL))
	if not _cores.has(key): _cores[key] = []
	_core_keys[e] = key
	_core_slots[e] = _cores[key].size()
	_cores[key].append(e)

func _core_relocate(e) -> void:
	var key: Vector2i = _core_keys[e]
	var p := position_on(e.s,e.lateral_offset,_actor_curve(e))
	if key == Vector2i(floori(p.x/CORE_CELL),floori(p.z/CORE_CELL)): return
	var actors: Array = _cores[key]
	var slot: int = _core_slots[e]
	var last = actors.back()
	actors[slot] = last; _core_slots[last] = slot
	actors.pop_back()
	_core_insert(e)

func _body_blocks(e, other, a: Vector2, b: Vector2) -> bool:
	if (e is Object and other == e) or not other.alive or other.leaked or other.navigation == null: return false
	var c := Vector2(other.position.x, other.position.z)
	var r := core_gap(e, other) * 2.0 - 0.00001
	var d := b - a
	var projection := (c - a).dot(d) / maxf(d.length_squared(), 1e-12)
	# Invalid overlapping fixtures and instantaneous control may separate outward only.
	# Never permit an inward segment, even when its endpoint is on the far side.
	if a.distance_squared_to(c) < r*r and d.length_squared() > 1e-12:
		return projection > 0.00001
	var nearest := a + d * clampf(projection, 0.0, 1.0)
	return nearest.distance_squared_to(c) < r*r

func _motion_clear(e, start: Vector3, finish: Vector3) -> bool:
	var a := Vector2(start.x, start.z); var b := Vector2(finish.x, finish.z)
	if not _indexed:
		for other in game.enemies:
			if _body_blocks(e, other, a, b): return false
		return true
	var margin := (radius(e.kind) + 0.126) * CORE_RATIO * 2.0
	var low := Vector2i(floori((minf(a.x,b.x)-margin)/CORE_CELL), floori((minf(a.y,b.y)-margin)/CORE_CELL))
	var high := Vector2i(floori((maxf(a.x,b.x)+margin)/CORE_CELL), floori((maxf(a.y,b.y)+margin)/CORE_CELL))
	for x in range(low.x, high.x+1):
		for y in range(low.y, high.y+1):
			var key := Vector2i(x,y)
			var actors: Array = _cores.get(key, [])
			# A saturated cell is conservatively occupied. No sampled body can hide
			# an unexamined centre; invalid 900-body piles still have bounded work.
			if actors.size() > CORE_BUCKET_LIMIT:
				var rect := Rect2(Vector2(key)*CORE_CELL, Vector2.ONE*CORE_CELL).grow(margin)
				if maxf(a.x,b.x) >= rect.position.x and minf(a.x,b.x) <= rect.end.x and maxf(a.y,b.y) >= rect.position.y and minf(a.y,b.y) <= rect.end.y:
					return false
			else:
				for other in actors:
					if _body_blocks(e, other, a, b): return false
	return true

## Every core cell (with its actors) a corridor segment between the two centre-line points could touch, gathered once
## per corridor search; _motion_clear_gathered then gives exactly _motion_clear's answer for each candidate corridor.
func _gather_cores(e, a3: Vector3, b3: Vector3) -> Dictionary:
	if not _indexed:
		return {}
	var margin := (radius(e.kind) + 0.126) * CORE_RATIO * 2.0 + MAX_OFFSET * 2.0 + 0.2
	var low := Vector2i(floori((minf(a3.x,b3.x)-margin)/CORE_CELL), floori((minf(a3.z,b3.z)-margin)/CORE_CELL))
	var high := Vector2i(floori((maxf(a3.x,b3.x)+margin)/CORE_CELL), floori((maxf(a3.z,b3.z)+margin)/CORE_CELL))
	var cells := {}
	for x in range(low.x, high.x+1):
		for y in range(low.y, high.y+1):
			var key := Vector2i(x,y)
			if _cores.has(key): cells[key] = _cores[key]
	return cells


func _motion_clear_gathered(e, start: Vector3, finish: Vector3, cells: Dictionary) -> bool:
	if not _indexed:
		return _motion_clear(e, start, finish)
	var a := Vector2(start.x, start.z); var b := Vector2(finish.x, finish.z)
	var margin := (radius(e.kind) + 0.126) * CORE_RATIO * 2.0
	var low := Vector2i(floori((minf(a.x,b.x)-margin)/CORE_CELL), floori((minf(a.y,b.y)-margin)/CORE_CELL))
	var high := Vector2i(floori((maxf(a.x,b.x)+margin)/CORE_CELL), floori((maxf(a.y,b.y)+margin)/CORE_CELL))
	for key: Vector2i in cells:
		if key.x < low.x or key.x > high.x or key.y < low.y or key.y > high.y:
			continue
		var actors: Array = cells[key]
		if actors.size() > CORE_BUCKET_LIMIT:
			var rect := Rect2(Vector2(key)*CORE_CELL, Vector2.ONE*CORE_CELL).grow(margin)
			if maxf(a.x,b.x) >= rect.position.x and minf(a.x,b.x) <= rect.end.x and maxf(a.y,b.y) >= rect.position.y and minf(a.y,b.y) <= rect.end.y:
				return false
		else:
			for other in actors:
				if _body_blocks(e, other, a, b): return false
	return true


## True when no other live body is near enough to influence this walk (same road within ISOLATION_GAP + the move,
## any road within the corresponding world radius): the sub-stepped loop would then simply advance and ease the lane.
func _isolated(e, distance: float) -> bool:
	if not _indexed or absf(distance) > 0.5:
		return false
	var route := _actor_curve(e)
	var reach := ISOLATION_GAP + absf(distance)
	for other in _near_route(e.s, 0, route):
		if other == e or not other.alive or other.leaked or other.navigation == null: continue
		if _route_gap(other, e.s, route) <= reach: return false
	var c := Vector2(e.position.x, e.position.z)
	var r := reach * 2.0
	var low := Vector2i(floori((c.x - r)/CORE_CELL), floori((c.y - r)/CORE_CELL))
	var high := Vector2i(floori((c.x + r)/CORE_CELL), floori((c.y + r)/CORE_CELL))
	for x in range(low.x, high.x+1):
		for y in range(low.y, high.y+1):
			for other in _cores.get(Vector2i(x,y), []):
				if other != e and other.alive and not other.leaked and other.navigation != null: return false
	return true


## Exact forced route displacement, with the same lateral bypass instead of body tunnelling.
func force_advance(e, distance: float) -> float:
	var start: float = e.s
	if e.has_meta("army_rank"): e.remove_meta("army_rank")
	var goal := _route_limit(e, start + distance)
	var owns_index := not _indexed
	if owns_index: begin_step()
	_walk(e, goal - start, true)
	_relocate(e, start)
	if owns_index: end_step()
	return absf(e.s - start)

func _dissolve_rank(e) -> void:
	if not e.has_meta("army_rank"): return
	var rank: int = int(e.get_meta("army_rank"))
	var members := []
	var cohesive := true
	var speed: float = e.speed_factor(game.now)
	var peers: Array = _rank_members.get(rank, []) if _indexed else game.enemies
	for other in peers:
		if other.alive and not other.leaked and other.get_meta("army_rank", -1) == rank:
			members.append(other)
			cohesive = cohesive and is_equal_approx(other.hp, other.max_hp) and is_equal_approx(speed, other.speed_factor(game.now))
	cohesive = cohesive and members.size() == int(e.get_meta("army_rank_size", members.size()))
	if not cohesive:
		for member in members: member.remove_meta("army_rank")

func _detach_rank(e) -> void:
	if not e.has_meta("army_rank"): return
	var rank: int = int(e.get_meta("army_rank"))
	var peers: Array = _rank_members.get(rank,[]) if _indexed else game.enemies
	for other in peers:
		if other.get_meta("army_rank",-1) == rank: other.remove_meta("army_rank")
	if e.has_meta("army_rank"): e.remove_meta("army_rank")

func _steering_clear(e, s: float, offset: float, candidates: Array) -> bool:
	var route := _actor_curve(e)
	var p := position_on(s, offset, route)
	for other in candidates:
		if (e is Object and other == e) or not other.alive or other.leaked or other.navigation == null or _route_gap(other, s, route) > 1.5: continue
		var separation := (gap(e, other) - 0.00001) * 2.0
		if Vector2(p.x - other.position.x, p.z - other.position.z).length_squared() < separation * separation:
			return false
	return true

func _corridor_search_marker() -> void:
	if PerfS.enabled: PerfS.acc["n.corridor"] = int(PerfS.acc.get("n.corridor", 0)) + 1


func _steer(e, distance: float) -> float:
	var target: float = float(e.get_meta("flow_target", e.lateral_offset))
	var direction := signf(distance)
	var route := _actor_curve(e)
	var ahead := _route_limit(e, e.s + direction * 0.35)
	# Prefer a full empty neighbouring lane, then the spaces BETWEEN lanes.
	var candidates := _near_route(ahead, STEERING_PER_BUCKET, route)
	if not _steering_clear(e, ahead, target, candidates) or not _steering_clear(e, e.s, target, candidates):
		var side := -1.0 if e.eid % 2 == 0 else 1.0
		var lane := clampi(roundi(e.lateral_offset / rank_offset(e.kind)), -1, 1)
		var options: Array = [0.0] if lane != 0 else [side * rank_offset(e.kind), -side * rank_offset(e.kind)]
		var found := false
		for offset: float in options:
			var varied := natural_lateral(e, offset)
			if _steering_clear(e, ahead, varied, candidates) and _steering_clear(e, e.s, varied, candidates):
				target = varied; found = true; break
			if _steering_clear(e, ahead, offset, candidates) and _steering_clear(e, e.s, offset, candidates):
				target = offset; found = true; break
		var retry_ok := not _indexed or _step_index - int(e.get_meta("corridor_step", -1000)) >= CORRIDOR_RETRY_STEPS
		if not found and retry_ok:
			if _indexed: e.set_meta("corridor_step", _step_index)
			PerfS.begin("l.corridor")
			_corridor_search_marker()
			# Tangent corridors fit between three frozen lanes without a
			# coarse lateral grid missing the narrow 0.07475..0.08525 gap.
			var best := INF
			var corridors := [-0.24, -0.08, 0.08, 0.24]
			for other in candidates:
				if (e is Object and other == e) or not other.alive or other.leaked or other.navigation == null or _route_gap(other, ahead, route) > 1.5: continue
				var separation := core_gap(e,other) + 0.0001
				corridors.append(clampf(other.lateral_offset - separation,-MAX_OFFSET,MAX_OFFSET))
				corridors.append(clampf(other.lateral_offset + separation,-MAX_OFFSET,MAX_OFFSET))
			# Cheapest first (stable on ties, the original scan order): the first clear corridor is the scan's answer.
			var order: Array = []
			for k in corridors.size():
				var off: float = corridors[k]
				order.append([absf(off-e.lateral_offset) + (0.0001 if off*side < 0.0 else 0.0), k, off])
			order.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
			var gathered := _gather_cores(e, position_on(e.s, 0.0, route), position_on(ahead, 0.0, route))
			for entry in order:
				var offset: float = entry[2]
				if _motion_clear_gathered(e, position_on(e.s, offset, route), position_on(ahead, offset, route), gathered):
					target = offset; best = entry[0]
					break
			PerfS.end("l.corridor")
		e.set_meta("flow_target", target)
	e.lane = clampi(roundi(target / rank_offset(e.kind)), -1, 1)
	return move_toward(e.lateral_offset, target, absf(distance) * LATERAL_PER_TILE)

func _squeeze(e, step: float) -> void:
	# A wide body can gently open an intermediate corridor by moving the edge
	# of a stopped neighbour. Its control timer and longitudinal s stay intact.
	var a := position_on(e.s,e.lateral_offset,_actor_curve(e))
	var b := position_on(_route_limit(e, e.s + step), e.lateral_offset, _actor_curve(e))
	for other in _near_route(e.s, STEERING_PER_BUCKET, _actor_curve(e)):
		if not _body_blocks(e,other,Vector2(a.x,a.z),Vector2(b.x,b.z)): continue
		var side := signf(other.lateral_offset-e.lateral_offset)
		if side == 0.0: side = -1.0 if e.eid % 2 == 0 else 1.0
		for direction in [side,-side]:
			var offset := clampf(other.lateral_offset+direction*absf(step),-MAX_OFFSET,MAX_OFFSET)
			var start := position_on(other.s,other.lateral_offset,_actor_curve(other))
			var finish := position_on(other.s,offset,_actor_curve(other))
			if offset != other.lateral_offset and _motion_clear(other,start,finish):
				_observe(other,start,finish)
				other.lateral_offset = offset
				other.position = finish
				_detach_rank(other)
				if _indexed: _core_relocate(other)
				break

func _observe(e, before: Vector3, after: Vector3) -> void:
	if motion_observer.is_valid(): motion_observer.call(e,before,after)

func _walk(e, distance: float, forced: bool) -> void:
	var steps := maxi(1, ceili(absf(distance) / WALK_STEP))
	if PerfS.enabled: PerfS.acc["n.substeps"] = int(PerfS.acc.get("n.substeps", 0)) + steps
	var step := distance / steps
	var route := _actor_curve(e)
	if not forced and steps > 1 and not motion_observer.is_valid() and _isolated(e, distance):
		# nothing can block or steer it: the sub-step loop's result in one step
		var target: float = float(e.get_meta("flow_target", e.lateral_offset))
		e.lane = clampi(roundi(target / rank_offset(e.kind)), -1, 1)
		e.lateral_offset = move_toward(e.lateral_offset, target, absf(distance) * LATERAL_PER_TILE)
		e.s = _route_limit(e, e.s + distance)
		e.position = position_on(e.s, e.lateral_offset, route)
		if _indexed: _core_relocate(e)
		if PerfS.enabled: PerfS.acc["n.isolated"] = int(PerfS.acc.get("n.isolated", 0)) + 1
		return
	for _i in steps:
		var start := position_on(e.s, e.lateral_offset, _actor_curve(e))
		PerfS.begin("l.steer")
		var offset := _steer(e, step)
		PerfS.end("l.steer")
		var next := _route_limit(e, e.s + step)
		PerfS.begin("l.clear")
		var clear_now := _motion_clear(e, start, position_on(next,offset,route))
		PerfS.end("l.clear")
		if clear_now:
			_observe(e,start,position_on(next,offset,route))
			e.s = next; e.lateral_offset = offset
			e.position = position_on(e.s,e.lateral_offset,_actor_curve(e))
			if _indexed: _core_relocate(e)
			continue
		if not forced: _detach_rank(e)
		# Lateral-only escape preserves the solid core instead of crossing a body.
		var escaped := false
		var preferred := signf(float(e.get_meta("flow_target",0.0))-e.lateral_offset)
		if preferred == 0.0: preferred = -1.0 if e.eid % 2 == 0 else 1.0
		for side in [preferred, -preferred]:
			var shift := clampf(e.lateral_offset + side * absf(step), -MAX_OFFSET, MAX_OFFSET)
			if shift != e.lateral_offset and _motion_clear(e, start, position_on(e.s,shift,route)):
				_observe(e,start,position_on(e.s,shift,route))
				e.lateral_offset = shift; escaped = true
				e.position = position_on(e.s,shift,route)
				if _indexed: _core_relocate(e)
				e.set_meta("flow_target",shift)
				break
		if forced:
			# An impulse has no walking speed limit. Find a free corridor around
			# the packed rear, first slide sideways, then deliver the full step.
			for i in range(-16,17):
				var shift := i * MAX_OFFSET / 16.0
				var side_pos := position_on(e.s,shift,route)
				if _motion_clear(e,start,side_pos) and _motion_clear(e,side_pos,position_on(next,shift,route)):
					_observe(e,start,side_pos)
					_observe(e,side_pos,position_on(next,shift,route))
					e.lateral_offset = shift; e.s = next; escaped = true
					e.position = position_on(next,shift,route)
					if _indexed: _core_relocate(e)
					break
			if e.s != next:
				# Extremely dense impulse: move the contacted cores with the shove.
				# Recipients are translated along the route, not tunnelled through.
				_shove(e, step)
				e.s = next
				e.position = position_on(e.s,e.lateral_offset,_actor_curve(e))
				if _indexed: _core_relocate(e)
		else:
			PerfS.begin("l.squeeze")
			_squeeze(e,step)
			PerfS.end("l.squeeze")
			if not escaped: break

func _shove(e, step: float) -> void:
	# Contact cascade uses local core cells. An invalid saturated cell is
	# visited once as a block, so even a pathological shove cannot rescan n² pairs.
	# Each contacted actor translates the same route distance and keeps its lane.
	var queue := [e]; var seen := {e: true}
	var saturated_seen := {}
	var i := 0
	while i < queue.size():
		var actor = queue[i]; i += 1
		var a := position_on(actor.s,actor.lateral_offset,_actor_curve(actor))
		var b := position_on(_route_limit(actor, actor.s + step),actor.lateral_offset,_actor_curve(actor))
		var margin := (radius(actor.kind)+0.126)*CORE_RATIO*2.0
		var low := Vector2i(floori((minf(a.x,b.x)-margin)/CORE_CELL),floori((minf(a.z,b.z)-margin)/CORE_CELL))
		var high := Vector2i(floori((maxf(a.x,b.x)+margin)/CORE_CELL),floori((maxf(a.z,b.z)+margin)/CORE_CELL))
		for x in range(low.x,high.x+1):
			for y in range(low.y,high.y+1):
				var key := Vector2i(x,y)
				var actors: Array = _cores.get(key,[])
				var saturated := actors.size()>CORE_BUCKET_LIMIT
				if RoadRoute.is_network(_actor_curve(actor)):
					saturated = false
				if saturated and saturated_seen.has(key): continue
				if saturated: saturated_seen[key] = true
				for other in actors:
					if seen.has(other) or not other.alive or other.leaked or other.navigation == null: continue
					if not saturated and not _body_blocks(actor,other,Vector2(a.x,a.z),Vector2(b.x,b.z)): continue
					seen[other] = true; queue.append(other)
	for j in range(queue.size()-1,0,-1):
		var other = queue[j]
		var before: float = other.s
		if other.has_meta("army_rank"): other.remove_meta("army_rank")
		if game.has_method("on_enemy_killed"):
			# Secondary shove distance must reach bleed and field membership too.
			var navigation = other.navigation
			other.navigation = null
			game.combat.move(other,-step,true)
			other.navigation = navigation
		else:
			other.s = _route_limit(other, other.s + step)
			other.position = position_on(other.s,other.lateral_offset,_actor_curve(other))
		_relocate(other,before)

## Smooth soft-core bypass; a momentary lateral adjustment may shorten one walking step.
func advance(e, distance: float) -> float:
	if distance < 0.0: return force_advance(e, distance)
	if distance == 0.0: return 0.0
	_dissolve_rank(e)
	var start: float = e.s
	# Route space is exact on straight road only: near a bend (inner lines are shorter in the world) the exact swept
	# walker takes over, from just before the bend until just after it.
	# 4 Dec: the first tile after the spawn also uses the exact walker — the flow packed the admission queue
	# differently and later spawns entered up to 0.6 tiles ahead (army_waves "wholly from its one camp")
	if use_flow and _indexed and float(e.s) - float(e.get("spawn_s") if e.get("spawn_s") != null else -INF) > FLOW_SPAWN_ZONE \
			and not _near_corner(e, distance):
		_flow(e, distance)
	else:
		_walk(e, distance, false)
	_relocate(e, start)
	return e.s - start


# ---------------------------------------------------------------------------------------------------------------------
# Route-space interval flow (3 Dec, user: "move the enemies to a healthier, nicer algorithm that does not search all the
# time"). Every body ahead within a short window is an interval on the road's cross-section; the free gaps between them
# are computed directly (sorted intervals, no sampling) and the walker heads for the gap nearest its wish, then advances
# in ONE step up to the first body that still overlaps its lateral span. No sub-steps, no 2D sweeps, no corridor trials:
# the cost per actor is its few neighbours, and 3× speed costs the same as 1×. Distances are route tiles (s and lateral
# offset share the scale; positions are route point + offset). Forced moves (pushes) keep the exact swept walker.
var use_flow := true
const FLOW_LOOK := 0.55             # tiles ahead whose bodies shape the lateral choice
const FLOW_SEG := 0.25              # longest straight segment of one walk (normal frames move 0.02–0.15 tiles)
const FLOW_CORNER_PAD := 1.18
const FLOW_SPAWN_ZONE := 1.0          # tiles after the spawn point walked by the exact walker (admission contract)       # route-space spacing near a bend is inflated (inner lines are shorter in the world)


func _near_corner(e, distance: float) -> bool:
	var route := _actor_curve(e)
	if not _corners.has(route):
		_corners[route] = _build_corners(route)
	var rc: Dictionary = _corners[route]
	var s0: float = e.s
	var lo := s0 - 0.35
	var hi := s0 + distance + FLOW_LOOK + 0.35
	for key in range(floori(lo) - 1, ceili(hi) + 2):
		if rc.has(key):
			var cs: float = float(rc[key].s)
			if cs + CORNER_RADIUS >= lo and cs - CORNER_RADIUS <= hi:
				return true
	return false


## Exactly the actors the flow window can use (route buckets overlapping [s0 - FLOW_REACH, s0 + distance + FLOW_LOOK +
## FLOW_REACH]) instead of the ±1.5-tile broad phase: the per-body window test that follows is unchanged, so the
## neighbour set — and every decision — is identical, with a fraction of the scanning in dense crowds.
const FLOW_REACH := 0.2            # > the widest combined core (boss + boss) × corner pad
func _flow_candidates(s0: float, distance: float, route: Curve3D) -> Array:
	var network := RoadRoute.is_network(route)
	var offset := float(route.point_count - 1) if network else 0.0
	var out: Array = []
	for bucket in range(floori(s0 - FLOW_REACH - offset), floori(s0 + distance + FLOW_LOOK + FLOW_REACH - offset) + 1):
		var key: Variant = Vector2i(int(route.get_meta("road")), bucket) if network else bucket
		out.append_array(_route_buckets.get(key, []))
	return out


func _flow_core(e) -> float:
	return radius(e.kind) * CORE_RATIO


func _corner_pad(s: float, route: Curve3D) -> float:
	if not _corners.has(route):
		_corners[route] = _build_corners(route)
	var rc: Dictionary = _corners[route]
	var b := roundi(s)
	for key in range(b - 1, b + 2):
		if rc.has(key) and absf(s - float(rc[key].s)) < CORNER_RADIUS + 0.2:
			return FLOW_CORNER_PAD
	return 1.0


func _flow(e, distance: float) -> void:
	var route := _actor_curve(e)
	var s0: float = e.s
	var off0: float = e.lateral_offset
	var core_e := _flow_core(e)
	var pad := _corner_pad(s0, route)
	# 1. neighbours in route space: [ds, lateral, combined core]
	var near: Array = []
	for other in _flow_candidates(s0, distance, route):
		if other == e or not other.alive or other.leaked or other.navigation == null: continue
		var os: float = float(other.s) if _actor_curve(other) == route or not RoadRoute.is_network(route) else RoadRoute.project(_actor_curve(other), float(other.s), route)
		if os == INF: continue
		var ds := os - s0
		var rr := (core_e + _flow_core(other)) * pad
		if ds < -rr or ds > distance + FLOW_LOOK + rr: continue
		near.append([ds, float(other.lateral_offset), rr, other])
	# an invalid pile (three or more cores already interpenetrating this one) is conservatively solid, like a saturated
	# core cell in the swept walker: nothing tunnels out of it
	var inside := 0
	for n in near:
		if Vector2(n[0], n[1] - off0).length_squared() < n[2] * n[2]: inside += 1
	if inside >= 3:
		return
	# 2. lateral wish: the free gap nearest the flow target (bodies ahead in the look window block their whole core span)
	var wish: float = float(e.get_meta("flow_target", off0))
	var spans: Array = []
	for n in near:
		if n[0] > 0.0:
			spans.append([n[1] - n[2], n[1] + n[2]])
	var target := wish
	if not spans.is_empty():
		target = _nearest_gap(spans, wish, off0, core_e, e)
		if target != wish:
			e.set_meta("flow_target", target)
	# 3+4. walk in straight route-space segments of at most FLOW_SEG tiles (one segment in normal play; long test
	# moves bend like the old easing): each segment eases the lateral towards the target at LATERAL_PER_TILE, clamps
	# it at the edge of bodies beside the walker, and advances as far as the straight segment stays out of every core
	# (binary search). A blocked walker can still slide sideways.
	var cur_s := 0.0
	var cur_off := off0
	var remaining := distance
	while remaining > 1e-9:
		var seg := minf(remaining, FLOW_SEG)
		var goal := move_toward(cur_off, target, seg * LATERAL_PER_TILE)
		for n in near:
			var dsr: float = n[0] - cur_s
			var rr: float = n[2]
			if absf(dsr) >= rr: continue
			var half := sqrt(maxf(rr * rr - dsr * dsr, 0.0))
			var lo: float = n[1] - half
			var hi: float = n[1] + half
			if cur_off <= lo and goal > lo: goal = minf(goal, lo)
			elif cur_off >= hi and goal < hi: goal = maxf(goal, hi)
			elif cur_off > lo and cur_off < hi:
				if cur_off <= n[1] and goal > cur_off: goal = cur_off
				elif cur_off >= n[1] and goal < cur_off: goal = cur_off
		goal = clampf(goal, -MAX_OFFSET, MAX_OFFSET)
		var bodies: Array = []
		for n in near:
			var dsr: float = n[0] - cur_s
			if dsr > -n[2] and dsr - n[2] <= seg:
				bodies.append([dsr, n[1], n[2]])
		var adv := seg
		if not _segment_clear(bodies, cur_off, adv, goal):
			var lo2 := 0.0
			var hi2 := seg
			for _i in 10:
				var mid := (lo2 + hi2) * 0.5
				if _segment_clear(bodies, cur_off, mid, goal): lo2 = mid
				else: hi2 = mid
			adv = lo2
			if not _segment_clear(bodies, cur_off, adv, goal):
				goal = cur_off
				if _segment_clear(bodies, cur_off, seg, cur_off):
					adv = seg
				else:
					lo2 = 0.0
					hi2 = seg
					for _i in 10:
						var mid := (lo2 + hi2) * 0.5
						if _segment_clear(bodies, cur_off, mid, cur_off): lo2 = mid
						else: hi2 = mid
					adv = lo2 if _segment_clear(bodies, cur_off, lo2, cur_off) else 0.0
		cur_s += adv
		cur_off = goal
		if adv < seg:
			break
		remaining -= seg
	var adv := cur_s
	var new_off := cur_off
	var before_pos: Vector3 = e.position
	e.lane = clampi(roundi(target / rank_offset(e.kind)), -1, 1)
	e.lateral_offset = new_off
	e.s = _route_limit(e, s0 + adv)
	e.position = position_on(e.s, e.lateral_offset, route)
	_observe(e, before_pos, e.position)
	if _indexed: _core_relocate(e)
	if adv < distance * 0.25 and absf(new_off - off0) < 0.0005:
		_flow_squeeze(e, near, distance)


## True when the route-space segment (0, off0) -> (adv, off1) keeps out of every neighbour core in `bodies`
## ([ds, lateral, combined core]); bodies already overlapping the start may only be left, never entered deeper.
func _segment_clear(bodies: Array, off0: float, adv: float, off1: float) -> bool:
	var a := Vector2(0.0, off0)
	var b := Vector2(adv, off1)
	var d := b - a
	var dd := d.length_squared()
	for n in bodies:
		var c := Vector2(n[0], n[1])
		var rr: float = n[2]
		var r2 := rr * rr - 1e-9
		if a.distance_squared_to(c) < r2:
			# inside already (a tolerated legacy overlap): only an outward step is allowed
			if dd > 1e-12 and (c - a).dot(d) > 0.0: return false
			continue
		var t := 0.0 if dd <= 1e-12 else clampf((c - a).dot(d) / dd, 0.0, 1.0)
		if (a + d * t).distance_squared_to(c) < r2: return false
	return true


## The free gap (in [-MAX_OFFSET, MAX_OFFSET], shrunk by the walker's own core) closest to `wish`; if `wish` lies in a
## gap it is kept. Ties go to the walker's natural side (eid parity) so a crowd splits instead of all choosing one side.
func _nearest_gap(spans: Array, wish: float, current: float, core: float, e) -> float:
	spans.sort_custom(func(a, b): return a[0] < b[0])
	var merged: Array = []
	for sp in spans:
		if not merged.is_empty() and sp[0] <= merged.back()[1]:
			merged.back()[1] = maxf(merged.back()[1], sp[1])
		else:
			merged.append([sp[0], sp[1]])
	var lo := -MAX_OFFSET
	var best := wish
	var best_cost := INF
	var side := -1.0 if int(e.eid) % 2 == 0 else 1.0
	var gaps: Array = []
	for m in merged:
		gaps.append([lo, m[0]])
		lo = maxf(lo, m[1])
	gaps.append([lo, MAX_OFFSET])
	for g in gaps:
		# spans already hold both cores (walker + body), so a gap is exactly where the walker's centre may stand
		var a: float = g[0]
		var b: float = g[1]
		if b < a: continue
		var pick := clampf(wish, a, b)
		if pick == wish: return wish
		var cost := absf(pick - current) + (0.0001 if (pick - current) * side < 0.0 else 0.0)
		if cost < best_cost:
			best_cost = cost
			best = pick
	return best


## A walker stuck behind a stopped body nudges that body sideways (towards its own free side) by the walker's step,
## so wide bodies open a corridor past frozen ones (the old squeeze), never into a third body.
func _flow_squeeze(e, near: Array, distance: float) -> void:
	var blocker = null
	var best := INF
	for n in near:
		if n[0] > 0.0 and n[0] < best and absf(n[1] - e.lateral_offset) < n[2]:
			best = n[0]
			blocker = n[3]
	if blocker == null or blocker.speed_factor(game.now) > 0.05:
		return
	var side := signf(blocker.lateral_offset - e.lateral_offset)
	if side == 0.0: side = -1.0 if int(e.eid) % 2 == 0 else 1.0
	for dir in [side, -side]:
		var offset := clampf(float(blocker.lateral_offset) + dir * absf(distance), -MAX_OFFSET, MAX_OFFSET)
		if offset == blocker.lateral_offset: continue
		var start := position_on(blocker.s, blocker.lateral_offset, _actor_curve(blocker))
		var finish := position_on(blocker.s, offset, _actor_curve(blocker))
		if _motion_clear(blocker, start, finish):
			_observe(blocker, start, finish)
			blocker.lateral_offset = offset
			blocker.position = finish
			_detach_rank(blocker)
			if _indexed: _core_relocate(blocker)
			return

## Billboards use a compact fixed width. If projection aligns neighbours, lift the later bar just enough.
## World separation alone cannot guarantee screen separation at every allowed yaw and zoom.
## Placed rects are bucketed by screen column (BAR_COLUMN px; audit 2026-11-26 P01): a rect is only tested against
## bars that share one of its columns, the only ones it can overlap — same result as testing all of them.
const BAR_COLUMN := 48.0


func layout_bars() -> void:
	var columns := {}                    # column index -> Array of placed Rect2
	var view: Rect2 = game.get_viewport().get_visible_rect().grow(64.0)   # 3 Dec CPU pass: off-screen bars need no lift
	for e in game.enemies:
		if not e.alive or not e.visible or e.hp_back == null:
			continue
		e.hp_back.position.y = e.bar_home
		e.hp_bar.position.y = e.bar_home
		if e.shield_bar != null:
			e.shield_bar.position.y = e.bar_home
		if not e.hp_back.visible:
			continue
		var p: Vector3 = e.hp_back.global_position
		if game.cam.is_position_behind(p): continue
		var screen: Vector2 = game.cam.unproject_position(p)
		if not view.has_point(screen): continue
		var up: Vector2 = game.cam.unproject_position(p + Vector3.UP)
		var pixels_per_unit := absf(up.y - screen.y)
		var scale: float = game.get_viewport().get_visible_rect().size.y / game.cam.size
		var size: Vector2 = (e.hp_back.mesh as QuadMesh).size * scale
		var left := screen.x - size.x * 0.5
		var right := screen.x + size.x * 0.5
		if e.shield_bar != null and e.shield_bar.visible:
			var quad := e.shield_bar.mesh as QuadMesh
			right = maxf(right, screen.x + (quad.center_offset.x + quad.size.x * 0.5) * scale)
		var rect := Rect2(left, screen.y - size.y * 0.5, right - left, size.y).grow(1.0)
		var lift := 0.0
		var c0 := floori(rect.position.x / BAR_COLUMN)
		var c1 := floori(rect.end.x / BAR_COLUMN)
		var near: Array = []
		var seen := {}
		for c in range(c0, c1 + 1):
			for other in columns.get(c, []):
				if not seen.has(other):
					seen[other] = true
					near.append(other)
		for iteration in near.size() + 1:
			var shift := 0.0
			for other in near:
				if rect.intersects(other): shift = maxf(shift, rect.end.y - other.position.y + 1.0)
			if shift <= 0.0: break
			rect.position.y -= shift
			lift += shift
		var local_lift := lift / maxf(0.001, pixels_per_unit * e.global_basis.y.length())
		e.hp_back.position.y += local_lift
		e.hp_bar.position.y += local_lift
		if e.shield_bar != null:
			e.shield_bar.position.y += local_lift
		e.bar_screen_rect = rect
		for c in range(c0, c1 + 1):
			if not columns.has(c):
				columns[c] = []
			columns[c].append(rect)
