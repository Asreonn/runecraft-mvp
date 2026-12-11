extends SceneTree
## GPU game-camera verification shots for Run v3 biome water-tower bases, lava bridge (no foam),
## and biome castle5 aprons -> tests/artifacts/v3_biomes/bases/.

var out := "tests/artifacts/v3_biomes/bases"
var seed_value := 7


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 >= a.size():
			break
		match a[i]:
			"--out": out = a[i + 1]
			"--seed": seed_value = int(a[i + 1])
	_run.call_deferred()


func _hide_ui(g: Node) -> void:
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	for cl in g.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false


func _pick_water_cell(g) -> Vector2i:
	var water_cells: Array = g.map.v3.terrain.water
	if water_cells.is_empty():
		return Vector2i(-1, -1)
	var br: Variant = g.map.get("bridge", Vector2i(-1, -1))
	if br is Vector2i and br.x >= 0:
		var best: Vector2i = water_cells[0]
		var best_d := 999999.0
		for wc: Vector2i in water_cells:
			var d := Vector2(wc - br).length()
			if d >= 1.5 and d < best_d:
				best_d = d
				best = wc
		return best
	return water_cells[water_cells.size() / 2]


func _snap(g, focus_pos: Vector3, cam_size: float, filename: String) -> void:
	g.cam_rig.focus(focus_pos, cam_size)
	g.cam_rig.snap_now()
	for _i in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s" % [out, filename])


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	g.campaign.run.seed = seed_value
	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run.modifiers.erase("roads_v1")
	g.campaign.run.modifiers.erase("layout_v5")
	DirAccess.make_dir_recursive_absolute(out)

	for bid: String in ["glacier", "volcanic", "canyon"]:
		g.v3_state()["biomes"] = [bid, bid, bid]
		g.campaign.run.map_index = 1
		g.seed_value = g.campaign.map_seed()
		g.campaign.run.modifiers["v3_map"] = {"kind": "normal", "index": 1, "biome": bid}
		g.rebuild_map()
		g.paused = true
		await process_frame
		var size: Vector2i = g.map.size
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(size) * 0.5, size.length()))
		for _i in 25:
			await process_frame
		_hide_ui(g)

		var wc := _pick_water_cell(g)
		if wc.x >= 0:
			g.place_tower(wc, 0)
			# Focus close on the water tower + base + collar (game 45-deg camera)
			await _snap(g, g.cell_world(wc) + Vector3(0.0, 0.3, 0.0), 9.5, "%s_water_tower.png" % bid)

		if bid == "volcanic":
			var br: Variant = g.map.get("bridge", Vector2i(-1, -1))
			if br is Vector2i and br.x >= 0:
				await _snap(g, g.cell_world(br), 13.0, "volcanic_bridge_lava.png")
			var castle: Vector2i = g.map.castle
			await _snap(g, g.cell_world(castle), 17.0, "volcanic_castle5.png")
		else:
			var castle: Vector2i = g.map.castle
			await _snap(g, g.cell_world(castle), 17.0, "%s_castle5.png" % bid)

	print("V3_BASES_SHOT_OK out=%s" % out)
	quit(0)
