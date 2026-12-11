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
var uber := false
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
	visible = false


## Stateless GPU MultiMesh ring-buffer backed by shaders/vfx/uber_particle.gdshader (particle_mode=1):
## stretched embers / dissolve sparks in one draw call with zero per-frame CPU updates.
func setup_uber(shader: Shader, cap: int, main_mask: Texture2D, dissolve_noise: Texture2D, ramp: Texture2D) -> void:
	setup(shader, cap, false, dissolve_noise)
	uber = true
	mat.set_shader_parameter("particle_mode", 1)
	mat.set_shader_parameter("use_instance_custom", true)
	mat.set_shader_parameter("billboard_mode", 2)
	mat.set_shader_parameter("main_mask", main_mask)
	mat.set_shader_parameter("dissolve_noise", dissolve_noise)
	mat.set_shader_parameter("ramp", ramp)
	mat.set_shader_parameter("final_power", 1.8)
	mat.set_shader_parameter("dissolve_amount", 0.85)
	mat.set_shader_parameter("dissolve_softness", 0.1)
	mat.set_shader_parameter("dissolve_noise_weight", 0.55)
	mat.set_shader_parameter("noise_scale", Vector2(1.5, 1.5))
	mat.set_shader_parameter("noise_scroll", Vector2(0.0, -0.6))
	mat.set_shader_parameter("ramp_age_shift", 0.35)
	mat.set_shader_parameter("keep_hue", true)

## Store the birth time in a 32-bit transform slot. Compatibility packs INSTANCE_CUSTOM into half floats.
## Columns: velocity, (birth time, vertical acceleration, power), (drag, stretch, end ratio), origin.
func emit_uber(t0: float, pos: Vector3, vel: Vector3, gravity: float, drag: float, stretch: float,
		end_size: float, life: float, size: float, seed: float, c: Color, power: float) -> void:
	var mm := multimesh
	mm.set_instance_transform(head, ember_transform(t0, pos, vel, gravity, drag, stretch, end_size, power))
	mm.set_instance_custom_data(head, Color(0.0, life, size, clampf(seed, 0.0, 0.999)))
	mm.set_instance_color(head, c)
	head = (head + 1) % capacity
	emitted += 1
	busy_until = maxf(busy_until, t0 + life)
	if not visible:
		mat.set_shader_parameter("vfx_time", t0)
		visible = true


static func ember_transform(t0: float, pos: Vector3, vel: Vector3, gravity: float, drag: float,
		stretch: float, end_size: float, power: float) -> Transform3D:
	return Transform3D(Basis(vel, Vector3(t0, gravity, power), Vector3(drag, stretch, end_size)), pos)


func set_time(t: float) -> void:
	var is_alive := t < busy_until
	if visible != is_alive:
		visible = is_alive
	if is_alive:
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
	if not visible:
		visible = true


## Flat ground decal: centre, yaw, diameter; `param` (0..1) is shape-specific.
func decal(t0: float, pos: Vector3, yaw: float, diameter: float, life: float, shape: int, seed: float, c: Color, param := 0.0) -> void:
	var mm := multimesh
	mm.set_instance_transform(head, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(diameter, 1.0, diameter)), pos))
	mm.set_instance_custom_data(head, Color(t0, life, float(shape), clampf(seed, 0.0, 0.999) + 2.0 * floorf(clampf(param, 0.0, 1.0) * 63.0)))
	mm.set_instance_color(head, c)
	head = (head + 1) % capacity
	emitted += 1
	busy_until = maxf(busy_until, t0 + life)
	if not visible:
		visible = true


## Kill every live instance (scene reset / quality change).
func clear_all() -> void:
	for i in capacity:
		multimesh.set_instance_custom_data(i, Color(-1e6, 0.0, 0.0, 0.0))
	busy_until = -INF
	visible = false
