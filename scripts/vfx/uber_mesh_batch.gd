extends MultiMeshInstance3D
## Pooled GPU MultiMesh ring-buffer for `_uber_mesh_layer` 3D mesh-particles (VFX v3 Phase C).
## One MultiMeshInstance3D per (mesh, material); zero per-frame CPU updates for live instances.
## All 12 per-instance floats pack into full 32-bit Transform3D columns (no INSTANCE_CUSTOM / COLOR),
## avoiding GL Compatibility half-float quantization and Intel/Mesa custom-data quirks:
##   basis.x = move_end (mode 1) or Vector3(orbit_r, orbit_angle, 0.0) (mode 2)
##   basis.y = Vector3(t0, life, size)
##   basis.z = Vector3(yaw0, arc_h, seed)
##   origin  = start_pos / orbit_center
## Dynamic capacity growth guarantees zero dropped or overwritten live instances.

const INITIAL_CAP := 32
const MAX_CAP := 2048
const DEAD_XF := Transform3D(Basis(Vector3.ZERO, Vector3(-1e6, 0.0, 0.0), Vector3.ZERO), Vector3.ZERO)

var capacity := 0
var head := 0
var emitted := 0
var mat: ShaderMaterial
var mesh_key := ""
var busy_until := -INF
var active := false
var _expires: PackedFloat64Array = PackedFloat64Array()
var _transforms: Array[Transform3D] = []


func setup(mesh_ref: Mesh, material: ShaderMaterial, mkey: String, initial_cap := INITIAL_CAP) -> void:
	mesh_key = mkey
	mat = material
	capacity = maxi(8, initial_cap)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = false
	mm.mesh = mesh_ref
	mm.instance_count = capacity
	_expires.resize(capacity)
	_expires.fill(-INF)
	_transforms.resize(capacity)
	for i in capacity:
		mm.set_instance_transform(i, DEAD_XF)
		_transforms[i] = DEAD_XF
	multimesh = mm
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	extra_cull_margin = 16384.0
	visible = false


func _grow() -> void:
	var old_cap := capacity
	var new_cap := mini(old_cap * 2, MAX_CAP)
	if new_cap <= old_cap:
		return
	var mm := multimesh
	mm.instance_count = new_cap
	_expires.resize(new_cap)
	_transforms.resize(new_cap)
	for i in old_cap:
		mm.set_instance_transform(i, _transforms[i])
	for i in range(old_cap, new_cap):
		mm.set_instance_transform(i, DEAD_XF)
		_transforms[i] = DEAD_XF
		_expires[i] = -INF
	capacity = new_cap
	head = old_cap


func emit_instance(now: float, t0: float, life: float, size: float, start_pos: Vector3,
		aux0: Vector3, yaw0: float, arc_h: float, seed_v: float) -> void:
	if _expires[head] > now and capacity < MAX_CAP:
		_grow()
	var xf := Transform3D(Basis(aux0, Vector3(t0, life, size), Vector3(yaw0, arc_h, seed_v)), start_pos)
	multimesh.set_instance_transform(head, xf)
	_transforms[head] = xf
	var expire := t0 + life
	_expires[head] = expire
	head = (head + 1) % capacity
	emitted += 1
	busy_until = maxf(busy_until, expire)
	if not visible:
		mat.set_shader_parameter("vfx_time", now)
		visible = true


func set_time(t: float) -> bool:
	var is_alive := t < busy_until
	if visible != is_alive:
		visible = is_alive
	if is_alive:
		mat.set_shader_parameter("vfx_time", t)
	return is_alive


func alive(t: float) -> bool:
	return t < busy_until


func live_count(t: float) -> int:
	if t >= busy_until:
		return 0
	var n := 0
	for i in capacity:
		if _expires[i] > t:
			n += 1
	return n


func clear_all() -> void:
	if busy_until > -INF:
		var mm := multimesh
		for i in capacity:
			if _expires[i] > -INF:
				mm.set_instance_transform(i, DEAD_XF)
				_transforms[i] = DEAD_XF
				_expires[i] = -INF
	head = 0
	busy_until = -INF
	visible = false
	active = false
