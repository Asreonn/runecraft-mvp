extends Control
## A live 3D voxel chest in the UI (Claude, 9 Dec 2026; user: "the chests need a moving lid and body for a 3D opening").
## The chest's own base + lid GLBs (assets/props/chests, chests_meta.json hinge) in a transparent SubViewport at the
## game camera (45° pitch, diagonal yaw, orthographic) with the cozy voxel light rig of ui/reward_fly.gd. Callers
## animate `rig` (shake / squash), `hinge` (rotation:x opens the lid) and `inner` (treasure light energy).
## Display only; never built on the headless renderer (build() returns false there).

const GLB := preload("res://scripts/glb.gd")
const Assets := preload("res://scripts/runtime_assets.gd")

static var _meta: Dictionary = {}

var rig: Node3D
var hinge: Node3D
var inner: OmniLight3D
var vp: SubViewport
var player: AnimationPlayer
var _clock := 0.0


static func model_key(kind: String) -> String:
	return "props/chests/chest_%s_full.glb" % kind


func _ready() -> void:
	if player == null:
		set_process(false)
		return
	# Frame the moving lid and loot, not just the closed chest. Evaluate the
	# authored clips without advancing the reward timeline or playing sounds.
	var extent := AABB()
	var first := true
	for clip in [&"open", &"idle"]:
		player.play(clip)
		for i in 13:
			player.seek(player.current_animation_length * i / 12.0, true)
			var bounds := preload("res://scripts/voxel_snap.gd").world_bounds(rig)
			extent = bounds if first else extent.merge(bounds)
			first = false
	var fit := 1.50 / maxf(0.01, extent.size.length())
	var model := rig.get_child(0) as Node3D
	model.scale = Vector3.ONE * fit
	model.position = Vector3(0, 0.40, -0.04) - extent.get_center() * fit
	player.play(&"idle")
	player.seek(0.0, true)


func _process(delta: float) -> void:
	if player != null:
		_clock = fposmod(_clock + delta, player.get_animation(&"idle").length)
		player.seek(_clock, true)


func seek_open(fraction: float) -> void:
	set_process(false)
	if player.current_animation != &"open":
		player.play(&"open")
	player.seek(player.get_animation(&"open").length * fraction, true)


static func meta(kind: String) -> Dictionary:
	if _meta.is_empty() and Assets.exists("res://assets/props/chests/chests_meta.json"):
		_meta = JSON.parse_string(Assets.text("res://assets/props/chests/chests_meta.json")).get("chests", {})
	return _meta.get(kind, {})


static func available(kind: String) -> bool:
	return DisplayServer.get_name() != "headless" and (not GLB.Duet.binding(model_key(kind)).is_empty() or not meta(kind).is_empty())


## Builds the scene for chest `kind` at `box` pixels; `glow` tints the treasure light.
func build(kind: String, box: Vector2, glow: Color, cam_size := 1.95) -> bool:
	var info := meta(kind)
	if not available(kind):
		return false
	name = "Chest3D_" + kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = box
	pivot_offset = box * 0.5
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size = box
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	vp = SubViewport.new()
	vp.size = Vector2i(int(box.x), int(box.y))
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#94A0B8")
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.94
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for spec in [[Color("#FFF0D6"), 0.96, Vector3(-48, -34, 0)], [Color("#9EC0FF"), 0.38, Vector3(-16, 112, 0)], [Color("#E4F2FF"), 0.68, Vector3(-22, 162, 0)]]:
		var l := DirectionalLight3D.new()
		l.light_color = spec[0]
		l.light_energy = spec[1]
		l.rotation_degrees = spec[2]
		vp.add_child(l)
	inner = OmniLight3D.new()
	inner.light_color = glow
	inner.light_energy = 0.0
	inner.omni_range = 2.8
	inner.position = Vector3(0.0, 0.36, 0.0)
	vp.add_child(inner)
	rig = Node3D.new()
	vp.add_child(rig)
	if not GLB.Duet.binding(model_key(kind)).is_empty():
		var authored := GLB.instance(model_key(kind))
		rig.add_child(authored)
		player = authored.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player == null or not player.has_animation(&"open") or not player.has_animation(&"idle"):
			return false
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	else:
		var base := GLB.instance(str(info.parts.base.file))
		var bo: Array = info.parts.base.offset
		base.position = Vector3(float(bo[0]), float(bo[1]), float(bo[2]))
		rig.add_child(base)
		hinge = Node3D.new()
		hinge.name = "LidHinge"
		var ha: Array = info.hinge
		hinge.position = Vector3(float(ha[0]), float(ha[1]), float(ha[2]))
		rig.add_child(hinge)
		var lid := GLB.instance(str(info.parts.lid.file))
		var lr: Array = info.lid_rel_hinge
		lid.position = Vector3(float(lr[0]), float(lr[1]), float(lr[2]))
		hinge.add_child(lid)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cam_size
	cam.near = 0.1
	cam.far = 20.0
	vp.add_child(cam)
	var ctr := Vector3(0.0, 0.40, -0.04)
	cam.look_at_from_position(ctr + Vector3(0.70710678, 1.0, 0.70710678).normalized() * 5.0, ctr, Vector3.UP)
	return true


## Frees the 3D children first so no RID leaks when the UI closes early.
func dispose() -> void:
	if vp != null:
		for c in vp.get_children():
			vp.remove_child(c)
			c.free()
	queue_free()
