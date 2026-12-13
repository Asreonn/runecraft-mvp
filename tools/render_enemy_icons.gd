extends SceneTree
## Renders each roster entry (Duet variant A or boss phase 1) into a UI portrait: orthographic camera at the game's
## own angle (45° pitch, diagonal yaw), so the icon is the creature exactly as it walks the path. Same light rig
## and post (bloom, carved outline, Lanczos 256 px) as tools/render_rune_icons.gd.
## Run (needs a real renderer, e.g. under gamescope):
##   gamescope --backend headless -w 640 -h 640 -- godot --path . --script tools/render_enemy_icons.gd -- [out_dir]
## Writes <out_dir>/enemy_<kind>.png (default assets/ui) and production/exports/claude_units_v2/enemy_icons_sheet.png.

## 6 Dec: every enemy model in assets/units (new kinds, commanders) — not a fixed list
static func _kinds() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at("res://assets/units"):
		if f.begins_with("enemy_") and f.ends_with(".glb"):
			out.append(f.trim_prefix("enemy_").trim_suffix(".glb"))
	out.sort()
	return out
const GLB := preload("res://scripts/glb.gd")
const OUT := 256
const SS := OUT * 3              # render size (3x supersampled)
const PX := SS / 112.0           # post-effect sizes were tuned for the old 112 px output

var vp: SubViewport
var cam: Camera3D
var holder: Node3D


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://assets/ui")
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
	env.ambient_light_color = Color("#8C93A8")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var key := DirectionalLight3D.new()           # warm key, upper left front
	key.light_color = Color("#FFF1DC")
	key.light_energy = 0.85
	key.rotation_degrees = Vector3(-50, -35, 0)
	vp.add_child(key)
	var fill := DirectionalLight3D.new()          # cool fill from the right
	fill.light_color = Color("#9FC2FF")
	fill.light_energy = 0.35
	fill.rotation_degrees = Vector3(-15, 110, 0)
	vp.add_child(fill)
	var rim := DirectionalLight3D.new()           # rim from behind: bright edges like loot on a pedestal
	rim.light_color = Color("#E8F6FF")
	rim.light_energy = 0.7
	rim.rotation_degrees = Vector3(-20, 160, 0)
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


## Through the game's loader: the meshes are one surface with vertex colours (tools/optimize_meshes.gd).
func _load(rel: String) -> Node3D:
	if not FileAccess.file_exists("res://assets/" + rel):
		return null
	return GLB.instance(rel)


func _run(out_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var args := OS.get_cmdline_user_args()
	var KINDS := [args[1]] if args.size() > 1 else _kinds()
	var sheet := Image.create(OUT * KINDS.size(), OUT, false, Image.FORMAT_RGBA8)
	for i in KINDS.size():
		for c in holder.get_children():
			c.queue_free()
		var m := _load(preload("res://scripts/enemy_art.gd").resolve("units/enemy_%s.glb" % KINDS[i]))
		if m == null:
			push_error("missing enemy model %s" % KINDS[i])
			continue
		holder.add_child(m)
		var acc := [null]
		_aabb(m, Transform3D.IDENTITY, acc)
		var box: AABB = acc[0]
		var ctr := box.get_center()
		var radius := box.size.length() * 0.5
		cam.size = radius * 2.0 * (1.12 if KINDS[i] == "portal" else 1.04)
		# the game camera: 45° down, diagonal; the face (+X) and one flank toward the viewer
		var dir := Vector3(0.7071, 1.0, 0.7071).normalized()
		cam.position = ctr + dir * (radius * 4.0 + 2.0)
		cam.look_at(ctr, Vector3.UP)
		cam.near = 0.05
		cam.far = radius * 10.0 + 10.0
		for f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var icon := _post(img)
		icon.save_png("%s/enemy_%s.png" % [out_dir, KINDS[i]])
		sheet.blit_rect(icon, Rect2i(0, 0, OUT, OUT), Vector2i(i * OUT, 0))
	var sheet_path := ProjectSettings.globalize_path("res://tests/artifacts/enemy_icons_sheet.png" if args.size() <= 1 else "res://tests/artifacts/enemy_icon_single.png")
	DirAccess.make_dir_recursive_absolute(sheet_path.get_base_dir())
	sheet.save_png(sheet_path)
	print("ENEMY ICONS rendered %d kinds -> %s (sheet: %s)" % [KINDS.size(), out_dir, sheet_path])
	GLB.clear_cache()
	quit()


## Post: bloom (bright voxels bleed light), carved outline, downscale.
func _post(src: Image) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	# bloom: bright pass, blurred by a down/up resample, added on top (alpha follows the glow)
	var bright := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := src.get_pixel(x, y)
			var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var k := clampf((l - 0.86) * 2.6, 0.0, 1.0) * c.a
			bright.set_pixel(x, y, Color(c.r, c.g, c.b, k))
	var blur: Image = bright.duplicate()
	blur.resize(w / 12, h / 12, Image.INTERPOLATE_BILINEAR)          # relative to the size: unchanged look
	blur.resize(w, h, Image.INTERPOLATE_CUBIC)
	# outline: alpha dilated by ~2.5 output px, drawn in carved-dark under the model
	var r := roundi(8 * PX / 3.0)                 # ~2.5 px of the old 112 px icon
	var step := 3
	var mask := PackedByteArray()
	mask.resize(w * h)
	for y in h:
		for x in w:
			mask[y * w + x] = 1 if src.get_pixel(x, y).a > 0.3 else 0
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var hit := false
			if mask[y * w + x] == 0:
				for dy in range(-r, r + 1, step):
					var yy := y + dy
					if yy < 0 or yy >= h:
						continue
					for dx in range(-r, r + 1, step):
						var xx := x + dx
						if xx >= 0 and xx < w and dx * dx + dy * dy <= r * r and mask[yy * w + xx] == 1:
							hit = true
							break
					if hit:
						break
			var base := Color(0.063, 0.059, 0.078, 0.92) if hit else Color(0, 0, 0, 0)
			var c := src.get_pixel(x, y)
			if c.a > 0.0:
				base = Color(base.lerp(Color(c.r, c.g, c.b, 1.0), c.a), maxf(base.a, c.a))
			var gl := blur.get_pixel(x, y)
			var ga := gl.a * 0.85
			if ga > 0.003:
				base = Color(minf(base.r + gl.r * ga, 1.0), minf(base.g + gl.g * ga, 1.0), minf(base.b + gl.b * ga, 1.0), maxf(base.a, ga * 0.9))
			out.set_pixel(x, y, base)
	out.resize(OUT, OUT, Image.INTERPOLATE_LANCZOS)
	return out
