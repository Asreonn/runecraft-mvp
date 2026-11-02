extends SceneTree
## GPU demo: gamescope --backend headless -w 1280 -h 720 -- godot --path .
## --resolution 1280x720 --script res://tools/fog_demo.gd -- --out res://tests/artifacts/fog_demo
## Add --bench to also measure an entirely unexplored 80x80 area.
## --verify-only runs the batching/reveal checks with --headless, then exits.

const Visibility := preload("res://scripts/world/visibility.gd")
const FogView := preload("res://scripts/world/fog_view.gd")

var _world: Node3D
var _camera: Camera3D
var _fog: Node3D
var _vis: RefCounted
var _out: String = "res://tests/artifacts/fog_demo"
var _target: Vector3 = Vector3(29.0, 0.5, -24.0)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			_out = args[i + 1]
	_out = ProjectSettings.globalize_path(_out)
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("Cannot create capture directory: " + _out)
		quit(1)
		return
	_build_world()
	if args.has("--verify-only"):
		_verify()
		_world.free()
		quit(0)
		return
	if args.has("--bench"):
		_benchmark()
	_vis = Visibility.new()
	_vis.setup(Rect2i(-4, -4, 48, 48))
	_vis.reveal_disk(Vector2(12, 12), 6.0)
	_fog = FogView.new()
	_world.add_child(_fog)
	var started: int = Time.get_ticks_usec()
	_fog.setup(_vis, _level_of)
	# Each call still rebuilds at most four chunks; include all calls in timing.
	for _i: int in ceili(_vis.chunks().size() / 4.0):
		_fog.process_fog(0.0)
	var elapsed: float = (Time.get_ticks_usec() - started) / 1000.0
	print("FOG_DEMO instances=%d build_ms=%.2f" % [_fog.instance_count, elapsed])
	assert(_fog.covers(Vector2i(-4, -4)))
	assert(not _fog.covers(Vector2i(12, 12)))
	_aim(45.0, 45.0)
	await _capture("fog_45.png")
	if args.has("--anim"):
		_camera.size = 16.0
		_target = Vector3(18.0, 0.5, -24.0)
		_aim(45.0, 45.0)
		for i: int in 24:
			await _advance(0.12)
			await _capture("anim_%02d.png" % i)
		_camera.size = 31.0
		_target = Vector3(29.0, 0.5, -24.0)
		_aim(45.0, 45.0)
	_aim(30.0, 45.0)
	await _capture("fog_30.png")
	_aim(45.0, 135.0)
	await _capture("fog_rot.png")
	_aim(45.0, 45.0)
	var cells: Array[Vector2i] = _vis.reveal_disk(Vector2(19, 12), 4.0)
	_fog.reveal(cells)
	for c: Vector2i in cells:
		assert(_fog.covers(c), "Revealed cells must retain their dissolving cubes")
	await _advance(0.15)
	await _capture("reveal_0.png")
	await _advance(0.25)
	await _capture("reveal_1.png")
	await _advance(0.8)
	await _capture("reveal_2.png")
	for c: Vector2i in cells:
		assert(not _fog.covers(c), "Completed reveal must release coverage")
	print("FOG_DEMO saved six PNGs to " + _out)
	quit(0)


func _level_of(c: Vector2i) -> int:
	return 1 if Rect2i(13, 12, 3, 3).has_point(c) else 0


func _build_world() -> void:
	_world = Node3D.new()
	root.add_child(_world)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#202D30")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#C4D1DF")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = env
	_world.add_child(environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color("#FFF2DD")
	sun.light_energy = 0.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	_world.add_child(sun)
	_box(Vector3(39, -0.16, -39), Vector3(96, 0.32, 96), Color("#65834D"))
	_box(Vector3(28, 0.48, -26), Vector3(6, 0.96, 6), Color("#789354"))
	for c: Vector2i in [Vector2i(9, 10), Vector2i(10, 15), Vector2i(14, 9), Vector2i(16, 13), Vector2i(19, 12), Vector2i(20, 10), Vector2i(23, 15)]:
		var p: Vector3 = Vector3(c.x * 2, _level_of(c) * 0.96, -c.y * 2)
		_box(p + Vector3(0, 0.65, 0), Vector3(0.32, 1.3, 0.32), Color("#765138"))
		_box(p + Vector3(0, 1.65, 0), Vector3(1.3, 1.1, 1.3), Color("#386649"))
		_box(p + Vector3(0, 2.2, 0), Vector3(0.8, 0.4, 0.8), Color("#4E7C50"))
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 31.0
	_camera.near = 0.1
	_camera.far = 250.0
	_world.add_child(_camera)
	_camera.make_current()


func _box(p: Vector3, extent: Vector3, tint: Color) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = extent
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 1.0
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = mesh
	box.material_override = material
	box.position = p
	_world.add_child(box)


func _aim(pitch: float, yaw: float) -> void:
	var direction: Vector3 = Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch)))
	direction = direction.rotated(Vector3.UP, deg_to_rad(yaw))
	_camera.position = _target + direction * 100.0
	_camera.look_at(_target, Vector3.UP)


func _advance(seconds: float) -> void:
	var steps: int = ceili(seconds * 60.0)
	for _i: int in steps:
		_fog.process_fog(seconds / steps)
		await process_frame


func _capture(filename: String) -> void:
	# Freeze simulation time while the render thread catches up, so filenames
	# correspond to exact simulated times, even on a slow capture machine.
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	if picture.save_png(_out.path_join(filename)) != OK:
		push_error("Failed to save " + filename)
		quit(1)


func _benchmark() -> void:
	var vis: RefCounted = Visibility.new()
	vis.setup(Rect2i(-4, -4, 80, 80))
	var fog: Node3D = FogView.new()
	_world.add_child(fog)
	var started: int = Time.get_ticks_usec()
	fog.setup(vis, func(_c: Vector2i) -> int: return 0)
	for _i: int in ceili(vis.chunks().size() / 4.0):
		fog.process_fog(0.0)
	var elapsed: float = (Time.get_ticks_usec() - started) / 1000.0
	print("FOG_BENCH area=80x80 instances=%d build_ms=%.2f" % [fog.instance_count, elapsed])
	assert(fog.instance_count <= 30000)
	_world.remove_child(fog)
	fog.free()


func _verify() -> void:
	var vis: RefCounted = Visibility.new()
	vis.setup(Rect2i(-4, -4, 48, 48))
	var fog: Node3D = FogView.new()
	_world.add_child(fog)
	fog.setup(vis, _level_of)
	assert(fog.instance_count == 0)
	fog.process_fog(0.0)
	var built: int = 0
	for child: MultiMeshInstance3D in fog.get_children():
		if child.name.begins_with("Fog_") and child.multimesh.instance_count > 0:
			built += 1
	assert(built == 4, "Only four chunks may build per call")
	for _i: int in 8:
		fog.process_fog(0.0)
	assert(fog.covers(Vector2i(-4, -4)), "Negative apron coordinates are covered")
	assert(not fog.covers(Vector2i(-5, -4)), "Out-of-map cells have no geometry")
	var edge: MultiMeshInstance3D = fog.get_node("Fog_1_0")
	var far: MultiMeshInstance3D = fog.get_node("Fog_2_2")
	var edge_before: int = hash(edge.multimesh.buffer)
	var far_before: int = hash(far.multimesh.buffer)
	var first: Array[Vector2i] = [Vector2i(15, 8)]
	vis.explore(first[0])
	fog.reveal(first)
	var transferred: int = fog.instance_count
	fog.reveal(first)
	assert(fog.instance_count == transferred, "Duplicate reveal must not duplicate cubes")
	for _i: int in 3:
		fog.process_fog(0.0)          # nine neighbour chunks at four rebuilds per frame
	assert(hash(edge.multimesh.buffer) != edge_before, "Frontier invalidation crosses chunk boundaries")
	assert(hash(far.multimesh.buffer) == far_before, "Clean chunks stay unchanged")
	assert(fog.covers(first[0]), "Transferred cubes still cover their cell")
	fog.process_fog(0.5)
	var second: Array[Vector2i] = [Vector2i(16, 8)]
	vis.explore(second[0])
	fog.reveal(second)
	fog.process_fog(0.4)
	assert(not fog.covers(first[0]), "Older reveal expires independently")
	assert(fog.covers(second[0]), "Overlapping newer reveal keeps its start time")
	fog.process_fog(0.6)
	assert(not fog.covers(second[0]))
	# More than four dirty chunks: transferred geometry must cover the queue.
	var many: Array[Vector2i] = []
	for k: Vector2i in vis.chunks():
		var c: Vector2i = vis.chunk_rect(k).position
		if vis.explore(c):
			many.append(c)
	fog.reveal(many)
	fog.process_fog(0.15)
	for c: Vector2i in many:
		assert(fog.covers(c), "Queued chunks cannot interrupt a dissolve")
	for _i: int in 8:
		fog.process_fog(0.15)
	for c: Vector2i in many:
		assert(not fog.covers(c))
	var settled: int = fog.instance_count
	fog.process_fog(0.0)
	assert(fog.instance_count == settled, "Idle processing leaves batches unchanged")
	# Reusing the renderer must not retain the previous world's coverage.
	vis.setup(Rect2i(0, 0, 1, 1))
	fog.setup(vis, _level_of)
	fog.process_fog(0.0)
	assert(fog.covers(Vector2i.ZERO) and not fog.covers(Vector2i(15, 8)))
	_world.remove_child(fog)
	fog.free()
	print("FOG_VERIFY passed: rebuild budget, negative cells, frontier invalidation, independent reveals, queue transfer, reuse")
