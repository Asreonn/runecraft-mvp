extends SceneTree
## Host GPU only. Pass --out, --lang and optional --resolution 2560x1440 after the separator.
## The driver uses the tutorial's actual run, controls, NPC discoveries and combat.
const Game := preload("res://scripts/game.gd")
const Walk := preload("res://tools/tutorial_walkthrough.gd")
var out := "tests/artifacts/tutorial_shot"
var resolution := Vector2i.ZERO
var game
var captured := {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--out")
	if index >= 0 and index + 1 < args.size(): out = args[index + 1]
	index = args.find("--resolution")
	if index >= 0:
		if index + 1 < args.size():
			resolution = _parse_resolution(args[index + 1])
		if resolution == Vector2i.ZERO:
			push_error("Expected --resolution WIDTHxHEIGHT with positive integer dimensions")
			quit(2)
			return
	_run.call_deferred()

static func _parse_resolution(value: String) -> Vector2i:
	var parts := value.split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return Vector2i.ZERO
	var width := int(parts[0])
	var height := int(parts[1])
	if width <= 0 or height <= 0 or width > 2147483647 or height > 2147483647:
		return Vector2i.ZERO
	return Vector2i(width, height)

func _shot(name: String) -> bool:
	for _frame in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if resolution != Vector2i.ZERO and image.get_size() != resolution:
		push_error("Requested %s, captured %s" % [resolution, image.get_size()])
		return false
	var result := image.save_png(out.path_join(name + ".png"))
	print("TUTORIAL_SHOT ", name, " ", image.get_size(), " rc=", result)
	return result == OK

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("tutorial_shot.gd needs a rendering display")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(2)
		return
	Game.tutorial_requested = true
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if resolution != Vector2i.ZERO:
		root.mode = Window.MODE_WINDOWED
		root.size = resolution
	current_scene = game
	game.set_process(false)
	game.settings.game_log = false
	if game.tutorial.targets.is_empty():
		push_error("The tutorial seed has no playable targets")
		quit(1)
		return
	for row: Dictionary in game.tutorial.config.steps:
		var id := str(row.id)
		if game.tutorial.step_id() != id:
			_fail(id)
			return
		game.cam_rig.snap_now()
		await create_timer(0.3).timeout
		if id != "enemy_intro" and not (await _shot(id)):
			_fail(id)
			return
		if not Walk.act(game, id):
			_fail(id)
			return
		if id == "second_front":
			await process_frame
			if not Walk.place(game, game.tutorial.targets.build_1):
				_fail(id)
				return
		# Freeze the simulation at one frame per game action. Grow neither the simulation dt nor the horizon.
		for tick in 2400:
			game._process(1.0 / 60.0)
			if game.intros.holding() and not game.intros.leaving:
				var intro: Dictionary = game.intros.active
				var group := "merchant" if str(intro.id).begins_with("merchant_") else str(intro.group)
				if not captured.has(group):
					game.intros.advance(0.72)
					game.cam_rig.snap_now()
					game.intros.advance(0.01)
					if not (await _shot("intro_" + group + "_" + str(intro.id))):
						_fail(id)
						return
					captured[group] = true
				game.intros.dismiss()
			if game.tutorial.step_id() != id and game.intros.queue.is_empty() and not game.intros.holding():
				break
			if tick == 2399:
				_fail(id)
				return
		if id == "structure" and game.structures.is_open():
			game.structures.choose(0)
		await process_frame
		await process_frame
	if captured.size() != 4 or game.tutorial.scripted():
		_fail("free_play")
		return
	print("TUTORIAL_SHOT_DONE 19 coach frames and 4 introductions")
	quit()

func _fail(id: String) -> void:
	push_error("Tutorial capture stopped at %s (current: %s)" % [id, game.tutorial.step_id()])
	quit(1)
