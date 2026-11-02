extends SceneTree
const Terrain = preload("res://scripts/world/terrain_view.gd")
const Fog = preload("res://scripts/world/fog_view.gd")
const Vis = preload("res://scripts/world/visibility.gd")
func _initialize() -> void:
	run.call_deferred()
func snapshot(t: Node) -> String:
	var data := PackedByteArray()
	for chunk in t.get_children():
		for batch in chunk.get_children():
			if not batch.is_queued_for_deletion() and batch.multimesh.instance_count > 0:
				data.append_array(batch.multimesh.buffer.to_byte_array())
	return data.hex_encode().sha256_text()
func fog_snapshot(fog: Node) -> String:
	var data := PackedByteArray()
	for batch in fog.get_children():
		data.append_array(batch.multimesh.buffer.to_byte_array())
	return data.hex_encode().sha256_text()
func run() -> void:
	var vis = Vis.new()
	vis.setup(Rect2i(0, 0, 16, 16))
	vis.reveal_disk(Vector2(8, 8), 6)
	var t = Terrain.new()
	root.add_child(t)
	var mesh := BoxMesh.new()
	t._mesh_cache["tiles/probe.glb"] = [[mesh, Transform3D.IDENTITY]]
	var tiles := []
	for y in 16:
		for x in 16:
			tiles.append({"cell": Vector2i(x,y), "id": "probe", "rot": 0})
	var map := {"tiles": tiles, "props": []}
	t.setup(map, vis)
	var before: int = t.get_child(0).get_instance_id()
	var digest := snapshot(t)
	var nodes_before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var start := Time.get_ticks_usec()
	for i in 200:
		t._rebuild(Vector2i.ZERO)
	var terrain_us := Time.get_ticks_usec() - start
	var nodes_after := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var same: bool = before == t._chunk_nodes[Vector2i.ZERO].get_instance_id()
	# Queued old nodes must be flushed before comparing only the current geometry.
	await process_frame
	var equal := digest == snapshot(t)
	start = Time.get_ticks_usec()
	for i in 20000:
		t.process_terrain()
	var terrain_idle_us := Time.get_ticks_usec() - start
	var fog = Fog.new()
	root.add_child(fog)
	fog.setup(vis, Callable())
	for i in 5:
		fog.process_fog(0.0)
	start = Time.get_ticks_usec()
	for i in 20000:
		fog.process_fog(0.0)
	var fog_us := Time.get_ticks_usec() - start
	var fog_before := fog_snapshot(fog)
	var newly: Array[Vector2i] = vis.reveal_disk(Vector2(12, 12), 4)
	fog.reveal(newly)
	fog.process_fog(0.1)
	var fog_reveal := fog_snapshot(fog)
	fog.process_fog(2.0)
	var fog_after := fog_snapshot(fog)
	print(JSON.stringify({"terrain_200_us": terrain_us, "terrain_idle_20000_us": terrain_idle_us, "fog_idle_20000_us": fog_us, "node_growth_before_flush": nodes_after-nodes_before, "chunk_reused": same, "buffer_equal": equal, "geometry_sha256": digest, "fog_geometry_sha256": [fog_before, fog_reveal, fog_after]}))
	t.free()
	fog.free()
	quit(0 if equal else 1)
