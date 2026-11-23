extends SceneTree
## Screenshots of the Developer Test Map with the Developer Lab open (needs a GPU; run through gamescope like the
## rendered suites):
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/vnext/dev_lab_shot.gd -- --out tests/artifacts/vnext/shots
## Shot 1: the lab after building "Meteor rain on every burn tick" and running Map 1 / Camp 1 / Wave 3.
## Shot 2: the same moment with the panel hidden (towers, wave). Shot 3: the panel scrolled to the validation results.

var out_dir := "res://tests/artifacts/vnext/shots"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out_dir = a[i + 1]
	_run.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir)
	var path := (out_dir if not out_dir.begins_with("res://") else ProjectSettings.globalize_path(out_dir)).path_join(name)
	img.save_png(path)
	print("SHOT ", path)


func _run() -> void:
	preload("res://scripts/dev/dev_session.gd").pending = "lane"
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 10: await process_frame
	var g = scene
	var lab = g.dev_lab
	lab._set_recipe("fire2{burn:[meteor5:meteor_shower]}")
	lab._build_tower()
	lab._set_recipe("electric4{chain:[meteor3:meteor_fragments]}")
	lab._build_tower()
	lab._run_wave(false)
	g.paused = false
	if not g.towers.is_empty():
		g.cam_rig.focus(g.towers[0].global_position)
	for i in 360: await process_frame
	await _shot("dev_lab_wave.png")
	lab.panel.visible = false
	await _shot("dev_lab_map.png")
	lab.panel.visible = true
	g.selected_enemy = g.enemies[0] if not g.enemies.is_empty() else null
	await lab._run_suite()
	for i in 5: await process_frame
	var scroll: ScrollContainer = lab.panel.get_child(0)
	var vbox: Control = lab.dyn.valid.get_parent()
	if not vbox.visible:
		vbox.get_parent().get_child(vbox.get_index() - 1).pressed.emit()   # open the validation section
	for i in 5: await process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	for i in 10: await process_frame
	await _shot("dev_lab_validation.png")
	quit(0)
