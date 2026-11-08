extends RefCounted
## Runtime navigation only. `s` remains centre-route distance in tiles, including forced moves.
## One-tile paths fit three 0.16-tile-spaced lanes; model footprints stay within the tile union.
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

var game
var curve: Curve3D
var corners: Array = []
var corner_at: Dictionary = {}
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

func begin_step() -> void:
	_route_buckets.clear()
	_rank_members.clear()
	_bucket_slots.clear()
	_cores.clear(); _core_slots.clear(); _core_keys.clear()
	for e in game.enemies:
		if not e.alive or e.leaked:
			continue
		var bucket := floori(e.s)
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

func _relocate(e, previous_s: float) -> void:
	if _indexed: _core_relocate(e)
	if not _indexed or floori(previous_s) == floori(e.s):
		return
	var old: Array = _route_buckets.get(floori(previous_s), [])
	var slot: int = _bucket_slots[e]
	var last = old.back()
	old[slot] = last
	_bucket_slots[last] = slot
	old.pop_back()
	var bucket := floori(e.s)
	if not _route_buckets.has(bucket): _route_buckets[bucket] = []
	_bucket_slots[e] = _route_buckets[bucket].size()
	_route_buckets[bucket].append(e)

func _near_route(s: float, per_bucket: int = 0) -> Array:
	if not _indexed:
		return game.enemies
	var candidates: Array = []
	# Includes both ends of the original abs(other.s - s) <= 1.5 test.
	for bucket in range(floori(s - 1.5), floori(s + 1.5) + 1):
		var actors: Array = _route_buckets.get(bucket, [])
		candidates.append_array(actors if per_bucket == 0 else actors.slice(0, per_bucket))
	return candidates

## A whole rank leaves together. The small lateral clearance lets sequential movement
## turn through a corner without adjacent circumscribed footprints pinning one another.
static func rank_offset(kind: String) -> float:
	return maxf(OFFSET + 0.01, radius(kind) * 2.0 + 0.03)

var _last_blocker = null
var _last_blocker_s := -1.0

func admit_rank(kind: String, count: int, s: float) -> Array:
	var slots: Array = [0] if count == 1 else ([-1, 1] if count == 2 else [-1, 0, 1])
	var free := true
	var candidate := {"kind": kind}
	for slot in slots:
		var p := position_at(s, float(slot) * rank_offset(kind))
		if not _motion_clear(candidate, p, p):
			free = false
			break
	if free:
		_last_blocker = null
		_last_blocker_s = -1.0
		return slots

	var closest_other = null
	var closest_dist := 999.0
	for other in _near_route(s):
		if not other.alive or other.leaked:
			continue
		if absf(other.s - s) <= 1.5:
			var d := absf(other.s - s)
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
func rank_entry(kind: String, slots: Array, entry: float) -> float:
	var candidate := {"kind": kind}
	for row in range(game.enemies.size()+1):
		var at := entry + row * 0.2
		var free := true
		for slot in slots:
			var p := position_at(at,float(slot)*rank_offset(kind))
			if not _motion_clear(candidate,p,p): free = false; break
		if free: return at
	return entry # unreachable: each occupied row contains at least one existing actor

func _init(g) -> void:
	game = g
	curve = g.wb.curve
	var distance := 0.0
	for i in range(1, curve.point_count - 1):
		var p := curve.get_point_position(i)
		var incoming := p - curve.get_point_position(i - 1)
		var outgoing := curve.get_point_position(i + 1) - p
		distance += incoming.length() * 0.5
		if incoming.normalized().dot(outgoing.normalized()) < 0.99:
			var corner := {"s": distance, "p": p, "a": incoming.normalized(), "b": outgoing.normalized()}
			corners.append(corner)
			corner_at[roundi(distance)] = corner

# position_at is pure for one route. Movement, sync and the visual refresh ask for the
# same point in a row; a one-entry memo returns the identical vector.
var _memo_s := NAN
var _memo_offset := NAN
var _memo_p := Vector3.ZERO

func position_at(s: float, offset: float) -> Vector3:
	if s == _memo_s and offset == _memo_offset:
		return _memo_p
	_memo_p = _position_at(s, offset)
	_memo_s = s
	_memo_offset = offset
	return _memo_p

func _position_at(s: float, offset: float) -> Vector3:
	var p := curve.sample_baked(clampf(s * 2.0, 0.0, curve.get_baked_length()))
	var tangent := curve.sample_baked(clampf(s * 2.0 + 0.04, 0.0, curve.get_baked_length())) - curve.sample_baked(maxf(0.0, s * 2.0 - 0.04))
	# Classic's diagonal apron entry gives every bend a fractional distance. Its
	# smoothing window can cross a rounded bucket boundary; inspect both neighbours.
	var bucket := roundi(s)
	for key in range(bucket - 1, bucket + 2):
		if not corner_at.has(key): continue
		var c: Dictionary = corner_at[key]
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
	var p := position_at(s, offset)
	var own_radius := radius(e.kind)
	for other in _near_route(s):
		if (e is Object and other == e) or not other.alive or other.leaked or other.navigation == null:
			continue
		if absf(other.s - s) > 1.5:
			continue
		var separation := (maxf(MIN_GAP, own_radius + radius(other.kind) + 0.02) - 0.00001) * 2.0
		if Vector2(p.x - other.position.x, p.z - other.position.z).length_squared() < separation * separation:
			return false
	return true

## Prefer a free entry lane; when all are occupied, release with temporary overlap.
func admission(kind: String, s: float) -> int:
	var offsets := [0] if kind == "boss" else [-1, 0, 1, 0]
	for i in offsets.size():
		var lane: int = offsets[(serial + i) % offsets.size()]
		var candidate := {"kind": kind}
		var p := position_at(s, lane * OFFSET)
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
	var p := position_at(e.s, e.lateral_offset)
	var key := Vector2i(floori(p.x / CORE_CELL), floori(p.z / CORE_CELL))
	if not _cores.has(key): _cores[key] = []
	_core_keys[e] = key
	_core_slots[e] = _cores[key].size()
	_cores[key].append(e)

func _core_relocate(e) -> void:
	var key: Vector2i = _core_keys[e]
	var p := position_at(e.s,e.lateral_offset)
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

## Exact forced route displacement, with the same lateral bypass instead of body tunnelling.
func force_advance(e, distance: float) -> float:
	var start: float = e.s
	if e.has_meta("army_rank"): e.remove_meta("army_rank")
	var goal := maxf(0.0, start + distance)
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
	var p := position_at(s, offset)
	for other in candidates:
		if (e is Object and other == e) or not other.alive or other.leaked or other.navigation == null or absf(other.s - s) > 1.5: continue
		var separation := (gap(e, other) - 0.00001) * 2.0
		if Vector2(p.x - other.position.x, p.z - other.position.z).length_squared() < separation * separation:
			return false
	return true

func _steer(e, distance: float) -> float:
	var target: float = float(e.get_meta("flow_target", e.lateral_offset))
	var direction := signf(distance)
	var ahead: float = maxf(0.0, e.s + direction * 0.35)
	# Prefer a full empty neighbouring lane, then the spaces BETWEEN lanes.
	var candidates := _near_route(ahead, STEERING_PER_BUCKET)
	if not _steering_clear(e, ahead, target, candidates) or not _steering_clear(e, e.s, target, candidates):
		var side := -1.0 if e.eid % 2 == 0 else 1.0
		var lane := clampi(roundi(e.lateral_offset / rank_offset(e.kind)), -1, 1)
		var options: Array = [0.0] if lane != 0 else [side * rank_offset(e.kind), -side * rank_offset(e.kind)]
		var found := false
		for offset: float in options:
			if _steering_clear(e, ahead, offset, candidates) and _steering_clear(e, e.s, offset, candidates):
				target = offset; found = true; break
		if not found:
			# Tangent corridors fit between three frozen lanes without a
			# coarse lateral grid missing the narrow 0.07475..0.08525 gap.
			var best := INF
			var corridors := [-0.24, -0.08, 0.08, 0.24]
			for other in candidates:
				if (e is Object and other == e) or not other.alive or other.leaked or other.navigation == null or absf(other.s-ahead)>1.5: continue
				var separation := core_gap(e,other) + 0.0001
				corridors.append(clampf(other.lateral_offset - separation,-MAX_OFFSET,MAX_OFFSET))
				corridors.append(clampf(other.lateral_offset + separation,-MAX_OFFSET,MAX_OFFSET))
			for offset: float in corridors:
				var a := position_at(e.s, offset)
				var b := position_at(ahead, offset)
				var cost: float = absf(offset-e.lateral_offset) + (0.0001 if offset*side < 0.0 else 0.0)
				if cost < best and _motion_clear(e,a,b):
					target = offset; best = cost
		e.set_meta("flow_target", target)
	e.lane = clampi(roundi(target / rank_offset(e.kind)), -1, 1)
	return move_toward(e.lateral_offset, target, absf(distance) * LATERAL_PER_TILE)

func _squeeze(e, step: float) -> void:
	# A wide body can gently open an intermediate corridor by moving the edge
	# of a stopped neighbour. Its control timer and longitudinal s stay intact.
	var a := position_at(e.s,e.lateral_offset)
	var b := position_at(maxf(0.0,e.s+step),e.lateral_offset)
	for other in _near_route(e.s,STEERING_PER_BUCKET):
		if not _body_blocks(e,other,Vector2(a.x,a.z),Vector2(b.x,b.z)): continue
		var side := signf(other.lateral_offset-e.lateral_offset)
		if side == 0.0: side = -1.0 if e.eid % 2 == 0 else 1.0
		for direction in [side,-side]:
			var offset := clampf(other.lateral_offset+direction*absf(step),-MAX_OFFSET,MAX_OFFSET)
			var start := position_at(other.s,other.lateral_offset)
			var finish := position_at(other.s,offset)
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
	var step := distance / steps
	for _i in steps:
		var start := position_at(e.s, e.lateral_offset)
		var offset := _steer(e, step)
		var next := maxf(0.0, e.s + step)
		if _motion_clear(e, start, position_at(next,offset)):
			_observe(e,start,position_at(next,offset))
			e.s = next; e.lateral_offset = offset
			e.position = position_at(e.s,e.lateral_offset)
			if _indexed: _core_relocate(e)
			continue
		if not forced: _detach_rank(e)
		# Lateral-only escape preserves the solid core instead of crossing a body.
		var escaped := false
		var preferred := signf(float(e.get_meta("flow_target",0.0))-e.lateral_offset)
		if preferred == 0.0: preferred = -1.0 if e.eid % 2 == 0 else 1.0
		for side in [preferred, -preferred]:
			var shift := clampf(e.lateral_offset + side * absf(step), -MAX_OFFSET, MAX_OFFSET)
			if shift != e.lateral_offset and _motion_clear(e, start, position_at(e.s,shift)):
				_observe(e,start,position_at(e.s,shift))
				e.lateral_offset = shift; escaped = true
				e.position = position_at(e.s,shift)
				if _indexed: _core_relocate(e)
				e.set_meta("flow_target",shift)
				break
		if forced:
			# An impulse has no walking speed limit. Find a free corridor around
			# the packed rear, first slide sideways, then deliver the full step.
			for i in range(-16,17):
				var shift := i * MAX_OFFSET / 16.0
				var side_pos := position_at(e.s,shift)
				if _motion_clear(e,start,side_pos) and _motion_clear(e,side_pos,position_at(next,shift)):
					_observe(e,start,side_pos)
					_observe(e,side_pos,position_at(next,shift))
					e.lateral_offset = shift; e.s = next; escaped = true
					e.position = position_at(next,shift)
					if _indexed: _core_relocate(e)
					break
			if e.s != next:
				# Extremely dense impulse: move the contacted cores with the shove.
				# Recipients are translated along the route, not tunnelled through.
				_shove(e, step)
				e.s = next
				e.position = position_at(e.s,e.lateral_offset)
				if _indexed: _core_relocate(e)
		else:
			_squeeze(e,step)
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
		var a := position_at(actor.s,actor.lateral_offset)
		var b := position_at(maxf(0.0,actor.s+step),actor.lateral_offset)
		var margin := (radius(actor.kind)+0.126)*CORE_RATIO*2.0
		var low := Vector2i(floori((minf(a.x,b.x)-margin)/CORE_CELL),floori((minf(a.z,b.z)-margin)/CORE_CELL))
		var high := Vector2i(floori((maxf(a.x,b.x)+margin)/CORE_CELL),floori((maxf(a.z,b.z)+margin)/CORE_CELL))
		for x in range(low.x,high.x+1):
			for y in range(low.y,high.y+1):
				var key := Vector2i(x,y)
				var actors: Array = _cores.get(key,[])
				var saturated := actors.size()>CORE_BUCKET_LIMIT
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
			other.s = maxf(0.0,other.s+step)
			other.position = position_at(other.s,other.lateral_offset)
		_relocate(other,before)

## Smooth soft-core bypass; a momentary lateral adjustment may shorten one walking step.
func advance(e, distance: float) -> float:
	if distance < 0.0: return force_advance(e, distance)
	if distance == 0.0: return 0.0
	_dissolve_rank(e)
	var start: float = e.s
	_walk(e, distance, false)
	_relocate(e, start)
	return e.s - start

## Billboards use a compact fixed width. If projection aligns neighbours, lift the later bar just enough.
## World separation alone cannot guarantee screen separation at every allowed yaw and zoom.
func layout_bars() -> void:
	var occupied: Array[Rect2] = []
	for e in game.enemies:
		if not e.alive or not e.visible or e.hp_back == null:
			continue
		e.hp_back.position.y = e.bar_home
		e.hp_bar.position.y = e.bar_home
		if not e.hp_back.visible:
			continue
		var p: Vector3 = e.hp_back.global_position
		if game.cam.is_position_behind(p): continue
		var screen: Vector2 = game.cam.unproject_position(p)
		var up: Vector2 = game.cam.unproject_position(p + Vector3.UP)
		var pixels_per_unit := absf(up.y - screen.y)
		var size: Vector2 = (e.hp_back.mesh as QuadMesh).size * game.get_viewport().get_visible_rect().size.y / game.cam.size
		var rect := Rect2(screen - size * 0.5, size).grow(1.0)
		var lift := 0.0
		for iteration in game.enemies.size() + 1:
			var shift := 0.0
			for other in occupied:
				if rect.intersects(other): shift = maxf(shift, rect.end.y - other.position.y + 1.0)
			if shift <= 0.0: break
			rect.position.y -= shift
			lift += shift
		var local_lift := lift / maxf(0.001, pixels_per_unit * e.global_basis.y.length())
		e.hp_back.position.y += local_lift
		e.hp_bar.position.y += local_lift
		e.bar_screen_rect = rect
		occupied.append(rect)
