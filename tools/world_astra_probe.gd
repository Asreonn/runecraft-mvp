extends SceneTree
## Same seed and camera for the Astra comparisons. Run under gamescope with -- --out DIR.
## Crowd is a deterministic render fixture, not a simulation throughput measurement.
var game: Node
var out: String


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _capture(label: String, at: Vector3, pair := false) -> void:
	for zoom in [24, 8]:
		game.cam_rig.focus(at, zoom)
		game.cam_rig.snap_now()
		await _frames(12)
		for frame in (2 if pair else 1):
			if frame: await _frames(36)
			await RenderingServer.frame_post_draw
			var path := "%s/%s_%d%s.png" % [out, label, zoom, "_b" if frame else ""]
			var err := root.get_texture().get_image().save_png(path)
			print("CAPTURE ", path, " zoom=", game.cam.size, " at=", at, " error=", err)


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _frames(15)
	game.campaign.run.seed = 7
	game.campaign.run.modifiers["run_v3"] = true
	game.campaign.run.modifiers.erase("roads_v1")
	game.campaign.run.modifiers.erase("layout_v5")
	game.campaign.run.map_index = 1
	game.seed_value = game.campaign.map_seed()
	for biome in ["glacier", "canyon", "volcanic", "mountain", "meadow"]:
		game.campaign.run.modifiers["v3_map"] = {"kind": "normal", "index": 1, "gen": 3, "biome": biome}
		game.rebuild_map()
		game.paused = true
		game.intros.normal_enabled = false
		game.intros.cancel_all()
		game.hud.visible = false
		for n in game.hud.get_children():
			if n is CanvasItem: n.visible = false
		await _frames(45)
		var road: Array = game.map.road_net.routes[0]
		var bridge: Vector2i = game.map.bridge
		print("MAP ", biome, " ", game.map.v3.biome, " ", bridge, " ", game.camps.plan(1), " ", road)
		var markers: Node = game.get_node_or_null("FrontMarkers")
		if markers != null:
			markers.show_roads(game.camps.front_roads(1), 1)
		var turn: Vector2i = road[road.size() / 2]
		for i in range(4, road.size() - 4):
			if road[i] - road[i - 1] != road[i + 1] - road[i]:
				turn = road[i]
				break
		await _capture(biome + "_bridge", game.cell_world(bridge), biome != "mountain")
		if biome == "glacier":
			await _capture("snow_road", game.cell_world(turn))
			var line: Node3D = game.get_node_or_null("NextFrontRoads")
			if line != null:
				line.hide()
				await _capture("snow_without_line", game.cell_world(turn))
		if biome == "canyon":
			await _capture("desert", game.cell_world(turn + Vector2i(1, 1)))
		if biome != "meadow": continue
		await _capture("camp", game.cell_world(road[0]))
		if out.ends_with("after"):
			for corner in range(1, 4):
				game.cam_rig.rotate_step(1)
				await _capture("camp_corner%d" % corner, game.cell_world(road[0]))
			game.cam_rig.rotate_step(1)
			game.cam_rig.snap_now()
		var tree: Vector2i = turn
		for p in game.map.props:
			if str(p.id).begins_with("deco_tree") and game.cell_visible(p.cell):
				tree = p.cell
				break
		await _capture("wind", game.cell_world(tree), true)
		if markers != null: markers.show_roads([], -1)
		var curve: Curve3D = game.camps.spawn_curve(0)
		var mid := curve.get_baked_length() * 0.5
		for i in 4:
			game._spawn("normal", mid * 0.5 + (i - 2) * 0.85, 0, 0, curve, 1)
		game.cam_rig.focus(curve.sample_baked(mid), 24)
		game.cam_rig.snap_now()
		for frame in 50:
			for e in game.enemies: e.refresh_visual(frame / 60.0, 1.0 / 60.0, 1.0)
			await process_frame
		await _capture("enemy", curve.sample_baked(mid))
		for i in 116:
			game._spawn(["normal", "fast", "brute"][i % 3], mid * 0.5 + (i / 3 - 19) * 0.32, i % 3 - 1, 0, curve, 1)
		game.cam_rig.focus(curve.sample_baked(mid), 24)
		game.cam_rig.snap_now()
		var vp := root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		Engine.max_fps = 0
		var gpu: Array = []
		var wall: Array = []
		var last := Time.get_ticks_usec()
		for frame in 150:
			for e in game.enemies:
				e.refresh_visual(frame / 60.0, 1.0 / 60.0, 1.0)
			await process_frame
			var now := Time.get_ticks_usec()
			if frame >= 30:
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				wall.append((now - last) / 1000.0)
			last = now
		wall.sort()
		gpu.sort()
		print("CROWD n=", game.enemies.size(), " visible=", game.enemies.filter(func(e): return e.visible and not e._outside_view).size(),
			" gpu_ms=", gpu[60], " gpu_p95=", gpu[114], " wall_ms=", wall[60], " wall_p95=", wall[114],
			" fps=", 120000.0 / wall.reduce(func(a, b): return a + b, 0.0), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "/crowd.png")
	quit()
