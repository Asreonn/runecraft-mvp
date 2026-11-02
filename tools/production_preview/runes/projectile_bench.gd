extends Node
## Projectile VFX bench v2 (Godot-native, GL Compatibility). Run with --fixed-fps 30.
## Kinds: orb (glowing cube + ribbon trail), shard (velocity-aligned crystal), lob (high arc,
## wobble), rock (lit, spinning, dust), beam (instant piercing ray), chain (lightning that hops
## between targets: midpoint displacement, forks, 18 Hz regeneration, 30% afterimage, flicker).
## Impacts: burst, puddle (+ bubbles).  Args after `--`: --plan <abs plan.json>

var plan: Dictionary
var styles: Dictionary
var world: Node3D
var cam: Camera3D
var clock: float = 0.0
var shots: Array = []
var trails: Array = []
var fx: Array = []
var bolts: Array = []
var fired: Dictionary = {}
var cache: Dictionary = {}
var mats: Dictionary = {}
var bolt_mesh: ImmediateMesh
var soft_tex: GradientTexture2D
var ring_tex: GradientTexture2D
var dummies: Array = []      # {node, mat, base}
var post_shader: Shader


func _ready() -> void:
	var args: Dictionary = _parse(OS.get_cmdline_user_args())
	plan = JSON.parse_string(FileAccess.get_file_as_string(args["plan"]))
	styles = plan["styles"]
	soft_tex = _radial([0.0, 1.0], [Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ring_tex = _radial([0.0, 0.62, 0.8, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	if plan.get("post", "none") == "runecraft":
		post_shader = Shader.new()                       # compiled from the staging source file
		post_shader.code = FileAccess.get_file_as_string(str(plan["post_shader"]))
	var cams: Array = plan["cameras"]
	var vp: SubViewport = _viewport(cams[0])
	vp.own_world_3d = true
	add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	_stage()
	for t in plan.get("tiles", []):
		var n: Node3D = _load(t["glb"])
		n.position = Vector3(float(t["x"]), 0.0, float(t["z"]))
		n.rotation_degrees.y = float(t.get("rot", 0.0))
		world.add_child(n)
	for s in plan.get("statics", []):
		world.add_child(_static(s))
	for p in plan.get("targets", []):
		var dm: StandardMaterial3D = _lit(Color(0.5, 0.2, 0.24))
		var dummy: MeshInstance3D = _cube(Vector3(0.34, 0.34, 0.34), dm)
		dummy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		dummy.position = _v3(p) + Vector3(0, 0.17, 0)
		world.add_child(dummy)
		dummies.append({"node": dummy, "mat": dm, "base": dummy.position, "hit": -9.0})
	var bm: MeshInstance3D = MeshInstance3D.new()
	bolt_mesh = ImmediateMesh.new()
	bm.mesh = bolt_mesh
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(bm)
	var vps: Array = []
	for i in cams.size():
		var v: SubViewport = vp
		if i > 0:
			v = _viewport(cams[i])
			v.world_3d = vp.find_world_3d()
			add_child(v)
		var cm: Camera3D = _camera(cams[i])
		if i == 0:
			world.add_child(cm)
			cam = cm
		else:
			v.add_child(cm)
		_aim(cm, cams[i])
		if post_shader:
			var layer: CanvasLayer = CanvasLayer.new()
			var rect: ColorRect = ColorRect.new()
			rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			rect.size = Vector2(v.size)
			var sm: ShaderMaterial = ShaderMaterial.new()
			sm.shader = post_shader
			rect.material = sm
			layer.add_child(rect)
			v.add_child(layer)
		vps.append({"vp": v, "name": str(cams[i]["name"])})
	_run(vps)


func _run(vps: Array) -> void:
	var fps: float = float(plan.get("fps", 30))
	var warm: int = int(float(plan.get("warmup_s", 1.5)) * fps)
	var frames: int = int(plan["frames"])
	for i in range(warm + frames):
		await get_tree().process_frame
		_step(1.0 / fps)
		if i >= warm:
			await RenderingServer.frame_post_draw
			for v in vps:
				v["vp"].get_texture().get_image().save_png("%s/%s_%03d.png" % [plan["out_dir"], v["name"], i - warm])
	var f: FileAccess = FileAccess.open(plan["log"], FileAccess.WRITE)
	f.store_string("frames=%d warmup=%d fired=%s\n" % [frames, warm, str(fired)])
	f.close()
	get_tree().quit()


# ------------------------------------------------------------------ simulation
func _step(dt: float) -> void:
	clock += dt
	var em: Array = plan["emitters"]
	for i in em.size():
		var e: Dictionary = em[i]
		var n: int = int(floor((clock - float(e.get("offset", 0.0))) / float(e["period"]))) + 1
		while int(fired.get(i, 0)) < n:
			fired[i] = int(fired.get(i, 0)) + 1
			_fire(e, int(fired[i]))
		if e.get("charge", false) and int(clock * 30.0) % 5 == 0:
			_charge_arc(e)
	for s in shots.duplicate():
		_advance(s, dt)
	for t in trails.duplicate():
		if t["hist"].size() > 0:
			t["hist"].pop_front()
		_draw_trail(t)
		t["age"] += dt
		if t["hist"].size() < 2 and t["age"] > 1.5:
			t["root"].queue_free()
			trails.erase(t)
	for f in fx.duplicate():
		f["age"] += dt
		var k: float = clampf(1.0 - f["age"] / maxf(f["life"], 0.001), 0.0, 1.0)
		if f.has("light"):
			f["light"].light_energy = f["energy"] * k * k
		if f.has("pop"):
			f["pop"].scale = Vector3.ONE * (1.0 + 2.0 * (1.0 - k))
			f["pop_mat"].albedo_color.a = 0.7 * k
		if f.has("sprite"):
			var u: float = clampf(f["age"] / f["life"], 0.0, 1.0)
			f["sprite"].scale = Vector3.ONE * lerpf(f["s0"], f["s1"], 1.0 - pow(1.0 - u, 3.0))
			f["sprite_mat"].albedo_color.a = f["a0"] * (1.0 - u) * (1.0 - u)
		if f.has("puddle"):
			f["puddle_mat"].albedo_color.a = 0.55 * clampf(1.6 * k, 0.0, 1.0)
			f["puddle"].scale = Vector3(1.0 + 0.6 * (1.0 - k), 1.0, 1.0 + 0.6 * (1.0 - k))
		if f["age"] > f["life"] + float(f.get("linger", 1.2)):
			f["root"].queue_free()
			fx.erase(f)
	_draw_bolts(dt)
	for d in dummies:
		var k: float = clampf(1.0 - (clock - d["hit"]) / 0.14, 0.0, 1.0)
		d["mat"].emission_enabled = k > 0.0
		d["mat"].emission = Color(1, 0.95, 0.9)
		d["mat"].emission_energy_multiplier = 1.6 * k
		d["node"].scale = Vector3(1.0 + 0.22 * k, 1.0 - 0.25 * k, 1.0 + 0.22 * k)
		d["node"].position = d["base"] - Vector3(0, 0.04 * k, 0)


func _fire(e: Dictionary, idx: int) -> void:
	var st: Dictionary = styles[e["style"]]
	var a: Vector3 = _v3(e["from"])
	var targets: Array = e.get("targets", [e["to"]])
	var kind: String = str(st.get("kind", "orb"))
	var seed: int = idx * 7919 + abs(str(e["style"]).hash()) % 997
	if st.get("muzzle", true) and str(e["style"]) != "meteor":
		_flash_sprite(a, _c(st["mid"]), float(st.get("size", 0.12)) * 5.0, 0.16, 1.4)
	if kind == "chain":
		var hops: int = mini(int(st.get("hops", 1)) + 1, targets.size())
		var prev: Vector3 = a
		for h in hops:
			var b: Vector3 = _v3(targets[h]) + Vector3(0, 0.2, 0)
			_add_bolt(prev, b, st, seed + h * 31, float(h) * float(st.get("hop_delay", 0.06)), 1.0 - 0.18 * h)
			prev = b
		return
	if kind == "beam":
		var b: Vector3 = _v3(targets[0]) + Vector3(0, 0.2, 0)
		var dir: Vector3 = (b - a).normalized()
		_add_bolt(a, b + dir * float(st.get("pierce_len", 1.6)), st, seed, 0.0, 1.0)
		bolts[-1]["hit"] = true
		for t in targets:
			_impact(_v3(t) + Vector3(0, 0.2, 0), st, 0.6)
		return
	var root: Node3D = Node3D.new()
	world.add_child(root)
	var sz: float = float(st["size"])
	var core: MeshInstance3D
	if kind == "shard":
		core = _cube(Vector3(sz * 0.55, sz * 0.55, sz * 2.8), _unshaded(_c(st["core"]), float(st.get("core_hdr", 1.6))))
	elif kind == "rock":
		core = _cube(Vector3(sz, sz, sz), _lit(_c(st["core"])))
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	else:
		core = _cube(Vector3(sz, sz, sz), _unshaded(_c(st["core"]), float(st.get("core_hdr", 1.6))))
		var shell_m: StandardMaterial3D = _add_mat(_c(st["mid"]), 0.45)
		shell_m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		core.add_child(_cube(Vector3.ONE * sz * 1.7, shell_m))
	root.add_child(core)
	if kind != "rock":
		var halo: MeshInstance3D = _sprite_quad(float(st["size"]) * float(st.get("halo", 4.0)), _c(st["mid"]), 0.55, true)
		root.add_child(halo)
	if st.has("puffs"):
		root.add_child(_sprite_emitter(st["puffs"], st, false))
	if float(st.get("light", 0.4)) > 0.0:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = _c(st["mid"])
		light.light_energy = float(st.get("light", 0.4))
		light.omni_range = float(st.get("light_range", 1.0))
		root.add_child(light)
	var parts: CPUParticles3D = _emitter(st.get("particles", {}), st, false)
	root.add_child(parts)
	var b0: Vector3 = _v3(targets[0])
	shots.append({"root": root, "core": core, "parts": parts, "trail": _new_trail(st), "st": st, "a": a, "b": b0,
		"t": 0.0, "dur": a.distance_to(b0) / float(st["speed"]), "seed": seed, "kind": kind, "last": a})
	_place(shots[-1], 0.0)


func _advance(s: Dictionary, dt: float) -> void:
	s["t"] += dt
	var u: float = clampf(s["t"] / s["dur"], 0.0, 1.0)
	s["last"] = s["root"].position
	_place(s, u)
	var vel: Vector3 = s["root"].position - s["last"]
	match str(s["kind"]):
		"shard":
			if vel.length() > 0.0001:
				s["core"].look_at(s["root"].position + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT)
		"lob":
			var w: float = 1.0 + 0.18 * sin(s["t"] * 22.0)
			s["core"].scale = Vector3(w, 2.0 - w, w)
			s["core"].rotation += Vector3(1.0, 2.0, 0.5) * dt
		_:
			s["core"].rotation += Vector3(3.0, 4.0, 2.0) * dt
	var tr: Dictionary = s["trail"]
	tr["hist"].append(s["root"].position)
	while tr["hist"].size() > int(s["st"]["trail_len"]):
		tr["hist"].pop_front()
	_draw_trail(tr)
	if u >= 1.0:
		_impact(s["b"] + Vector3(0, 0.15, 0), s["st"], 1.0)
		s["parts"].emitting = false
		s["core"].visible = false
		for ch in s["root"].get_children():
			if ch is OmniLight3D:
				ch.visible = false
		trails.append(tr)
		fx.append({"root": s["root"], "age": 0.0, "life": 0.0})
		shots.erase(s)


func _place(s: Dictionary, u: float) -> void:
	var p: Vector3 = s["a"].lerp(s["b"], u)
	p.y += float(s["st"].get("arc", 0.0)) * 4.0 * u * (1.0 - u)
	s["root"].position = p


func _impact(p: Vector3, st: Dictionary, scale: float) -> void:
	var imp: Dictionary = st.get("impact", {})
	var root: Node3D = Node3D.new()
	root.position = p
	world.add_child(root)
	var burst: CPUParticles3D = _emitter(imp, st, true)
	root.add_child(burst)
	burst.emitting = true
	if imp.has("sparks"):
		var sp: CPUParticles3D = _emitter(imp["sparks"], st, true)
		root.add_child(sp)
		sp.emitting = true
	if imp.has("smoke"):
		var sm: CPUParticles3D = _sprite_emitter(imp["smoke"], st, true)
		root.add_child(sm)
		sm.emitting = true
	_flash_sprite(p, _c(st["mid"]), float(imp.get("flash_size", 0.9)) * scale, 0.18, 1.6)
	if imp.get("ring", true):
		_ground_ring(Vector3(p.x, 0.04, p.z), _c(st["mid"]), float(imp.get("ring_size", 1.2)) * scale)
	if imp.has("scorch"):
		_scorch(Vector3(p.x, 0.03, p.z), _c(imp["scorch"]), float(imp.get("scorch_size", 0.7)))
	for d in dummies:
		if d["base"].distance_to(p) < 0.55:
			d["hit"] = clock
	var entry: Dictionary = {"root": root, "age": 0.0, "life": float(imp.get("flash_life", 0.22))}
	var fl: float = float(imp.get("flash", 0.9)) * scale
	if fl > 0.0:
		var l: OmniLight3D = OmniLight3D.new()
		l.light_color = _c(st["mid"])
		l.omni_range = float(imp.get("flash_range", 1.4))
		root.add_child(l)
		entry["light"] = l
		entry["energy"] = fl
	if imp.get("pop", true):
		var pm: StandardMaterial3D = _add_mat(_c(st["core"]), 0.7)
		var pop: MeshInstance3D = _cube(Vector3.ONE * float(st.get("size", 0.12)) * 1.5, pm)
		root.add_child(pop)
		entry["pop"] = pop
		entry["pop_mat"] = pm
	if str(imp.get("type", "burst")) == "puddle":
		var pmat: StandardMaterial3D = _add_mat(_c(st["mid"]), 0.55)
		pmat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		var pud: MeshInstance3D = _cube(Vector3(0.7, 0.02, 0.7), pmat)
		pud.position = Vector3(0, -0.14, 0)
		root.add_child(pud)
		entry["puddle"] = pud
		entry["puddle_mat"] = pmat
		entry["life"] = 1.4
		var bub: CPUParticles3D = _emitter(imp.get("bubbles", {}), st, false)
		bub.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		bub.emission_box_extents = Vector3(0.3, 0.02, 0.3)
		root.add_child(bub)
	fx.append(entry)


# ------------------------------------------------------------------ lightning
func _add_bolt(a: Vector3, b: Vector3, st: Dictionary, seed: int, delay: float, power: float) -> void:
	bolts.append({"a": a, "b": b, "st": st, "seed": seed, "age": -delay, "life": float(st.get("bolt_life", 0.32)),
		"pts": [], "forks": [], "prev": [], "prev_forks": [], "next_regen": 0.0, "power": power, "hit": false})


func _charge_arc(e: Dictionary) -> void:
	# small crackling arcs around the electric rune while it charges
	var st: Dictionary = styles[e["style"]]
	var c: Vector3 = _v3(e["from"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(clock * 1000.0) + 17
	var r: float = float(st.get("charge_radius", 0.22))
	var a: Vector3 = c + Vector3(rng.randf_range(-r, r), rng.randf_range(-r, r), rng.randf_range(-r, r))
	var b: Vector3 = c + Vector3(rng.randf_range(-r, r), rng.randf_range(-r, r), rng.randf_range(-r, r))
	var small: Dictionary = st.duplicate()
	small["bolt_life"] = 0.12
	small["core_width"] = float(st.get("core_width", 0.022)) * 0.6
	small["glow_width"] = float(st.get("glow_width", 0.13)) * 0.45
	small["forks"] = 0
	_add_bolt(a, b, small, rng.randi(), 0.0, 0.7)
	bolts[-1]["hit"] = true


func _displace(a: Vector3, b: Vector3, levels: int, jag: float, rng: RandomNumberGenerator) -> Array:
	# midpoint displacement: big bends first, fine crackle last, endpoints pinned
	var pts: Array = [a, b]
	var dir: Vector3 = (b - a).normalized()
	var s1: Vector3 = dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	var s2: Vector3 = dir.cross(s1).normalized()
	var amp: float = jag * a.distance_to(b)
	for l in levels:
		var out: Array = []
		for i in pts.size() - 1:
			out.append(pts[i])
			out.append((pts[i] + pts[i + 1]) * 0.5 + s1 * rng.randf_range(-amp, amp) + s2 * rng.randf_range(-amp, amp))
		out.append(pts[-1])
		pts = out
		amp *= 0.52
	return pts


func _draw_bolts(dt: float) -> void:
	bolt_mesh.clear_surfaces()
	for bo in bolts.duplicate():
		bo["age"] += dt
		if bo["age"] < 0.0:
			continue
		var st: Dictionary = bo["st"]
		if not bo["hit"]:
			bo["hit"] = true
			_impact(bo["b"], st, bo["power"])
		if bo["age"] >= bo["next_regen"]:   # ~18 Hz reshape with jitter; previous shape kept as afterimage
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = int(bo["seed"]) + int(bo["age"] * 1000.0)
			bo["prev"] = bo["pts"]
			bo["prev_forks"] = bo["forks"]
			var dist: float = bo["a"].distance_to(bo["b"])
			bo["pts"] = _displace(bo["a"], bo["b"], clampi(int(3.0 + dist * 0.6), 3, 6), float(st.get("jag", 0.1)), rng)
			var forks: Array = []
			var pts: Array = bo["pts"]
			for k in int(st.get("forks", 2)):
				var i0: int = int(pts.size() * rng.randf_range(0.12, 0.8))
				var dirv: Vector3 = (pts[mini(i0 + 1, pts.size() - 1)] - pts[i0]).normalized()
				var side: Vector3 = dirv.cross(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5)).normalized()
				var tip: Vector3 = pts[i0] + (dirv * 0.6 + side * 0.8).normalized() * dist * rng.randf_range(0.1, 0.28)
				forks.append(_displace(pts[i0], tip, 3, 0.18, rng))
			bo["forks"] = forks
			bo["next_regen"] = bo["age"] + (1.0 / 18.0) * rng.randf_range(0.7, 1.3)
		var t: float = bo["age"] / bo["life"]
		var env: float = clampf(t / 0.08, 0.0, 1.0) * (1.0 - smoothstep(0.55, 1.0, t)) * (0.75 + 0.25 * sin(bo["age"] * 95.0))
		env *= float(bo["power"])
		_bolt_pass(bo["pts"], bo["forks"], st, env)
		if bo["prev"].size() > 1:
			_bolt_pass(bo["prev"], bo["prev_forks"], st, env * 0.3)
		if t >= 1.0:
			bolts.erase(bo)


func _bolt_pass(pts: Array, forks: Array, st: Dictionary, env: float) -> void:
	if env <= 0.01 or pts.size() < 2:
		return
	var glow: Color = _c(st["mid"])
	var core: Color = _c(st["core"])
	var gw: float = float(st.get("glow_width", 0.13))
	var cw: float = float(st.get("core_width", 0.022))
	_strip(pts, gw, glow, 0.4 * env, 1.0, false, false)                     # wide coloured sheath (mix)
	_strip(pts, gw * 0.45, glow.lerp(core, 0.4), 0.85 * env, 1.15, false, false)
	_strip(pts, cw, core, env, 1.7)                                          # thin white-hot core (add)
	for f in forks:
		_strip(f, gw * 0.5, glow, 0.35 * env, 1.0, true, false)
		_strip(f, cw * 0.7, core, 0.8 * env, 1.5, true)


func _strip(pts: Array, width: float, col: Color, alpha: float, hdr: float, taper: bool = false, additive: bool = true) -> void:
	var view: Vector3 = -cam.global_transform.basis.z
	var n: int = pts.size()
	bolt_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _ribbon_mat(hdr, additive))
	for i in n:
		var f: float = float(i) / float(n - 1)
		var d: Vector3 = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		var w: float = width * ((1.0 - f * 0.9) if taper else minf(1.0, minf(f, 1.0 - f) * 8.0 + 0.25))
		var side: Vector3 = d.normalized().cross(view).normalized() * w
		var c: Color = col
		c.a = alpha * ((1.0 - f) if taper else 1.0)
		bolt_mesh.surface_set_color(c)
		bolt_mesh.surface_add_vertex(pts[i] - side)
		bolt_mesh.surface_set_color(c)
		bolt_mesh.surface_add_vertex(pts[i] + side)
	bolt_mesh.surface_end()


# ------------------------------------------------------------------ trails
func _new_trail(st: Dictionary) -> Dictionary:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var im: ImmediateMesh = ImmediateMesh.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	var g: Gradient = Gradient.new()
	var cols: Array = st["trail_colors"]
	g.colors = PackedColorArray([_c(cols[0]), _c(cols[1]), _c(cols[2])])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var m: StandardMaterial3D = _ribbon_mat(float(st.get("trail_hdr", 1.0)), false)
	var core_m: StandardMaterial3D = _ribbon_mat(float(st.get("trail_core_hdr", 1.5)), true)
	return {"root": mi, "im": im, "hist": [], "grad": g, "mat": m, "core_mat": core_m, "core": st.get("trail_core", true),
		"core_col": _c(st["core"]), "width": float(st["trail_width"]), "age": 0.0}


func _draw_trail(t: Dictionary) -> void:
	var im: ImmediateMesh = t["im"]
	im.clear_surfaces()
	var h: Array = t["hist"]
	var n: int = h.size()
	if n < 2:
		return
	var view: Vector3 = -cam.global_transform.basis.z
	for layer in (2 if t["core"] else 1):
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, t["mat"] if layer == 0 else t["core_mat"])
		for i in n:
			var f: float = float(i) / float(n - 1)
			var d: Vector3 = h[mini(i + 1, n - 1)] - h[maxi(i - 1, 0)]
			if d.length() < 0.0001:
				d = Vector3.RIGHT
			var wk: float = 1.0 if layer == 0 else 0.3
			var side: Vector3 = d.normalized().cross(view).normalized() * t["width"] * wk * (0.15 + 0.85 * f)
			var c: Color = t["grad"].sample(1.0 - f) if layer == 0 else t["core_col"]
			c.a = (0.85 * f if layer == 0 else f * f * f) * (t["grad"].sample(1.0 - f).a)
			im.surface_set_color(c)
			im.surface_add_vertex(h[i] - side)
			im.surface_set_color(c)
			im.surface_add_vertex(h[i] + side)
		im.surface_end()


# ------------------------------------------------------------------ building blocks
func _emitter(p: Dictionary, st: Dictionary, burst: bool) -> CPUParticles3D:
	var e: CPUParticles3D = CPUParticles3D.new()
	var sz: float = float(p.get("size", 0.045))
	var stretch: float = float(p.get("stretch", 1.0))
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if p.get("lit", false):
		m.albedo_color = Color(1, 1, 1)
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var hdr: float = float(p.get("hdr", 1.5))
		m.albedo_color = Color(hdr, hdr, hdr, 1.0)
	e.mesh = _box(Vector3(sz, sz * stretch, sz), m)
	e.particle_flag_align_y = stretch > 1.0
	e.amount = int(p.get("amount", 24))
	e.lifetime = float(p.get("lifetime", 0.6))
	e.one_shot = burst
	e.explosiveness = 0.95 if burst else 0.0
	e.emitting = not burst
	e.fixed_fps = 30
	e.local_coords = false
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = float(p.get("radius", 0.04))
	e.direction = _v3(p.get("direction", [0, 1, 0]))
	e.spread = float(p.get("spread", 180.0 if burst else 40.0))
	e.initial_velocity_min = float(p.get("velocity", 0.4)) * 0.4
	e.initial_velocity_max = float(p.get("velocity", 0.4))
	e.gravity = _v3(p.get("gravity", [0, -2.0, 0]))
	if stretch <= 1.0:
		e.angular_velocity_min = -180.0
		e.angular_velocity_max = 180.0
	e.scale_amount_min = 0.6
	e.scale_amount_max = 1.3
	var sc: Curve = Curve.new()
	sc.add_point(Vector2(0, 1))
	sc.add_point(Vector2(1, 0.1))
	e.scale_amount_curve = sc
	var cols: Array = p.get("colors", st["trail_colors"])
	var g: Gradient = Gradient.new()
	var c2: Color = _c(cols[2])
	c2.a = 0.0
	g.colors = PackedColorArray([_c(cols[0]), _c(cols[1]), c2])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	e.color_ramp = g
	e.use_fixed_seed = true
	e.seed = int(p.get("seed", 3))
	return e


func _ribbon_mat(hdr: float, additive: bool = true) -> StandardMaterial3D:
	# coloured sheaths use MIX so the hue survives on bright ground; only thin cores are additive
	var key: String = "rib%.2f%s" % [hdr, "a" if additive else "m"]
	if not mats.has(key):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(hdr, hdr, hdr, 1.0)
		mats[key] = m
	return mats[key]


func _box(size: Vector3, m: Material) -> BoxMesh:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	bm.material = m
	return bm


func _cube(size: Vector3, m: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = _box(size, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _unshaded(c: Color, k: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * k, c.g * k, c.b * k)
	return m


func _lit(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _add_mat(c: Color, alpha: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	return m


func _static(it: Dictionary) -> Node3D:
	var holder: Node3D = Node3D.new()
	var model: Node3D = _load(it["glb"])
	var box: AABB = _aabb(model, Transform3D.IDENTITY)
	var c: Vector3 = box.get_center()
	model.position = -c if it.get("anchor", "bottom") == "center" else Vector3(-c.x, -box.position.y, -c.z)
	holder.add_child(model)
	holder.position = _v3(it["pos"])
	holder.scale = Vector3.ONE * float(it.get("scale", 1.0))
	var slots: Array = it.get("emit_slots", [])
	if not slots.is_empty():
		_emit(model, slots, float(it.get("emit_energy", 1.2)))
	return holder


func _emit(n: Node, slots: Array, energy: float) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var src: Material = n.mesh.surface_get_material(i)
			if src and int(src.resource_name.trim_prefix("palette_")) in slots:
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


func _viewport(c: Dictionary) -> SubViewport:
	var v: SubViewport = SubViewport.new()
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = Viewport.MSAA_4X
	v.size = Vector2i(int(c["res"][0]), int(c["res"][1]))
	return v


func _camera(c: Dictionary) -> Camera3D:
	var cm: Camera3D = Camera3D.new()
	cm.projection = Camera3D.PROJECTION_ORTHOGONAL
	cm.far = 400.0
	cm.size = float(c["view_height"])
	cm.current = true
	return cm


func _aim(cm: Camera3D, c: Dictionary) -> void:
	var target: Vector3 = _v3(c["center"])
	var pitch: float = deg_to_rad(float(c["pitch"]))
	var yaw: float = deg_to_rad(float(c["yaw"]))
	cm.global_position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 120.0
	cm.look_at(target, Vector3.UP)


func _stage() -> void:
	var gl: Dictionary = plan.get("glow", {})
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.71, 0.79)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.86, 1.0)
	env.ambient_light_energy = 0.27
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = bool(gl.get("enabled", true))
	env.glow_intensity = float(gl.get("intensity", 0.6))
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = float(gl.get("threshold", 1.2))
	env.glow_hdr_scale = float(gl.get("hdr_scale", 2.0))
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	if plan.get("post", "none") == "runecraft":
		# game-wide grade: filmic roll-off keeps HDR VFX from clipping, a touch more colour
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = float(gl.get("exposure", 1.25))
		env.tonemap_white = 6.0
		env.adjustment_enabled = true
		env.adjustment_saturation = float(gl.get("saturation", 1.12))
		env.adjustment_contrast = float(gl.get("contrast", 1.04))
		env.adjustment_brightness = 1.0
		for lv in [[0, 0.0], [1, 0.6], [2, 1.0], [3, 0.5], [4, 0.0]]:
			env.set_glow_level(lv[0], lv[1])
		if plan.has("save_env"):
			var err: int = ResourceSaver.save(env, "res://tools/production_preview/runes/runecraft_environment.tres")
			print("save_env err=%d" % err)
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
	world.add_child(sun)


func _load(path: String) -> Node3D:
	if not cache.has(path):
		var doc: GLTFDocument = GLTFDocument.new()
		var st: GLTFState = GLTFState.new()
		cache[path] = doc.generate_scene(st) if doc.append_from_file(path, st) == OK else null
	var src: Node3D = cache[path]
	return src.duplicate() if src else Node3D.new()


func _c(h) -> Color:
	return Color.html(str(h))


func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _parse(a: PackedStringArray) -> Dictionary:
	var d: Dictionary = {}
	var i: int = 0
	while i < a.size() - 1:
		d[a[i].trim_prefix("--")] = a[i + 1]
		i += 2
	return d


# ------------------------------------------------------------------ soft sprites / decals (v3)
func _radial(offsets: Array, cols: Array) -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(cols)
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


func _sprite_mat(tex: Texture2D, col: Color, alpha: float, additive: bool, billboard: int) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = billboard
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _sprite_quad(size: float, col: Color, alpha: float, additive: bool) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _sprite_mat(soft_tex, col, alpha, additive, BaseMaterial3D.BILLBOARD_ENABLED)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _flash_sprite(p: Vector3, col: Color, size: float, life: float, alpha: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = p
	world.add_child(root)
	var q: MeshInstance3D = _sprite_quad(1.0, col, alpha, true)
	root.add_child(q)
	fx.append({"root": root, "age": 0.0, "life": life, "linger": 0.0, "sprite": q,
		"sprite_mat": q.mesh.material, "s0": size * 0.5, "s1": size, "a0": minf(alpha, 1.0)})


func _ground_ring(p: Vector3, col: Color, size: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = p
	world.add_child(root)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(1, 1)
	pm.material = _sprite_mat(ring_tex, col, 0.9, true, BaseMaterial3D.BILLBOARD_DISABLED)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	fx.append({"root": root, "age": 0.0, "life": 0.38, "linger": 0.0, "sprite": mi,
		"sprite_mat": pm.material, "s0": size * 0.15, "s1": size, "a0": 0.9})


func _scorch(p: Vector3, col: Color, size: float) -> void:
	var root: Node3D = Node3D.new()
	root.position = p
	world.add_child(root)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(size, size)
	pm.material = _sprite_mat(soft_tex, col, 0.6, false, BaseMaterial3D.BILLBOARD_DISABLED)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	fx.append({"root": root, "age": 0.0, "life": 2.2, "linger": 0.0, "sprite": mi,
		"sprite_mat": pm.material, "s0": 0.9, "s1": 1.0, "a0": 0.6})


func _sprite_emitter(p: Dictionary, st: Dictionary, burst: bool) -> CPUParticles3D:
	# soft billboard puffs (smoke / mist / glow), growing while they fade
	var e: CPUParticles3D = CPUParticles3D.new()
	var q: QuadMesh = QuadMesh.new()
	var sz: float = float(p.get("size", 0.25))
	q.size = Vector2(sz, sz)
	var cols: Array = p.get("colors", ["#FFFFFF", "#AAAAAA", "#555555"])
	q.material = _sprite_mat(soft_tex, Color(1, 1, 1), 1.0, bool(p.get("additive", false)), BaseMaterial3D.BILLBOARD_PARTICLES)
	e.mesh = q
	e.amount = int(p.get("amount", 16))
	e.lifetime = float(p.get("lifetime", 0.9))
	e.one_shot = burst
	e.explosiveness = 0.9 if burst else 0.0
	e.emitting = not burst
	e.fixed_fps = 30
	e.local_coords = false
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = float(p.get("radius", 0.05))
	e.direction = _v3(p.get("direction", [0, 1, 0]))
	e.spread = float(p.get("spread", 60.0))
	e.initial_velocity_min = float(p.get("velocity", 0.3)) * 0.4
	e.initial_velocity_max = float(p.get("velocity", 0.3))
	e.gravity = _v3(p.get("gravity", [0, 0.4, 0]))
	e.damping_min = float(p.get("damping", 1.0))
	e.damping_max = float(p.get("damping", 1.0))
	var sc: Curve = Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, float(p.get("grow", 1.8))))
	e.scale_amount_curve = sc
	e.scale_amount_min = 0.7
	e.scale_amount_max = 1.2
	var g: Gradient = Gradient.new()
	var c0: Color = _c(cols[0])
	c0.a = float(p.get("alpha", 0.7))
	var c1: Color = _c(cols[1])
	c1.a = float(p.get("alpha", 0.7)) * 0.6
	var c2: Color = _c(cols[2])
	c2.a = 0.0
	g.colors = PackedColorArray([c0, c1, c2])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	e.color_ramp = g
	e.use_fixed_seed = true
	e.seed = int(p.get("seed", 5))
	return e
