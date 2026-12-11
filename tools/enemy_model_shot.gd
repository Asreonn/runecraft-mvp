extends SceneTree
## Enemy model review shots (3 Dec, user: "the preview renders from below and the block rotations are wrong — critique and
## redo"): enemy GLBs exactly as the game shows them (enemy view scale, facing +X = walking direction, the game's light,
## ground and fixed 45° diagonal camera) standing on a free row near the castle, with a real tower for scale. Captures
## every camera corner (Q/E yaws).
##   gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 --script res://tools/enemy_model_shot.gd -- \
##     --models enemy_normal,enemy_splitter,... [--dir res://assets/units] --out DIR [--zoom 9]

const GLB := preload("res://scripts/glb.gd")
var out := "res://tests/artifacts/enemy_model_shot"
var models: PackedStringArray = []
var zoom := 9.0
const PER_ROW := 6


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 >= a.size(): break
		match a[i]:
			"--out": out = a[i + 1]
			"--models": models = a[i + 1].split(",")
			"--zoom": zoom = float(a[i + 1])
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await _frames(10)
	DirAccess.make_dir_recursive_absolute(out)
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem: n.visible = false
	var markers: Node = g.get_node_or_null("FrontMarkers")
	if markers != null: markers.visible = false
	# rows of up to PER_ROW models, one cell apart, two cells between rows, starting at the nearest cell whose whole
	# block is buildable (falls back to the best-filled block: decor there is only cleared visually)
	var rows := int(ceil(float(models.size() + 1) / PER_ROW))
	var row_start := Vector2i(-1, -1)
	var best := -INF
	for c in g.wb.buildable.keys():
		var free := 0
		for r in rows:
			for x in PER_ROW:
				if g.wb.buildable.has(c + Vector2i(x, r * 2)): free += 1
		var d: float = Vector2(c - g.map.castle).length()
		var score := float(free) * 10.0 - d
		if d > 3.0 and score > best:
			best = score
			row_start = c
	if row_start.x < 0:
		print("ENEMY_SHOT no room"); quit(1); return
	var Enemy := preload("res://scripts/enemy.gd")
	var scale: Vector3 = Vector3.ONE * preload("res://scripts/enemy_lanes.gd").MODEL_SCALE * Enemy.VIEW_SCALE
	# a real tower body first, for scale
	var tower: Node3D = GLB.instance("units/tower.glb")
	tower.scale = Vector3.ONE * preload("res://scripts/tower.gd").VIEW_SCALE
	g.add_child(tower)
	tower.global_position = g.cell_world(row_start)
	for i in models.size():
		var slot := i + 1
		var m: Node3D = GLB.instance("units/%s.glb" % models[i])
		m.scale = scale * (1.15 if models[i].begins_with("enemy_boss") else 1.0)
		g.add_child(m)
		m.global_position = g.cell_world(row_start + Vector2i(slot % PER_ROW, (slot / PER_ROW) * 2))
		m.rotation.y = 0.0                         # +X = walking direction, as enemy.gd faces it along the road
	var centre: Vector3 = g.cell_world(row_start + Vector2i(PER_ROW / 2, rows - 1))
	for k in 4:
		g.cam_rig.focus(centre, zoom)
		g.cam_rig.snap_now()
		await _frames(30)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/corner%d.png" % [out, k])
		print("SHOT corner", k)
		g.cam_rig.rotate_step(1)
		g.cam_rig.snap_now()
		await _frames(30)
	quit(0)
