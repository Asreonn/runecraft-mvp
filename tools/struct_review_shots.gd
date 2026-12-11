extends SceneTree
## Structure review renders (user, 10 Dec 2026: free models critique every structure module one by one): each installed
## structure GLB with its moving parts (assets/props/v2/structures_meta.json) alone on a clear road spot inside the
## real game scene (game light, ground, fixed 45° camera, HUD hidden), seen from two opposite corners, zoom fitted to
## the model. Writes OUT/<name>_a.png and OUT/<name>_b.png.
##   gamescope --backend headless -w 1280 -h 960 -- godot --path . --audio-driver Dummy --resolution 1280x960 \
##     --script res://tools/struct_review_shots.gd -- --out DIR --names castle5,altar2,... [--dir ABS_GLB_DIR]

const GLB := preload("res://scripts/glb.gd")
var out := "tests/artifacts/struct_review"
var dir := ""
var names: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		match a[i]:
			"--out": out = a[i + 1]
			"--dir": dir = a[i + 1]
			"--names": names = Array(a[i + 1].split(","))
	if dir == "":
		dir = ProjectSettings.globalize_path("res://assets/props/v2")
	_run.call_deferred()


func _load(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("GLB load failed: " + path)
		return Node3D.new()
	var n: Node3D = doc.generate_scene(st)
	GLB._vertex_colours(n)
	return n


func _aabb(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	DirAccess.make_dir_recursive_absolute(out)
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem: n.visible = false
	var meta: Dictionary = {}
	if FileAccess.file_exists(dir + "/structures_meta.json"):
		meta = JSON.parse_string(FileAccess.get_file_as_string(dir + "/structures_meta.json")).get("models", {})
	var at: Vector3 = g.path_point(8.0)
	if g.world_rt != null:
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(g.wb.world_to_cell(at)), 8.0))
	for nm in names:
		var path := "%s/%s.glb" % [dir, nm]
		if not FileAccess.file_exists(path):
			print("SHOT_MISSING ", nm)
			continue
		var m := _load(path)
		m.position = at
		g.add_child(m)
		for p: Dictionary in meta.get(nm, {}).get("parts", []):
			var pp := "%s/%s.glb" % [dir, str(p.get("file", ""))]
			if FileAccess.file_exists(pp):
				var part := _load(pp)
				part.position = Vector3(float(p.get("x", 0.0)), float(p.get("y", 0.0)), float(p.get("z", 0.0)))
				m.add_child(part)
		await process_frame
		var box := _aabb(m)
		var extent := maxf(maxf(box.size.x, box.size.z), box.size.y * 1.1)
		var zoom := clampf(extent * 1.25 + 0.8, 2.5, 26.0)
		for side in ["a", "b"]:
			m.rotation_degrees.y = 0.0 if side == "a" else 180.0
			await process_frame
			g.cam_rig.focus(_aabb(m).get_center(), zoom)
			for _f in 40:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, nm, side])
			# screen rect of the model's box (the composer crops to it, so small props are not lost in the frame)
			var cam: Camera3D = root.get_camera_3d()
			var bb := _aabb(m)
			var r := Rect2()
			for i in 8:
				var sp := cam.unproject_position(bb.get_endpoint(i))
				r = Rect2(sp, Vector2.ZERO) if i == 0 else r.expand(sp)
			var sc: Transform2D = root.get_final_transform()
			r = Rect2(sc * r.position, sc.basis_xform(r.size))
			FileAccess.open("%s/%s_%s.json" % [out, nm, side], FileAccess.WRITE).store_string(JSON.stringify([r.position.x, r.position.y, r.size.x, r.size.y]))
		print("SHOT %s size=%s" % [nm, box.size])
		m.queue_free()
		await process_frame
	quit(0)
