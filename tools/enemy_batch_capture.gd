extends SceneTree
## Deterministic host A/B capture. Run rendered with --rendering-method gl_compatibility on the Intel iGPU.
## The same process captures both paths with one camera and one set of assets. PNGs stay in the project.
const Enemy := preload("res://scripts/enemy.gd")
const Vfx := preload("res://scripts/vfx.gd")
const GLB := preload("res://scripts/glb.gd")
const Planar := preload("res://scripts/planar_shadow_node.gd")
const OUT := "res://tests/artifacts/enemy_batch_gpu"
const DT := 1.0 / 60.0
const CASES := ["walk", "hit", "frozen", "death"]
const ZOOMS := [24, 8]

var _camera: Camera3D
var _scene: Node3D
var _vfx: Vfx
var _actors: Array[Enemy] = []
var _before: Dictionary[String, Image] = {}
var _headless := false
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _stage() -> void:
	_scene = Node3D.new()
	root.add_child(_scene)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_scene.add_child(_camera)
	_camera.position = Vector3(12, 12 * sqrt(2.0), 12)
	_camera.look_at(Vector3.ZERO)
	_camera.current = true
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#22282c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.45
	sky.environment = env
	_scene.add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -22, 0)
	sun.light_energy = 0.58
	_scene.add_child(sun)
	Planar.material().set_shader_parameter("sun_dir", -sun.global_basis.z)
	Planar.material().set_shader_parameter("strength", 0.5)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(26, 26)
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("#5a6251")
	ground.material_override = grass
	_scene.add_child(ground)
	_vfx = Vfx.new()
	_scene.add_child(_vfx)
	_vfx.set_process(false)
	_vfx.kit = Vfx.Kit.new()
	_vfx.add_child(_vfx.kit)
	_vfx.kit.cosmetics = false
	_vfx.kit.noise = _vfx.kit._load_texture("res://assets/vfx/vfx_noise.png")


func _spawn_wave(batched: bool) -> void:
	_vfx.enemy_batch_enabled = batched
	var batch := _vfx.enemy_batch()
	var kinds := Enemy.DEFAULT_TYPES.keys()
	for i in kinds.size() * 4:
		var lane := float(i % kinds.size()) - 3.0
		var rank := float(i / kinds.size()) - 1.5
		var curve := Curve3D.new()
		var start := Vector3(rank * 1.12 - 1.6, 0, lane * 0.83)
		curve.add_point(start)
		curve.add_point(start + Vector3(5.0, 0, 0))
		var e := Enemy.new()
		_scene.add_child(e)
		e.setup(i + 1, kinds[i % kinds.size()], 100.0, curve, {}, 1, 1, batch)
		_actors.append(e)
	for frame in 60:
		for e in _actors:
			e.s += e.base_speed * DT
			e.refresh_visual(float(frame) * DT, DT)


func _condition(name: String) -> void:
	var e := _actors[10]
	match name:
		"hit":
			e.hp *= 0.62
			e.flash = 0.12
			e.refresh_visual(1.0, DT)
		"frozen":
			e.frozen_until = 3.0
			e.refresh_visual(1.0, DT)
			_vfx.freeze(e, 2.0)
		"death":
			e.play_death()
			var tween: Tween = get_processed_tweens().back()
			tween.pause()
			tween.custom_step(0.10)


func _capture(path: String, batched: bool) -> void:
	await process_frame
	if _headless:
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var variant := "batch" if batched else "node"
	if img.save_png("%s/%s_%s.png" % [OUT, path, variant]) != OK:
		push_error("Cannot save capture: " + path)
		_failed = true
		return
	if not batched:
		_before[path] = img
		return
	var ref: Image = _before.get(path)
	var after := img.get_data()
	if ref == null or img.get_size() != ref.get_size() or after.is_empty():
		push_error("Capture dimensions differ: " + path)
		_failed = true
		return
	var before := ref.get_data()
	var sum := 0.0
	for i in after.size():
		sum += absi(int(before[i]) - int(after[i]))
	var delta := sum / float(after.size())
	print("ENEMY_BATCH_PIXEL %s %.6f/255" % [path, delta])
	_failed = _failed or delta >= 1.0
	_before.erase(path)


func _run() -> void:
	_headless = DisplayServer.get_name() == "headless"
	if not _headless:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name: String in CASES:
		for batched: bool in [false, true]:
			_stage()
			_spawn_wave(batched)
			_condition(name)
			for zoom: int in ZOOMS:
				_camera.size = float(zoom)
				await _capture("%s_%d" % [name, zoom], batched)
			_actors.clear()
			_scene.free()
			await process_frame
	print("ENEMY_BATCH_CAPTURE cases=%d zooms=%d rendered=%s renderer=%s" %
		[CASES.size(), ZOOMS.size(), not _headless, RenderingServer.get_current_rendering_method()])
	GLB.clear_cache()
	quit(1 if _failed else 0)
