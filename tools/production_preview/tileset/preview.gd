extends Node
## Gameplay-scale capture runner. Args after `--`:
##   --layout <abs path .godot.json>  --shots <abs path shots.json>
## Shots: [{name, out, res:[w,h], pitch, yaw, px_per_tile, center:[gx,gy]}]
## px_per_tile = on-screen pixels per 2-unit tile edge length (ortho: px per unit * 2).

var cache: Dictionary = {}
var log_lines: PackedStringArray = []
var env: Environment
var sun: DirectionalLight3D

func _ready() -> void:
	var args: Dictionary = _parse(OS.get_cmdline_user_args())
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args["layout"]))
	var shots: Array = JSON.parse_string(FileAccess.get_file_as_string(args["shots"]))
	var vp: SubViewport = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	add_child(vp)
	var world: Node3D = Node3D.new()
	vp.add_child(world)
	_stage(world)
	var t0: int = Time.get_ticks_msec()
	var counts: Dictionary = _build(world, layout)
	log_lines.append("built %s in %d ms: %s" % [layout["name"], Time.get_ticks_msec() - t0, str(counts)])
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 400.0
	world.add_child(cam)
	cam.current = true
	for shot in shots:
		_lighting(str(shot.get("lighting", "stage")))
		var res: Array = shot["res"]
		vp.size = Vector2i(int(res[0]), int(res[1]))
		var tile: float = float(layout["tile_world_units"])
		var c: Array = shot["center"]
		var target: Vector3 = Vector3(float(c[0]) * tile, 0.0, -float(c[1]) * tile)
		var pitch: float = deg_to_rad(float(shot["pitch"]))
		var yaw: float = deg_to_rad(float(shot["yaw"]))
		var dir: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		cam.global_position = target + dir * 120.0
		cam.look_at(target, Vector3.UP)
		# KEEP_HEIGHT: size = visible height in world units
		cam.size = float(res[1]) / (float(shot["px_per_tile"]) / tile)
		for i in range(4):
			await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		var err: int = img.save_png(shot["out"])
		log_lines.append("%s [%s] -> %s (%dx%d) err=%d" % [shot["name"], str(shot.get("lighting", "stage")), shot["out"], img.get_width(), img.get_height(), err])
	var f: FileAccess = FileAccess.open(args.get("log", shots[0]["out"] + ".log"), FileAccess.WRITE)
	f.store_string("\n".join(log_lines) + "\n")
	f.close()
	print("\n".join(log_lines))
	get_tree().quit()

func _parse(a: PackedStringArray) -> Dictionary:
	var d: Dictionary = {}
	var i: int = 0
	while i < a.size() - 1:
		d[a[i].trim_prefix("--")] = a[i + 1]
		i += 2
	return d

func _stage(world: Node3D) -> void:
	# Same values as the shared scenes/world_stage.tscn (copied, not modified).
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.175, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.79, 0.82, 0.88)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_color = Color(1, 0.94, 0.86)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 200.0
	world.add_child(sun)

func _lighting(mode: String) -> void:
	# "stage": exact shared world_stage.tscn values. "balanced": proposed terrain-friendly
	# exposure, calibrated by pixel measurement so sunlit tops ~= palette albedo
	# (stage values measured ~3x linear gain -> clipping). Same light direction.
	if mode == "balanced":
		sun.light_energy = 0.44
		sun.light_color = Color(1.0, 0.95, 0.87)          # slightly warm sun
		sun.shadow_blur = 2.0                              # softer shadow edges
		sun.shadow_opacity = 0.85
		env.ambient_light_color = Color(0.78, 0.86, 1.0)   # cool sky fill
		env.ambient_light_energy = 0.27
		env.background_color = Color(0.62, 0.71, 0.79)     # soft blue-grey backdrop
	else:
		sun.light_energy = 1.15
		sun.light_color = Color(1, 0.94, 0.86)
		sun.shadow_blur = 1.0
		sun.shadow_opacity = 1.0
		env.ambient_light_color = Color(0.79, 0.82, 0.88)
		env.ambient_light_energy = 0.65
		env.background_color = Color(0.16, 0.175, 0.19)

func _load(path: String) -> Node3D:
	if not cache.has(path):
		var doc: GLTFDocument = GLTFDocument.new()
		var st: GLTFState = GLTFState.new()
		var err: int = doc.append_from_file(path, st)
		if err != OK:
			push_error("GLB load failed %s (%d)" % [path, err])
			cache[path] = null
		else:
			cache[path] = doc.generate_scene(st)
	var src: Node3D = cache[path]
	return src.duplicate() if src else null

func _place(world: Node3D, item: Dictionary) -> bool:
	var n: Node3D = _load(item["glb"])
	if n == null:
		return false
	n.position = Vector3(float(item["x"]), float(item.get("y", 0.0)), float(item["z"]))
	n.rotation_degrees.y = float(item.get("rot_y_deg", 0.0))
	world.add_child(n)
	return true

func _build(world: Node3D, layout: Dictionary) -> Dictionary:
	var counts: Dictionary = {"tiles": 0, "props": 0, "towers": 0, "failed": 0}
	for key in ["tiles", "props", "towers"]:
		for item in layout[key]:
			if _place(world, item):
				counts[key] += 1
			else:
				counts["failed"] += 1
	return counts
