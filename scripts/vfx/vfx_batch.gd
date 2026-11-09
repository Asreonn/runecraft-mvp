extends MultiMeshInstance3D
## One draw call for thousands of short-lived VFX quads: a MultiMesh ring buffer whose instances are written ONCE
## at birth (position, velocity, acceleration, life, size, shape, colour) and animated entirely on the GPU by
## shaders/vfx/vfx_particle_*.gdshader or vfx_ground_*.gdshader from the shared `vfx_time` clock.
## The CPU never touches a live particle again, so per-frame cost is independent of how many are alive.
## When the ring is full the oldest particle is overwritten (graceful degradation, never a stall).

var capacity := 0
var head := 0
var emitted := 0
var mat: ShaderMaterial
var ground := false
var busy_until := -INF


func setup(shader: Shader, cap: int, is_ground: bool, noise: Texture2D) -> void:
	ground = is_ground
	capacity = cap
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	if is_ground:
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE
		mm.mesh = pm
	else:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mm.mesh = q
	mm.instance_count = cap
	# Dead until written: birth time -1e6, life ~0 -> the vertex shader collapses the quad.
	for i in cap:
		mm.set_instance_custom_data(i, Color(-1e6, 0.0, 0.0, 0.0))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.ZERO))
		mm.set_instance_color(i, Color(0, 0, 0, 0))
	multimesh = mm
	mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("vfx_noise", noise)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# The instances move in the vertex shader; never let the engine cull the batch by its mesh AABB.
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	extra_cull_margin = 16384.0


func set_time(t: float) -> void:
	mat.set_shader_parameter("vfx_time", t)


func alive(t: float) -> bool:
	return t < busy_until


## Free particle: world-space birth point, velocity, constant acceleration, drag, wobble, end-size ratio.
func emit(t0: float, pos: Vector3, vel: Vector3, acc: Vector3, drag: float, wobble: float, end_size: float,
		life: float, size: float, shape: int, seed: float, c: Color) -> void:
	var mm := multimesh
	mm.set_instance_transform(head, Transform3D(Basis(vel, acc, Vector3(drag, wobble, end_size)), pos))
	mm.set_instance_custom_data(head, Color(t0, life, size, float(shape) + clampf(seed, 0.0, 0.999)))
	mm.set_instance_color(head, c)
	head = (head + 1) % capacity
	emitted += 1
	busy_until = maxf(busy_until, t0 + life)


## Flat ground decal: centre, yaw, diameter; `param` (0..1) is shape-specific.
func decal(t0: float, pos: Vector3, yaw: float, diameter: float, life: float, shape: int, seed: float, c: Color, param := 0.0) -> void:
	var mm := multimesh
	mm.set_instance_transform(head, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(diameter, 1.0, diameter)), pos))
	mm.set_instance_custom_data(head, Color(t0, life, float(shape), clampf(seed, 0.0, 0.999) + 2.0 * floorf(clampf(param, 0.0, 1.0) * 63.0)))
	mm.set_instance_color(head, c)
	head = (head + 1) % capacity
	emitted += 1
	busy_until = maxf(busy_until, t0 + life)


## Kill every live instance (scene reset / quality change).
func clear_all() -> void:
	for i in capacity:
		multimesh.set_instance_custom_data(i, Color(-1e6, 0.0, 0.0, 0.0))
	busy_until = -INF
