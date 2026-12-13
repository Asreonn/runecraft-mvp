extends RefCounted
## Pre-rendered sun shadow footprints (user 13 Dec 2026: "the models' shadows are pre-rendered"). The sun and every
## model are fixed, so tools/model_perf (bash tools/model_perf/run.sh) flattens each caster along the sun once and packs
## the masks into assets/shadows/footprints.png + .json. At runtime a shadow is ONE textured quad instead of the whole
## mesh drawn again:
##   * baked ground mask (scripts/world/baked_shadows.gd): static casters stamp their footprint quad;
##   * moving things in baked mode: tower bodies and enemies draw their footprint quad (shaders/footprint_shadow.gdshader)
##     instead of a flattened copy of every part (scripts/planar_shadow_node.gd).
## Anything without a footprint (or a turned / skewed instance) keeps the old mesh path. If the game's sun ever changes,
## the atlas no longer matches and the whole feature switches itself off until the pipeline runs again.

const DATA := "res://assets/shadows/footprints.json"
const ATLAS := "res://assets/shadows/footprints.png"
const SUN_ROTATION_DEG := Vector3(-49.0, 64.0, 0.0)   # scripts/game.gd's sun (one source of truth)
const BAKE_SHADER := preload("res://shaders/footprint_bake.gdshader")
const SHADOW_SHADER := preload("res://shaders/footprint_shadow.gdshader")
const Assets := preload("res://scripts/runtime_assets.gd")

static var _loaded := false
static var _models: Dictionary = {}
static var _atlas_size := Vector2.ONE
static var _texture: Texture2D
static var _quad: ArrayMesh
static var _bake_mat: ShaderMaterial
static var _shadow_mat: ShaderMaterial
static var disabled := false                # tests / A-B probes


static func sun_dir() -> Vector3:
	var b := Basis.from_euler(Vector3(deg_to_rad(SUN_ROTATION_DEG.x), deg_to_rad(SUN_ROTATION_DEG.y), deg_to_rad(SUN_ROTATION_DEG.z)))
	return (-b.z).normalized()


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not Assets.exists(DATA) or not Assets.exists(ATLAS):
		return
	var d = JSON.parse_string(Assets.text(DATA))
	if not d is Dictionary:
		return
	var s: Array = d.get("sun_dir", [0, -1, 0])
	if Vector3(float(s[0]), float(s[1]), float(s[2])).distance_to(sun_dir()) > 0.001:
		push_warning("footprints: atlas was baked for another sun direction; run bash tools/model_perf/run.sh")
		return
	var img: Image = Assets.png(ATLAS)
	if img == null:
		return
	_texture = ImageTexture.create_from_image(img)
	_atlas_size = Vector2(img.get_width(), img.get_height())
	_models = d.get("models", {})


static func available() -> bool:
	_load()
	return not disabled and not _models.is_empty()


static func has(key: String) -> bool:
	return available() and _models.has(key)


## Meshes of a GLB prototype that get a static footprint, in the order the pipeline numbers them.
static func static_meshes(root: Node) -> Array:
	return root.find_children("*", "MeshInstance3D", true, false).filter(func(mi): return (mi as MeshInstance3D).mesh != null)


static func static_key(rel: String, i: int) -> String:
	return "%s|%d" % [rel, i]


## Tag a fresh GLB prototype's meshes with their footprint keys (scripts/glb.gd, once per prototype).
static func tag_prototype(root: Node, rel: String) -> void:
	var i := 0
	for mi: MeshInstance3D in static_meshes(root):
		mi.mesh.set_meta("footprint", static_key(rel, i))
		i += 1


## Yaw bucket of `basis` for a caster with `yaws` buckets, or -1 when the basis is not a pure turn about +Y with a
## uniform scale (then the footprint does not apply and the caller keeps the mesh path).
static func yaw_bucket(basis: Basis, yaws: int) -> int:
	var sx := basis.x.length()
	if sx < 0.0001 or absf(basis.y.length() - sx) > 0.001 * sx or absf(basis.z.length() - sx) > 0.001 * sx:
		return -1
	var o := basis.orthonormalized()
	if absf(o.y.y - 1.0) > 0.0001:
		return -1
	var theta := atan2(-o.x.z, o.x.x)
	var step := TAU / float(yaws)
	var b := posmod(roundi(theta / step), yaws)
	if yaws == 4 and absf(wrapf(theta - b * step, -PI, PI)) > 0.001:
		return -1                                    # static footprints are exact quarter turns only
	return b


## Local transform of the footprint quad (unit quad -> the footprint's rectangle on the model's base plane) and the
## atlas UV rectangle for `key` at yaw bucket `b`.
static func quad_local(key: String, b: int, lift := 0.0) -> Transform3D:
	var r: Array = _models[key].r[b]
	var w := float(r[6])
	var h := float(r[7])
	return Transform3D(Basis.from_scale(Vector3(w, 1.0, h)), Vector3(float(r[4]) + w * 0.5, lift, float(r[5]) + h * 0.5))


static func uv_rect(key: String, b: int) -> Color:
	var r: Array = _models[key].r[b]
	return Color(float(r[0]) / _atlas_size.x, float(r[1]) / _atlas_size.y, float(r[2]) / _atlas_size.x, float(r[3]) / _atlas_size.y)


static func yaws(key: String) -> int:
	return int(_models[key].yaws)


static func quad() -> ArrayMesh:
	if _quad == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)])
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])   # u = +X, v = +Z
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
		_quad = ArrayMesh.new()
		_quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_quad.custom_aabb = AABB(Vector3(-0.5, -0.05, -0.5), Vector3(1, 0.1, 1))
	return _quad


## White-on-black stamp for the baked ground mask viewport.
static func bake_material() -> ShaderMaterial:
	if _bake_mat == null:
		_load()
		_bake_mat = ShaderMaterial.new()
		_bake_mat.shader = BAKE_SHADER
		_bake_mat.set_shader_parameter("atlas", _texture)
	return _bake_mat


## Dark translucent ground shadow for moving things; `strength` follows the planar shadow (0 with real-time shadows).
static func shadow_material() -> ShaderMaterial:
	if _shadow_mat == null:
		_load()
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = SHADOW_SHADER
		_shadow_mat.set_shader_parameter("atlas", _texture)
		_shadow_mat.set_shader_parameter("strength", preload("res://scripts/planar_shadow_node.gd").material().get_shader_parameter("strength"))
	return _shadow_mat


static func set_strength(v: float) -> void:
	if _shadow_mat != null:
		_shadow_mat.set_shader_parameter("strength", v)


## One footprint quad following a node (a tower body, a dying enemy): a RenderingServer instance like
## scripts/planar_shadow_node.gd, so model walkers (hit flashes, tints) never see it.
class Shadow extends Node3D:
	var key := ""
	var yaw_count := 4
	var _inst := RID()
	var _bucket := -1

	func _notification(what: int) -> void:
		match what:
			NOTIFICATION_ENTER_WORLD:
				var Fp := preload("res://scripts/world/footprints.gd")
				if not Fp.has(key):
					return
				yaw_count = Fp.yaws(key)
				_inst = RenderingServer.instance_create2(Fp.quad().get_rid(), get_world_3d().scenario)
				RenderingServer.instance_geometry_set_material_override(_inst, Fp.shadow_material().get_rid())
				RenderingServer.instance_geometry_set_cast_shadows_setting(_inst, RenderingServer.SHADOW_CASTING_SETTING_OFF)
				RenderingServer.instance_set_visible(_inst, is_visible_in_tree())
				set_notify_transform(true)
				_sync()
			NOTIFICATION_TRANSFORM_CHANGED:
				_sync()
			NOTIFICATION_VISIBILITY_CHANGED:
				if _inst.is_valid():
					RenderingServer.instance_set_visible(_inst, is_visible_in_tree())
			NOTIFICATION_EXIT_WORLD:
				if _inst.is_valid():
					RenderingServer.free_rid(_inst)
					_inst = RID()

	func _sync() -> void:
		if not _inst.is_valid():
			return
		var Fp := preload("res://scripts/world/footprints.gd")
		var xf := global_transform
		var b := Fp.yaw_bucket(xf.basis, yaw_count) if yaw_count == 4 else _free_bucket(xf.basis)
		if b < 0:
			RenderingServer.instance_set_visible(_inst, false)
			return
		RenderingServer.instance_set_visible(_inst, is_visible_in_tree())
		if b != _bucket:
			_bucket = b
			RenderingServer.instance_geometry_set_shader_parameter(_inst, "fp_uv", Fp.uv_rect(key, b))
		RenderingServer.instance_set_transform(_inst, xf * Fp.quad_local(key, b, 0.004 / maxf(xf.basis.y.length(), 0.0001)))

	func _free_bucket(basis: Basis) -> int:
		var o := basis.orthonormalized()
		return posmod(roundi(atan2(-o.x.z, o.x.x) / (TAU / float(yaw_count))), yaw_count)
