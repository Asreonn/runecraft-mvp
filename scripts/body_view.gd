extends RefCounted
## Tower models are assembled once by GLB from Duet's named nodes.
## Reuse the game's grade motions and tower shader. Legacy review folders
## retain the separate-part path. Gameplay never reads animation state.

const Assets := preload("res://scripts/runtime_assets.gd")
const GLB := preload("res://scripts/glb.gd")
const SHADER := preload("res://shaders/tower_body.gdshader")
const Bodies := preload("res://scripts/bodies.gd")
const Duet := preload("res://scripts/duet_models.gd")
const DIR := "units/bodies/%s_g%d%s.glb"

## Idle motion per body: [lift (model units), bob amplitude, bob speed, turn speed (rad/s)].
const IDLE := {
	"hunter": [0.10, 0.05, 1.3, 0.35],       # the frame ring floats above the posts and turns slowly
	"sentinel": [0.04, 0.05, 1.6, 0.0],      # the keeps' merlons rise and fall
	"ricochet": [0.0, 0.02, 1.0, 0.8],       # the bumper arms orbit the column
	"prism": [0.06, 0.06, 1.1, 0.0],         # the crystal pillars rise and fall
	"bell": [0.0, 0.05, 2.0, 0.0],           # the bell sways up and down
	"piercer": [0.0, 0.0, 1.0, 0.5],         # the lances turn
	"marker": [0.04, 0.0, 1.0, 0.6],         # the lantern cap turns
	"resonance": [0.0, 0.04, 1.4, 0.7],      # the rings turn around the pillar
	"harvest": [0.10, 0.07, 1.2, 0.0],       # the stones float above the obelisks
	"trapper": [0.0, 0.06, 2.4, 0.0],        # the jaws snap up and down
	"rhythm": [0.04, 0.06, 4.0, 0.0],        # the top drum beats
	"current": [0.0, 0.04, 2.2, 0.0],        # the waterfalls flow
	"disruptor": [0.04, 0.05, 1.2, 0.9],     # the shards orbit the obelisk
	"executioner": [0.04, 0.06, 1.0, 0.0],   # the blades rise and fall
}

static var _mat: ShaderMaterial
static var _meta: Dictionary = {}
## Review override (c3 2026-11-25): an absolute export folder (production/exports/tower_forge/<v>) to load models and
## meta.json from instead of res://assets. Empty in the game.
static var source_dir := ""


## Height (model units) of a body's idle part: every exported GLB is grounded, so the part is lifted back here.
static func idle_y(body_id: String, grade: int) -> float:
	if _meta.is_empty():
		if source_dir != "":
			_meta = JSON.parse_string(FileAccess.get_file_as_string(source_dir + "/meta.json")).models
		else:
			var path := "res://assets/units/bodies/bodies_meta.json"
			_meta = JSON.parse_string(Assets.text(path)).models if Assets.exists(path) else {"": {}}
	if source_dir == "" and not Duet.binding(DIR % [body_id, grade, ""]).is_empty():
		return 1.12
	return float(_meta.get("%s_g%d" % [body_id, grade], {}).get("idle_y", 0.0))


## Height (model units) where the socketed rune floats on this body (just above its glowing socket floor).
static func rune_y(body_id: String, grade: int) -> float:
	if source_dir == "" and not Duet.binding(DIR % [body_id, grade, ""]).is_empty():
		return 2.44 # same 54-voxel cradle plus 7 voxels of socket clearance
	idle_y(body_id, grade)
	return float(_meta.get("%s_g%d" % [body_id, grade], {}).get("rune_y", 2.05))


static func has_model(body_id: String) -> bool:
	return body_id != "" and Assets.exists("res://assets/" + DIR % [body_id, 1, ""])


static func _material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


static func _load(rel: String) -> Node3D:
	if source_dir == "":
		return GLB.instance(rel)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(source_dir + "/" + rel.get_file(), st) != OK:
		return Node3D.new()
	var n: Node3D = doc.generate_scene(st)
	GLB._vertex_colours(n)
	return n


## The body's model as one node: "Base" plus its moving parts. Modular exports (meta "parts", c3 2026-11-25) give
## one child "Part_<name>" per part (the body's own idle part, floating gems, halo, sparks), each with its own
## animation (see step()); older exports give one "Idle" child. Same origin as the standard tower model.
static func make(body_id: String, grade: int) -> Node3D:
	var root := Node3D.new()
	root.name = "BodyView"
	root.set_meta("body", body_id)
	root.set_meta("grade", grade)
	root.set_meta("pulse", 0.0)
	var base := _load(DIR % [body_id, grade, ""])
	base.name = "Base"
	root.add_child(base)
	idle_y(body_id, grade)
	var parts: Array = _meta.get("%s_g%d" % [body_id, grade], {}).get("parts", [])
	if base.has_meta("duet_file"):
		# Preserve each pivot, including pieces parented to the spinning idle ring.
		root.set_meta("parts", true)
		var motions := {}
		for part: Dictionary in parts:
			motions[str(part.name)] = part
		for n: Node3D in base.find_children("*", "Node3D", true, false):
			var key := str(n.name)
			if key.begins_with("gem_"):
				key = "gems%d" % (int(key.get_slice("_", 1)) - 1)
			var motion: Dictionary = motions.get(key, {})
			# A single bell swings around its authored hinge. Its fixed
			# frame must not also swing. Other hinges inherit the vertical
			# component of that grade's existing motion, never its orbit.
			var idle_motion: Dictionary = motions.get("idle", {})
			if key == "bell_1" and idle_motion.has("swing"):
				var swing: Array = idle_motion.swing
				motion = {"swing": [swing[0], swing[1], 0.0]}
			elif key == "idle" and idle_motion.has("swing"):
				continue
			elif motion.is_empty() and key.right(2) in ["_1", "_2", "_3", "_4"] and str(n.get_parent().name) != "idle":
				for axis in ["bob", "beat", "slam", "sweep"]:
					if idle_motion.has(axis):
						motion = {axis: idle_motion[axis]}
						break
			if not motion.is_empty():
				n.set_meta("anim", motion)
				n.set_meta("base_pos", n.position)
				n.set_meta("base_basis", n.basis)
		_finish(root)
		return root
	if not parts.is_empty():
		root.set_meta("parts", true)
		for part: Dictionary in parts:
			var n := _load("units/bodies/%s.glb" % str(part.file))
			n.name = "Part_" + str(part.name)
			n.position = Vector3(float(part.get("x", 0.0)), float(part.get("y", 0.0)), float(part.get("z", 0.0)))
			n.set_meta("anim", part)
			n.set_meta("base_pos", n.position)
			root.add_child(n)
		_finish(root)
		return root
	var idle_path := DIR % [body_id, grade, "_idle"]
	var idle: Node3D = GLB.instance(idle_path) if Assets.exists("res://assets/" + idle_path) else Node3D.new()
	idle.name = "Idle"
	root.set_meta("idle_y", idle_y(body_id, grade))
	idle.position.y = float(root.get_meta("idle_y"))
	root.add_child(idle)
	_finish(root)
	return root


static func _finish(root: Node3D) -> void:
	var Fp := preload("res://scripts/world/footprints.gd")
	var fp_key := "body:%s_g%d" % [str(root.get_meta("body", "")), int(root.get_meta("grade", 1))]
	if source_dir == "" and Fp.has(fp_key):
		for planar in root.find_children("PlanarShadow", "", true, false):
			planar.get_parent().remove_child(planar)
			planar.free()
		var sh := Fp.Shadow.new()
		sh.name = "FootprintShadow"
		sh.key = fp_key
		root.add_child(sh)
	if source_dir == "":         # review folders keep their palette materials (no vertex colours yet)
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _material()
	set_rune_color(root, Color(0.85, 0.8, 0.7))


## One modular part at time t: spin, bob, beat (|sin| bounce), slam (slow lift, fast drop), swing (pendulum about a
## horizontal axis `pivot` above the part's base), sweep (yaw back and forth). Values from the export's anim spec.
static func _animate(n: Node3D, a: Dictionary, t: float) -> void:
	var ph := float(a.get("phase", 0.0))
	var pos: Vector3 = n.get_meta("base_pos")
	var basis := Basis.IDENTITY
	if a.has("bob"):
		pos.y += float(a.bob[0]) * sin(t * float(a.bob[1]) + ph)
	if a.has("beat"):
		pos.y += float(a.beat[0]) * absf(sin(t * float(a.beat[1]) + ph))
	if a.has("slam"):
		var c := fposmod(t * float(a.slam[1]) + ph / TAU, 1.0)
		pos.y += float(a.slam[0]) * (c / 0.8 if c < 0.8 else (1.0 - c) / 0.2)
	if a.has("spin"):
		basis = Basis(Vector3.UP, t * float(a.spin) + ph) * basis
	if a.has("sweep"):
		basis = Basis(Vector3.UP, float(a.sweep[0]) * sin(t * float(a.sweep[1]) + ph)) * basis
	if a.has("swing"):
		var sw := Basis(Vector3.RIGHT, float(a.swing[0]) * sin(t * float(a.swing[1]) + ph))
		var pivot := Vector3(0.0, float(a.swing[2]), 0.0)
		pos += pivot - sw * pivot
		basis = sw * basis
	n.transform = Transform3D(basis * n.get_meta("base_basis", Basis.IDENTITY), pos)


## Paint the GLOW parts in the socketed rune's colour; glow strength rises with grade.
static func set_rune_color(view: Node3D, color: Color) -> void:
	var g := int(view.get_meta("grade", 1))
	for mi: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		mi.set_instance_shader_parameter("rune_color", color)
		mi.set_instance_shader_parameter("glow", 0.25 * float(g - 1))


## Short glow pulse (the tower fired). Decays in step().
static func pulse(view: Node3D) -> void:
	view.set_meta("pulse", 1.0)


## Advance the idle motion and the pulse. `t` = game time (s); deterministic, no state besides the pulse.
static func step(view: Node3D, t: float, dt: float) -> void:
	if not view.has_meta("_bv_cached"):
		var anims: Array = []
		if view.get_meta("parts", false):
			for n in view.find_children("*", "Node3D", true, false):
				if n.has_meta("anim"):
					anims.append([n, n.get_meta("anim")])
		var bid := str(view.get_meta("body", ""))
		var data_idle: Variant = Bodies.def(bid).get("idle", null)
		var cfg: Array = data_idle if data_idle is Array and data_idle.size() >= 4 else IDLE.get(bid, [0.0, 0.0, 1.0, 0.0])
		view.set_meta("_bv_anims", anims)
		view.set_meta("_bv_idle_node", view.get_node_or_null("Idle"))
		view.set_meta("_bv_idle_cfg", cfg)
		view.set_meta("_bv_idle_y", float(view.get_meta("idle_y", 0.0)))
		view.set_meta("_bv_meshes", view.find_children("*", "MeshInstance3D", true, false))
		view.set_meta("_bv_cached", true)
	for rec in (view.get_meta("_bv_anims") as Array):
		_animate(rec[0], rec[1], t)
	var idle = view.get_meta("_bv_idle_node")
	if idle != null:
		var cfg: Array = view.get_meta("_bv_idle_cfg")
		(idle as Node3D).position.y = float(view.get_meta("_bv_idle_y")) + float(cfg[0]) + float(cfg[1]) * sin(t * float(cfg[2]))
		(idle as Node3D).rotation.y = t * float(cfg[3])
	var p := float(view.get_meta("pulse", 0.0))
	if p > 0.0:
		p = maxf(0.0, p - dt * 4.0)
		view.set_meta("pulse", p)
		for mi in (view.get_meta("_bv_meshes") as Array):
			(mi as MeshInstance3D).set_instance_shader_parameter("pulse", p)
