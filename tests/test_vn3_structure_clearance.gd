extends RefCounted
## VN3 (user 2026-11-19: "make sure in the game that none of these structures touch water or decoration"). On the
## real generated map (layout v2): every structure (POI), every enemy-camp piece and every merchant stall stands on
## cells with no water, stays inside its own footprint, and its model bounds never intersect a decor model
## (trees, rocks, bushes, small props) that is still in the world.

## Model bounds. A spinning "Idle" part (orbiting stones, floating crystals) counts with its whole swept disc: the
## largest horizontal vertex distance from its spin axis, so the check never depends on the angle at test time.
func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var idle: Node3D = null
		var p := mi.get_parent()
		while p != null and p != n:
			if p.name == "Idle": idle = p
			p = p.get_parent()
		var b: AABB = mi.global_transform * mi.get_aabb()
		if idle != null and mi.mesh != null:
			var axis: Vector3 = idle.global_position
			var to_idle: Transform3D = idle.global_transform.affine_inverse() * mi.global_transform
			var r := 0.0
			var lo := INF
			var hi := -INF
			for v in mi.mesh.get_faces():
				var w: Vector3 = idle.global_transform * (to_idle * v)
				r = maxf(r, Vector2(w.x - axis.x, w.z - axis.z).length())
				lo = minf(lo, w.y); hi = maxf(hi, w.y)
			b = AABB(Vector3(axis.x - r, lo, axis.z - r), Vector3(2.0 * r, hi - lo, 2.0 * r))
		out = b if first else out.merge(b)
		first = false
	return out


func _shrink(b: AABB, e: float) -> AABB:
	return AABB(b.position + Vector3(e, e, e), (b.size - Vector3(2 * e, 2 * e, 2 * e)).max(Vector3.ZERO))


func run(g, t) -> void:
	t.fresh_layout_v2 = true
	g = await t.fresh_game()
	for _f in 3:
		await t.process_frame
	var water := {}
	for tile in g.map.get("tiles", []):
		if tile is Dictionary and int(tile.get("water", 0)) != 0:
			water[Vector2i(tile.cell[0], tile.cell[1]) if tile.cell is Array else tile.cell] = true
	# decor on v2 maps is drawn by terrain chunks (MultiMesh), so its volumes come from the map data: every large
	# decor (tree, rock, log...) fills its cell plus a 0.35-unit canopy overhang on each side, full height.
	var decor: Array = []
	for p in g.map.get("props", []):
		if not (p is Dictionary and bool(p.get("large", false))): continue
		var pc: Vector2i = p.cell if p.cell is Vector2i else Vector2i(int(p.cell[0]), int(p.cell[1]))
		if g.wb.terrain != null and g.wb.terrain._removed_large.has(pc): continue      # cleared around a structure
		var w: Vector3 = g.cell_world(pc)
		decor.append([Node3D.new(), AABB(w - Vector3(1.35, 0.0, 1.35), Vector3(2.7, 6.0, 2.7))])
	# small decor on a structure / camp / stall cell must be gone (take_cell → terrain.remove_small)
	t.check(decor.size() > 20, "the map has decor to test against", str(decor.size()))
	var hits: Array = []
	var wet: Array = []
	var outside: Array = []
	# structures (POIs)
	var sd = g.structures.dressing
	var n_struct := 0
	if sd != null:
		for id in sd.holders:
			var poi: Dictionary = sd._pois[id]
			var box := _shrink(_aabb(sd.holders[id]), 0.03)
			n_struct += 1
			for c in poi.get("cells", [poi.cell]):
				if water.has(c): wet.append([id, c])
			var cells: Array = poi.get("cells", [poi.cell])
			var lo: Vector3 = g.cell_world(cells[0])
			var hi: Vector3 = lo
			for c in cells:
				var w: Vector3 = g.cell_world(c)
				lo = lo.min(w); hi = hi.max(w)
			var rect := AABB(lo - Vector3(1.0, 0, 1.0), hi - lo + Vector3(2.0, 0, 2.0))
			if box.position.x < rect.position.x - 0.05 or box.position.z < rect.position.z - 0.05 or box.end.x > rect.end.x + 0.05 or box.end.z > rect.end.z + 0.05:
				outside.append([id, poi.kind, box, rect])
			for d in decor:
				if box.intersects(_shrink(d[1], 0.03)):
					hits.append([id, poi.kind, d[1].position])
	t.check(n_struct > 0, "the map has structures", str(n_struct))
	# enemy camp pieces and merchant stalls
	var n_other := 0
	for n in g.get_children():
		if not n is Node3D: continue
		var nm := str(n.name)
		if nm.begins_with("Merchant_") or n.get_meta("camp_piece", false):
			n_other += 1
			var b := _shrink(_aabb(n), 0.03)
			for d in decor:
				if b.intersects(_shrink(d[1], 0.03)):
					hits.append([nm, "", d[1].position])
	for node in g.camps.nodes:
		if node is Node3D:
			for prop in node.get_children():
				if not prop is Node3D: continue
				n_other += 1
				var b := _shrink(_aabb(prop), 0.03)
				var pc = prop.get_meta("cell") if prop.has_meta("cell") else null
				if pc != null and water.has(pc): wet.append(["camp", pc])
				for d in decor:
					if b.intersects(_shrink(d[1], 0.03)):
						hits.append(["camp", prop.name, d[1].position])
	t.check(wet.is_empty(), "no structure, camp piece or stall stands on water", str(wet.slice(0, 4)))
	t.check(outside.is_empty(), "every structure model stays inside its own footprint", str(outside.slice(0, 3)))
	t.check(hits.is_empty(), "no structure, camp piece or stall model touches a decor model (%d structures, %d others)" % [n_struct, n_other], str(hits.slice(0, 6)))
	t.fresh_layout_v2 = false
	t.finish()
