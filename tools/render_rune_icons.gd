extends SceneTree
## Unified 3D SubViewport Rune Icon Rendering Pipeline (14 families x G1..G5; requires real voxel GLBs).
## Loads the exact playable-game 3D models (assets/runes/<color>_g<grade>.glb via scripts/glb.gd),
## renders with an orthographic 3/4 isometric camera, transparent background, 4x MSAA, 3x supersampling,
## balanced cozy voxel lighting (warm key + cool fill + crisp rim), smooth continuous anti-aliased dark
## carved outline (zero speckles), restrained bright-core luminance lift, and Lanczos downscale to 256px.
##
## Run under gamescope (real GPU renderer):
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock work/locks/godot.lock timeout 240 \
##     gamescope --backend headless -w 800 -h 800 -- godot --path . --script tools/render_rune_icons.gd -- [out_dir] [--only wind]
##
## Outputs:
##   - <out_dir>/rune_<family>_g<grade>.png (default res://assets/ui, 256x256 RGBA)
##   - assets/rune_renders_sheet.png (full sheet); --only writes rune_<family>_renders_sheet.png beside icons
##   - tests/artifacts/rune_icons/rune_comparison_sheet.png (labeled G1..G5 comparison sheet on dark stone wells + 48px slot preview)

const RUNES_ORDER := [
	["fire", "ates", "FIRE"],
	["ice", "buz", "ICE"],
	["electric", "elektrik", "ELECTRIC"],
	["poison", "zehir", "POISON"],
	["water", "su", "WATER"],
	["stone", "tas", "STONE"],
	["light", "isik", "LIGHT"],
	["blood", "kan", "BLOOD"],
	["meteor", "meteor", "METEOR"],
	["volcano", "volkan", "VOLCANO"],
	["golem", "golem", "GOLEM"],
	["hive", "kovan", "HIVE"],
	["mana", "mana", "MANA"],
	["wind", "wind", "WIND"],
]
const GLB := preload("res://scripts/glb.gd")
const OUT := 256
const SS := OUT * 3 # 768x768 supersampled render

var vp: SubViewport
var cam: Camera3D
var holder: Node3D
var render_rows: Array = RUNES_ORDER.duplicate()
var only_family := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var project_root := ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/")
	var out_dir := ProjectSettings.globalize_path("res://assets/ui")
	var i := 0
	while i < args.size():
		if args[i] == "--only":
			i += 1
			if i >= args.size():
				push_error("--only requires a rune family")
				quit(1)
				return
			only_family = args[i]
		elif args[i].begins_with("--"):
			push_error("unknown rune renderer option: " + args[i])
			quit(1)
			return
		else:
			var requested: String = args[i]
			out_dir = ProjectSettings.globalize_path(requested) if requested.begins_with("res://") or requested.begins_with("user://") else (requested if requested.is_absolute_path() else project_root.path_join(requested))
		i += 1
	if only_family != "":
		render_rows = RUNES_ORDER.filter(func(row): return row[0] == only_family)
		if render_rows.is_empty():
			push_error("unknown rune family: " + only_family)
			quit(1)
			return
	out_dir = out_dir.simplify_path()
	if out_dir != project_root and not out_dir.begins_with(project_root + "/"):
		push_error("rune renderer output must stay inside the project")
		quit(1)
		return
	# Headless's dummy renderer cannot prove transparent raster assets or their appearance.
	if DisplayServer.get_name() == "headless":
		push_error("rune icons require a real GPU renderer; headless output is not accepted")
		quit(1)
		return
	for row in render_rows:
		for grade in range(1, 6):
			var model_path := "res://assets/runes/%s_g%d.glb" % [row[1], grade]
			if not FileAccess.file_exists(model_path):
				push_error("missing rune model: " + model_path)
				quit(1)
				return
	_setup()
	_run.call_deferred(out_dir)


func _setup() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(SS, SS)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#949CB4")
	env.ambient_light_energy = 0.64
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	# Warm upper-left key light matching the game's isometric sun feel
	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF3DE")
	key.light_energy = 1.24
	key.rotation_degrees = Vector3(-48, -34, 0)
	vp.add_child(key)

	# Cool fill from the right so shaded voxel facets retain rich hue separation
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#A0C4FF")
	fill.light_energy = 0.44
	fill.rotation_degrees = Vector3(-16, 112, 0)
	vp.add_child(fill)

	# Controlled rim light from behind to separate dark stones/volcano from dark UI wells
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#EAF6FF")
	rim.light_energy = 0.96
	rim.rotation_degrees = Vector3(-22, 162, 0)
	vp.add_child(rim)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)

	holder = Node3D.new()
	vp.add_child(holder)


func _aabb(n: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf * (n as Node3D).transform if n is Node3D else xf
	if n is MeshInstance3D and n.mesh != null:
		var b: AABB = t * n.mesh.get_aabb()
		acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c in n.get_children():
		_aabb(c, t, acc)


func _load(rel: String) -> Node3D:
	if not FileAccess.file_exists("res://assets/" + rel):
		return null
	return GLB.instance(rel)


func _run(out_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var sheet := Image.create(OUT * 5, OUT * render_rows.size(), false, Image.FORMAT_RGBA8)
	var rendered := 0
	for row in render_rows.size():
		var rid: String = render_rows[row][0]
		var model_prefix: String = render_rows[row][1]
		for g in range(1, 6):
			for c in holder.get_children():
				holder.remove_child(c)
				c.queue_free()
			var m := _load("runes/%s_g%d.glb" % [model_prefix, g])
			if m == null:
				push_error("missing rune model %s g%d" % [rid, g])
				continue
			holder.add_child(m)
			var acc := [null]
			_aabb(m, Transform3D.IDENTITY, acc)
			var box: AABB = acc[0]
			var ctr := box.get_center()
			# Consistent orthographic 3/4 framing: tight enough for 40px slots, generous enough for subtle rim & outline
			var radius := box.size.length() * 0.5
			cam.size = radius * 2.0 * 1.14
			var dir := Vector3(1.0, 0.80, 1.0).normalized()
			cam.position = ctr + dir * (radius * 4.0 + 2.0)
			cam.look_at(ctr, Vector3.UP)
			cam.near = 0.05
			cam.far = radius * 10.0 + 10.0
			for _i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var icon := _post(img)
			var out_path := "%s/rune_%s_g%d.png" % [out_dir, rid, g]
			if icon.save_png(out_path) != OK:
				push_error("failed saving rune icon: " + out_path)
				continue
			sheet.blit_rect(icon, Rect2i(0, 0, OUT, OUT), Vector2i((g - 1) * OUT, row * OUT))
			rendered += 1
	var raw_sheet_path := out_dir.path_join("../rune_renders_sheet.png") if out_dir.ends_with("assets/ui") else out_dir.path_join("rune_renders_sheet.png")
	if only_family != "":
		raw_sheet_path = out_dir.path_join("rune_%s_renders_sheet.png" % only_family)
	if sheet.save_png(raw_sheet_path) != OK:
		push_error("failed saving rune sheet: " + raw_sheet_path)
		quit(1)
		return
	var expected := render_rows.size() * 5
	print("RUNE_ICONS_%s rendered=%d/%d out_dir=%s sheet=%s" % ["OK" if rendered == expected else "FAILED", rendered, expected, out_dir, raw_sheet_path])
	quit(0 if rendered == expected else 1)


## Subtle, speckle-free post-process at 3x resolution before Lanczos downscale to 256px:
## 1) Continuous circular alpha dilation for a crisp anti-aliased carved outline (~1.8px at 256px)
## 2) Gentle contrast lift on voxel faces (preserves original palette & minimal voxel identity)
## 3) Restrained bright-core radiance (no heavy bloom or neon wash)
func _post(src: Image) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var bytes := src.get_data()

	# Precompute alpha array (0..1) and bright-pass image for subtle core glow
	var alpha := PackedFloat32Array()
	alpha.resize(w * h)
	var bright := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bbytes := PackedByteArray()
	bbytes.resize(w * h * 4)
	for i in w * h:
		var bi := i * 4
		var r := float(bytes[bi]) / 255.0
		var g := float(bytes[bi + 1]) / 255.0
		var b := float(bytes[bi + 2]) / 255.0
		var a := float(bytes[bi + 3]) / 255.0
		alpha[i] = a
		var lum := r * 0.299 + g * 0.587 + b * 0.114
		var k := clampf((lum - 0.68) * 2.4, 0.0, 1.0) * a
		bbytes[bi] = bytes[bi]
		bbytes[bi + 1] = bytes[bi + 1]
		bbytes[bi + 2] = bytes[bi + 2]
		bbytes[bi + 3] = int(roundf(k * 255.0))
	bright.set_data(w, h, false, Image.FORMAT_RGBA8, bbytes)
	var blur: Image = bright.duplicate()
	blur.resize(w / 14, h / 14, Image.INTERPOLATE_BILINEAR)
	blur.resize(w, h, Image.INTERPOLATE_CUBIC)
	var gl_bytes := blur.get_data()

	# Continuous separable circular outline dilation (radius = 6 px at 768 -> ~2.0 px crisp carved edge at 256)
	# First horizontal max-alpha pass with smooth falloff, then vertical circular pass -> zero polka-dot holes!
	var rad := 6
	var h_dil := PackedFloat32Array()
	h_dil.resize(w * h)
	for y in h:
		var row_off := y * w
		for x in w:
			var best := 0.0
			var x0 := maxi(0, x - rad)
			var x1 := mini(w - 1, x + rad)
			for xx in range(x0, x1 + 1):
				var a := alpha[row_off + xx]
				if a > best:
					best = a
					if best >= 0.99:
						break
			h_dil[row_off + x] = best

	# Exact continuous Euclidean outline coverage only on boundary pixels where h_dil > 0.02
	var r_inner := 4.2
	var r_outer := 6.0
	var out_bytes := PackedByteArray()
	out_bytes.resize(w * h * 4)
	for y in h:
		var row_off := y * w
		for x in w:
			var idx := row_off + x
			var bi := idx * 4
			var ca := alpha[idx]
			var out_a := 0.0
			if ca < 0.99 and h_dil[idx] > 0.02:
				var min_d2 := 9999.0
				var y0 := maxi(0, y - rad)
				var y1 := mini(h - 1, y + rad)
				var x0 := maxi(0, x - rad)
				var x1 := mini(w - 1, x + rad)
				for yy in range(y0, y1 + 1):
					var dy := float(yy - y)
					var dy2 := dy * dy
					var ro := yy * w
					for xx in range(x0, x1 + 1):
						if alpha[ro + xx] > 0.35:
							var dx := float(xx - x)
							var d2 := dx * dx + dy2
							if d2 < min_d2:
								min_d2 = d2
				if min_d2 <= r_outer * r_outer:
					var d := sqrt(min_d2)
					out_a = clampf((r_outer - d) / maxf(0.001, r_outer - r_inner), 0.0, 1.0) * 0.90

			var cr := float(bytes[bi]) / 255.0
			var cg := float(bytes[bi + 1]) / 255.0
			var cb := float(bytes[bi + 2]) / 255.0
			# Subtle contrast punch (+6%) preserving authentic voxel palette
			cr = clampf((cr - 0.5) * 1.06 + 0.5, 0.0, 1.0)
			cg = clampf((cg - 0.5) * 1.06 + 0.5, 0.0, 1.0)
			cb = clampf((cb - 0.5) * 1.06 + 0.5, 0.0, 1.0)

			# Composite dark carved outline (#10111A) under the anti-aliased voxel render
			var br := 0.063
			var bg := 0.067
			var bb := 0.102
			var ba := out_a
			if ca > 0.0:
				var inv := 1.0 - ca
				var fin_a := ca + ba * inv
				if fin_a > 0.0001:
					br = (cr * ca + br * ba * inv) / fin_a
					bg = (cg * ca + bg * ba * inv) / fin_a
					bb = (cb * ca + bb * ba * inv) / fin_a
				ba = fin_a

			# Subtle bright-voxel glow (restrained 0.36 strength)
			var ga := (float(gl_bytes[bi + 3]) / 255.0) * 0.36
			if ga > 0.004:
				var gr := float(gl_bytes[bi]) / 255.0
				var gg := float(gl_bytes[bi + 1]) / 255.0
				var gb := float(gl_bytes[bi + 2]) / 255.0
				br = minf(1.0, br + gr * ga)
				bg = minf(1.0, bg + gg * ga)
				bb = minf(1.0, bb + gb * ga)
				ba = maxf(ba, ga * 0.72)

			out_bytes[bi] = int(roundf(clampf(br, 0.0, 1.0) * 255.0))
			out_bytes[bi + 1] = int(roundf(clampf(bg, 0.0, 1.0) * 255.0))
			out_bytes[bi + 2] = int(roundf(clampf(bb, 0.0, 1.0) * 255.0))
			out_bytes[bi + 3] = int(roundf(clampf(ba, 0.0, 1.0) * 255.0))

	var out := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out_bytes)
	out.resize(OUT, OUT, Image.INTERPOLATE_LANCZOS)
	return out
