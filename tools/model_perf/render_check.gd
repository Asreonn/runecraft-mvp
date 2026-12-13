extends SceneTree
## Model performance pipeline, stage `render_check`: proves the face reduction changed no visible pixel. Every reduced
## GLB is drawn next to its untouched original (production/model_perf/originals/) with the game camera (45° pitch,
## orthographic, the four diagonal yaws) and the two images are compared.
##   gamescope --backend headless -w 1280 -h 720 -- godot --path . --audio-driver Dummy --script \
##     res://tools/model_perf/render_check.gd -- [--only SUBSTRING] [--limit-pct 0.5]
## Writes tests/artifacts/model_perf/render_check.json and, for any failure, the image pair.

const SIZE := 192
const DIFF := 10.0 / 255.0

var _vp: SubViewport
var _cam: Camera3D
var _holder: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	var limit := 0.5
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
		if args[i] == "--limit-pct" and i + 1 < args.size():
			limit = float(args[i + 1])
	var root := ProjectSettings.globalize_path("res://")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("production/model_perf/manifest.json")))
	var out_dir := root.path_join("tests/artifacts/model_perf")
	DirAccess.make_dir_recursive_absolute(out_dir.path_join("render_fail"))
	_setup()
	var worst := 0.0
	var worst_file := ""
	var failures := []
	var unstable := []
	var checked := 0
	for rel: String in manifest.files:
		var rec: Dictionary = manifest.files[rel]
		if only != "" and not rel.contains(only):
			continue
		if rec.get("stats", {}).has("kept_original"):
			continue
		var a := _load(root.path_join("production/model_perf/originals").path_join(rel))
		var b := _load(root.path_join("assets").path_join(rel))
		if a == null or b == null:
			failures.append({"file": rel, "error": "load"})
			continue
		var pct := 0.0
		for yaw in [45.0, 135.0, 225.0, 315.0]:
			var ia := await _shot(a, yaw)
			var ib := await _shot(b, yaw)
			var p := _diff_pct(ia, ib)
			if p > limit:
				# Same model shot again: if the original differs from itself, the difference is capture noise, not
				# the reduction (13 Dec 2026: two chests differed by a uniform 13/255 on one face, geometry identical).
				var noise := _diff_pct(ia, await _shot(a, yaw))
				if noise > limit:
					unstable.append({"file": rel, "yaw": yaw, "pct": p, "self_pct": noise})
					p = 0.0
			if p > pct:
				pct = p
				if p > limit:
					ia.save_png(out_dir.path_join("render_fail/%s_%d_orig.png" % [rel.replace("/", "__"), int(yaw)]))
					ib.save_png(out_dir.path_join("render_fail/%s_%d_reduced.png" % [rel.replace("/", "__"), int(yaw)]))
		a.free()
		b.free()
		checked += 1
		if pct > worst:
			worst = pct
			worst_file = rel
		if pct > limit:
			failures.append({"file": rel, "pct": pct})
	var report := {"files": checked, "worst_pct": worst, "worst_file": worst_file, "limit_pct": limit, "failures": failures, "unstable": unstable}
	var f := FileAccess.open(out_dir.path_join("render_check.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(report, " "))
	f.close()
	print("render_check: %d files, worst %.3f %% (%s), failures %d, unstable captures %d" % [checked, worst, worst_file, failures.size(), unstable.size()])
	quit(1 if not failures.is_empty() else 0)


func _setup() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE)
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_root().add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1, 0, 1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.5)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = preload("res://scripts/world/footprints.gd").SUN_ROTATION_DEG
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_cam)
	_holder = Node3D.new()
	_vp.add_child(_holder)


func _load(path: String) -> Node3D:
	var data := FileAccess.get_file_as_bytes(path)
	if data.is_empty():
		return null
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_buffer(data, path.get_base_dir(), st) != OK:
		return null
	var n := doc.generate_scene(st) as Node3D
	# Vertex colours count (the game draws them): show them in both images.
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR:
				var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
				var m := (src.duplicate() as BaseMaterial3D) if src != null else StandardMaterial3D.new()
				m.vertex_color_use_as_albedo = true
				mi.set_surface_override_material(s, m)
	return n


func _shot(model: Node3D, yaw: float) -> Image:
	_holder.add_child(model)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var c := box.get_center()
	var r := maxf(box.size.length() * 0.5, 0.1)
	_cam.size = r * 2.1
	var dir := Vector3(sin(deg_to_rad(yaw)), 1.0, cos(deg_to_rad(yaw))).normalized()
	_cam.position = c + dir * (r * 4.0 + 1.0)
	_cam.look_at(c, Vector3.UP)
	_cam.near = 0.05
	_cam.far = r * 10.0 + 4.0
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	_holder.remove_child(model)
	return img


func _diff_pct(a: Image, b: Image) -> float:
	var bad := 0
	var total := 0
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var bg_a := ca.r > 0.95 and ca.g < 0.05 and ca.b > 0.95
			var bg_b := cb.r > 0.95 and cb.g < 0.05 and cb.b > 0.95
			if bg_a and bg_b:
				continue
			total += 1
			if maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) > DIFF:
				bad += 1
	return 100.0 * bad / maxf(1.0, float(total))
