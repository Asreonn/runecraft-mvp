extends SceneTree
## FPS research: the same scene measured with one render feature changed at a time, vsync off, so every row shows
## what that feature costs. Large world, everything explored, demo towers, wave running, zoomed out (worst case).
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/perf_ablation.gd -- [--out FILE.json] [--shot DIR]

var game: Node
var sun: DirectionalLight3D
var env: Environment
var out := ""
var shot := ""
var only: PackedStringArray = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
		if a[i] == "--shot" and i + 1 < a.size():
			shot = a[i + 1]
		if a[i] == "--only" and i + 1 < a.size():
			only = a[i + 1].split(",")
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	# frame_pacing.gd re-caps at 60 on load: uncap again and read the GPU's own render time (cap-independent)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for c in game.get_children():
		if c is DirectionalLight3D:
			sun = c
		if c is WorldEnvironment:
			env = c.environment
	var vis = game.world_rt.vis
	var cells: Array[Vector2i] = []
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x):
			if vis.explore(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	game.world_rt._on_revealed(cells)
	for _i in 12:
		game.world_rt.process(0.1, 0.0)
		await process_frame
	game.start_wave()
	for _i in 120:                 # let the wave walk in, then freeze the simulation: a static scene to compare
		await process_frame
	game.paused = true
	var rows := []
	var inv := _inventory()
	print("INV " + JSON.stringify(inv))
	rows.append({"inventory": inv})
	_orig = {"ssao": env.ssao_enabled, "ssil": env.ssil_enabled, "dist": sun.directional_shadow_max_distance}
	print("ENV ssao=%s ssil=%s glow=%s msaa=%d" % [env.ssao_enabled, env.ssil_enabled, env.glow_enabled, root.msaa_3d])
	if OS.get_cmdline_user_args().has("--census-only"):
		quit(0)
		return
	for view in (["start"] if OS.get_cmdline_user_args().has("--start-only") else ["start", "far"]):
		if view == "far":
			game.cam_rig.focus(game.wb.castle_pos, game.cam_rig.max_size)
		else:
			game.cam_rig.focus(game.wb.castle_pos, 24.0)
		game.cam_rig.snap_now()
		await _frames(30)
		print("VIEW %s cam.size=%.1f shadow=%s mode=%d dist=%.0f" % [view, game.cam.size, sun.shadow_enabled, sun.directional_shadow_mode, sun.directional_shadow_max_distance])
		if shot != "":
			DirAccess.make_dir_recursive_absolute(shot)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_baseline.png" % [shot, view])
		for v in _variants():
			if v[0] == "baseline" or (not only.is_empty() and not v[0] in only):
				continue
			# A/B interleaved on a frozen scene: baseline, variant, baseline, variant ... median of each
			var base_ms: Array = []
			var var_ms: Array = []
			var base_gpu: Array = []
			var var_gpu: Array = []
			var r := {}
			for rep in 5:
				var b := await _measure(1.0)
				base_ms.append(b.ms)
				base_gpu.append(b.gpu_ms)
				v[1].call(true)
				await _frames(8)
				r = await _measure(1.0)
				var_ms.append(r.ms)
				var_gpu.append(r.gpu_ms)
				if rep == 0 and shot != "":
					DirAccess.make_dir_recursive_absolute(shot)
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("%s/%s_%s.png" % [shot, view, v[0]])
				v[1].call(false)
				await _frames(8)
			base_ms.sort()
			var_ms.sort()
			base_gpu.sort()
			var_gpu.sort()
			r["base_gpu_ms"] = base_gpu[2]
			r["var_gpu_ms"] = var_gpu[2]
			r["view"] = view
			r["variant"] = v[0]
			r["base_ms"] = base_ms[2]
			r["ms"] = var_ms[2]
			r["delta_ms"] = snappedf(var_ms[2] - base_ms[2], 0.01)
			rows.append(r)
			print("ABL %-5s %-24s base %6.2f ms  variant %6.2f ms  delta %+6.2f ms  GPU %6.3f -> %6.3f (%+.3f)  draws %5d prims %8d" % [view, v[0], base_ms[2], var_ms[2], r.delta_ms, base_gpu[2], var_gpu[2], var_gpu[2] - base_gpu[2], r.draws, r.prims])
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(rows, " "))
	quit(0)


func _variants() -> Array:
	var vp := root
	return [
		["baseline", func(_on): pass],
		["no_shadows", func(on): sun.shadow_enabled = not on],
		["shadow_orthogonal", func(on): sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if on else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS],
		["shadow_2_splits", func(on): sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if on else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS],
		["shadow_dist_45", func(on): sun.directional_shadow_max_distance = 45.0 if on else 90.0],
		["shadow_atlas_2048", func(on): RenderingServer.directional_shadow_atlas_set_size(2048 if on else 4096, true)],
		["msaa_off", func(on): vp.msaa_3d = Viewport.MSAA_DISABLED if on else Viewport.MSAA_2X],
		["glow_off", func(on): env.glow_enabled = not on],
		["post_off", func(on): _post(not on)],
		["fog_hidden", func(on): game.world_rt.fog.visible = not on],
		["props_hidden", func(on): _props(not on)],
		["castle_town_hidden", func(on): _castle(not on)],
		["world_static_hidden", func(on): _world_static(not on)],
		["static_cast_off", func(on): _static_cast(not on)],
		["decor_cast_off", func(on): _decor_cast(not on)],
		["tile_cast_off", func(on): _tile_cast(not on)],
		["castle_cast_off", func(on): _castle_cast(not on)],
		["realtime_shadows", func(on): _realtime(on)],
		["ground_noise_off", func(on): _ground_noise(on)],
		["trees_cast_off", func(on): _trees_cast(not on)],
		["shadow_dist_50", func(on): sun.directional_shadow_max_distance = 50.0 if on else float(_orig.get("dist", 86.0))],
		["shadow_dist_35", func(on): sun.directional_shadow_max_distance = 35.0 if on else float(_orig.get("dist", 86.0))],
		["ssao_off", func(on): env.ssao_enabled = false if on else bool(_orig.ssao)],
		["ssil_off", func(on): env.ssil_enabled = false if on else bool(_orig.ssil)],
		["terrain_hidden", func(on): _tiles_visible(not on)],
		["scale_0.75", func(on): vp.scaling_3d_scale = 0.75 if on else 1.0],
	]


func _post(v: bool) -> void:
	for c in game.get_children():
		if c is CanvasLayer and c.layer == 0:
			c.visible = v


func _props(v: bool) -> void:
	for mmi in game.wb.terrain.find_children("*", "MultiMeshInstance3D", true, false):
		if not mmi.has_meta("tile"):
			mmi.visible = v


## Static-world census (3 Dec optimisation pass): what is drawn, what casts shadows, what processes or has physics.
func _inventory() -> Dictionary:
	var r := {"mesh_instances": 0, "mesh_cast": 0, "multimesh": 0, "multimesh_cast": 0, "mm_instances": 0,
		"collision_objects": 0, "areas": 0, "processing": 0, "physics_processing": 0, "anim_players": 0, "lights": 0,
		"world_meshes": 0, "world_mesh_cast": 0, "world_surfaces": 0}
	var stack: Array = [game]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n.is_processing(): r.processing += 1
		if n.is_physics_processing(): r.physics_processing += 1
		if n is AnimationPlayer: r.anim_players += 1
		if n is Light3D: r.lights += 1
		if n is CollisionObject3D: r.collision_objects += 1
		if n is Area3D: r.areas += 1
		if n is MeshInstance3D:
			r.mesh_instances += 1
			if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: r.mesh_cast += 1
			if game.wb.root.is_ancestor_of(n):
				r.world_meshes += 1
				if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: r.world_mesh_cast += 1
				if (n as MeshInstance3D).mesh != null: r.world_surfaces += (n as MeshInstance3D).mesh.get_surface_count()
		if n is MultiMeshInstance3D:
			r.multimesh += 1
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			if mm != null: r.mm_instances += mm.instance_count
			if (n as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: r.multimesh_cast += 1
	# triangle census per mesh (instances x faces), biggest first
	var per := {}
	for mmi in game.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = mmi.multimesh
		if mm == null or mm.mesh == null: continue
		var tri: int = mm.mesh.get_faces().size() / 3
		var key := "%s%s" % ["T:" if mmi.has_meta("tile") and mmi.get_meta("tile") else "", str(mm.mesh.resource_name if mm.mesh.resource_name != "" else mm.mesh.get_instance_id())]
		if not per.has(key): per[key] = [0, 0, tri, int(mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)]
		per[key][0] += mm.instance_count
		per[key][1] += mm.instance_count * tri
	for mi in game.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		var tri2: int = mi.mesh.get_faces().size() / 3
		var key2 := "MI:" + str(mi.name)
		if not per.has(key2): per[key2] = [0, 0, tri2, int(mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)]
		per[key2][0] += 1
		per[key2][1] += tri2
	var keys := per.keys()
	keys.sort_custom(func(a, b): return per[a][1] > per[b][1])
	var total := 0
	var tile_total := 0
	for k in keys:
		total += per[k][1]
		if str(k).begins_with("T:"): tile_total += per[k][1]
	r["tri_total"] = total
	r["tri_tiles"] = tile_total
	var top: Array = []
	for k in keys.slice(0, 25):
		top.append("%s inst=%d tris=%d each=%d cast=%d" % [k, per[k][0], per[k][1], per[k][2], per[k][3]])
	r["top"] = top
	return r


func _castle(v: bool) -> void:
	if game.wb.castle_node != null: game.wb.castle_node.visible = v
	for n in game.wb.castle_modules: n.visible = v


## Everything world_builder placed that is not terrain (castle, town, structures, camps, stalls, small props).
func _world_static(v: bool) -> void:
	for c in game.wb.root.get_children():
		if c != game.wb.terrain and c is Node3D and c.name != "SoilSkirt":
			c.visible = v


var _cast_saved := {}
func _static_cast(v: bool) -> void:
	for gi in game.wb.root.find_children("*", "GeometryInstance3D", true, false):
		if not v:
			_cast_saved[gi] = gi.cast_shadow
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif _cast_saved.has(gi):
			gi.cast_shadow = _cast_saved[gi]


var _orig := {}
## Baked shadow mode is the high-preset default (3 Dec): this variant switches back to the real-time shadow map.
func _realtime(on: bool) -> void:
	sun.shadow_enabled = on
	if game.baked_shadows != null:
		game.baked_shadows.set_enabled(not on)
	preload("res://scripts/planar_shadow_node.gd").material().set_shader_parameter("strength", 0.0 if on else 0.5)


func _ground_noise(skip: bool) -> void:
	for mmi in game.wb.terrain.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.has_meta("tile") and mmi.get_meta("tile") and mmi.material_override is ShaderMaterial:
			(mmi.material_override as ShaderMaterial).set_shader_parameter("perf_skip_noise", skip)
			return                                  # one shared GROUND_MAT


func _castle_cast(v: bool) -> void:
	var nodes: Array = [game.wb.castle_node] + game.wb.castle_modules
	for n in nodes:
		for gi in (n as Node).find_children("*", "GeometryInstance3D", true, false):
			if not v:
				_cast_saved[gi] = gi.cast_shadow
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif _cast_saved.has(gi):
				gi.cast_shadow = _cast_saved[gi]


func _trees_cast(v: bool) -> void:
	for mmi in game.wb.terrain.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.multimesh == null or mmi.multimesh.mesh == null or not str(mmi.multimesh.mesh.resource_name).contains("tree"): continue
		if not v:
			_cast_saved[mmi] = mmi.cast_shadow
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif _cast_saved.has(mmi):
			mmi.cast_shadow = _cast_saved[mmi]


## Ground tiles only (meta "tile" == true); decor batches carry meta "tile" == false.
func _tile_cast(v: bool) -> void:
	for mmi in game.wb.terrain.find_children("*", "MultiMeshInstance3D", true, false):
		if not mmi.has_meta("tile") or not mmi.get_meta("tile"): continue
		if not v:
			_cast_saved[mmi] = mmi.cast_shadow
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif _cast_saved.has(mmi):
			mmi.cast_shadow = _cast_saved[mmi]


func _tiles_visible(v: bool) -> void:
	for mmi in game.wb.terrain.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.has_meta("tile") and mmi.get_meta("tile"): mmi.visible = v


func _decor_cast(v: bool) -> void:
	for mmi in game.wb.terrain.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.has_meta("tile") and mmi.get_meta("tile"): continue
		if not v:
			_cast_saved[mmi] = mmi.cast_shadow
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif _cast_saved.has(mmi):
			mmi.cast_shadow = _cast_saved[mmi]


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _measure(sec: float) -> Dictionary:
	var n := 0
	var draws := 0.0
	var prims := 0.0
	var gpu := 0.0
	var cpu := 0.0
	var t0 := Time.get_ticks_usec()
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		n += 1
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / maxf(1.0, n)
	return {"ms": snappedf(ms, 0.01), "fps": snappedf(1000.0 / ms, 0.1), "draws": roundi(draws / n), "prims": roundi(prims / n),
		"gpu_ms": snappedf(gpu / maxf(1.0, n), 0.001), "rcpu_ms": snappedf(cpu / maxf(1.0, n), 0.001)}
