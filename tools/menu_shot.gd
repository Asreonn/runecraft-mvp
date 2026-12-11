extends SceneTree
const WorldBuilder := preload("res://scripts/world_builder.gd")
## Main-menu capture (real meta_menu.tscn with its v3 map backdrop), e.g. to review road corners / boot errors.
##   gamescope --backend headless -w 1600 -h 900 -- godot --audio-driver Dummy --path . --resolution 1600x900 \
##     --script res://tools/menu_shot.gd -- --out tests/artifacts/menu_shot [--frames 240]

var out := "tests/artifacts/menu_shot"
var frames := 240
var corners := false   # --corners: close-ups of rounded road corner pieces (elbows, T, cross)
var castle := false   # --castle: frame the backdrop castle court close up, menu UI hidden


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		if a[i] == "--out": out = a[i + 1]
		if a[i] == "--frames": frames = int(a[i + 1])
	castle = a.has("--castle")
	corners = a.has("--corners")
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://ui/meta_menu.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	DirAccess.make_dir_recursive_absolute(out)
	for _f in frames:
		await process_frame
	if corners:
		await _corner_shots(scene)
		quit(0)
		return
	if castle:
		var bd: Node = null
		for n in scene.find_children("*", "", true, false):
			if n.get_script() != null and str(n.get_script().resource_path).ends_with("meta_backdrop.gd"):
				bd = n
		var c3d: Node3D = null
		for n in bd.find_children("*", "Node3D", true, false):
			if str(n.name).to_lower().begins_with("castle"):
				c3d = n
				break
		print("SHOT castle_node=", c3d.get_path() if c3d else "none")
		for cl in scene.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		if c3d != null:
			var cam: Camera3D = bd.get("_cam")
			var off: Vector3 = cam.global_position - (bd.get("_base_pos") as Vector3) + (bd.get("_base_pos") as Vector3)
			off = cam.global_transform.basis.z * 48.0
			bd.set("_drift_amp", 0.0)
			bd.set("_base_pos", c3d.global_position + off)
			cam.global_position = c3d.global_position + off
			cam.size = 13.0
		for _f in 60:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, "castle" if castle else "menu"])
	print("SHOT menu")
	quit(0)


func _corner_shots(scene: Node) -> void:
	var bd: Node = null
	for n in scene.find_children("*", "", true, false):
		if n.get_script() != null and str(n.get_script().resource_path).ends_with("meta_backdrop.gd"):
			bd = n
	var terrain = bd.get("_wb").terrain
	var picks := {}   # kind -> cell
	var cells: Dictionary = terrain.get("_cells")
	for c: Vector2i in cells:
		var kind := ""
		for e in cells[c]:
			var r := str(e[0])
			if r.contains("path_corner"): kind = "elbow"
			elif r.contains("path_t"): kind = "t"
			elif r.contains("path_cross"): kind = "cross"
		if kind != "" and terrain._vis.is_explored(c):
			if not picks.has(kind): picks[kind] = []
			if (picks[kind] as Array).size() < 2: picks[kind].append(c)
	print("SHOT picks=", picks)
	var tile_ids := {}
	for c: Vector2i in cells:
		for e in cells[c]:
			var r := str(e[0])
			if r.begins_with("tiles/") and (r.contains("path") or r.contains("road")):
				tile_ids[r.get_file()] = int(tile_ids.get(r.get_file(), 0)) + 1
	print("SHOT road_tiles=", tile_ids)
	var cam: Camera3D = bd.get("_cam")
	bd.set("_drift_amp", 0.0)
	for kind in picks:
		var i := 0
		for c: Vector2i in picks[kind]:
			var at: Vector3 = WorldBuilder.cell_to_world(c)
			var off := cam.global_transform.basis.z * 48.0
			bd.set("_base_pos", at + off)
			cam.global_position = at + off
			cam.size = 6.0
			for _f in 40:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/corner_%s_%d.png" % [out, kind, i])
			print("SHOT corner_%s_%d %s" % [kind, i, c])
			i += 1
