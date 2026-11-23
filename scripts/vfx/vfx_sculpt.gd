extends RefCounted
## Shared geometry for raised pack silhouettes. Normalised horizontal corners
## remain inside the real area disk, including shader sway and water curl.

static func area_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 2:
		var count := 3 if ring == 0 else 5
		var radius := 0.28 if ring == 0 else 0.65
		for i in count:
			var angle: float = TAU * (float(i) + float(ring) * 0.37) / float(count)
			var center := Vector2(cos(angle), sin(angle)) * radius
			for cross_plane in 2:
				var side := Vector2(cos(angle + cross_plane * PI * 0.5), sin(angle + cross_plane * PI * 0.5))
				for row in 6:
					for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
						var uv := Vector2(c.x, (float(row) + c.y) / 6.0)
						var xz := center + side * (uv.x - 0.5) * 0.22
						st.set_uv(Vector2(uv.x, 1.0 - uv.y))
						st.set_uv2(center)
						st.set_normal(Vector3.UP)
						st.add_vertex(Vector3(xz.x, uv.y, xz.y))
	return st.commit()


## Six separated tapered, hooked tongues; geometry carries the silhouette even when
## the pack atlas reaches a faint frame. Two planes per tongue preserve diagonal views.
static func flame_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var angle: float = TAU * float(i) / 6.0 + 0.25
		var center := Vector2(cos(angle), sin(angle)) * (0.30 if i % 2 == 0 else 0.62)
		for plane in 2:
			var side := Vector2(cos(angle + plane * PI * 0.5), sin(angle + plane * PI * 0.5))
			for row in 6:
				for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var h: float = (float(row) + c.y) / 6.0
					var width: float = 0.36 * (1.0 - h * h)
					var hook: float = sin(h * PI) * 0.10 + h * h * 0.065
					var xz: Vector2 = center + side * ((c.x - 0.5) * width + hook)
					st.set_uv(Vector2(c.x, 1.0 - h)); st.set_uv2(center)
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(xz.x, h, xz.y))
	return st.commit()


## Seven disconnected curling foam crests, with open space between each sector.
static func water_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var center_angle: float = TAU * float(i) / 7.0
		for row in 5:
			for segment in 3:
				for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var u: float = (float(segment) + c.x) / 3.0
					var h: float = (float(row) + c.y) / 5.0
					var angle: float = center_angle + (u - 0.5) * 0.53
					var r: float = 0.52 + sin(h * 2.1) * 0.22
					var peak: float = 0.65 + 0.30 * sin(u * PI)
					st.set_uv(Vector2(u, 1.0 - h)); st.set_uv2(Vector2(cos(center_angle), sin(center_angle)) * 0.5)
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(cos(angle) * r, h * peak, sin(angle) * r))
	return st.commit()


## Four separated rising pockets, rather than a full curtain of green atlas cards.
static func poison_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var angle: float = TAU * float(i) / 4.0 + 0.4
		var center := Vector2(cos(angle), sin(angle)) * (0.35 if i % 2 == 0 else 0.58)
		var sphere := SphereMesh.new()
		sphere.radius = 0.17; sphere.height = 0.34
		sphere.radial_segments = 8; sphere.rings = 4
		var arrays: Array = sphere.get_mesh_arrays()
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for index in arrays[Mesh.ARRAY_INDEX]:
			st.set_uv(uvs[index]); st.set_uv2(center); st.set_normal(Vector3.UP)
			st.add_vertex(vertices[index] + Vector3(center.x, 0.32 + float(i % 2) * 0.28, center.y))
	return st.commit()


## Horizontal pack rune sheets at three real heights; UV2.x selects rotation direction.
static func rune_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for level in 3:
		var radius := 0.68 - float(level) * 0.13
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_uv(uv)
			st.set_uv2(Vector2(float(level), 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3((uv.x * 2.0 - 1.0) * radius, 0.24 + float(level) * 0.34, (uv.y * 2.0 - 1.0) * radius))
	return st.commit()


## One narrow central crossed column, rather than pillars scattered around the rim.
static func pillar_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane in 2:
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var x: float = (uv.x - 0.5) * 0.32
			st.set_uv(Vector2(uv.x, 1.0 - uv.y))
			st.set_uv2(Vector2.ZERO)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x if plane == 0 else 0.0, uv.y, x if plane == 1 else 0.0))
	return st.commit()


## Open funnel silhouette with a narrow ground eye and wide intake at altitude.
static func vortex_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 8:
		for segment in 32:
			for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var h: float = (float(row) + uv.y) / 8.0
				var u: float = (float(segment) + uv.x) / 32.0
				var angle: float = u * TAU
				var r: float = 0.12 + h * h * 0.53
				st.set_uv(Vector2(u, h))
				st.set_normal(Vector3(cos(angle), 0, sin(angle)))
				st.add_vertex(Vector3(cos(angle) * r, h, sin(angle) * r))
	return st.commit()
