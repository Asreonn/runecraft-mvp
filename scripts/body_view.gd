extends RefCounted
## Tower body look (VN3-6a, 2026-11-19): the body's voxel model (assets/units/bodies/<body>_g<N>.glb + its
## `_idle` part), the shared tower-body shader (shaders/tower_body.gdshader: the game's light-stone tint + the GLOW
## marker painted in the socketed rune's colour, stronger per grade), one quiet idle motion per body and a short glow
## pulse when the tower fires. Display only: gameplay never reads it. Models: production/units/pipeline/
## tower_bodies_v2.py → tools/optimize_meshes.gd (one vertex-coloured surface each).

const Assets := preload("res://scripts/runtime_assets.gd")
const GLB := preload("res://scripts/glb.gd")
const SHADER := preload("res://shaders/tower_body.gdshader")
const Bodies := preload("res://scripts/bodies.gd")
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


## Height (model units) of a body's idle part: every exported GLB is grounded, so the part is lifted back here.
static func idle_y(body_id: String, grade: int) -> float:
	if _meta.is_empty():
		var path := "res://assets/units/bodies/bodies_meta.json"
		_meta = JSON.parse_string(Assets.text(path)).models if Assets.exists(path) else {"": {}}
	return float(_meta.get("%s_g%d" % [body_id, grade], {}).get("idle_y", 0.0))


## Height (model units) where the socketed rune floats on this body (just above its glowing socket floor).
static func rune_y(body_id: String, grade: int) -> float:
	idle_y(body_id, grade)
	return float(_meta.get("%s_g%d" % [body_id, grade], {}).get("rune_y", 2.05))


static func has_model(body_id: String) -> bool:
	return body_id != "" and Assets.exists("res://assets/" + DIR % [body_id, 1, ""])


static func _material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


## The body's model as one node (base + "Idle" child). Same origin as the standard tower model.
static func make(body_id: String, grade: int) -> Node3D:
	var root := Node3D.new()
	root.name = "BodyView"
	root.set_meta("body", body_id)
	root.set_meta("grade", grade)
	root.set_meta("pulse", 0.0)
	var base := GLB.instance(DIR % [body_id, grade, ""])
	base.name = "Base"
	root.add_child(base)
	var idle_path := DIR % [body_id, grade, "_idle"]
	var idle: Node3D = GLB.instance(idle_path) if Assets.exists("res://assets/" + idle_path) else Node3D.new()
	idle.name = "Idle"
	root.set_meta("idle_y", idle_y(body_id, grade))
	idle.position.y = float(root.get_meta("idle_y"))
	root.add_child(idle)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _material()
	set_rune_color(root, Color(0.85, 0.8, 0.7))
	return root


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
	var bid := str(view.get_meta("body", ""))
	var data_idle: Variant = Bodies.def(bid).get("idle", null)
	var cfg: Array = data_idle if data_idle is Array and data_idle.size() >= 4 else IDLE.get(bid, [0.0, 0.0, 1.0, 0.0])
	var idle: Node3D = view.get_node_or_null("Idle")
	if idle != null:
		idle.position.y = float(view.get_meta("idle_y", 0.0)) + float(cfg[0]) + float(cfg[1]) * sin(t * float(cfg[2]))
		idle.rotation.y = t * float(cfg[3])
	var p := float(view.get_meta("pulse", 0.0))
	if p > 0.0:
		p = maxf(0.0, p - dt * 4.0)
		view.set_meta("pulse", p)
		for mi: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
			mi.set_instance_shader_parameter("pulse", p)
