extends RefCounted
## Read-only ExpandingRing presentation. Identity, radius, width, centre exclusion,
## delay and lifetime come from combat.active_waves, never an independent visual timer.
## At most 24 pooled fronts, each a ground contact + a raised pack-textured crest.
## All vertices stay within the live damage annulus; overload drops cosmetics only.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const FRONT := preload("res://shaders/vfx/vfx_wave_front.gdshader")
const MAX_FRONTS := 24

var kit
var game
var records: Array = []
var _materials: Dictionary = {}


func _init(k, g) -> void:
	kit = k
	game = g
	kit.cleared.connect(clear)
	if not kit.meshes.has("wave_crest"):
		kit.meshes["wave_crest"] = _crest_mesh()


## Shared annular strip; UV.x is angle, UV.y traverses the real damage width.
## The vertex shader places it using the same inner/outer radii as the contact.
static func _crest_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in 96:
		for row in 4:
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var uv := Vector2((float(segment) + corner.x) / 96.0, (float(row) + corner.y) / 4.0)
				surface.set_uv(uv)
				surface.set_normal(Vector3.UP)
				surface.add_vertex(Vector3(cos(uv.x * TAU), uv.y, sin(uv.x * TAU)))
	return surface.commit()


func busy() -> bool:
	return not records.is_empty() or (kit.cosmetics and game.combat != null and not game.combat.active_waves.is_empty())


func step() -> void:
	var live: Array = game.combat.active_waves if game.combat != null else []
	for rec in records.duplicate():
		if not kit.cosmetics or not _contains(live, rec.wave):
			_drop(rec)
	if not kit.cosmetics:
		return
	for wave in live:
		if str(wave.kind) != "ring":
			continue
		var rec: Dictionary = _record(wave)
		if rec.is_empty() and records.size() < MAX_FRONTS:
			rec = _make(wave)
		if not rec.is_empty():
			_update(rec)


static func _contains(list: Array, wave: Dictionary) -> bool:
	for item in list:
		if is_same(item, wave):
			return true
	return false


func _record(wave: Dictionary) -> Dictionary:
	for rec in records:
		if is_same(rec.wave, wave):
			return rec
	return {}


func _make(wave: Dictionary) -> Dictionary:
	var el: String = str(wave.el)
	if not Styles.has_element(el):
		el = Styles.FALLBACK_ELEMENT
	var tex: String = "hit_spike"
	var flow := 0
	for layer in Styles.layers(el, "area"):
		if str(layer.get("layer", "")) == "area_surface":
			tex = str(layer.tex)
			flow = int(layer.get("flow", 0))
			break
	if not _materials.has(el):
		var fb: Dictionary = Styles.flipbook(tex)
		if not kit._fliptex.has(tex):
			kit._fliptex[tex] = kit._load_texture("res://assets/vfx/flipbooks/%s.png" % tex)
		var pair: Array = []
		for raised in [false, true]:
			var mat := ShaderMaterial.new()
			mat.shader = FRONT
			mat.set_shader_parameter("body_color", Styles.duo(el))
			mat.set_shader_parameter("crest_color", Styles.duo(el, true))
			mat.set_shader_parameter("flip", kit._fliptex[tex])
			mat.set_shader_parameter("grid", Vector2(fb.grid[0], fb.grid[1]))
			mat.set_shader_parameter("frames", float(fb.frames))
			mat.set_shader_parameter("raised", raised)
			mat.set_shader_parameter("flow", flow)
			pair.append(mat)
		_materials[el] = pair
	var node: MeshInstance3D = kit.take("plane", _materials[el][0])
	var crest: MeshInstance3D = kit.take("wave_crest", _materials[el][1])
	var rec: Dictionary = {"wave": wave, "node": node, "crest": crest}
	records.append(rec)
	return rec


func _update(rec: Dictionary) -> void:
	var w: Dictionary = rec.wave
	var radius: float = float(w.cur_r) * 2.0
	var half: float = float(w.front_width)  # half width in world units: tile width * 2 / 2
	var lower: float = maxf(float(w.center_exclude) * 2.0, radius - half)
	var upper: float = radius + half
	var diameter: float = maxf(upper * 2.0, 0.001)
	var progress: float = clampf(float(w.cur_r) / maxf(float(w.max_r), 0.001), 0.0, 1.0)
	var at: Vector3 = Vector3(w.pos.x * 2.0, 0, w.pos.y * 2.0)
	at.y = kit.ground_y(at) + 0.02
	var node: MeshInstance3D = rec.node
	node.position = at
	node.scale = Vector3(diameter, 1.0, diameter)
	node.visible = upper > lower
	node.set_instance_shader_parameter("inner_radius", lower)
	node.set_instance_shader_parameter("outer_radius", upper)
	node.set_instance_shader_parameter("diameter", diameter)
	node.set_instance_shader_parameter("progress", progress)
	var crest: MeshInstance3D = rec.crest
	crest.position = at + Vector3(0, 0.012, 0)
	crest.visible = node.visible
	var height: float = minf(maxf(upper - lower, 0.0) * 1.1, upper * 0.35)
	crest.custom_aabb = AABB(Vector3(-upper, 0, -upper), Vector3(diameter, height, diameter))
	crest.set_instance_shader_parameter("inner_radius", lower)
	crest.set_instance_shader_parameter("outer_radius", upper)
	crest.set_instance_shader_parameter("diameter", diameter)
	crest.set_instance_shader_parameter("crest_height", height)
	crest.set_instance_shader_parameter("progress", progress)


func _drop(rec: Dictionary) -> void:
	kit.release(rec.node)
	kit.release(rec.crest)
	records.erase(rec)


func clear() -> void:
	for rec in records.duplicate():
		_drop(rec)
