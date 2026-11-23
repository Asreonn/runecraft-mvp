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
const KIND_SLAB := 0.0
const KIND_BUBBLE := 1.0
const KIND_REVEAL := 2.0
const KIND_EDGE := 3.0                 # 3 + (1 - motion): the border heaves fully, the rings behind it less
const RINGS := [1.0, 0.45, 0.18]       # motion of the border tile and the two transition rings behind it

var instance_count := 0
var _vis: RefCounted
var _level_of: Callable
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


func setup(vis: RefCounted, level_of: Callable) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_vis = vis
	_level_of = level_of
	_time = 0.0
	instance_count = 0
	_static_count = 0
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
			var h := TOP + 0.1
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
	for _i in mini(REBUILDS_PER_FRAME, _pending.size()):
		var k: Vector2i = _pending.pop_front()
		_queued.erase(k)
		_rebuild(k)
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
	for r in range(1, RINGS.size() + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if (absi(dx) == r or absi(dy) == r) and _vis.is_explored(c + Vector2i(dx, dy)):
					return r
	return 0


func _rebuild(k: Vector2i) -> void:
	var batch: MultiMeshInstance3D = _chunks[k]
	_static_count -= batch.multimesh.instance_count
	var area: Rect2i = _vis.chunk_rect(k)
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
				var h := TOP + 0.1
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
			var h := TOP + 0.1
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
					var py := (TOP * (0.25 + _hash(c, salt + 3) * 0.5) if outside else TOP) + s * 0.3
					var p := Vector3(c.x * 2.0 + off.x, py, -c.y * 2.0 - off.y)
					_push(data, p, Vector3.ONE * s, _hash(c, salt + 4), _hash(c, salt + 5), 0.0, KIND_BUBBLE)
	batch.multimesh.instance_count = int(data.size() / STRIDE)
	if not data.is_empty():
		batch.multimesh.buffer = data
	_static_count += batch.multimesh.instance_count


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
