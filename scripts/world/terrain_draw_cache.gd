extends RefCounted
## Static, row-ordered instance runs. A reveal only selects runs and uploads packed buffers;
## no GLB traversal, transform multiplication or per-instance float packing in the hot path.
const SIZE := 16
const HALO := SIZE + 4                 # ground border + one neighbour for its face mask
const SIDE_STEPS := [1, -1, -HALO, HALO]

class DrawGroup:
	extends RefCounted
	var key: String = ""
	var mesh: Mesh
	var rel: String = ""
	var mode: int = 0                  # tile=1, small=2, large=4
	var tint: int = 0
	var cells := PackedInt32Array()
	var ends := PackedInt32Array()     # exclusive float offset of each cell's contiguous run
	var data := PackedFloat32Array()

class DrawChunk:
	extends RefCounted
	var groups: Dictionary = {}
	var shadows := DrawGroup.new()
	var cells: Array[Vector2i] = []
	var vis_indices := PackedInt32Array()
	var masks := PackedByteArray()
	var sides := PackedInt32Array()

var chunks: Dictionary = {}

func clear() -> void:
	chunks.clear()

func invalidate(k: Vector2i) -> void:
	chunks.erase(k)

static func append_transform(data: PackedFloat32Array, xf: Transform3D) -> void:
	# Identical row-major 3x4 layout and float32 rounding to the original uploader.
	data.append_array(PackedFloat32Array([
		xf.basis.x.x, xf.basis.y.x, xf.basis.z.x, xf.origin.x,
		xf.basis.x.y, xf.basis.y.y, xf.basis.z.y, xf.origin.y,
		xf.basis.x.z, xf.basis.y.z, xf.basis.z.z, xf.origin.z]))

func begin(t: Node3D, k: Vector2i) -> DrawChunk:
	var out := DrawChunk.new()
	out.shadows.mode = 2
	out.masks.resize(SIZE * SIZE)
	out.sides.resize(SIZE * SIZE * 4)
	out.vis_indices.resize(HALO * HALO)
	out.vis_indices.fill(-1)
	var rect: Rect2i = t._vis.rect
	for y in HALO:
		for x in HALO:
			var c := k * SIZE + Vector2i(x - 2, y - 2)
			if rect.has_point(c):
				out.vis_indices[y * HALO + x] = (c.y - rect.position.y) * rect.size.x + c.x - rect.position.x
	for y in SIZE:
		for x in SIZE:
			out.cells.append(k * SIZE + Vector2i(x, y))
	return out

func prepare_row(t: Node3D, k: Vector2i, out: DrawChunk, y: int) -> void:
	for x in SIZE:
		var c := k * SIZE + Vector2i(x, y)
		if not t._vis.rect.has_point(c): continue
		var ci: int = y * SIZE + x
		out.masks[ci] = t._face_masks.get(c, 0)
		if out.masks[ci] != 0:
			var sides: Array = t._tile_geometry[c][2].world_sides
			for d in 4:
				if out.masks[ci] & (1 << d): out.sides[ci * 4 + d] = SIDE_STEPS[sides[d]]
		for e: Array in t._cells.get(c, []):
			var rel: String = e[0]
			var tile: bool = rel.begins_with("tiles/")
			var small: bool = e[2]
			if small and not rel.contains("deco_grass_tiny") and not rel.contains("deco_flower_"):
				_append(out.shadows, ci, t._shadow_xform(rel, e[1]))
			for mx: Array in t._meshes(rel):
				# Same diagnostic mesh-pair contract as the original path.
				if mx.size() == 2:
					var prefix := "%d|%d|" % [(mx[0] as Mesh).get_instance_id(), int(tile)]
					mx.append(prefix + "0")
					mx.append(prefix + "1")
				var key: String = mx[3] if small else mx[2]
				var tint: int = int(signf(float(e[3]))) if not tile and rel.contains("deco_tree") and e.size() > 3 else 0
				if not tile and rel.contains("deco_tree") and e.size() > 3: key += "|t%d" % tint
				var group: DrawGroup = out.groups.get(key)
				if group == null:
					group = DrawGroup.new()
					group.key = key
					group.mesh = mx[0]
					group.rel = rel
					group.mode = 1 if tile else (2 if small else 4)
					group.tint = tint
					out.groups[key] = group
				_append(group, ci, (e[1] as Transform3D) * (mx[1] as Transform3D))

static func _append(group: DrawGroup, ci: int, xf: Transform3D) -> void:
	append_transform(group.data, xf)
	if group.cells.is_empty() or group.cells[-1] != ci:
		group.cells.append(ci)
		group.ends.append(group.data.size())
	else:
		group.ends[-1] = group.data.size()

func finish(k: Vector2i, out: DrawChunk) -> void:
	chunks[k] = out

func prepare(t: Node3D, k: Vector2i) -> DrawChunk:
	var out := begin(t, k)
	for y in SIZE: prepare_row(t, k, out, y)
	finish(k, out)
	return out

## A one-cell dilation of exploration, including the halo outside the chunk. Reading the
## packed visibility layer also works after deserialize/setup; there is no duplicated fog state.
func _field(t: Node3D, chunk: DrawChunk) -> Array[PackedByteArray]:
	var explored := PackedByteArray()
	explored.resize(HALO * HALO)
	var source: PackedByteArray = t._vis._cells
	for i in chunk.vis_indices.size():
		var vi: int = chunk.vis_indices[i]
		if vi >= 0: explored[i] = int(source[vi] >= 1)
	var drawn := PackedByteArray()
	drawn.resize(HALO * HALO)
	for y in range(1, HALO - 1):
		for x in range(1, HALO - 1):
			var i: int = y * HALO + x
			drawn[i] = explored[i] | explored[i - 1] | explored[i + 1] | explored[i - HALO - 1] | explored[i - HALO] | explored[i - HALO + 1] | explored[i + HALO - 1] | explored[i + HALO] | explored[i + HALO + 1]
	return [explored, drawn]

static func _select(group: DrawGroup, flags: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var start: int = -1
	var end: int = 0
	var previous: int = 0
	for i in group.cells.size():
		if flags[group.cells[i]] & group.mode:
			if start < 0: start = previous
			end = group.ends[i]
		elif start >= 0:
			out.append_array(group.data.slice(start, end))
			start = -1
		previous = group.ends[i]
	if start >= 0: out.append_array(group.data.slice(start, end))
	return out

func rebuild(t: Node3D, k: Vector2i) -> void:
	var chunk: DrawChunk = chunks.get(k)
	if chunk == null: chunk = prepare(t, k) # diagnostic _add() / changed geometry only
	var field: Array[PackedByteArray] = _field(t, chunk)
	var explored: PackedByteArray = field[0]
	var drawn: PackedByteArray = field[1]
	var flags := PackedByteArray()
	flags.resize(SIZE * SIZE)
	var masks: PackedByteArray = chunk.masks.duplicate()
	var full: bool = t._vis.explored_count == t._vis.rect.get_area()
	for ci in SIZE * SIZE:
		var fi: int = (ci / SIZE + 2) * HALO + ci % SIZE + 2
		if chunk.vis_indices[fi] < 0 or drawn[fi] == 0: continue
		flags[ci] = 1
		if explored[fi]:
			if not t._removed_small.has(chunk.cells[ci]): flags[ci] |= 2
			if not t._removed_large.has(chunk.cells[ci]): flags[ci] |= 4
		if not full:
			var mask: int = masks[ci]
			for d in 4:
				if mask & (1 << d) and drawn[fi + chunk.sides[ci * 4 + d]] == 0: mask &= ~(1 << d)
			masks[ci] = mask
	var node: Node3D = t._chunk_nodes.get(k)
	var batches: Dictionary = t._chunk_batches.get(k, {})
	if t.test_capture_uploads: t._test_uploads[k] = {}
	for batch: MultiMeshInstance3D in batches.values():
		if batch.multimesh.instance_count > 0:
			t.draw_calls -= 1
			t.instances -= batch.multimesh.instance_count
		batch.visible = false
	for group: DrawGroup in chunk.groups.values():
		var data: PackedFloat32Array = _select(group, flags)
		var mmi: MultiMeshInstance3D = batches.get(group.key)
		if data.is_empty():
			if mmi != null: mmi.multimesh.instance_count = 0
			continue
		if node == null:
			node = Node3D.new()
			node.name = "Terrain_%d_%d" % [k.x, k.y]
			t.add_child(node)
			t._chunk_nodes[k] = node
			t._chunk_batches[k] = batches
			t._cull_dirty = true
		var tile: bool = group.mode == 1
		if mmi == null:
			mmi = MultiMeshInstance3D.new()
			mmi.multimesh = MultiMesh.new()
			mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mmi.multimesh.mesh = group.mesh
			mmi.set_meta("tile", tile)
			if tile:
				mmi.set_meta("source_mesh", group.mesh)
				mmi.material_override = t.GROUND_MAT
			else:
				mmi.material_override = t._prop_material(group.rel, group.tint)
			if tile or group.mode == 2: mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if group.mode == 2: mmi.add_to_group("terrain_small")
			node.add_child(mmi)
			batches[group.key] = mmi
		var mask: int = 31
		if tile:
			for ci in group.cells:
				if flags[ci] & 1: mask &= masks[ci]
		var mesh: Mesh = t._faces.variant(group.mesh, mask) if tile else group.mesh
		if mmi.multimesh.mesh != mesh: mmi.multimesh.mesh = mesh
		if tile: mmi.set_meta("face_mask", mask)
		mmi.multimesh.instance_count = data.size() / 12
		if t.test_capture_uploads: t._test_uploads[k][group.key] = data
		mmi.multimesh.buffer = data
		mmi.visible = true
		t.draw_calls += 1
		t.instances += data.size() / 12
	var shadows: PackedFloat32Array = _select(chunk.shadows, flags)
	if t.test_capture_uploads: t._test_uploads[k]["shadows"] = shadows
	var decal: MultiMeshInstance3D = t._chunk_decals.get(k)
	if shadows.is_empty():
		if decal != null: decal.multimesh.instance_count = 0
	elif node != null:
		decal = t._shadow_batch(k, node)
		decal.multimesh.instance_count = shadows.size() / 12
		decal.multimesh.buffer = shadows
