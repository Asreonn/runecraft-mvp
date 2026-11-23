extends SceneTree
## Review shot of an enemy camp spread on both sides of the road (VN3 camp v4 pieces): a gate across the road and
## tile-sized pieces on the neighbouring cells, fronts (VOX X = 0) toward the road, like scripts/camp_dressing.gd.
##   gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 --script res://tools/camp_layout_shot.gd -- --seed 7 --dir ABS_DIR --out DIR

const GLB := preload("res://scripts/glb.gd")
var out := "tests/artifacts/camp_layout"
var dir := ""
## [forward, side, piece]; forward > 0 = towards the castle
const LAYOUT := [[0, 0, "camp4_gate"], [0, 1, "camp4_wall"], [0, -1, "camp4_wall"], [-1, 1, "camp4_tent_big"],
	[-1, -1, "camp4_tower"], [-1, 2, "camp4_tent_small"], [-1, -2, "camp4_fire"], [0, 2, "camp4_wall"], [0, -2, "camp4_wall"],
	[1, 1, "camp4_barricade"], [1, -1, "camp4_barricade"]]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		match a[i]:
			"--out": out = a[i + 1]
			"--dir": dir = a[i + 1]
	_run.call_deferred()


func _load(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		return Node3D.new()
	var n: Node3D = doc.generate_scene(st)
	GLB._vertex_colours(n)
	return n


func _yaw(d: Vector2i) -> float:
	return atan2(-float(d.y), float(d.x))      # model +X along world direction (d.x, 0, d.y)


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
	var path: Array = g.map.path
	var i := 6
	while i < path.size() - 4 and not (path[i + 1] - path[i] == path[i] - path[i - 1] and path[i + 2] - path[i + 1] == path[i + 1] - path[i]):
		i += 1
	var cell: Vector2i = path[i]
	var fwd: Vector2i = path[i + 1] - path[i]
	var side := Vector2i(-fwd.y, fwd.x)
	for row in LAYOUT:
		var c: Vector2i = cell + fwd * int(row[0]) + side * int(row[1])
		if g.wb.buildable.has(c): g.wb.take_cell(c)
		var m := _load("%s/%s.glb" % [dir, row[2]])
		m.position = g.cell_world(c)
		var away: Vector2i = fwd if int(row[1]) == 0 or str(row[2]) == "camp4_wall" else side * signi(int(row[1]))   # gate-line walls continue the gate across the road
		m.rotation.y = _yaw(away)
		g.add_child(m)
		var ip := "%s/%s_idle.glb" % [dir, row[2]]
		if FileAccess.file_exists(ip):
			var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/structures_meta.json")).models
			var idl := _load(ip)
			idl.position.y = float(meta.get(row[2], {}).get("idle_y", 0.0))
			m.add_child(idl)
	if g.world_rt != null:
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(cell), 6.0))
	for zoom in [["wide", 9.0], ["near", 6.5]]:
		g.cam_rig.focus(g.cell_world(cell), float(zoom[1]))
		for _f in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/camp_%s.png" % [out, zoom[0]])
		print("CAMP %s" % zoom[0])
	quit(0)
