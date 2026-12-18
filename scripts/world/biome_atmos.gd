extends Node3D
## Biome atmosphere (asrin 2026-12-18: "ışık post processing efektler ... water shaderları, lav shaderları, kar yağma,
## çölde rüzgar vs gibi efektler"). Display only; gameplay never reads it. Everything comes from the `atmos` block of
## each biome in data/biomes_v3.json:
##   - light: sun colour/energy, ambient colour/energy, glow, a shadowless fill light, the screen grade
##     (shaders/runecraft_post.gdshader tones, mist, vignette);
##   - wind: direction, strength and gusts for swaying trees/plants (global `rc_wind`, shaders/decor_wind.gdshaderinc);
##   - clouds: drifting cloud shadows on ground and props (global `rc_cloud`, shaders/ground_tiles.gdshader);
##   - weather: GPU particle layers (shaders/weather_particles.gdshader + weather_draw.gdshader): snow, desert dust and
##     wind streaks, pollen, ash and lava embers. Fill layers wrap around a box that follows the view, so panning and
##     zooming never show an empty patch.
## Graphics presets (scripts/graphics.gd) scale the weather (`weather`: low 0, medium 0.5, high/ultra 1) and turn the
## shader detail off on low (`fx`). Reduced motion halves the weather. Water/lava colours, crust and lava light live in
## the biome's `shader` block (terrain_view._apply_biome_shader).
## Created by game.gd after _setup_env for every map, freed with the other world nodes.

const Graphics := preload("res://scripts/graphics.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const PARTICLES := preload("res://shaders/weather_particles.gdshader")
const DRAW := preload("res://shaders/weather_draw.gdshader")
const REF_SIZE := 24.0          # camera size the layer sizes/amounts are tuned at (the game's start zoom)

var g
var biome_id := ""
var atmos: Dictionary = {}
var layers: Array[GPUParticles3D] = []
var _specs: Array[Dictionary] = []
var _fill_light: DirectionalLight3D
var _last_box := {}
var _built_amount := -1.0
var _wind_resolved := false
var _view_yaw := 0.0


func setup(game, biome: String) -> void:
	g = game
	name = "BiomeAtmos"
	# Classic (pre-v3) maps have no biome: they keep the plain light and get no weather.
	biome_id = RunV3.normalize_biome(biome) if biome != "" and RunV3.has_biome(biome) else ""
	atmos = RunV3.biome_def(biome_id).get("atmos", {}) if biome_id != "" else {}
	_apply_light()
	_apply_globals()
	rebuild_weather()


## Re-reads the graphics preset (settings menu): weather amount and shader detail.
func refresh_quality() -> void:
	if not is_equal_approx(weather_amount(), _built_amount):
		rebuild_weather()


static func reset_globals() -> void:
	RenderingServer.global_shader_parameter_set("rc_wind", Vector4(1.0, 0.0, 1.0, 0.0))
	RenderingServer.global_shader_parameter_set("rc_cloud", Vector4.ZERO)


func _exit_tree() -> void:
	reset_globals()


# ------------------------------------------------------------------ light and grade

static func _col(v, fallback: Color) -> Color:
	if v is String:
		return Color(v)
	if v is Array and v.size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]), float(v[3]) if v.size() > 3 else 1.0)
	return fallback


static func _v3(v, fallback: Vector3) -> Vector3:
	if v is Array and v.size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return fallback


func _apply_light() -> void:
	if g == null:
		return
	var sun: DirectionalLight3D = g.sun
	if sun != null:
		sun.light_color = _col(atmos.get("sun_color"), sun.light_color)
		sun.light_energy *= float(atmos.get("sun_energy", 1.0))
	var env: Environment = g.world_env
	if env != null:
		env.ambient_light_color = _col(atmos.get("ambient_color"), env.ambient_light_color)
		env.ambient_light_energy *= float(atmos.get("ambient_energy", 1.0))
		env.glow_intensity *= float(atmos.get("glow", 1.0))
		env.adjustment_saturation = float(atmos.get("saturation", env.adjustment_saturation))
		env.adjustment_contrast = float(atmos.get("contrast", env.adjustment_contrast))
		env.background_color = _col(atmos.get("background"), env.background_color)
	var fill: Dictionary = atmos.get("fill", {})
	if not fill.is_empty():
		# a second, shadowless light from the opposite side: lava's warm bounce, glacier's cold sky
		_fill_light = DirectionalLight3D.new()
		_fill_light.name = "AtmosFill"
		_fill_light.shadow_enabled = false
		_fill_light.light_color = _col(fill.get("color"), Color.WHITE)
		_fill_light.light_energy = float(fill.get("energy", 0.15))
		_fill_light.light_specular = 0.0
		_fill_light.rotation_degrees = _v3(fill.get("rotation"), Vector3(-35.0, 140.0, 0.0))
		add_child(_fill_light)
	var post: Dictionary = atmos.get("post", {})
	var pm: ShaderMaterial = g.post_mat
	if pm != null:
		for key in ["shadow_tone", "highlight_tone", "horizon_tint", "vignette_tint"]:
			if post.has(key):
				pm.set_shader_parameter(key, _v3(post[key], Vector3.ONE))
		for key in ["horizon_mist", "vignette_strength", "contrast", "vibrance"]:
			if post.has(key):
				pm.set_shader_parameter(key, float(post[key]))


## `wind.dir` is given in screen terms of the map's opening view ([1, 0] blows to the right of the screen, [0, 1]
## towards the viewer), so a desert gale crosses the screen on every map whatever corner the camera starts at. It is
## turned into a world direction once the camera has its opening corner and then stays fixed in the world (trees,
## shadows and particles agree; turning the view with Q/E turns the wind with the world).
func _wind_dir() -> Vector2:
	var w: Dictionary = atmos.get("wind", {})
	var d: Array = w.get("dir", [1.0, 0.0])
	var v := Vector2(float(d[0]), float(d[1]))
	v = v.normalized() if v.length() > 0.001 else Vector2.RIGHT
	if not _wind_resolved:
		return v
	var right := Vector2(cos(_view_yaw), -sin(_view_yaw))
	var up := Vector2(-sin(_view_yaw), -cos(_view_yaw))      # ground direction that points up the screen
	return (right * v.x - up * v.y).normalized()


## Called every frame until the camera rig exists: fixes the world wind from the opening view and re-applies it.
func _resolve_wind() -> void:
	if _wind_resolved or g == null or g.get("cam_rig") == null:
		return
	var rig = g.cam_rig
	_view_yaw = float(rig._yaw_of(rig.yaw_index)) if rig.has_method("_yaw_of") else 0.0
	_wind_resolved = true
	_apply_globals()
	var wind := _wind_dir()
	for i in layers.size():
		var pm: ShaderMaterial = layers[i].process_material
		var spec: Dictionary = _specs[i]
		pm.set_shader_parameter("velocity", _v3(spec.get("velocity"), Vector3(0.0, -1.0, 0.0))
			+ Vector3(wind.x, 0.0, wind.y) * float(spec.get("wind_speed", 0.0)))


func _apply_globals() -> void:
	var w: Dictionary = atmos.get("wind", {})
	var d := _wind_dir()
	RenderingServer.global_shader_parameter_set("rc_wind", Vector4(d.x, d.y, float(w.get("strength", 1.0)), float(w.get("gust", 0.0))))
	var c: Dictionary = atmos.get("clouds", {})
	RenderingServer.global_shader_parameter_set("rc_cloud", Vector4(float(c.get("strength", 0.0)), float(c.get("speed", 0.6)),
		float(c.get("scale", 0.05)), 0.0))


# ------------------------------------------------------------------ weather particles

func weather_amount() -> float:
	var amount: float = Graphics.weather_amount
	if g != null and bool(g.settings.get("reduced_motion", false)):
		amount *= 0.5
	return amount


func rebuild_weather() -> void:
	for p in layers:
		if is_instance_valid(p):
			remove_child(p)
			p.free()
	layers.clear()
	_specs.clear()
	_last_box.clear()
	var amount := weather_amount()
	_built_amount = amount
	if amount <= 0.0:
		return
	for spec: Dictionary in atmos.get("weather", []):
		var p := _make_layer(spec, amount)
		if p != null:
			layers.append(p)
			_specs.append(spec)
	_update_boxes(true)


func _lava_points() -> PackedVector3Array:
	var pts := PackedVector3Array()
	if g == null or g.map == null:
		return pts
	for c in g.map.get("river", []):
		if c is Vector2i:
			pts.append(Vector3(c.x * 2.0, -0.1, -c.y * 2.0))
	return pts


func _points_texture(pts: PackedVector3Array) -> ImageTexture:
	var w := 64
	var h := maxi(1, int(ceil(float(pts.size()) / w)))
	var img := Image.create(w, h, false, Image.FORMAT_RGBAF)
	for i in pts.size():
		img.set_pixel(i % w, i / w, Color(pts[i].x, pts[i].y, pts[i].z, 1.0))
	return ImageTexture.create_from_image(img)


func _mesh(kind: String) -> Mesh:
	match kind:
		"square":
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			return q
		"streak":
			var s := BoxMesh.new()
			s.size = Vector3(0.05, 1.0, 0.05)
			return s
		_:
			var b := BoxMesh.new()
			b.size = Vector3.ONE
			return b


func _make_layer(spec: Dictionary, amount_mul: float) -> GPUParticles3D:
	var mode := 1 if str(spec.get("mode", "fill")) == "points" else 0
	var pm := ShaderMaterial.new()
	pm.shader = PARTICLES
	pm.set_shader_parameter("mode", mode)
	var n := int(round(float(spec.get("amount", 200)) * amount_mul))
	if mode == 1:
		var pts := _lava_points() if str(spec.get("source", "lava")) == "lava" else PackedVector3Array()
		if pts.is_empty():
			return null
		pm.set_shader_parameter("points", _points_texture(pts))
		pm.set_shader_parameter("point_count", pts.size())
		pm.set_shader_parameter("point_spread", Vector2(float(spec.get("spread", 0.45)), float(spec.get("rise_from", 0.25))))
		n = int(round(n * clampf(pts.size() / 60.0, 0.4, 2.0)))    # per lava length
	if n <= 0:
		return null
	var wind := _wind_dir()
	var vel := _v3(spec.get("velocity"), Vector3(0.0, -1.0, 0.0)) + Vector3(wind.x, 0.0, wind.y) * float(spec.get("wind_speed", 0.0))
	pm.set_shader_parameter("velocity", vel)
	pm.set_shader_parameter("vel_jitter", float(spec.get("jitter", 0.25)))
	pm.set_shader_parameter("sway", float(spec.get("sway", 0.2)))
	pm.set_shader_parameter("sway_freq", float(spec.get("sway_freq", 0.5)))
	pm.set_shader_parameter("gust", float(spec.get("gust", 0.0)))
	var sz: Array = spec.get("size", [0.06, 0.1])
	pm.set_shader_parameter("size_range", Vector2(float(sz[0]), float(sz[1])))
	pm.set_shader_parameter("spin", float(spec.get("spin", 1.0)))
	pm.set_shader_parameter("align_velocity", str(spec.get("mesh", "cube")) == "streak")
	var cols: Array = spec.get("colors", ["#FFFFFF"])
	var alpha := float(spec.get("alpha", 1.0))
	var ca := _col(cols[0], Color.WHITE)
	var cb := _col(cols[1] if cols.size() > 1 else cols[0], ca)
	ca.a = alpha
	cb.a = alpha
	pm.set_shader_parameter("color_a", ca)
	pm.set_shader_parameter("color_b", cb)
	var ce := _col(spec.get("color_end"), cb)
	ce.a = alpha
	pm.set_shader_parameter("color_end", ce)
	pm.set_shader_parameter("fade", float(spec.get("fade", 0.15)))
	pm.set_shader_parameter("flicker", float(spec.get("flicker", 0.0)))
	var dm := ShaderMaterial.new()
	dm.shader = DRAW
	dm.set_shader_parameter("billboard", str(spec.get("mesh", "cube")) == "square")
	dm.set_shader_parameter("energy", float(spec.get("energy", 1.0)))
	dm.set_shader_parameter("shade", float(spec.get("shade", 0.0)))
	if g != null and g.sun != null:
		dm.set_shader_parameter("sun_dir", -g.sun.global_transform.basis.z if g.sun.is_inside_tree() else -g.sun.transform.basis.z)
	var mesh := _mesh(str(spec.get("mesh", "cube")))
	mesh.surface_set_material(0, dm)
	var p := GPUParticles3D.new()
	p.name = "Weather_" + str(spec.get("id", "layer"))
	p.amount = n
	p.lifetime = float(spec.get("lifetime", 6.0))
	p.preprocess = p.lifetime if mode == 0 else p.lifetime * 0.5
	p.explosiveness = 0.0
	p.randomness = 0.0
	p.local_coords = false
	p.fixed_fps = 0
	p.interpolate = false
	p.process_material = pm
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-400.0, -50.0, -400.0), Vector3(800.0, 100.0, 800.0))
	p.set_meta("height", float(spec.get("height", 8.0)))
	p.set_meta("floor", float(spec.get("floor", -0.2)))
	p.set_meta("size_exp", float(spec.get("zoom_size", 0.5)))
	add_child(p)
	return p


func _process(_dt: float) -> void:
	if not _wind_resolved:
		_resolve_wind()
	_update_boxes(false)


## Moves every fill layer's wrap box over what the camera sees (with its height lifted back along the view, since a
## particle `h` above the ground shows `h` further along the view's ground-forward axis at the 45° pitch).
func _update_boxes(force: bool) -> void:
	if layers.is_empty() or g == null or not is_instance_valid(g.cam) or not g.cam.is_inside_tree():
		return
	var cam: Camera3D = g.cam
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var focus = g.cam_rig.screen_to_ground(vp * 0.5) if g.cam_rig != null else null
	if focus == null:
		focus = Vector3(cam.global_position.x, 0.0, cam.global_position.z)
	var b := cam.global_transform.basis
	var right := Vector2(b.x.x, b.x.z).normalized()
	var fwd := Vector2(-b.z.x, -b.z.z).normalized()
	var size: float = cam.size
	var aspect := vp.x / maxf(vp.y, 1.0)
	var key := [snappedf(focus.x, 0.05), snappedf(focus.z, 0.05), snappedf(size, 0.05), snappedf(right.x, 0.001), snappedf(right.y, 0.001)]
	if not force and _last_box.get("k") == key:
		return
	_last_box["k"] = key
	for i in layers.size():
		var p: GPUParticles3D = layers[i]
		var pm: ShaderMaterial = p.process_material
		var h: float = p.get_meta("height")
		var fl: float = p.get_meta("floor")
		var centre_xz := Vector2(focus.x, focus.z) - fwd * (h * 0.5)
		pm.set_shader_parameter("box_center", Vector3(centre_xz.x, fl + h * 0.5, centre_xz.y))
		pm.set_shader_parameter("box_half", Vector3(size * aspect * 0.5 * 1.08, h * 0.5, size * 0.7072 * 1.08 + h * 0.5))
		pm.set_shader_parameter("box_right", right)
		pm.set_shader_parameter("box_fwd", fwd)
		pm.set_shader_parameter("y_floor", fl)
		pm.set_shader_parameter("size_mul", pow(maxf(size, 1.0) / REF_SIZE, float(p.get_meta("size_exp"))))
