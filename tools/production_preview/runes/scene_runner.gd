extends Node
## Generic in-game scene capture for the v4 rune kit. Args after `--`:  --plan <abs plan.json>
## plan: {layout?, log, items: [{glb, pos:[x,y,z], rot:[x,y,z] deg, scale, anchor: "center"|"bottom",
##         emit_slots:[int], emit_energy}], shots: [{name, out, res, pitch, yaw, view_height, center}]}
## Emission is applied per palette slot (GLB materials are named palette_<slot>).
## Godot-native VFX items (no model): {type: "light", pos, color, energy, range}
##   {type: "particles", pos, color, amount, lifetime, size, radius, velocity, gravity:[x,y,z], preprocess}
##   {type: "lightning", from:[x,y,z], to:[x,y,z], color, segments, jitter, seed, width}

var cache: Dictionary = {}
var log_lines: PackedStringArray = []


func _ready() -> void:
	var args: Dictionary = _parse(OS.get_cmdline_user_args())
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args["plan"]))
	var vp: SubViewport = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	add_child(vp)
	var world: Node3D = Node3D.new()
	vp.add_child(world)
	_stage(world)
	if plan.has("layout"):
		var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(plan["layout"]))
		for key in ["tiles", "props"]:
			for it in layout[key]:
				var n: Node3D = _load(it["glb"])
				n.position = Vector3(float(it["x"]), float(it.get("y", 0.0)), float(it["z"]))
				n.rotation_degrees.y = float(it.get("rot_y_deg", 0.0))
				world.add_child(n)
	var placed: int = 0
	for it in plan["items"]:
		match str(it.get("type", "model")):
			"light": world.add_child(_light(it))
			"particles": world.add_child(_particles(it))
			"lightning": world.add_child(_lightning(it))
			_: world.add_child(_item(it))
		placed += 1
	log_lines.append("placed %d items" % placed)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 400.0
	world.add_child(cam)
	cam.current = true
	for shot in plan["shots"]:
		var res: Array = shot["res"]
		vp.size = Vector2i(int(res[0]), int(res[1]))
		var c: Array = shot["center"]
		var target: Vector3 = Vector3(float(c[0]), float(c[1]), float(c[2]))
		var pitch: float = deg_to_rad(float(shot["pitch"]))
		var yaw: float = deg_to_rad(float(shot["yaw"]))
		cam.global_position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 120.0
		cam.look_at(target, Vector3.UP)
		cam.size = float(shot["view_height"])
		for i in range(4):
			await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		var err: int = img.save_png(shot["out"])
		log_lines.append("%s -> %s (%dx%d) err=%d" % [shot["name"], shot["out"], img.get_width(), img.get_height(), err])
	var f: FileAccess = FileAccess.open(plan["log"], FileAccess.WRITE)
	f.store_string("\n".join(log_lines) + "\n")
	f.close()
	print("\n".join(log_lines))
	get_tree().quit()


func _item(it: Dictionary) -> Node3D:
	var holder: Node3D = Node3D.new()
	var model: Node3D = _load(it["glb"])
	var box: AABB = _aabb(model, Transform3D.IDENTITY)
	var c: Vector3 = box.get_center()
	model.position = -c if it.get("anchor", "bottom") == "center" else Vector3(-c.x, -box.position.y, -c.z)
	holder.add_child(model)
	var p: Array = it["pos"]
	holder.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	var r: Array = it.get("rot", [0, 0, 0])
	holder.rotation_degrees = Vector3(float(r[0]), float(r[1]), float(r[2]))
	holder.scale = Vector3.ONE * float(it.get("scale", 1.0))
	var slots: Array = it.get("emit_slots", [])
	if not slots.is_empty():
		_emit(model, slots, float(it.get("emit_energy", 1.0)))
	return holder


func _emit(n: Node, slots: Array, energy: float) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var src: Material = n.mesh.surface_get_material(i)
			if src == null:
				continue
			var slot: int = int(src.resource_name.trim_prefix("palette_"))
			if slot in slots and src is BaseMaterial3D:
				var m: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
				m.emission_enabled = true
				m.emission = m.albedo_color
				m.emission_energy_multiplier = energy
				n.set_surface_override_material(i, m)
	for ch in n.get_children():
		_emit(ch, slots, energy)


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	var here: Transform3D = xf * (n.transform if n is Node3D else Transform3D.IDENTITY)
	if n is MeshInstance3D and n.mesh:
		box = here * n.mesh.get_aabb()
		first = false
	for ch in n.get_children():
		var cb: AABB = _aabb(ch, here)
		if cb.size != Vector3.ZERO:
			box = cb if first else box.merge(cb)
			first = false
	return box


func _parse(a: PackedStringArray) -> Dictionary:
	var d: Dictionary = {}
	var i: int = 0
	while i < a.size() - 1:
		d[a[i].trim_prefix("--")] = a[i + 1]
		i += 2
	return d


func _stage(world: Node3D) -> void:
	# "balanced" lighting of the terrain preview runner (shared scenes untouched)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.71, 0.79)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.86, 1.0)
	env.ambient_light_energy = 0.27
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true            # bloom on emissive rune glow, lightning and embers
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_color = Color(1.0, 0.95, 0.87)
	sun.light_energy = 0.44
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.shadow_opacity = 0.85
	sun.directional_shadow_max_distance = 200.0
	world.add_child(sun)


func _load(path: String) -> Node3D:
	if not cache.has(path):
		var doc: GLTFDocument = GLTFDocument.new()
		var st: GLTFState = GLTFState.new()
		if doc.append_from_file(path, st) != OK:
			push_error("GLB load failed " + path)
			cache[path] = null
		else:
			cache[path] = doc.generate_scene(st)
	var src: Node3D = cache[path]
	return src.duplicate() if src else Node3D.new()


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _light(it: Dictionary) -> OmniLight3D:
	var l: OmniLight3D = OmniLight3D.new()
	l.position = _v3(it["pos"])
	l.light_color = Color.html(str(it["color"]))
	l.light_energy = float(it.get("energy", 1.0))
	l.omni_range = float(it.get("range", 2.5))
	l.shadow_enabled = false
	return l


func _particles(it: Dictionary) -> CPUParticles3D:
	# voxel-style particles: small glowing cubes
	var p: CPUParticles3D = CPUParticles3D.new()
	p.position = _v3(it["pos"])
	var cube: BoxMesh = BoxMesh.new()
	var sz: float = float(it.get("size", 0.06))
	cube.size = Vector3(sz, sz, sz)
	cube.material = _glow_mat(Color.html(str(it["color"])), float(it.get("energy", 2.0)))
	p.mesh = cube
	p.amount = int(it.get("amount", 24))
	p.lifetime = float(it.get("lifetime", 1.5))
	p.preprocess = float(it.get("preprocess", 3.0))
	p.randomness = 0.6
	p.fixed_fps = 30
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = float(it.get("radius", 0.4))
	p.direction = Vector3.UP
	p.spread = float(it.get("spread", 35.0))
	p.initial_velocity_min = float(it.get("velocity", 0.4)) * 0.5
	p.initial_velocity_max = float(it.get("velocity", 0.4))
	p.gravity = _v3(it.get("gravity", [0, 0.2, 0]))
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.seed = int(it.get("seed", 7))
	p.use_fixed_seed = true
	return p


func _lightning(it: Dictionary) -> Node3D:
	# jagged chain of thin glowing boxes between two points (+ one short branch), seeded
	var root: Node3D = Node3D.new()
	var a: Vector3 = _v3(it["from"])
	var b: Vector3 = _v3(it["to"])
	var n: int = int(it.get("segments", 9))
	var jit: float = float(it.get("jitter", 0.22))
	var w: float = float(it.get("width", 0.035))
	var col: Color = Color.html(str(it["color"]))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(it.get("seed", 3))
	var pts: Array = [a]
	for i in range(1, n):
		var t: float = float(i) / n
		pts.append(a.lerp(b, t) + Vector3(rng.randf_range(-jit, jit), rng.randf_range(-jit, jit), rng.randf_range(-jit, jit)))
	pts.append(b)
	var mat_core: StandardMaterial3D = _glow_mat(Color(1, 1, 1).lerp(col, 0.25), 2.2)
	var mat_glow: StandardMaterial3D = _glow_mat(col.darkened(0.15), 1.1)
	for i in range(pts.size() - 1):
		root.add_child(_segment(pts[i], pts[i + 1], w, mat_core))
		root.add_child(_segment(pts[i], pts[i + 1], w * 1.8, mat_glow))
	var k: int = n / 2
	var tip: Vector3 = pts[k] + Vector3(rng.randf_range(-0.6, 0.6), -0.3, rng.randf_range(-0.6, 0.6))
	root.add_child(_segment(pts[k], tip, w * 0.8, mat_core))
	var l: OmniLight3D = OmniLight3D.new()
	l.position = a.lerp(b, 0.5)
	l.light_color = col
	l.light_energy = 0.9
	l.omni_range = 2.2
	root.add_child(l)
	return root


func _segment(p0: Vector3, p1: Vector3, w: float, m: StandardMaterial3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(w, w, p0.distance_to(p1))
	bm.material = m
	mi.mesh = bm
	mi.position = (p0 + p1) * 0.5
	var up: Vector3 = Vector3.UP if absf((p1 - p0).normalized().y) < 0.95 else Vector3.RIGHT
	mi.basis = Basis.looking_at(p1 - p0, up)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
