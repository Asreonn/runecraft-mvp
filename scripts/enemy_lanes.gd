extends RefCounted
## Runtime navigation only. `s` remains centre-route distance in tiles, including forced moves.
## One-tile paths fit three 0.16-tile-spaced lanes; model footprints stay within the tile union.
const COUNT := 3
const OFFSET := 0.16
const MIN_GAP := 0.16
const MODEL_SCALE := 0.28
const CORNER_RADIUS := 0.4
const RADII := {"normal": 0.062, "fast": 0.053, "brute": 0.088, "boss": 0.126}
const MAX_RADIUS := 0.126 # max(RADII) and the 0.10 fallback

var game
var curve: Curve3D
var corners: Array = []
var corner_at: Dictionary = {}
var serial := 0
var rank_serial := 0

# A step-local route broad phase. clear_at's exact world-space predicate is unchanged.
# Outside game._process (fixtures, direct spawns and VFX callbacks), use the live scan.
var _indexed := false
var _route_buckets: Dictionary = {}
var _rank_members: Dictionary = {}
var _sweep_actor
var _sweep_s := PackedFloat64Array()
var _sweep_positions: Array[Vector2] = []
var _sweep_clearance2 := PackedFloat64Array()

func begin_step() -> void:
	_route_buckets.clear()
	_rank_members.clear()
	for e in game.enemies:
		if not e.alive or e.leaked:
			continue
		var bucket := floori(e.s)
		if not _route_buckets.has(bucket): _route_buckets[bucket] = []
		_route_buckets[bucket].append(e)
		if e.has_meta("army_rank"):
			var rank: int = int(e.get_meta("army_rank"))
			if not _rank_members.has(rank): _rank_members[rank] = []
			_rank_members[rank].append(e)
	_indexed = true

func end_step() -> void:
	_indexed = false
	_route_buckets.clear()
	_rank_members.clear()

func _relocate(e, previous_s: float) -> void:
	if not _indexed or floori(previous_s) == floori(e.s):
		return
	var old: Array = _route_buckets.get(floori(previous_s), [])
	old.erase(e)
	var bucket := floori(e.s)
	if not _route_buckets.has(bucket): _route_buckets[bucket] = []
	_route_buckets[bucket].append(e)

func _near_route(s: float) -> Array:
	if not _indexed:
		return game.enemies
	var candidates: Array = []
	# Includes both ends of the original abs(other.s - s) <= 1.5 test.
	for bucket in range(floori(s - 1.5), floori(s + 1.5) + 1):
		candidates.append_array(_route_buckets.get(bucket, []))
	return candidates

## A whole rank leaves together. The small lateral clearance lets sequential movement
## turn through a corner without adjacent circumscribed footprints pinning one another.
static func rank_offset(kind: String) -> float:
	return maxf(OFFSET + 0.01, radius(kind) * 2.0 + 0.03)

func admit_rank(kind: String, count: int, s: float) -> Array:
	var lanes: Array = [0] if count == 1 else ([-1, 1] if count == 2 else [-1, 0, 1])
	for lane in lanes:
		if not clear_at({"kind": kind}, s, float(lane) * rank_offset(kind)):
			return []
	return lanes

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
	if _indexed and _sweep_actor == e:
		for i in _sweep_s.size():
			if absf(_sweep_s[i] - s) > 1.5: continue
			var at: Vector2 = _sweep_positions[i]
			if Vector2(p.x - at.x, p.z - at.y).length_squared() < _sweep_clearance2[i]:
				return false
		return true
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

## Only admit into an empty lane. A blocked camp keeps its next troop inside (never loses it).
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
	return 99

## Swept, small substeps prevent fast / pushed actors tunnelling through another actor at a corner.
## Queuing is intentional: overtaking happens only in another already clear lane.
func advance(e, distance: float) -> float:
	var start: float = e.s
	if distance > 0.0 and e.has_meta("army_rank"):
		var tail: float = e.s
		var cohesive := true
		var speed: float = e.speed_factor(game.now)
		var members := []
		var peers: Array = _rank_members.get(int(e.get_meta("army_rank")), []) if _indexed else game.enemies
		for other in peers:
			if other.alive and not other.leaked and other.get_meta("army_rank", -1) == e.get_meta("army_rank"):
				members.append(other)
				tail = minf(tail, other.s)
				cohesive = cohesive and is_equal_approx(other.hp, other.max_hp) and is_equal_approx(speed, other.speed_factor(game.now))
		cohesive = cohesive and members.size() == int(e.get_meta("army_rank_size", members.size()))
		# Marching ranks dissolve on damage, control, forced displacement or casualties.
		# Otherwise surviving halves can form a cyclic traffic barrier around another rank.
		if not cohesive:
			for member in members: member.remove_meta("army_rank")
		elif e.s - tail <= maxf(0.04, distance + 0.0001):
			distance = minf(distance, maxf(0.0, tail + distance - e.s))
	elif distance < 0.0:
		e.remove_meta("army_rank")
	if _indexed:
		# Other actors do not move during this synchronous sweep. Reuse one
		# conservative candidate set for all substeps and binary-search probes.
		_sweep_actor = e
		_sweep_s.clear()
		_sweep_positions.clear()
		_sweep_clearance2.clear()
		var own_radius := radius(e.kind)
		# Every probe of this sweep lies within `reach` (world units, x/z) of the start
		# point: the route moves <= 2 world units per tile (corner arcs included) and the
		# lateral normal turns at most 180°. Actors farther than clearance + reach can never
		# fail clear_at's test, so dropping them leaves every result unchanged.
		var p0 := position_at(start, e.lateral_offset)
		var reach := absf(distance) * 2.0 + absf(e.lateral_offset) * 4.0 + 0.05
		# The widest separation any kind can need: a cheap first cut before reading the actor.
		var widest := (maxf(MIN_GAP, own_radius + MAX_RADIUS + 0.02) - 0.00001) * 2.0 + reach
		widest *= widest
		for bucket in range(floori(minf(start, start + distance) - 1.5), floori(maxf(start, start + distance) + 1.5) + 1):
			for other in _route_buckets.get(bucket, []):
				var op: Vector3 = other.position
				var d2 := Vector2(p0.x - op.x, p0.z - op.z).length_squared()
				if d2 >= widest or other == e or not other.alive or other.leaked or other.navigation == null: continue
				var at := Vector2(op.x, op.z)
				var separation := (maxf(MIN_GAP, own_radius + radius(other.kind) + 0.02) - 0.00001) * 2.0
				var limit := separation + reach
				if d2 >= limit * limit: continue
				_sweep_s.append(other.s) # Float64: keep the live route predicate's exact precision.
				_sweep_positions.append(at)
				_sweep_clearance2.append(separation * separation)
	var steps := maxi(1, ceili(absf(distance) / 0.06))
	var step := distance / steps
	for i in steps:
		var next := maxf(0.0, e.s + step)
		if not clear_at(e, next, e.lateral_offset):
			var low := 0.0
			var high := 1.0
			for j in 9:
				var mid := (low + high) * 0.5
				if clear_at(e, lerpf(e.s, next, mid), e.lateral_offset):
					low = mid
				else:
					high = mid
			e.s = lerpf(e.s, next, low)
			break
		e.s = next
	_sweep_actor = null
	_sweep_s.clear()
	_sweep_positions.clear()
	_sweep_clearance2.clear()
	_relocate(e, start)
	return absf(e.s - start)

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
