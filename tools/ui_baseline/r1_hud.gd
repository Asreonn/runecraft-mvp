extends SceneTree
## Deterministic capture of the four live HUD states requested by R-1.

const Account := preload("res://scripts/meta/account.gd")
const T := preload("res://ui/i18n.gd")
var game
var hud
var output := ""
var expected := Vector2i(1920, 1080)
var validate_only := false
var captured := 0
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_arg := args.find("--capture-dir")
	var size_arg := args.find("--capture-size")
	validate_only = "--validate-fixtures" in args
	if out_arg >= 0 and out_arg + 1 < args.size():
		output = args[out_arg + 1]
	if size_arg >= 0 and size_arg + 1 < args.size():
		var parts := args[size_arg + 1].split("x")
		if parts.size() == 2:
			expected = Vector2i(int(parts[0]), int(parts[1]))
	if not validate_only and (output.is_empty() or DisplayServer.get_name() == "headless"):
		push_error("R1 capture needs a rendered display and an output directory")
		quit(2)
		return
	if validate_only:
		root.size = expected
	elif DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("R1 could not create " + output)
		quit(2)
		return

	Account._shared = Account.memory()
	seed(42)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hud = game.hud
	game.sandbox = true
	game.set_process(false)
	game.mana = 1240.0
	game.stones = 84
	game.castle_hp = roundi(game.castle_max * 0.75)
	game.countdown = 12.0
	_refresh()
	await _shot("idle", hud.start_btn.visible and game.wave_state == "build")

	game.start_wave()
	for _i in range(48):
		game._sim_step(1.0 / 60.0)
	_refresh()
	await _shot("wave", game.wave > 0 and game.wave_state in ["spawning", "fighting"] and not hud.start_btn.is_visible_in_tree())

	var camp: Dictionary = game.camps.camps[0]
	game.wave = 5
	game.wave_state = "fighting"
	game._spawn("boss", float(camp.s))
	var boss = game.enemies.back()
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(boss.cell()), 6.0))
	game.world_rt.update_enemy(boss)
	game.cam_rig.focus(boss.global_position, 14.0)
	boss.hp = roundf(boss.max_hp * 0.61)
	boss.refresh_visual(game.now, 0.0)
	game.select_enemy(boss)
	_refresh()
	await _shot("boss", hud.camp_inspector.visible and game.selected_enemy == boss and boss.kind == "boss")

	game.select_tower(null)
	game.wave = 0
	game.wave_state = "build"
	game.armory[0] = {"tower": "sentinel", "grade": 2}
	var cells: Array = game.wb.buildable.keys()
	cells.sort()
	var valid: Array = cells.filter(func(cell): return game.can_use_tower_body(0, cell))
	if valid.is_empty() or not game.use_tower_body(0, valid[0]):
		push_error("R1 could not place its fixture tower")
		failed = true
	else:
		var tower = game.tower_at_cell(valid[0])
		tower.set_rune({"rune": "fire", "grade": 3, "grafts": {}})
		game.select_tower(tower)
		game.cam_rig.focus(tower.global_position, 18.0)
		_refresh()
		await _frames(6)
		var owner: Control = hud.sock_slot
		var pointer := owner.get_global_transform_with_canvas() * (owner.size * 0.5)
		var motion := InputEventMouseMotion.new()
		motion.position = pointer
		motion.global_position = pointer
		Input.parse_input_event(motion)
		hud.show_tip(hud.tips.tip_for(tower.rune), owner)
		await _shot("tower_tooltip", hud.tower_card.visible and hud.tip.visible and hud.tip_owner == owner)
	hud.tips.close_all()
	game.structures.dispose()
	game.queue_free()
	await _frames(3)
	Account.reset_shared()
	print("R1_HUD %s %s %d/4" % ["FIXTURES" if validate_only else "CAPTURES", T.lang, captured])
	quit(1 if failed or captured != 4 else 0)


func _refresh() -> void:
	game.changed.emit()
	hud.refresh()
	hud._update_live(0.0)
	hud.camp_inspector.refresh()


func _frames(count: int) -> void:
	for _i in count:
		await process_frame


func _shot(state: String, ready: bool) -> void:
	await _frames(12)
	if not ready:
		push_error("R1 fixture did not reach " + state)
		failed = true
		return
	if not validate_only:
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image == null or image.is_empty() or image.get_size() != expected:
			push_error("R1 framebuffer does not match " + str(expected))
			failed = true
			return
		if image.save_png(output.path_join(state + ".png")) != OK:
			push_error("R1 could not save " + state)
			failed = true
			return
	captured += 1
	print("R1_HUD STATE " + state)
