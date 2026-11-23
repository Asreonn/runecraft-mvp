extends SceneTree
## Review shots for a folder of prop GLBs (VN3 model refresh): every model on its own free buildable cell group near
## the castle, inside the real game scene (light, ground, 45° camera), HUD hidden; one wide and one near shot per row.
##   gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 --script res://tools/model_sheet_shot.gd -- --seed 7 --dir ABS_DIR --names a,b,c --out DIR [--cells 2]

const GLB := preload("res://scripts/glb.gd")
var out := "tests/artifacts/model_sheet"
var dir := ""
var names: Array = []
var cells := 2
var yaw := 135.0
var zoom := 0.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		match a[i]:
			"--out": out = a[i + 1]
			"--dir": dir = a[i + 1]
			"--names": names = a[i + 1].split(",")
			"--cells": cells = int(a[i + 1])
			"--yaw": yaw = float(a[i + 1])
			"--zoom": zoom = float(a[i + 1])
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
	# one close-up per model at the same clear spot on the enemy path (flat, never wooded)
	var at: Vector3 = g.path_point(8.0)
	if g.world_rt != null:
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(g.wb.world_to_cell(at)), 6.0))
	for i in names.size():
		var m := _load("%s/%s.glb" % [dir, names[i]])
		m.position = at
		m.rotation_degrees.y = yaw
		g.add_child(m)
		var ip := "%s/%s_idle.glb" % [dir, names[i]]
		if FileAccess.file_exists(ip):                       # idle part (structures_meta.json lifts it back)
			var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/structures_meta.json")).models
			var idl := _load(ip)
			idl.position.y = float(meta.get(names[i], {}).get("idle_y", 0.0))
			m.add_child(idl)
		g.cam_rig.focus(at + Vector3(0, 0.6, 0), zoom if zoom > 0.0 else 3.2 + 0.4 * cells)
		for _f in 45:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, names[i]])
		print("SHEET %s" % names[i])
		m.queue_free()
		await process_frame
	quit(0)
