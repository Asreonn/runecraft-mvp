extends SceneTree
const Terrain = preload("res://scripts/world/terrain_view.gd")
const Fog = preload("res://scripts/world/fog_view.gd")
const Vis = preload("res://scripts/world/visibility.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var vis = Vis.new()
	vis.setup(Rect2i(0,0,16,16))
	vis.explore(Vector2i(2,2))
	vis.take_dirty_chunks("idle_a")
	vis.take_dirty_chunks("idle_b")
	check(not vis.has_dirty_chunks("idle_a"), "registered consumer starts clean")
	vis.explore(Vector2i(4,4))
	check(vis.has_dirty_chunks("idle_a") and vis.has_dirty_chunks("idle_b"), "dirty check independent consumers")
	var taken: Array[Vector2i] = vis.take_dirty_chunks("idle_a")
	check(not vis.has_dirty_chunks("idle_a") and vis.has_dirty_chunks("idle_b"), "taking one consumer leaves other dirty")
	taken.clear()
	check(vis.take_dirty_chunks("idle_b").size() == 1, "returned arrays independent")
	var saved: Dictionary = vis.serialize()
	var t = Terrain.new()
	root.add_child(t)
	var mesh := BoxMesh.new()
	t._mesh_cache["tiles/probe.glb"] = [[mesh, Transform3D.IDENTITY]]
	t._mesh_cache["props/probe.glb"] = [[mesh, Transform3D.IDENTITY]]
	var map := {"tiles": [{"cell": Vector2i(2,2), "id": "probe", "rot": 0}], "props": []}
	t.setup(map, vis)
	t._add(Vector2i(2,2), "props/probe.glb", Transform3D.IDENTITY, true)
	t._rebuild(Vector2i.ZERO)
	var idle_revision: int = vis.revision
	for i in 100:
		t.process_terrain()
	check(vis.revision == idle_revision and not vis.has_dirty_chunks("terrain"), "idle terrain leaves state unchanged")
	var chunk: Node = t._chunk_nodes[Vector2i.ZERO]
	var batches: Array = chunk.get_children()
	var buffers := []
	var resources := []
	for b in batches:
		buffers.append(b.multimesh.buffer)
		resources.append(b.multimesh)
	for i in 20:
		t._rebuild(Vector2i.ZERO)
	check(t._chunk_nodes[Vector2i.ZERO] == chunk, "chunk identity")
	for i in batches.size():
		check(chunk.get_child(i) == batches[i] and batches[i].multimesh == resources[i], "batch and resource identity")
		check(batches[i].multimesh.buffer == buffers[i], "byte-identical transform buffer")
	# Removing the last small prop must retire its batch without leaving visible geometry.
	t.set_zoom(30.0)
	t.remove_small(Vector2i(2,2))
	check(t.instances == 1 and t.draw_calls == 1, "removed small batch leaves active counts")
	t.set_zoom(20.0)
	check(batches[1].multimesh.instance_count == 0, "zoom cannot resurrect a retired small batch")
	t._removed_small.clear()
	t._rebuild(Vector2i.ZERO)
	check(chunk.get_child(1) == batches[1] and t.instances == 2, "returning batch reuses its node")
	vis.setup(vis.rect)
	t._rebuild(Vector2i.ZERO)
	check(t.instances == 0 and t.draw_calls == 0, "empty chunks retain no active geometry")
	check(vis.deserialize(saved), "restore visibility")
	t.process_terrain()
	check(t.instances == 2 and t.draw_calls == 2, "restore active geometry")
	check(t._chunk_nodes[Vector2i.ZERO] == chunk, "restore chunk identity")
	for i in 10:
		vis.setup(vis.rect)
		t._rebuild(Vector2i.ZERO)
		check(vis.deserialize(saved), "cycle restores visibility")
		t.process_terrain()
		check(t.instances == 2 and t.draw_calls == 2 and t.get_child_count() == 1, "hide/reveal cycle keeps counts and bounds node pool")
	t.setup(map, vis)
	check(t.get_child_count() == 1 and t.get_child(0).name == "Terrain_0_0", "repeated setup unique chunk name")
	check(get_nodes_in_group("terrain_small").is_empty(), "old small groups removed on setup")
	var fog = Fog.new()
	root.add_child(fog)
	fog.setup(vis, Callable())
	fog.process_fog(0.0)
	var fog_batch: Node = fog._chunks[Vector2i.ZERO]
	var fog_resource: MultiMesh = fog_batch.multimesh
	var newly: Array[Vector2i] = [Vector2i(3,2)]
	vis.explore(newly[0])
	fog.reveal(newly)
	check(fog.covers(newly[0]), "reveal coverage at birth")
	var stamp: float = fog._covering[newly[0]]
	var reveal_data: PackedFloat32Array = fog._reveals[0].data
	fog.process_fog(0.1)
	check(fog._covering[newly[0]] == stamp and fog._reveals[0].data == reveal_data, "reveal timestamps and buffer preserved")
	check(fog._chunks[Vector2i.ZERO] == fog_batch and fog_batch.multimesh == fog_resource, "fog rebuild reuses batch and resource")
	fog.process_fog(2.0)
	check(fog._covering.is_empty() and fog._reveals.is_empty() and fog._pool.multimesh.instance_count == 0, "reveal expiration")
	fog.setup(vis, Callable())
	check(fog.get_child_count() == 2 and fog.get_child(0).name == "Fog_0_0", "fog repeated setup unique names")
	t.free()
	fog.free()
	print("WORLD_POOL_REGRESSION: %d/%d checks passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
