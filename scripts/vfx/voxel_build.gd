extends RefCounted
## Voxel tower build (Claude 2026-11-26, user: "kule inşa animasyonu istiyorum, voxel by voxel"; quality pass
## 2026-11-27 contract §3: "çok daha büyük küpler"). Display only, real time. Every surface block (UNIT³ voxels,
## cropped to the model voxels it holds, so thin parts never get an oversized stone) of the tower model becomes one
## MultiMesh box that falls into place bottom-up (base → body → top, small jitter); rune (GLOW) blocks get their own
## blocks and settle last. The real model reveals each block the frame its box lands (tower_body.gdshader build_*
## uniforms), so the finished frame is exactly the normal model. Meshes without the body shader (the neutral
## standard tower) stay hidden until the end. Timing lives in shaders/vfx/voxel_build.gdshaderinc.
const BodyView := preload("res://scripts/body_view.gd")
const SHADER := preload("res://shaders/vfx/voxel_build.gdshader")
const VOXEL := 0.04
const UNIT := 6                              # voxels per falling block edge (VB_UNIT in the shader include; was 2)
const DURATION := 1.5                        # VB_FALL + VB_SPAN + VB_JIT + VB_RUNE + 0.06 rune jitter + a frame
const LIGHT_STONE := Color(0.93, 0.92, 0.95)
const LIGHTEN := 0.42                        # tower_body.gdshader lighten (the cubes stand in for that shader)
const BUILT := 1000000.0

static var _voxels: Dictionary = {}          # Mesh -> {cell: PackedVector3Array, col: PackedColorArray}
static var _bricks: Dictionary = {}          # Mesh -> per UNIT³ block: cell, col, lo/hi voxel extents, glow
static var _cube: BoxMesh
static var _mat: ShaderMaterial


## Surface voxels of a greedy-meshed voxel mesh (axis-aligned faces on the 0.04 lattice): for every face triangle
## the lattice cells it covers, stepped back half a voxel behind the face. Top-face colour wins (the exporter bakes
## per-face shading into the vertex colours; the top is the plain lit colour). Cached per mesh (meshes are shared).
static func voxels(mesh: Mesh) -> Dictionary:
	if _voxels.has(mesh):
		return _voxels[mesh]
	var cells := {}
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var cols := PackedColorArray(a[Mesh.ARRAY_COLOR]) if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var nrms := PackedVector3Array(a[Mesh.ARRAY_NORMAL]) if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var idx := PackedInt32Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(pos.size())
			for k in pos.size():
				idx[k] = k
		for t in idx.size() / 3:
			var i0: int = idx[t * 3]
			var i1: int = idx[t * 3 + 1]
			var i2: int = idx[t * 3 + 2]
			var p0 := pos[i0] / VOXEL
			var p1 := pos[i1] / VOXEL
			var p2 := pos[i2] / VOXEL
			# the mesh normal, not the winding (Godot's front faces are clockwise, the cross product points inward)
			var nrm: Vector3 = nrms[i0] if nrms.size() > i0 else -(p1 - p0).cross(p2 - p0)
			if nrm.length_squared() < 1e-8 or (p1 - p0).cross(p2 - p0).length_squared() < 1e-8:
				continue
			var ax := nrm.abs().max_axis_index()
			var sgn := signf(nrm[ax])
			var ua := (ax + 1) % 3
			var va := (ax + 2) % 3
			var plane := roundf(p0[ax])
			var back := int(plane) - (1 if sgn > 0.0 else 0)        # voxel behind the face
			var col: Color = cols[i0] if cols.size() > i0 else Color(0.8, 0.8, 0.8)
			var top := ax == 1 and sgn > 0.0
			var a2 := Vector2(p0[ua], p0[va])
			var b2 := Vector2(p1[ua], p1[va])
			var c2 := Vector2(p2[ua], p2[va])
			var area := (b2 - a2).cross(c2 - a2)
			for i in range(floori(minf(a2.x, minf(b2.x, c2.x))), ceili(maxf(a2.x, maxf(b2.x, c2.x)))):
				for j in range(floori(minf(a2.y, minf(b2.y, c2.y))), ceili(maxf(a2.y, maxf(b2.y, c2.y)))):
					var q := Vector2(i + 0.5, j + 0.5)
					var w0 := (b2 - q).cross(c2 - q) / area
					var w1 := (c2 - q).cross(a2 - q) / area
					if w0 < -1e-4 or w1 < -1e-4 or 1.0 - w0 - w1 < -1e-4:
						continue
					var c := Vector3i.ZERO
					c[ax] = back
					c[ua] = i
					c[va] = j
					if top or not cells.has(c):
						cells[c] = col
	var out := {"cell": PackedVector3Array(), "col": PackedColorArray()}
	for c: Vector3i in cells:
		out.cell.append(Vector3(c))
		out.col.append(cells[c])
	_voxels[mesh] = out
	return out


## Surface voxels grouped into UNIT³ blocks (the falling unit). Rune (GLOW) voxels form their own blocks (they land
## last, like the body shader times them). A block takes the colour of its highest voxel (what the camera sees on top)
## and keeps the voxel extents it really covers (lo/hi, in voxels inside the block) so its box can be cropped.
static func bricks(mesh: Mesh) -> Dictionary:
	if _bricks.has(mesh):
		return _bricks[mesh]
	var vx := voxels(mesh)
	var cells: PackedVector3Array = vx.cell
	var cols: PackedColorArray = vx.col
	var best := {}
	for k in cells.size():
		var c := cells[k]
		var glow := _is_glow(cols[k])
		var b := Vector3i(floori(c.x / UNIT), floori(c.y / UNIT), floori(c.z / UNIT))
		var key := [b, glow]
		var local := c - Vector3(b) * UNIT
		if not best.has(key):
			best[key] = [c.y, cols[k], local, local]
		var row: Array = best[key]
		if c.y > float(row[0]):
			row[0] = c.y
			row[1] = cols[k]
		row[2] = (row[2] as Vector3).min(local)
		row[3] = (row[3] as Vector3).max(local)
	var out := {"cell": PackedVector3Array(), "col": PackedColorArray(), "lo": PackedVector3Array(), "hi": PackedVector3Array(), "glow": PackedByteArray()}
	for key: Array in best:
		out.cell.append(Vector3(key[0]))
		out.col.append(best[key][1])
		out.lo.append(best[key][2])
		out.hi.append(best[key][3])
		out.glow.append(1 if key[1] else 0)
	_bricks[mesh] = out
	return out


static func _is_glow(c: Color) -> bool:      # tower_body.gdshader's magenta GLOW marker test
	return c.r > 0.35 and c.b > 0.35 and c.g < 0.12 * maxf(c.r, c.b) and absf(c.r - c.b) < 0.12


static func _uses_body_shader(mi: MeshInstance3D) -> bool:
	var m := mi.material_override
	return m is ShaderMaterial and (m as ShaderMaterial).shader == BodyView.SHADER


## Rest transform of `n` inside `root` (the model), walking parents (works before the model enters the tree).
static func _rel(n: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			var t: Transform3D = cur.transform
			if cur.has_meta("base_pos"):       # BodyView modular part: its rest position, not the animated one
				t = Transform3D(Basis.IDENTITY, cur.get_meta("base_pos"))
			elif cur.name == "Idle" and root.has_meta("idle_y"):
				t = Transform3D(Basis.IDENTITY, Vector3(0.0, float(root.get_meta("idle_y")), 0.0))
			xf = t * xf
		cur = cur.get_parent()
	return xf


## Start (or restart on a replaced model) the build of `model` under `holder` (the tower). Returns the cube node.
## `rune_col` paints the GLOW cells.
static func prepare() -> void:
	if _cube == null:
		_cube = BoxMesh.new()
		_cube.size = Vector3.ONE * VOXEL           # one voxel; each block scales it to its cropped extents
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER


static func start(holder: Node3D, model: Node3D, rune_col: Color) -> MultiMeshInstance3D:
	prepare()
	var xfs: Array[Transform3D] = []
	var cus := PackedColorArray()
	var cols := PackedColorArray()
	var top := 1.0
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var rel := _rel(mi, model)
		var y0 := rel.origin.y / VOXEL
		var body := _uses_body_shader(mi)
		var vx := bricks(mi.mesh)
		var cells: PackedVector3Array = vx.cell
		var vcols: PackedColorArray = vx.col
		var los: PackedVector3Array = vx.lo
		var his: PackedVector3Array = vx.hi
		var glows: PackedByteArray = vx.glow
		for k in cells.size():
			var c := cells[k]
			var col := vcols[k]
			var rune := glows[k] == 1
			if body:
				col = rune_col if rune else col.lerp(LIGHT_STONE, LIGHTEN)
			var ext := his[k] - los[k] + Vector3.ONE                       # voxels the block really covers
			var centre := c * UNIT + (los[k] + his[k] + Vector3.ONE) * 0.5
			xfs.append(Transform3D(rel.basis * Basis.from_scale(ext), rel * (centre * VOXEL)))
			cus.append(Color(c.x, c.y, c.z, -1.0 if rune and body else (c.y + 0.5) * UNIT + y0))
			cols.append(col)
			top = maxf(top, (c.y + 1.0) * UNIT + y0)
		mi.set_instance_shader_parameter("build_y0", y0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _cube
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k])
		mm.set_instance_color(k, cols[k])
		mm.set_instance_custom_data(k, cus[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "VoxelBuild"
	mmi.multimesh = mm
	mmi.material_override = _mat
	mmi.transform = model.transform
	holder.add_child(mmi)
	mmi.set_instance_shader_parameter("build_layers", top)
	for mi: MeshInstance3D in meshes:
		mi.set_instance_shader_parameter("build_layers", top)
		if not _uses_body_shader(mi):
			mi.visible = false
	set_time(model, mmi, 0.0)
	return mmi


static func set_time(model: Node3D, mmi: MultiMeshInstance3D, t: float) -> void:
	if mmi != null:
		mmi.set_instance_shader_parameter("build_t", t)
	if model != null:
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("build_t", t)


## End the build: the model is whole again, the cubes go away.
static func finish(model: Node3D, mmi: MultiMeshInstance3D) -> void:
	if model != null:
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("build_t", BUILT)
			mi.visible = true
	if mmi != null and is_instance_valid(mmi):
		mmi.queue_free()
