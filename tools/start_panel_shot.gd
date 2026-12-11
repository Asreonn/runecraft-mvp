extends SceneTree
## Start-artifact panel review shots (user, 10 Dec 2026): the panel with the reroll
## as its own button beside "Seç", a hovered card, and a rounded road corner in the
## world. Real game boot, real panel.
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" timeout 240 nice -n 10 \
##     gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 \
##     --script res://tools/start_panel_shot.gd -- --out tests/artifacts/start_panel_shot

var out := "tests/artifacts/start_panel_shot"
var g


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		if a[i] == "--out": out = a[i + 1]
	if not OS.get_environment("XDG_DATA_HOME").contains("tests/artifacts"):
		print("SHOT_ERROR XDG_DATA_HOME must point at tests/artifacts (real user saves protection)")
		quit(1)
		return
	_run.call_deferred()


func _frames(n: int) -> void:
	for _f in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(24)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("SHOT %s" % name)


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(8)
	g = scene
	DirAccess.make_dir_recursive_absolute(out)
	g.v3_state().erase("start_artifact")
	g.v3_state().erase("start_offers")
	g.v3_state().erase("start_rerolls")
	var ok: bool = g.structures.open_start_artifact()
	print("SHOT open_start_artifact=", ok)
	await _frames(10)
	var sd = g.hud.structure_decision
	print("SHOT options=", sd.options.size(), " reroll_visible=", sd.reroll_button.visible,
		" reroll_text=", sd.reroll_button.text, " reroll_disabled=", sd.reroll_button.disabled,
		" confirm_visible=", sd.confirm_button.visible)
	await _shot("start_panel")
	if sd.options.size() >= 2:
		# Real pointer hover (theme hover styles only react to actual mouse motion).
		var target: Control = sd.options[1]
		var mm := InputEventMouseMotion.new()
		# Canvas -> window coordinates (the UI is content-scaled; warp/push_input take window pixels).
		mm.position = root.get_final_transform().affine_inverse() * target.get_global_rect().get_center()
		mm.global_position = mm.position
		root.warp_mouse(mm.position)
		Input.parse_input_event(mm)
		await _frames(4)
		root.push_input(mm)
		await _frames(6)
		mm.position += Vector2(2, 2)
		mm.global_position = mm.position
		root.warp_mouse(mm.position)
		root.push_input(mm)
		await _frames(30)
		var hc := root.gui_get_hovered_control()
		print("SHOT hover_rect=", target.get_global_rect(), " hovered=", target.is_hovered() if target is BaseButton else "?", " under=", hc.get_path() if hc else "none", " mouse=", root.get_mouse_position())
	await _shot("start_panel_hover")
	if sd.options.size() >= 1 and not sd.options[0].disabled:
		sd.options[0].pressed.emit()
		await _frames(12)
		print("SHOT after_select confirm_disabled=", sd.confirm_button.disabled)
	await _shot("start_panel_selected")
	if g.structures.is_open():
		g.structures.choose(0)
	await _frames(10)
	# Rounded road corner: focus the camera on the first level-0 corner tile.
	var masks: Dictionary = {}
	for t in g.map.get("tiles", []):
		if int(t.get("water", 0)) == 0 and int(t.get("level", 0)) == 0:
			masks[t.cell] = int(t.get("mask", 0))
	var best_cell := Vector2i.ZERO
	var best_d := 1 << 30
	for cell: Vector2i in masks:
		var mk: int = masks[cell]
		var bits := 0
		for b in [1, 2, 4, 8]:
			if mk & b:
				bits += 1
		if bits == 2 and (mk & 1 == 0 or mk & 4 == 0) and (mk & 2 == 0 or mk & 8 == 0) and g.world_rt.vis.is_explored(cell):
			var d: int = (cell - Vector2i(g.map.castle)).length_squared()
			if d < best_d:
				best_d = d
				best_cell = cell
	if best_d < (1 << 30):
		g.cam_rig.focus(g.cell_world(best_cell), 5.0)
		print("SHOT corner cell=", best_cell, " dist2=", best_d)
		await _frames(90)
	await _shot("road_corner")
	# Castle and its court (old models after the 10 Dec rollback): two zooms.
	for z in [8.0, 16.0]:
		g.cam_rig.focus(g.cell_world(Vector2i(g.map.castle)), z)
		await _frames(90)
		await _shot("castle_z%d" % int(z))
	quit(0)
