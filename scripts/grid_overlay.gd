extends MeshInstance3D
## Grid-aligned cell overlay: translucent squares for a set of cells plus an outline along the outer
## border of the set. Used for tower range (hover / build ghost), coverage while building and rune
## drop targets. The mesh is only rebuilt when the cell set or colours change.

const TILE := 2.0
const INSET := 0.07
const EDGE := 0.09

var im := ImmediateMesh.new()
var _key := ""
var _empty := true
var pulse := 0.0
var pulse_amp := 0.0
var _mat: StandardMaterial3D


func _init() -> void:
	mesh = im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.render_priority = 1
	material_override = _mat


## cells: Array[Vector2i]; height_of: Callable(Vector2i) -> float (surface y of that cell)
## `sig`: optional caller-side signature of `cells` (skips serialising a large cell list every frame).
func show_cells(cells: Array, height_of: Callable, fill: Color, edge: Color, sig := 0) -> void:
	if cells.is_empty():
		clear()
		return
	_empty = false
	var key := "%s|%s|%s" % [str(sig) if sig != 0 else var_to_str(cells), fill.to_html(), edge.to_html()]
	visible = true
	if key == _key:
		return
	_key = key
	im.clear_surfaces()
	var set := {}
	for c in cells:
		set[c] = true
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := TILE * 0.5
	for c: Vector2i in cells:
		var y: float = height_of.call(c) + 0.045
		var cx := c.x * TILE
		var cz := -c.y * TILE
		if fill.a > 0.0:
			_quad(Vector3(cx - h + INSET, y, cz - h + INSET), Vector3(cx + h - INSET, y, cz + h - INSET), fill)
		# outline on sides that face outside the set (N, E, S, W)
		if not set.has(c + Vector2i(0, 1)):
			_quad(Vector3(cx - h + INSET, y + 0.002, cz - h + INSET), Vector3(cx + h - INSET, y + 0.002, cz - h + INSET + EDGE), edge)
		if not set.has(c + Vector2i(0, -1)):
			_quad(Vector3(cx - h + INSET, y + 0.002, cz + h - INSET - EDGE), Vector3(cx + h - INSET, y + 0.002, cz + h - INSET), edge)
		if not set.has(c + Vector2i(1, 0)):
			_quad(Vector3(cx + h - INSET - EDGE, y + 0.002, cz - h + INSET), Vector3(cx + h - INSET, y + 0.002, cz + h - INSET), edge)
		if not set.has(c + Vector2i(-1, 0)):
			_quad(Vector3(cx - h + INSET, y + 0.002, cz - h + INSET), Vector3(cx - h + INSET + EDGE, y + 0.002, cz + h - INSET), edge)
	im.surface_end()


## Round ranges (user, 2026-11-08: the grid stays in the logic, not in the picture). Each entry is [cell centre
## (Vector2i), radius in tiles]; the disc follows the terrain height under every vertex, with a soft rim and a
## crisp edge line. Overlapping discs (coverage) simply layer their faint fills.
const SEGMENTS := 72
const RINGS := 5
const RIM := 0.35          # tiles of soft fade inside the edge line
const LINE := 0.05         # tiles

func show_circles(circles: Array, height_of: Callable, fill: Color, edge: Color, sig := 0) -> void:
	if circles.is_empty():
		clear()
		return
	_empty = false
	var key := "c|%s|%s|%s" % [str(sig) if sig != 0 else var_to_str(circles), fill.to_html(), edge.to_html()]
	visible = true
	if key == _key:
		return
	_key = key
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for entry in circles:
		var centre: Vector2i = entry[0]
		var r: float = maxf(0.3, float(entry[1]))
		var at := func(rr: float, a: float) -> Vector3:
			var tx := float(centre.x) + cos(a) * rr
			var ty := float(centre.y) + sin(a) * rr
			var y: float = height_of.call(Vector2i(roundi(tx), roundi(ty))) + 0.045
			return Vector3(tx * TILE, y, -ty * TILE)
		var inner := maxf(0.0, r - RIM)
		var radii := []
		for k in RINGS + 1:
			radii.append(inner * float(k) / float(RINGS))
		radii.append(r - LINE)
		var alpha := func(rr: float) -> float:
			if rr <= inner: return fill.a * 0.5
			return fill.a * lerpf(0.5, 1.6, clampf((rr - inner) / maxf(0.001, r - LINE - inner), 0.0, 1.0))
		for i in SEGMENTS:
			var a0 := TAU * float(i) / SEGMENTS
			var a1 := TAU * float(i + 1) / SEGMENTS
			for k in radii.size() - 1:
				var r0: float = radii[k]
				var r1: float = radii[k + 1]
				var c0 := Color(fill.r, fill.g, fill.b, alpha.call(r0))
				var c1 := Color(fill.r, fill.g, fill.b, alpha.call(r1))
				_quad4(at.call(r0, a0), at.call(r0, a1), at.call(r1, a1), at.call(r1, a0), c0, c1)
			var up := Vector3(0, 0.002, 0)
			_quad4(at.call(r - LINE, a0) + up, at.call(r - LINE, a1) + up, at.call(r, a1) + up, at.call(r, a0) + up, edge, edge)
	im.surface_end()


## a, b on the inner ring (colour ci), c, d on the outer ring (colour co).
func _quad4(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ci: Color, co: Color) -> void:
	var p := [a, b, c, a, c, d]
	var cs := [ci, ci, co, ci, co, co]
	for i in 6:
		im.surface_set_color(cs[i])
		im.surface_add_vertex(p[i])


func clear() -> void:
	if _empty:
		return
	_empty = true
	_key = ""
	visible = false
	im.clear_surfaces()


func _quad(a: Vector3, b: Vector3, c: Color) -> void:
	var p := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
	for i in [0, 1, 2, 0, 2, 3]:
		im.surface_set_color(c)
		im.surface_add_vertex(p[i])


func _process(dt: float) -> void:
	if pulse_amp > 0.0 and visible:
		pulse += dt
		_mat.albedo_color = Color(1, 1, 1, 1.0 - pulse_amp * (0.5 + 0.5 * sin(pulse * 5.0)))
