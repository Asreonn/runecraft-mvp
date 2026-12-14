extends Node
## Baked sun shadows (user 2026-12-03: "the sun, the light and the objects are fixed — have the shadows of structures,
## decorations and enemies rendered once along the light direction instead of computing them every frame").
## Static casters (castle town, structures, camps, trees, large props — everything under world_builder.root that casts)
## are mirrored as proxies into a private World3D and drawn ONCE by a top-down orthographic viewport with
## shaders/shadow_bake.gdshader (flattened along the sun onto their base plane). The mask is re-drawn only when the
## static world changes (a cheap signature is polled twice a second: chunks built as fog lifts, decor cleared, structures
## changed). The ground shader reads it; moving things use shaders/planar_shadow.gdshader. With baked mode on the sun's
## real-time shadow map is switched off (scripts/graphics.gd), which is what saves the GPU time.

const BAKE := preload("res://shaders/shadow_bake.gdshader")
const PX_PER_UNIT := 14.0
const MAX_SIZE := 4096
const POLL_S := 0.5

var game
var enabled := false
var viewport: SubViewport
var cam: Camera3D
var rect := Rect4.new()
var _proxies: Node3D
var _mat: ShaderMaterial
var _sig := ""
var _poll := 0.0
var bakes := 0                    # diagnostics / tests
var stamped := 0                  # footprint stamps in the last bake (diagnostics / tests)


class Rect4:
	var x := 0.0
	var z := 0.0
	var size := 1.0
	func as_vec4() -> Vector4:
		return Vector4(x, z, size, size)


func setup(g) -> void:
	game = g
	name = "BakedShadows"


func sun_dir() -> Vector3:
	return (-game.sun.global_transform.basis.z).normalized() if game.sun != null else Vector3(0, -1, 0)


## Turn baked mode on/off (graphics preset). Off frees the viewport and clears the ground mask.
func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		if viewport != null:
			viewport.queue_free()
			viewport = null
		_sig = ""
		_apply_ground(false)
		set_process(false)
		return
	_ensure_viewport()
	_sig = ""
	set_process(true)


func _ensure_viewport() -> void:
	if viewport != null or game == null or game.wb == null:
		return
	var b: Rect2 = game.wb.bounds
	var side := maxf(b.size.x, b.size.y)
	rect.x = b.get_center().x - side * 0.5
	rect.z = b.get_center().y - side * 0.5
	rect.size = side
	var px := clampi(int(side * PX_PER_UNIT), 256, MAX_SIZE)
	viewport = SubViewport.new()
	viewport.name = "ShadowBakeViewport"
	viewport.own_world_3d = true
	viewport.world_3d = World3D.new()
	viewport.size = Vector2i(px, px)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.positional_shadow_atlas_size = 0
	add_child(viewport)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = side
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 0.05
	cam.far = 400.0
	cam.rotation_degrees = Vector3(-90, 0, 0)          # looking straight down: image up = -Z, right = +X
	cam.position = Vector3(b.get_center().x, 150.0, b.get_center().y)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	cam.current = true
	viewport.add_child(cam)
	_proxies = Node3D.new()
	_proxies.name = "Proxies"
	viewport.add_child(_proxies)
	_mat = ShaderMaterial.new()
	_mat.shader = BAKE


func _process(dt: float) -> void:
	if not enabled or game == null:
		return
	_poll -= dt
	if _poll > 0.0:
		return
	_poll = POLL_S
	var casters := _casters()
	var sig := _signature(casters)
	if sig != _sig:
		_sig = sig
		_rebuild(casters)


## Everything static that would cast a real-time shadow: GeometryInstance3Ds under the world root (castle, town,
## terrain decor batches) and the static props the game root owns directly — structures, enemy camps, merchant stalls,
## gate banners (4 Dec playtest: "the structures have no shadows" — they live outside wb.root) — with shadow casting
## on and visible (fogged / destroyed parts drop out and trigger a rebake through the signature).
const STATIC_ROOTS := ["Structure_", "EnemyCamp", "Merchant_", "GateBanner", "CampDressing"]

func _static_roots() -> Array:
	var roots: Array = [game.wb.root]
	for child in game.get_children():
		var n := str(child.name)
		for prefix: String in STATIC_ROOTS:
			if n.begins_with(prefix):
				roots.append(child)
				break
	return roots


func _casters() -> Array:
	var out: Array = []
	if game.wb == null or game.wb.root == null:
		return out
	var found: Array = []
	for r in _static_roots():
		if (r as Node).is_inside_tree() and (r as Node3D).is_visible_in_tree():
			found.append_array(r.find_children("*", "GeometryInstance3D", true, false))
	for gi in found:
		var g := gi as GeometryInstance3D
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not g.is_visible_in_tree():
			continue
		# Wind casters already project the bent mesh in their material's next pass.
		if g.material_override != null and g.material_override.has_meta("wind_shadow"):
			continue
		if g is MultiMeshInstance3D:
			var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null or mm.instance_count == 0:
				continue
		elif g is MeshInstance3D:
			if (g as MeshInstance3D).mesh == null:
				continue
		else:
			continue
		out.append(g)
	return out


func _signature(casters: Array) -> String:
	var n := 0
	var h := 0
	for g in casters:
		n += 1
		var p: Vector3 = (g as Node3D).global_position
		h = hash([h, roundi(p.x * 10.0), roundi(p.z * 10.0), (g as MultiMeshInstance3D).multimesh.instance_count if g is MultiMeshInstance3D else 1])
	return "%d|%d" % [n, h]


func _rebuild(casters: Array) -> void:
	_ensure_viewport()
	for c in _proxies.get_children():
		c.free()
	_mat.set_shader_parameter("sun_dir", sun_dir())
	# Pre-rendered footprints (scripts/world/footprints.gd): a caster whose mesh has one stamps a single quad instead
	# of drawing its whole mesh again; all stamps go out as one MultiMesh draw.
	var stamps: Array = []
	var Fp := preload("res://scripts/world/footprints.gd")
	var use_fp := Fp.available()
	for g in casters:
		if use_fp and _stamp(g, stamps, Fp):
			continue
		var p: GeometryInstance3D
		if g is MultiMeshInstance3D:
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = (g as MultiMeshInstance3D).multimesh      # shared resource: no copy of the instances
			p = mmi
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = (g as MeshInstance3D).mesh
			p = mi
		p.material_override = _mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.extra_cull_margin = 16.0
		_proxies.add_child(p)
		p.global_transform = (g as Node3D).global_transform
	if not stamps.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Fp.quad()
		mm.instance_count = stamps.size()
		for i in stamps.size():
			mm.set_instance_transform(i, stamps[i][0])
			mm.set_instance_custom_data(i, stamps[i][1])
		var stamp_draw := MultiMeshInstance3D.new()
		stamp_draw.name = "FootprintStamps"
		stamp_draw.multimesh = mm
		stamp_draw.material_override = Fp.bake_material()
		stamp_draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stamp_draw.extra_cull_margin = 16.0
		_proxies.add_child(stamp_draw)
	stamped = stamps.size()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	bakes += 1
	_apply_ground(true)


## Queue the footprint stamps of caster `g` (every instance for a MultiMesh). False when it has no footprint or one
## of its instances is not an exact quarter turn with a uniform scale: then the caller draws its mesh as before.
func _stamp(g: GeometryInstance3D, stamps: Array, Fp) -> bool:
	var mesh: Mesh = (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D else (g as MeshInstance3D).mesh
	if mesh == null or not mesh.has_meta("footprint"):
		return false
	var key := str(mesh.get_meta("footprint"))
	if not Fp.has(key):
		return false
	var gx := g.global_transform
	if g is MeshInstance3D:
		var b: int = Fp.yaw_bucket(gx.basis, 4)
		if b < 0:
			return false
		stamps.append([gx * Fp.quad_local(key, b), Fp.uv_rect(key, b)])
		return true
	var mm := (g as MultiMeshInstance3D).multimesh
	var n := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	var mine: Array = []
	for i in n:
		var xf := gx * mm.get_instance_transform(i)
		var b: int = Fp.yaw_bucket(xf.basis, 4)
		if b < 0:
			return false
		mine.append([xf * Fp.quad_local(key, b), Fp.uv_rect(key, b)])
	stamps.append_array(mine)
	return true


func _apply_ground(on: bool) -> void:
	var TV := preload("res://scripts/world/terrain_view.gd")
	var mat: ShaderMaterial = TV.GROUND_MAT
	if mat == null:
		return
	if on and viewport != null:
		mat.set_shader_parameter("baked_shadow", viewport.get_texture())
		mat.set_shader_parameter("baked_rect", rect.as_vec4())
		mat.set_shader_parameter("baked_strength", 1.0)
	else:
		mat.set_shader_parameter("baked_strength", 0.0)
