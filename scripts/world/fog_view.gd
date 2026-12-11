extends Node3D
## Fog of war drawn from visibility.gd: minimal and flat. Every unexplored cell lies under ONE opaque slab with a
## perfectly flat top (same height everywhere, straight cell-aligned edges). Only the border is alive: small cubes
## keep bubbling up along the edge of the slab (grow, rise, vanish, again), so the fog never feels static.
## On reveal the cell's slab breaks into four blocks that shrink away. Terrain under unexplored cells is not
## drawn at all (terrain_view.gd), so the slab hides nothing that could leak at any camera angle.
## One MultiMesh per 16×16 chunk; all motion is in fog_cubes.gdshader. No per-cube nodes.
## API: setup(vis, level_of), reveal(cells), process_fog(real_dt), covers(cell), instance_count.

const CUBE_SHADER := preload("res://shaders/fog_cubes.gdshader")
const CHUNK := 16
const STRIDE := 16                     # 3×4 transform rows + 4 custom floats
const TOP := 1.35                      # flat fog top (world y), above plateau ground (0.96)
const REVEAL_SECONDS := 0.7            # must match the shader uniform
const ORDER_SECONDS := 0.25            # stagger: nearest cells break up first
const REBUILDS_PER_FRAME := 4
const FOG_BUDGET_US := 3000
const KIND_SLAB := 0.0
const KIND_BUBBLE := 1.0
const KIND_REVEAL := 2.0
const KIND_EDGE := 3.0                 # 3 + (1 - motion): the border heaves fully, the rings behind it less
const RINGS := [1.0, 0.45, 0.18]       # motion of the border tile and the two transition rings behind it

var instance_count := 0
var _top := TOP
var _vis: RefCounted
var _time := 0.0
var _mesh: BoxMesh
var _material: ShaderMaterial
var _chunks: Dictionary = {}           # chunk -> MultiMeshInstance3D
var _built: Dictionary = {}            # fogged cell -> true (drawn in its chunk)
var _pending: Array[Vector2i] = []
var _queued: Dictionary = {}
var _reveals: Array = []               # [{end, data}]
var _covering: Dictionary = {}         # cell -> end time of its break-up
var _pool: MultiMeshInstance3D
var _static_count := 0
# Soft transition inside the block (G13/G15, user 2026-11-09: "bloğu koru ama blok kendi içinde geçiş yaşayabilir"):
# one byte per cell, the distance to the nearest explored cell (0 explored .. 255 = FIELD_CELLS or more), read by the
# shader with linear filtering, so the slab's colour changes smoothly from the border inward while the slab itself
# keeps its flat top and straight cell edges.
const FIELD_CELLS := 4.0
var _field := PackedByteArray()
var _field_img: Image
var _field_tex: ImageTexture
var _cull_cam_pos := Vector3(INF, INF, INF)
var _cull_cam_basis := Basis.IDENTITY
var _cull_cam_size := -1.0
var _cull_dirty := true


func setup(vis: RefCounted, level_of: Callable) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_vis = vis
	_top = TOP
	if level_of.is_valid():
		var rr: Rect2i = _vis.rect
		for y in range(rr.position.y, rr.end.y):
			for x in range(rr.position.x, rr.end.x):
				if int(level_of.call(Vector2i(x, y))) >= 2:
					_top = 2.16
					break
			if _top > TOP:
				break
	_time = 0.0
	instance_count = 0
	_static_count = 0
	_cull_dirty = true
	_cull_cam_pos = Vector3(INF, INF, INF)
	_cull_cam_size = -1.0
	for d in [_chunks, _built, _queued, _covering]:
		d.clear()
	_pending.clear()
	_reveals.clear()
	_mesh = BoxMesh.new()
	_mesh.size = Vector3.ONE
	_material = ShaderMaterial.new()
	_material.shader = CUBE_SHADER
	_material.set_shader_parameter("reveal_seconds", REVEAL_SECONDS)
	for k: Vector2i in _vis.chunks():
		_chunks[k] = _new_batch("Fog_%d_%d" % [k.x, k.y])
		_queue(k)
	_pool = _new_batch("RevealingFog")
	_vis.take_dirty_chunks("fog")          # registers this consumer
	refresh_field()


## Cells that just became explored (nearest first): the slab over each breaks into four shrinking blocks.
func reveal(cells: Array[Vector2i]) -> void:
	var data := PackedFloat32Array()
	for rank in cells.size():
		var c: Vector2i = cells[rank]
		if not _vis.is_explored(c) or not _built.has(c):
			continue
		_built.erase(c)
		_queue_around(_chunk_of(c))
		var start := _time + ORDER_SECONDS * float(rank) / maxf(1.0, cells.size() - 1.0)
		_covering[c] = start + REVEAL_SECONDS + 0.12
		for i in 4:
			var o := Vector2(0.5 if i % 2 else -0.5, 0.5 if i >= 2 else -0.5)
			var h := _top + 0.1
			var p := Vector3(c.x * 2.0 + o.x, h * 0.5 - 0.1, -c.y * 2.0 - o.y)
			_push(data, p, Vector3(1.0, h, 1.0), _hash(c, 200 + i), 0.0, start + 1.0 + _hash(c, 210 + i) * 0.12, KIND_REVEAL)
	if not data.is_empty():
		_reveals.append({"end": _time + ORDER_SECONDS + REVEAL_SECONDS + 0.2, "data": data})
		_upload_pool()
	if not cells.is_empty():
		for c in cells:
			_mark(c)
		_upload_field()
	_update_count()


## Rebuilds the whole distance field from the exploration state (setup, and after a save restored it).
## Two-pass chamfer distance (1 / 1.414), capped at FIELD_CELLS.
func refresh_field() -> void:
	var r: Rect2i = _vis.rect
	var w := r.size.x
	var h := r.size.y
	var d := PackedFloat32Array()
	d.resize(w * h)
	for y in h:
		for x in w:
			d[y * w + x] = 0.0 if _vis.is_explored(r.position + Vector2i(x, y)) else FIELD_CELLS
	for y in h:
		for x in w:
			var i := y * w + x
			var v := d[i]
			if x > 0: v = minf(v, d[i - 1] + 1.0)
			if y > 0:
				v = minf(v, d[i - w] + 1.0)
				if x > 0: v = minf(v, d[i - w - 1] + 1.414)
				if x < w - 1: v = minf(v, d[i - w + 1] + 1.414)
			d[i] = v
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			var v := d[i]
			if x < w - 1: v = minf(v, d[i + 1] + 1.0)
			if y < h - 1:
				v = minf(v, d[i + w] + 1.0)
				if x < w - 1: v = minf(v, d[i + w + 1] + 1.414)
				if x > 0: v = minf(v, d[i + w - 1] + 1.414)
			d[i] = v
	_field.resize(w * h)
	for i in d.size():
		_field[i] = int(clampf(d[i] / FIELD_CELLS, 0.0, 1.0) * 255.0)
	_field_img = Image.create_from_data(w, h, false, Image.FORMAT_R8, _field)
	_field_tex = ImageTexture.create_from_image(_field_img)
	_material.set_shader_parameter("field", _field_tex)
	_material.set_shader_parameter("field_rect", Vector4(r.position.x, r.position.y, w, h))


## A newly explored cell lowers the distance of its neighbourhood.
func _mark(c: Vector2i) -> void:
	var r: Rect2i = _vis.rect
	var reach := int(FIELD_CELLS)
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var p := c + Vector2i(dx, dy) - r.position
			if p.x < 0 or p.y < 0 or p.x >= r.size.x or p.y >= r.size.y: continue
			var v := int(clampf(Vector2(dx, dy).length() / FIELD_CELLS, 0.0, 1.0) * 255.0)
			var i := p.y * r.size.x + p.x
			if v < _field[i]: _field[i] = v


func _upload_field() -> void:
	_field_img.set_data(_vis.rect.size.x, _vis.rect.size.y, false, Image.FORMAT_R8, _field)
	_field_tex.update(_field_img)


func process_fog(real_dt: float) -> void:
	if _vis == null:
		return
	_time += maxf(real_dt, 0.0)
	_material.set_shader_parameter("fog_time", _time)
	if _vis.has_dirty_chunks("fog"):
		for k: Vector2i in _vis.take_dirty_chunks("fog"):
			_queue_around(k)
	# 4 Dec playtest telemetry: 4 chunk rebuilds in one frame cost 17–21 ms. A time budget instead of a count:
	# at least one chunk per frame, more while under FOG_BUDGET_US (the reveal dissolve hides the few frames).
	var t0 := Time.get_ticks_usec()
	var done := 0
	while not _pending.is_empty() and done < REBUILDS_PER_FRAME and (done == 0 or Time.get_ticks_usec() - t0 < FOG_BUDGET_US):
		var k: Vector2i = _pending.pop_front()
		_queued.erase(k)
		_rebuild(k)
		done += 1
	var before := _reveals.size()
	for i in range(_reveals.size() - 1, -1, -1):
		if _time >= float(_reveals[i].end):
			_reveals.remove_at(i)
	if _reveals.size() != before:
		_upload_pool()
	# Avoid allocating a keys array on every idle frame.
	if not _covering.is_empty():
		_expire_covering()
	_update_count()


func _expire_covering() -> void:
	for c in _covering.keys():
		if _time >= float(_covering[c]):
			_covering.erase(c)


## True while fog (static, or still breaking up) is drawn over cell c.
func covers(c: Vector2i) -> bool:
	return _built.has(c) or _covering.has(c)


## Hide off-camera fog chunks strictly outside the orthographic camera XZ footprint + margin.
func update_culling(cam: Camera3D) -> void:
	if _chunks.is_empty() or _vis == null:
		return
	if cam == null or not cam.is_inside_tree() or cam.get_viewport() == null:
		if _cull_dirty:
			for b: MultiMeshInstance3D in _chunks.values(): b.visible = true
			_cull_dirty = false
		return
	var vp_sz := cam.get_viewport().get_visible_rect().size
	if vp_sz.x < 16.0 or vp_sz.y < 16.0:
		if _cull_dirty:
			for b: MultiMeshInstance3D in _chunks.values(): b.visible = true
			_cull_dirty = false
		return
	var pos := cam.global_position
	var bas := cam.global_basis
	var sz := cam.size
	if not _cull_dirty and pos.distance_squared_to(_cull_cam_pos) < 0.0625 and absf(sz - _cull_cam_size) < 0.08 \
			and bas.z.dot(_cull_cam_basis.z) > 0.9999 and bas.x.dot(_cull_cam_basis.x) > 0.9999:
		return
	_cull_cam_pos = pos
	_cull_cam_basis = bas
	_cull_cam_size = sz
	_cull_dirty = false
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for pt: Vector2 in [Vector2(0.0, 0.0), Vector2(vp_sz.x, 0.0), Vector2(0.0, vp_sz.y), Vector2(vp_sz.x, vp_sz.y)]:
		var ro := cam.project_ray_origin(pt)
		var rd := cam.project_ray_normal(pt)
		if absf(rd.y) < 1e-4:
			for b: MultiMeshInstance3D in _chunks.values(): b.visible = true
			return
		for plane_y: float in [0.0, _top + 1.5]:
			var hit: Vector3 = ro + rd * ((plane_y - ro.y) / rd.y)
			min_x = minf(min_x, hit.x); max_x = maxf(max_x, hit.x)
			min_z = minf(min_z, hit.z); max_z = maxf(max_z, hit.z)
	min_x -= 8.0; max_x += 8.0; min_z -= 8.0; max_z += 8.0
	for k: Vector2i in _chunks:
		var r: Rect2i = _vis.chunk_rect(k)
		var cx0 := float(r.position.x) * 2.0 - 1.0
		var cx1 := float(r.end.x - 1) * 2.0 + 1.0
		var cz0 := -float(r.end.y - 1) * 2.0 - 1.0
		var cz1 := -float(r.position.y) * 2.0 + 1.0
		var batch: MultiMeshInstance3D = _chunks[k]
		var vis_now := (cx1 >= min_x and cx0 <= max_x and cz1 >= min_z and cz0 <= max_z)
		if batch.visible != vis_now:
			batch.visible = vis_now


# ------------------------------------------------------------------ build

func _chunk_of(c: Vector2i) -> Vector2i:
	return Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK)))


func _queue(k: Vector2i) -> void:
	if _chunks.has(k) and not _queued.has(k):
		_pending.append(k)
		_queued[k] = true


## Border bubbles and the transition rings depend on the neighbours (up to 3 cells), so a change can reshape the
## adjacent chunks' edges.
func _queue_around(k: Vector2i) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			_queue(k + Vector2i(dx, dy))


func _new_batch(label: String) -> MultiMeshInstance3D:
	var b := MultiMeshInstance3D.new()
	b.name = label
	b.material_override = _material
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.extra_cull_margin = 1.5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh
	b.multimesh = mm
	add_child(b)
	return b


func _hash(c: Vector2i, salt: int) -> float:
	var h: int = (c.x * 374761393 + c.y * 668265263 + salt * 1442695041) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h ^ (h >> 16)) / 2147483647.0


func _fogged(c: Vector2i) -> bool:
	return _vis.has_cell(c) and not _vis.is_explored(c)


## A fogged cell touching explored ground (8-neighbourhood): drawn as moving edge blocks, not as flat slab.
func _edge(c: Vector2i) -> bool:
	return _ring(c) > 0


## 1 = border tile (touches explored ground), 2 / 3 = the transition rings behind it, 0 = flat slab.
## Chebyshev distance to the nearest explored cell, up to RINGS.size().
func _ring(c: Vector2i) -> int:
	if _ring_area.has_point(c):
		return _ring_buf[(c.y - _ring_area.position.y) * _ring_area.size.x + (c.x - _ring_area.position.x)]
	for r in range(1, RINGS.size() + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if (absi(dx) == r or absi(dy) == r) and _vis.is_explored(c + Vector2i(dx, dy)):
					return r
	return 0


## 4 Dec perf (a chunk rebuild cost 5–8 ms, mostly _ring's 48 neighbour lookups per cell, twice per cell): one
## Chebyshev distance field per rebuild — explored flags read once over the chunk + a RINGS-wide margin, then
## RINGS.size() 3×3 dilations in packed arrays. _ring() reads it inside the area; identical results.
var _ring_area := Rect2i()
var _ring_buf := PackedByteArray()

func _build_ring_field(area: Rect2i) -> void:
	var m := RINGS.size()
	var big := area.grow(m)
	var w := big.size.x
	var h := big.size.y
	var dist := PackedByteArray()
	dist.resize(w * h)
	dist.fill(255)
	for y in h:
		for x in w:
			if _vis.is_explored(Vector2i(big.position.x + x, big.position.y + y)):
				dist[y * w + x] = 0
	for r in range(1, m + 1):
		var next := dist.duplicate()
		for y in h:
			for x in w:
				if next[y * w + x] != 255:
					continue
				var hit := false
				for dy in range(-1, 2):
					var yy := y + dy
					if yy < 0 or yy >= h: continue
					for dx in range(-1, 2):
						var xx := x + dx
						if xx < 0 or xx >= w: continue
						if dist[yy * w + xx] == r - 1:
							hit = true
							break
					if hit: break
				if hit:
					next[y * w + x] = r
		dist = next
	_ring_buf.resize(area.size.x * area.size.y)
	for y in area.size.y:
		for x in area.size.x:
			var d := dist[(y + m) * w + (x + m)]
			_ring_buf[y * area.size.x + x] = 0 if d == 0 or d == 255 else d
	_ring_area = area


func _rebuild_inner(k: Vector2i) -> void:
	var batch: MultiMeshInstance3D = _chunks[k]
	_static_count -= batch.multimesh.instance_count
	var area: Rect2i = _vis.chunk_rect(k)
	_build_ring_field(area)
	var data := PackedFloat32Array()
	# 1. the flat slab: one box per run of fogged cells in a row
	for y in range(area.position.y, area.end.y):
		var x := area.position.x
		while x < area.end.x:
			var c := Vector2i(x, y)
			if not _fogged(c):
				_built.erase(c)
				x += 1
				continue
			var ring := _ring(c)
			if ring > 0:
				# border tile: four heaving blocks; ring 2: four calmer blocks; ring 3: one whole tile breathing faintly.
				# Motion fades step by step into the flat slab instead of stopping at one line.
				_built[c] = true
				var kind: float = KIND_EDGE + (1.0 - RINGS[ring - 1])
				var h := _top + 0.1
				var ph := float(c.x + c.y) * 0.11
				if ring == 3:
					_push(data, Vector3(c.x * 2.0, h * 0.5 - 0.1, -c.y * 2.0), Vector3(2.0, h, 2.0),
						_hash(c, 300) * 0.35 + ph, _hash(c, 310), 0.0, kind)
				else:
					for i in 4:
						var o := Vector2(0.5 if i % 2 else -0.5, 0.5 if i >= 2 else -0.5)
						_push(data, Vector3(c.x * 2.0 + o.x, h * 0.5 - 0.1, -c.y * 2.0 - o.y), Vector3(0.98 if ring == 1 else 1.0, h, 0.98 if ring == 1 else 1.0),
							_hash(c, 300 + i) * 0.35 + ph, _hash(c, 310 + i), 0.0, kind)
				x += 1
				continue
			var x1 := x
			while x1 + 1 < area.end.x and _fogged(Vector2i(x1 + 1, y)) and not _edge(Vector2i(x1 + 1, y)):
				x1 += 1
			for xx in range(x, x1 + 1):
				_built[Vector2i(xx, y)] = true
			var h := _top + 0.1
			_push(data, Vector3((x + x1) * 1.0, h * 0.5 - 0.1, -y * 2.0), Vector3((x1 - x + 1) * 2.0, h, 2.0), 0.0, 0.0, 0.0, KIND_SLAB)
			x = x1 + 1
	# 2. the living border: bubbling cubes on the slab edge facing explored ground, and a few just outside it
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			if not _fogged(c):
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if not _vis.is_explored(n):
					continue
				# cubes along this open edge of the cell: on top of the slab near the rim, and spilling over it
				for i in 2:
					var salt: int = 10 * (d.x + 2) + 3 * (d.y + 2) + i * 37
					var s := 0.28 + _hash(c, salt) * 0.32
					var along := (_hash(c, salt + 1) - 0.5) * 1.7
					var inward := 0.15 + _hash(c, salt + 2) * 0.6
					var outside := i == 1
					var off := Vector2(d) * (1.0 + s * 0.4 if outside else 1.0 - inward) + Vector2(d.y, d.x) * along
					var py := (_top * (0.25 + _hash(c, salt + 3) * 0.5) if outside else _top) + s * 0.3
					var p := Vector3(c.x * 2.0 + off.x, py, -c.y * 2.0 - off.y)
					_push(data, p, Vector3.ONE * s, _hash(c, salt + 4), _hash(c, salt + 5), 0.0, KIND_BUBBLE)
	batch.multimesh.instance_count = int(data.size() / STRIDE)
	if not data.is_empty():
		batch.multimesh.buffer = data
	_static_count += batch.multimesh.instance_count



func _rebuild(k: Vector2i) -> void:
	_rebuild_inner(k)
	_ring_area = Rect2i()                    # the field is only valid inside one rebuild

func _push(data: PackedFloat32Array, p: Vector3, e: Vector3, phase: float, period: float, reveal: float, kind: float) -> void:
	data.append_array(PackedFloat32Array([
		e.x, 0.0, 0.0, p.x,
		0.0, e.y, 0.0, p.y,
		0.0, 0.0, e.z, p.z,
		phase, period, reveal, kind,
	]))


func _upload_pool() -> void:
	var data := PackedFloat32Array()
	for r in _reveals:
		data.append_array(r.data)
	_pool.multimesh.instance_count = int(data.size() / STRIDE)
	if not data.is_empty():
		_pool.multimesh.buffer = data


func _update_count() -> void:
	instance_count = _static_count + _pool.multimesh.instance_count
