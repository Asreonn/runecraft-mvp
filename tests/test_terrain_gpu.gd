extends RefCounted
const Terrain := preload("res://scripts/world/terrain_view.gd")
const Faces := preload("res://scripts/world/terrain_faces.gd")
const Vis := preload("res://scripts/world/visibility.gd")
var _samples := {}
var _proof_pairs := {}
var _checked_variants := {}

## Independent coverage oracle: expand original boundary triangles onto the authored
## 0.04 voxel face grid. Refuse off-grid vertices. A missing bridge/river voxel fails.
func pixels(mesh: Mesh, side: int) -> Dictionary:
	var key := "%d|%d" % [mesh.get_instance_id(), side]
	if _samples.has(key): return _samples[key]
	var out := {}
	var axis := 0 if side < 2 else 2
	var u := 2 if axis == 0 else 0
	var normal: Vector3 = Faces.NORMALS[side]
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		for i in range(0, idx.size(), 3):
			var points := []
			for j in 3:
				var v := verts[idx[i + j]]
				if norms[idx[i + j]].dot(normal) < 0.999 or absf(v[axis] - normal[axis]) > 0.00001: break
				points.append(Vector2(v[u], v.y) / 0.04)
			if points.size() != 3: continue
			var a: Vector2 = points[0]; var b: Vector2 = points[1]; var c: Vector2 = points[2]
			for p: Vector2 in points:
				assert(p.distance_to(p.round()) < 0.001, "coverage oracle requires voxel-grid triangles")
			for y in range(roundi(minf(a.y, minf(b.y, c.y))), roundi(maxf(a.y, maxf(b.y, c.y)))):
				for x in range(roundi(minf(a.x, minf(b.x, c.x))), roundi(maxf(a.x, maxf(b.x, c.x)))):
					var p := Vector2(x + 0.5, y + 0.5)
					var signs := [(b - a).cross(p - a), (c - b).cross(p - b), (a - c).cross(p - c)]
					if (signs.min() >= -0.0001 or signs.max() <= 0.0001): out[Vector2i(x, y)] = true
	_samples[key] = out
	return out

func unchanged_surface(source: Mesh, drawn: Mesh, mask: int) -> bool:
	var key := "%d|%d|%d" % [source.get_instance_id(), drawn.get_instance_id(), mask]
	if _checked_variants.has(key): return _checked_variants[key]
	var valid := source.get_surface_count() == drawn.get_surface_count()
	for s in source.get_surface_count():
		var a := source.surface_get_arrays(s)
		var b := drawn.surface_get_arrays(s)
		var packed_a := RenderingServer.mesh_get_surface(source.get_rid(), s)
		var packed_b := RenderingServer.mesh_get_surface(drawn.get_rid(), s)
		for field in ["vertex_data", "attribute_data", "skin_data", "format", "vertex_count", "aabb", "uv_scale"]:
			if packed_a.get(field) != packed_b.get(field): valid = false
		for attribute in Mesh.ARRAY_MAX:
			if attribute != Mesh.ARRAY_INDEX and a[attribute] != b[attribute]:
				valid = false
		if source.surface_get_material(s) != drawn.surface_get_material(s): valid = false
		var src: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
		var dst: PackedInt32Array = b[Mesh.ARRAY_INDEX] if b[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(b[Mesh.ARRAY_VERTEX].size()))
		var cursor := 0
		for i in range(0, src.size(), 3):
			if cursor + 2 < dst.size() and src[i] == dst[cursor] and src[i + 1] == dst[cursor + 1] and src[i + 2] == dst[cursor + 2]:
				cursor += 3
				continue
			var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var bit := 0
			var bottom := true
			for j in 3:
				bottom = bottom and normals[src[i + j]].y < -0.999 and absf(vertices[src[i + j]].y - source.get_aabb().position.y) < 0.00001
			if bottom: bit = 16
			for d in 4:
				var side := true
				var axis := 0 if d < 2 else 2
				for j in 3:
					side = side and normals[src[i + j]].dot(Faces.NORMALS[d]) > 0.999 and absf(vertices[src[i + j]][axis] - Faces.NORMALS[d][axis]) < 0.00001
				if side: bit = 1 << d
			if bit == 0 or not bit & mask:
				valid = false
		if cursor != dst.size(): valid = false
	_checked_variants[key] = valid
	return valid

func prove(terrain: Node, t, label: String) -> void:
	var failures := 0
	var checked := 0
	var bottom_bad := 0
	for c in terrain._tile_geometry:
		var mask: int = terrain._tile_mask(c)
		var me: Array = terrain._tile_geometry[c]
		for side in 4:
			if not mask & (1 << side): continue
			var world_side: int = terrain._world_side(me[1], side)
			var nc: Vector2i = c + Faces.DIRS[world_side]
			if not terrain._tile_geometry.has(nc) or not (terrain._vis.is_explored(nc) or terrain._vis.explored_neighbours(nc) > 0):
				failures += 1
				continue
			var neighbour: Array = terrain._tile_geometry[nc]
			var nd := -1
			for d in 4:
				if terrain._world_side(neighbour[1], d) == (world_side ^ 1): nd = d
			var neighbour_xf: Transform3D = neighbour[1]
			var my_xf: Transform3D = me[1]
			var inverse_basis := neighbour_xf.basis.inverse()
			var relative := Transform3D(inverse_basis * my_xf.basis, inverse_basis * (my_xf.origin - neighbour_xf.origin))
			var proof_key := "%d|%d|%d|%d|%s|%s|%s|%s" % [me[0].get_instance_id(), side, neighbour[0].get_instance_id(), nd, relative.origin.snapped(Vector3.ONE * 0.00001), relative.basis.x.snapped(Vector3.ONE * 0.00001), relative.basis.y.snapped(Vector3.ONE * 0.00001), relative.basis.z.snapped(Vector3.ONE * 0.00001)]
			if _proof_pairs.has(proof_key):
				failures += _proof_pairs[proof_key][0]
				checked += _proof_pairs[proof_key][1]
				continue
			var pair_bad := 0
			var opposing := pixels(neighbour[0], nd)
			var mine := pixels(me[0], side)
			# World tangent may reverse at a quarter-turn; transform each voxel centre.
			for pixel: Vector2i in mine:
				var p := Vector3.ZERO
				var axis := 0 if side < 2 else 2
				p[axis] = Faces.NORMALS[side][axis]
				p[2 if axis == 0 else 0] = (pixel.x + 0.5) * 0.04
				p.y = (pixel.y + 0.5) * 0.04
				var other: Vector3 = relative * p
				var q := Vector2i(floori(other[2 if nd < 2 else 0] / 0.04 + 0.00001), floori(other.y / 0.04 + 0.00001))
				var plane_axis := 0 if nd < 2 else 2
				if absf(other[plane_axis] - Faces.NORMALS[nd][plane_axis]) > 0.00001 or not opposing.has(q): pair_bad += 1
				checked += 1
			failures += pair_bad
			_proof_pairs[proof_key] = [pair_bad, mine.size()]
		if mask & Faces.BOTTOM:
			for yaw in [45.0, 135.0, 225.0, 315.0]:
				var eye_direction := Vector3(sin(deg_to_rad(yaw)), 1.0, cos(deg_to_rad(yaw))).normalized()
				if ((me[1] as Transform3D).basis * Vector3.DOWN).dot(eye_direction) >= 0: bottom_bad += 1
	t.check(checked > 0, label + " has certified hidden side voxels", str(checked))
	t.check(failures == 0, label + " every removed side voxel has a DRAWN opaque neighbour", str(failures))
	t.check(bottom_bad == 0, label + " bottoms backface all four 45 degree diagonal cameras")
	var bad_batch := 0
	var caster_bad := 0
	var attribute_bad := 0
	for holder in terrain.get_children():
		for batch: MultiMeshInstance3D in holder.get_children():
			if batch.multimesh.instance_count == 0 or batch.has_meta("decal"): continue   # contact shadows are flat decals
			var tile: bool = batch.get_meta("tile")
			var small: bool = batch.is_in_group("terrain_small")
			var should_cast := not tile and not small
			if (batch.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) != should_cast: caster_bad += 1
			if not tile: continue
			if not unchanged_surface(batch.get_meta("source_mesh"), batch.multimesh.mesh, batch.get_meta("face_mask")): attribute_bad += 1
			# Dummy renderer returns identity from get_instance_transform immediately
			# after a bulk upload. Inspect the actual uploaded buffer instead.
			var buffer := batch.multimesh.buffer
			for i in batch.multimesh.instance_count:
				var j := i * 12
				var basis := Basis(Vector3(buffer[j], buffer[j + 4], buffer[j + 8]), Vector3(buffer[j + 1], buffer[j + 5], buffer[j + 9]), Vector3(buffer[j + 2], buffer[j + 6], buffer[j + 10]))
				var xf := Transform3D(basis, Vector3(buffer[j + 3], buffer[j + 7], buffer[j + 11]))
				var c := Vector2i(roundi(xf.origin.x / 2.0), roundi(-xf.origin.z / 2.0))
				if batch.get_meta("face_mask") & ~terrain._tile_mask(c):
					bad_batch += 1
	t.check(bad_batch == 0, label + " shared mask is safe for every MultiMesh instance")
	t.check(caster_bad == 0, label + " terrain caster policy: large props only")
	t.check(attribute_bad == 0, label + " exact vertex/material data and remaining index order preserved")

func keep_casters(node: Node, t, label: String) -> void:
	var count := 0
	var bad := 0
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		count += 1
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: bad += 1
	t.check(count > 0 and bad == 0, label + " visible mesh casters retained")

## The previous exhaustive algorithm is an equality oracle as well as a safety
## check: the cache must keep EVERY certificate, not merely avoid unsafe ones.
func exhaustive_masks(terrain: Node) -> Dictionary:
	var faces := Faces.new()
	var masks := {}
	for c in terrain._tile_geometry:
		var me: Array = terrain._tile_geometry[c]
		var mask := Faces.BOTTOM if faces.info(me[0]).bottom else 0
		for d in 4:
			var wd: int = terrain._world_side(me[1], d)
			if wd < 0: continue
			var neighbour: Array = terrain._tile_geometry.get(c + Faces.DIRS[wd], [])
			if neighbour.is_empty(): continue
			var target := faces.side_range(me[0], d) + Vector2.ONE * (me[1] as Transform3D).origin.y
			for nd in 4:
				if terrain._world_side(neighbour[1], nd) != (wd ^ 1): continue
				var spans := []
				for span: Vector2 in faces.info(neighbour[0]).sides[nd]: spans.append(span + Vector2.ONE * (neighbour[1] as Transform3D).origin.y)
				if Faces.covers(spans, target): mask |= 1 << d
		masks[c] = mask
	return masks

func run(g, t) -> void:
	t.context = "terrain GPU geometry"
	var terrain: Node = g.wb.terrain
	var catalog_ok := true
	var certificates_ok := true
	for folder in ["tiles", "props"]:
		for file in DirAccess.get_files_at("res://assets/" + folder):
			if not file.ends_with(".glb"): continue
			var rel: String = folder + "/" + file
			catalog_ok = catalog_ok and terrain._mesh_cache.has(rel)
			if folder != "tiles": continue
			var parts: Array = terrain._mesh_cache.get(rel, [])
			if parts.size() == 1:
				certificates_ok = certificates_ok and terrain._faces._info.has(parts[0][0].get_instance_id())
	t.check(catalog_ok, "boot caches tile and prop catalog before any later map introduces a GLB")
	t.check(certificates_ok, "boot certifies every catalog tile even when absent from this seed")
	prove(terrain, t, "initial fog border")
	var before_count: int = terrain.draw_calls
	var before_instances: int = terrain.instances
	for k in terrain._vis.chunks(): terrain._rebuild(k)
	t.check(terrain.draw_calls == before_count and terrain.instances == before_instances, "warm rebuild preserves batch/instance count")
	var vis = g.world_rt.vis
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x): vis.explore(Vector2i(x, y))
	terrain.process_terrain()
	prove(terrain, t, "fully explored")
	var changed := 0
	for holder in terrain.get_children():
		for batch: MultiMeshInstance3D in holder.get_children():
			if batch.multimesh.instance_count > 0 and batch.get_meta("face_mask", 0) > 0: changed += 1
	t.check(changed > 0, "actual tile meshes lose indices")
	var cell: Vector2i = g.wb.buildable.keys()[0]
	t.check(g.try_build(cell), "real build fixture succeeds")
	var tower: Node = g.towers.back()
	keep_casters(tower.model, t, "tower")
	prove(terrain, t, "build refresh")
	t.check(g.sell_tower(tower), "real sell refresh succeeds")
	prove(terrain, t, "sell refresh")
	keep_casters(g.wb.castle_node, t, "castle")
	for camp: Node in g.camps.nodes:
		keep_casters(camp, t, "camp gate/tents")
	g._spawn("normal")
	var enemy = g.enemies.back()
	enemy.visible = true
	var bodies: MultiMesh = enemy._batch_group.body.instances
	var body: MultiMeshInstance3D = g.vfx._enemy_batch.get_children().filter(func(node):
		return node is MultiMeshInstance3D and node.multimesh == bodies)[0]
	t.check(body.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "enemy batch keeps real-time shadow casting")
	t.check(terrain._face_masks == exhaustive_masks(terrain), "cached masks retain every exhaustive round-one certificate")
	var profile_count: int = terrain._faces._profile_count
	var staged := Terrain.new()
	g.add_child(staged)
	var map: Dictionary = g.map.duplicate()
	map["_staged_terrain"] = true
	staged.setup(map, vis)
	staged.remove_small(cell)
	t.check(staged._chunk_nodes.is_empty() and staged._removed_small.has(cell), "prop removal during staging never starts a synchronous rebuild")
	t.check(not staged.ready_for_play and staged._geometry_dirty, "staged setup defers face preparation before any rebuild")
	while not staged.ready_for_play: await t.process_frame
	t.check(staged._faces == terrain._faces and staged._mesh_cache == terrain._mesh_cache, "new terrain view reuses process mesh and face caches")
	t.check(staged._faces._profile_count == profile_count, "same tile ids and rotations never decode faces again")
	t.check(staged._face_masks == terrain._face_masks, "staged preparation keeps every synchronous certificate")
	t.check(not staged._geometry_dirty and staged.face_prepare_ms > 0.0, "all staged certificates ready before play")
	prove(staged, t, "staged fully explored")
	staged.free()
	# Exposed edge, partial-height neighbour and missing/bridge-like neighbour must retain sides.
	t.check(terrain._world_side(Transform3D(Basis(Vector3.UP, 0.001), Vector3.ZERO), 0) == -1, "off-axis geometry refuses adjacency certificate")
	t.check(not Faces.covers([Vector2(-0.16, -0.08)], Vector2(-0.16, 0.0)), "half-height neighbour cannot cover full side")
	t.check(not Faces.covers([Vector2(-0.16, -0.12), Vector2(-0.08, 0.0)], Vector2(-0.16, 0.0)), "visible vertical gap stays")
	t.check(Faces.covers([Vector2(-0.16, -0.08), Vector2(-0.08, 0.0)], Vector2(-0.16, 0.0)), "touching solid colour strips cover side")
	var skirt := g.wb.root.get_node("SoilSkirt") as MeshInstance3D
	t.check(skirt.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "underground soil never casts")
	t.check(skirt.position.y + (skirt.mesh as BoxMesh).size.y * 0.5 <= -0.16 + 0.00001, "soil top at/below lowest terrain plane")
	var sun: DirectionalLight3D
	for n in g.get_children():
		if n is DirectionalLight3D: sun = n
	t.check((-sun.basis.z).y < 0.0, "sun travels down: soil cannot shadow surface")
	# Visual v1 can concentrate cascades, but the far edge at maximum zoom must still receive shadows.
	t.check((sun.shadow_enabled or preload("res://scripts/graphics.gd").baked) and sun.directional_shadow_max_distance >= g.cam_rig.distance + g.cam_rig.max_size * 0.5 and sun.directional_shadow_max_distance <= 90.0, "sun shadows cover maximum view without extending old distance budget")
	t.check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "single sun uses two shadow cascades")
	t.check(g.world_rt.probe._marker.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "wisp marker never casts")
	g.vfx.particles(Vector3.ZERO, Color.WHITE, Color.GRAY, 2)
	g.vfx.mark(g.wb.castle_node, 0.4, 0.2)
	g.vfx.meteor(Vector3.ZERO, 0.2, Callable())
	var bad_particles := 0
	for node in g.vfx.get_children():
		if node is CPUParticles3D and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: bad_particles += 1
	t.check(bad_particles == 0, "particle bursts do not cast")
	var bad_vfx := 0
	for rec in g.vfx.fx:
		if rec.node is GeometryInstance3D and rec.node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: bad_vfx += 1
	for rec in g.vfx.movers:
		if rec.has("shadow") and rec.shadow.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: bad_vfx += 1
	t.check(bad_vfx == 0, "transparent VFX including meteor contact disc do not cast")
	# Solid meteor is intentionally retained: its airborne shadow is visible, needs GPU A/B.
	var meteor: Node = g.vfx.movers.back().node
	for mi in meteor.find_children("*", "MeshInstance3D", true, false):
		t.check(mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "solid meteor visible shadow retained")
	t.finish()
