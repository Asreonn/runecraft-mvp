extends SceneTree
## VN3-6a review shots: tower body GLBs (G1..G5 per body) in a row next to the standard tower, inside the real game
## scene (its light, ground and fixed 45° diagonal camera), HUD hidden. Models load from any folder (work copies).
##   gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 --script res://tools/tower_body_shot.gd -- --dir ABS_GLB_DIR --bodies hunter,sentinel --out DIR

const GLB := preload("res://scripts/glb.gd")
const VIEW_SCALE := 0.72          # scripts/tower.gd

var out := "tests/artifacts/tower_body_shot"
var dir := ""
var bodies: Array = ["hunter", "sentinel"]
var lighten := true               # --no-lighten: show body models in their own colours (VN3 proposal)
var frames := 24                  # --frames N (with --anim)
var anim := false                 # --anim: also save an idle/pulse frame sequence (scripts/body_view.gd) for a GIF
var body_shader := false          # --body-shader: shaders/tower_body.gdshader (tint + rune-colour glow), like the game will
const RUNE_COL := {"hunter": Color(1.0, 0.45, 0.12), "sentinel": Color(0.35, 0.85, 1.0), "ricochet": Color(1.0, 0.9, 0.3),
	"prism": Color(0.95, 0.95, 0.6), "bell": Color(0.6, 0.4, 1.0), "piercer": Color(1.0, 0.45, 0.12), "marker": Color(1.0, 0.85, 0.3),
	"resonance": Color(0.6, 0.4, 1.0), "harvest": Color(0.5, 1.0, 0.3), "trapper": Color(0.6, 1.0, 0.2), "rhythm": Color(1.0, 0.3, 0.3),
	"current": Color(0.3, 0.7, 1.0), "disruptor": Color(0.8, 0.3, 1.0), "executioner": Color(1.0, 0.2, 0.15)}   # sample rune colours


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--no-lighten": lighten = false
		if a[i] == "--body-shader": body_shader = true
		if a[i] == "--anim": anim = true
		if i + 1 >= a.size(): break
		match a[i]:
			"--out": out = a[i + 1]
			"--dir": dir = a[i + 1]
			"--bodies": bodies = a[i + 1].split(",")
			"--frames": frames = int(a[i + 1])
	_run.call_deferred()


func _load(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("GLB load failed: " + path)
		return Node3D.new()
	var n: Node3D = doc.generate_scene(st)
	GLB._vertex_colours(n)
	if body_shader:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/tower_body.gdshader")
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat
	elif lighten:
		preload("res://scripts/tower.gd")._lighten(n)     # the game's light-stone tint of tower models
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
	# a free straight row of 6 buildable cells near the castle
	var row_start := Vector2i(-1, -1)
	var best := INF
	for c in g.wb.buildable.keys():
		var ok := true
		for x in 6:
			if not g.wb.buildable.has(c + Vector2i(x, 0)): ok = false
		var d: float = Vector2(c - g.map.castle).length()
		if ok and d > 2.0 and d < best:
			best = d
			row_start = c
	if row_start.x < 0:
		print("TOWER_SHOT no room"); quit(1); return
	for x in 6:
		g.wb.take_cell(row_start + Vector2i(x, 0))
	if g.world_rt != null:
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(row_start) + Vector2(3, 0), 6.0))
	for body in bodies:
		var holder := Node3D.new()
		g.add_child(holder)
		var std := GLB.instance("units/tower.glb")
		preload("res://scripts/tower.gd")._lighten(std)
		std.scale = Vector3.ONE * VIEW_SCALE
		std.position = g.cell_world(row_start)
		holder.add_child(std)
		for gr in 5:
			var m := _load("%s/%s_g%d.glb" % [dir, body, gr + 1])
			# c3 2026-11-25: the idle part (<body>_g<N>_idle.glb) at its meta.json height, so ring/halo/head show
			var ip := "%s/%s_g%d_idle.glb" % [dir, body, gr + 1]
			if FileAccess.file_exists(ip):
				var idle := _load(ip)
				var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/meta.json")).get("models", {}) if FileAccess.file_exists(dir + "/meta.json") else {}
				idle.position.y = float(meta.get("%s_g%d" % [body, gr + 1], {}).get("idle_y", 0.0))
				m.add_child(idle)
			m.scale = Vector3.ONE * VIEW_SCALE
			m.position = g.cell_world(row_start + Vector2i(gr + 1, 0))
			holder.add_child(m)
			if body_shader:
				for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
					mi.set_instance_shader_parameter("rune_color", RUNE_COL.get(body, Color.WHITE))
					mi.set_instance_shader_parameter("glow", 0.25 * gr)
		var centre: Vector3 = (g.cell_world(row_start) + g.cell_world(row_start + Vector2i(5, 0))) * 0.5
		if anim:
			# the installed game models through scripts/body_view.gd: idle motion + a pulse at frame 12
			for c in holder.get_children(): c.queue_free()
			var BV := preload("res://scripts/body_view.gd")
			BV.source_dir = dir          # c3: animate the review export's modular parts (meta.json "parts")
			var views: Array = []
			for gr in 5:
				var bv := BV.make(body, gr + 1)
				bv.scale = Vector3.ONE * VIEW_SCALE
				bv.position = g.cell_world(row_start + Vector2i(gr + 1, 0))
				holder.add_child(bv)
				BV.set_rune_color(bv, RUNE_COL.get(body, Color.WHITE))
				views.append(bv)
			var mid: Vector3 = (g.cell_world(row_start + Vector2i(1, 0)) + g.cell_world(row_start + Vector2i(5, 0))) * 0.5
			g.cam_rig.focus(mid, 5.0)
			for _f in 60: await process_frame
			for f in frames:
				var tt := f * 0.125 + 1.0
				for bv in views:
					if f == 12: BV.pulse(bv)
					BV.step(bv, tt, 0.125)
				for _w in 3: await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_anim_%02d.png" % [out, body, f])
			print("TOWER_SHOT %s anim" % body)
			holder.queue_free()
			await process_frame
			continue
		for zoom in [["wide", 9.0], ["near", 6.0]]:
			g.cam_rig.focus(centre, float(zoom[1]))
			for _f in 90:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, body, zoom[0]])
			print("TOWER_SHOT %s %s" % [body, zoom[0]])
		holder.queue_free()
		await process_frame
	quit(0)
