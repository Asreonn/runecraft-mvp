extends RefCounted
## Byte-for-byte comparison with the retained, independent original rebuild, on every
## chunk of the runner's fixed-seed world. Includes submission receipts for the dummy renderer.
const Terrain := preload("res://scripts/world/terrain_view.gd")
const Visibility := preload("res://scripts/world/visibility.gd")

func _snapshot(view: Node3D, k: Vector2i) -> Dictionary:
	var out: Dictionary = {}
	var batches: Dictionary = view._chunk_batches.get(k, {})
	for key: String in batches:
		var batch: MultiMeshInstance3D = batches[key]
		out[key] = [batch.multimesh.instance_count, batch.visible, batch.multimesh.mesh,
			batch.material_override, batch.cast_shadow, batch.is_in_group("terrain_small"),
			batch.get_meta("tile"), batch.get_meta("face_mask", -1), batch.multimesh.buffer]
	var decal: MultiMeshInstance3D = view._chunk_decals.get(k)
	if decal != null:
		out["shadows"] = [decal.multimesh.instance_count, decal.material_override,
			decal.multimesh.mesh, decal.cast_shadow]
		# Dummy rendering preserves buffer uploads but cannot read back per-instance
		# legacy setters. Their independently packed submission is compared above.
		if decal.multimesh.instance_count > 0 and not view._draw_cache.chunks.is_empty():
			out["shadow_upload_valid"] = [decal.multimesh.buffer == view._test_uploads[k]["shadows"]]
		elif decal.multimesh.instance_count > 0:
			out["shadow_upload_valid"] = [true]
	return out

func _difference(lhs: Dictionary, rhs: Dictionary) -> String:
	for key: String in lhs:
		if not rhs.has(key): return "missing key " + key
		for i in lhs[key].size():
			if lhs[key][i] != rhs[key][i]:
				return "%s field=%d fast=%s old=%s" % [key, i, str(lhs[key][i]).left(240), str(rhs[key][i]).left(240)]
	return "key sets differ"

func _compare(fast: Node3D, old: Node3D, vis: RefCounted, t: SceneTree, label: String) -> void:
	var submitted_floats: int = 0
	for k: Vector2i in vis.chunks():
		Terrain.test_legacy_rebuild = false
		fast._rebuild(k)
		Terrain.test_legacy_rebuild = true
		old._rebuild(k)
		var lhs: Dictionary = fast._test_uploads[k]
		var rhs: Dictionary = old._test_uploads[k]
		t.check(lhs == rhs, "%s %s exact float32 uploads, keys and order" % [label, k])
		var actual: Dictionary = _snapshot(fast, k)
		var reference: Dictionary = _snapshot(old, k)
		t.check(actual == reference, "%s %s counts, materials, meshes, masks, casters and renderer buffers" % [label, k], _difference(actual, reference) if actual != reference else "")
		for data: PackedFloat32Array in lhs.values(): submitted_floats += data.size()
	t.check(fast.instances == old.instances and fast.draw_calls == old.draw_calls, label + " global geometry counters")
	if label != "empty" and label != "reset": t.check(submitted_floats > 0, label + " nonempty submission proof")
	print("TERRAIN_EQUALITY %s chunks=%d submitted_floats=%d" % [label, vis.chunks().size(), submitted_floats])
	Terrain.test_legacy_rebuild = false

func run(g: Node, t: SceneTree) -> void:
	t.context = "terrain_rebuild"
	var vis := Visibility.new()
	vis.setup(g.world_rt.vis.rect)
	var old := Terrain.new()
	var fast := Terrain.new()
	g.add_child(old)
	g.add_child(fast)
	Terrain.test_legacy_rebuild = true
	old.setup(g.map, vis)
	Terrain.test_legacy_rebuild = false
	fast.setup(g.map, vis)
	old.test_capture_uploads = true
	fast.test_capture_uploads = true
	t.check(fast._draw_cache.chunks.size() == vis.chunks().size(), "all static chunks prepared at world build, including deep fog")
	_compare(fast, old, vis, t, "empty")
	vis.reveal_disk(Vector2(g.map.castle), 10.5)
	_compare(fast, old, vis, t, "castle")
	# Isolated cells and diagonals, both sides of chunk seams and the negative apron.
	for c: Vector2i in [Vector2i(-1, -1), Vector2i(0, 0), Vector2i(15, 15), Vector2i(16, 16), Vector2i(31, 16), vis.rect.position, vis.rect.end - Vector2i.ONE]:
		vis.explore(c)
	for y in range(vis.rect.position.y, vis.rect.end.y, 3):
		for x in range(vis.rect.position.x, vis.rect.end.x, 5): vis.explore(Vector2i(x, y))
	_compare(fast, old, vis, t, "sparse_seams")
	var saved: Dictionary = vis.serialize()
	for ci in range(0, fast._cells.size(), 7):
		var c: Vector2i = fast._cells.keys()[ci]
		fast.remove_small(c)
		old.remove_small(c)
	for ci in range(3, fast._cells.size(), 11):
		var c: Vector2i = fast._cells.keys()[ci]
		fast.clear_decor(c)
		old.clear_decor(c)
	_compare(fast, old, vis, t, "removed")
	_compare(fast, old, vis, t, "repeat")
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x): vis.explore(Vector2i(x, y))
	_compare(fast, old, vis, t, "full")
	t.check(vis.deserialize(saved), "restore visibility fixture")
	_compare(fast, old, vis, t, "restored")
	# Static per-cell additions invalidate only that chunk, without losing the current fog/removals.
	var c: Vector2i = g.map.castle
	var k: Vector2i = Visibility.chunk_of(c)
	var rel: String = "props/deco_stone_pair.glb"
	var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(c.x * 2.0, 0.0, -c.y * 2.0))
	fast._add(c, rel, xf, true)
	old._add(c, rel, xf, true)
	t.check(not fast._draw_cache.chunks.has(k), "_add invalidates affected static chunk")
	_compare(fast, old, vis, t, "added_prop")
	# A second setup on the same views must discard old data, removal queues and masks.
	vis.setup(vis.rect)
	Terrain.test_legacy_rebuild = true
	old.setup(g.map, vis)
	Terrain.test_legacy_rebuild = false
	fast.setup(g.map, vis)
	t.check(fast._pending_rebuild.is_empty() and fast._later.is_empty(), "setup clears deferred old-world queues")
	_compare(fast, old, vis, t, "reset")
	old.free()
	fast.free()
	Terrain.test_legacy_rebuild = false
	t.finish()
