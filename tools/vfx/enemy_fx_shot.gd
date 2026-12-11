extends SceneTree
## One 1920x1080 host capture sheet of every Enemy V3 cue at the opening gameplay zoom (24).

const GLB := preload("res://scripts/glb.gd")
const STEP := 1.0 / 60.0
const OUTPUT := "res://tests/artifacts/enemy_fx_sheet.png"
const GRID_RIGHT := [-10.5, -3.5, 3.5, 10.5]
const GRID_DEPTH := [-7.5, -2.5, 2.5, 7.5]

var game
var points: Array[Vector3] = []
var actors: Array[Node3D] = []


func _initialize() -> void:
	_run.call_deferred()


func _fail(message: String) -> void:
	push_error("ENEMY_FX_SHOT: " + message)
	quit(2)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("A rendered gamescope host is required")
		return
	root.size = Vector2i(1920, 1080)
	game = load("res://main.tscn").instantiate()
	game.sandbox = true
	root.add_child(game)
	game.paused = false
	game.speed = 1.0
	game.set_process(false)
	game.set_physics_process(false)
	game.settings["numbers"] = false
	game.settings["graphics"] = "high"
	game.vfx.set_process(false)
	game.vfx.set_quality("high")
	game.vfx.set_cosmetics(true)
	game.hud.visible = false

	for kind in ["support", "mage", "normal", "normal", "normal", "normal", "normal", "normal",
		"fast", "normal", "normal", "normal", "fast"]:
		game._spawn(kind, 0.0)
		var actor: Node3D = game.enemies.back() as Node3D
		actor.visible = false
		actors.append(actor)

	var center: Vector3 = actors[0].global_position
	game.cam_rig.min_size = 24.0
	game.cam_rig.focus(center, 24.0)
	game.cam_rig.snap_now()
	if not is_equal_approx(game.cam.size, 24.0):
		_fail("camera did not hold zoom 24")
		return
	var right: Vector3 = game.cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var depth: Vector3 = -game.cam.global_basis.z
	depth.y = 0.0
	depth = depth.normalized()
	for row in 4:
		for column in 4:
			var index := row * 4 + column
			if index >= actors.size():
				continue
			var p: Vector3 = center + right * GRID_RIGHT[column] + depth * GRID_DEPTH[row]
			p.y = _ground_height(p) + 0.05
			actors[index].global_position = p
			actors[index].visible = true
			actors[index].refresh_visual(game.now, 0.0)
			points.append(p)
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 18.0), false)

	var v = game.vfx
	v.enemy_aura(actors[0], "blessed", 2.0)
	v.enemy_fx.step(2.4) # Show one slow blessed breath and its rising gold motes before the transient cues.
	v.aura_mark(actors[0], "blessed", true)
	v.enemy_aura(actors[1], "marching", 2.0)
	v.aura_mark(actors[1], "marching", true)
	v.enemy_fx.step(0.61) # Put one authored drum beat on the sheet without aging the other short effects.
	v.zone(points[2], "oil", 1.45, 5.0)
	var portal_id: int = v.portal_pair(points[3], points[4], 5.0)
	if portal_id < 1:
		_fail("portal pair did not start")
		return
	v.portal_jump(actors[3], points[3], points[4])

	actors[5].visible = false
	actors[6].visible = false
	var stopped := _tower_fixture(points[5], "Otto clock stop")
	var slowed := _tower_fixture(points[6], "Fergus slow")
	v.tower_stop(stopped, 3.0)
	v.tower_slow(slowed, true)
	v.cast_pose(actors[7], 2.0)
	v.raise(points[8])
	v.split_burst(points[9], 1.0)
	v.split_burst(points[10], 0.6)
	v.split_burst(points[11], 0.35)
	v.first_hit_curl(actors[12])

	var captions := ["AGNES / BLESSED", "TOBIAS / MARCHING", "OLLIE / OIL", "WANDA / IN",
		"WANDA / OUT", "OTTO / STOP", "FERGUS / SLOW", "MORTIMER / CAST", "RATTLE / RAISE",
		"MUDLARK / 1.0", "MUDLING / 0.6", "MUDLET / 0.35", "ROLLO / FIRST HIT"]
	for i in captions.size():
		_add_caption(points[i], str(captions[i]))

	for _frame in 14:
		game.now += STEP
		v.kit.step(STEP)
		v.enemy_fx.step(STEP)
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("renderer returned an empty frame")
		return
	var out_path := ProjectSettings.globalize_path(OUTPUT)
	var err := image.save_png(out_path)
	if err != OK:
		_fail("could not save %s (%d)" % [OUTPUT, err])
		return
	print("ENEMY_FX_SHOT ", JSON.stringify({"out": OUTPUT, "zoom": game.cam.size,
		"effects": captions.size(), "portal_id": portal_id, "bytes": FileAccess.get_file_as_bytes(OUTPUT).size()}))
	quit(0)


func _ground_height(at: Vector3) -> float:
	var cell := Vector2i(roundi(at.x * 0.5), roundi(-at.z * 0.5))
	return float(game.cell_height(cell))


func _tower_fixture(at: Vector3, fixture_name: String) -> Node3D:
	var anchor := Node3D.new()
	anchor.name = fixture_name
	game.add_child(anchor)
	anchor.global_position = Vector3(at.x, _ground_height(at) + 0.05, at.z)
	var model: Node3D = GLB.instance("units/tower.glb")
	anchor.add_child(model)
	return anchor


func _add_caption(at: Vector3, caption: String) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 36
	label.pixel_size = 0.012
	label.outline_size = 8
	label.modulate = Color("#FFF0CF")
	label.outline_modulate = Color("#161018")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(at.x, at.y + 2.5, at.z)
	game.add_child(label)
