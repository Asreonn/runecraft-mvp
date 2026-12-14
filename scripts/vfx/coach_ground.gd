extends Node3D
## Tutorial-only effect. It never reserves a tile or participates in gameplay.
const F := preload("res://ui/f2d.gd")
const Grid := preload("res://scripts/world/grid_coords.gd")
const Motion := preload("res://ui/ui_motion.gd")
const PILLAR_HEIGHT := 2.5 * Grid.TILE

var outer: MeshInstance3D
var inner: MeshInstance3D
var core: MeshInstance3D
var pillar: MeshInstance3D
var core_light: StandardMaterial3D
var radius := -1.0
var elapsed := 0.0

func _ready() -> void:
	name = "CoachGround"
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	outer = _mesh(plane, "coach.ground")
	inner = _mesh(plane, "coach.ground_inner")
	inner.position.y = 0.005
	core = _mesh(plane, "coach.ground_core", true)
	core.position.y = 0.01
	core_light = core.material_override
	pillar = _mesh(pillar_mesh(), "coach.pillar", true)
	hide()

func _mesh(shape: Mesh, texture: String, additive := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.albedo_texture = F.tex(texture)
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func point_at(point: Vector3, footprint_tiles: float) -> void:
	global_position = point + Vector3.UP * 0.11
	var next := (footprint_tiles + 0.4) * Grid.TILE
	if is_equal_approx(next, radius):
		return
	radius = next
	var diameter := radius * 2.0
	outer.scale = Vector3(diameter, 1.0, diameter)
	inner.scale = outer.scale
	core.scale = Vector3(radius, 1.0, radius)
	# The shared toon mesh is 0.32 units across and one unit high.
	var width_scale := minf(diameter, Grid.TILE * 2.0)
	pillar.scale = Vector3(width_scale, PILLAR_HEIGHT, width_scale)

func _process(dt: float) -> void:
	if not visible:
		return
	if Motion.reduced_motion:
		core_light.albedo_color.a = 0.72
		return
	outer.rotate_y(TAU / 8.0 * dt)
	elapsed = fposmod(elapsed + dt, 1.4)
	core_light.albedo_color.a = 0.72 - 0.28 * cos(elapsed * TAU / 1.4)


static func pillar_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane in 2:
		for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var x: float = (uv.x - 0.5) * 0.32
			st.set_uv(Vector2(uv.x, 1.0 - uv.y))
			st.set_uv2(Vector2.ZERO)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x if plane == 0 else 0.0, uv.y, x if plane == 1 else 0.0))
	return st.commit()


