extends SceneTree
## Runtime acceptance and optional framebuffer capture; no persistent world edits.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var path: String = args[0] if not args.is_empty() else "res://scenes/main.tscn"
	var packed: PackedScene = load(path) as PackedScene
	assert(packed != null, "Scene did not load")
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	for frame in range(8):
		await process_frame
	var camera: Camera3D = root.get_camera_3d()
	assert(camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
	assert(is_equal_approx(camera.rotation_degrees.x, -65.0))
	var result: Dictionary = {"scene": path, "orthographic": true, "camera_down_degrees": 65}
	if path == "res://scenes/main.tscn":
		var world: TerrainPreview = scene.get_node("World") as TerrainPreview
		var towers: TowerPlacement = scene.get_node("Towers") as TowerPlacement
		assert(world.cell_data.size() == 63)
		assert(is_equal_approx(world.tile_size, 2.0))
		assert(is_equal_approx(world.ground_thickness, 0.16))
		assert(towers.get_child_count() == 1 and towers.occupied.size() == 1)
		var land: Array[Vector2i] = world.get_land_path(Vector2i(-4, 0), Vector2i(4, 0))
		var water: Array[Vector2i] = world.get_water_path(Vector2i(2, -3), Vector2i(2, 3))
		assert(land.size() == 9 and water.size() == 7)
		assert(land.has(Vector2i(2, 0)) and water.has(Vector2i(2, 0)))
		assert(world.land_routes.is_point_solid(Vector2i(2, 1)))
		assert(world.water_routes.is_point_solid(Vector2i(1, 1)))
		assert(not towers.place_tower(towers.preview_scene, Vector2i(2, 0), Vector2i.ONE))
		assert(not towers.place_tower(towers.preview_scene, towers.preview_anchor, Vector2i.ONE))
		var tower: Node3D = towers.get_child(0) as Node3D
		assert(tower.position == Vector3(-4, 0, 2))
		assert(world.land_routes.is_point_solid(towers.preview_anchor))
		for node: Node in tower.find_children("*", "MeshInstance3D", true, false):
			var mesh_node: MeshInstance3D = node as MeshInstance3D
			var bounds: AABB = mesh_node.mesh.get_aabb()
			assert(bounds.size.is_equal_approx(Vector3(1.6, 1.6, 1.6)))
			assert(is_zero_approx(bounds.position.y))
			for corner in range(8):
				assert(camera.is_position_in_frustum(mesh_node.global_transform * bounds.get_endpoint(corner)))
		result.merge({"cells":63, "land_path_cells":land.size(), "water_path_cells":water.size(),
			"tower_occupied_cells":towers.occupied.size(), "tower_bounds_units":[1.6, 1.6, 1.6],
			"tower_bottom_y":0, "frustum":"all tower corners visible", "placement_guards":"passed"})
	if args.size() > 1:
		await RenderingServer.frame_post_draw
		var shot: Image = root.get_texture().get_image()
		assert(not shot.is_empty())
		var saved: Error = shot.save_png(args[1])
		assert(saved == OK)
		result["screenshot"] = args[1]
		result["image_size"] = [shot.get_width(), shot.get_height()]
	print("[RUNECRAFT_PROBE] " + JSON.stringify(result))
	current_scene = null
	scene.queue_free()
	await process_frame
	quit(0)
