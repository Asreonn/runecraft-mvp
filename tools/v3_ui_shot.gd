extends SceneTree
## Run v3 UI captures (Claude 2026-12-07): start relic panel, HUD (relic belt, letter, gate), castle bazaar, seal
## panel and the loading screen, in the real game with the run_v3 flag. For the UI_RULES audit.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --audio-driver Dummy --resolution 1920x1080 --script res://tools/v3_ui_shot.gd -- DIR

func _initialize() -> void:
	_run.call_deferred()


func _shot(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])


func _wait(ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < ms:
		await process_frame


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	preload("res://scripts/game.gd").new_runs_v3 = true
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _wait(2500)
	await _shot(dir, "01_start_relic")
	if game.structures.is_open(): game.structures.choose(0)
	game.artifacts.add("V3_FAST_TICK")
	if game.get("events") != null and game.events.pending().is_empty():
		game.events.on_wave_cleared(2)
	game.changed.emit()
	await _wait(800)
	await _shot(dir, "02_hud")
	_dump_layout(root.find_child("CraftInventoryStack", true, false), 0)
	game.merchants.v3_on_map_start(2)
	game.hud.open_merchant("castle")
	game.hud.merchant_panel.refresh()
	await _wait(800)
	await _shot(dir, "03_bazaar")
	game.structures.open_seal()
	await _wait(800)
	await _shot(dir, "04_seal")
	game.structures.choose(0)
	var ls = game._v3_loading()
	ls.open(2, {"tier_add": 1, "mods": ["hp30"]})
	var m: Dictionary = preload("res://scripts/world/world_gen.gd").generate(77, 48, 48, 8, true, {"run_v3": true, "v3_map": {"kind": "boss", "index": 2}}, 2)
	ls.set_map(m)
	ls.set_progress(0.6)
	await _wait(900)
	await _shot(dir, "05_loading")
	print("V3_UI_SHOT_OK")
	quit()


## Layout dump of a subtree (global rect + minimum size) for the UI_RULES spacing audit.
func _dump_layout(n: Node, depth: int) -> void:
	if n == null or depth > 3: return
	if n is Control:
		var c := n as Control
		print("LAYOUT %s%s vis=%s rect=%s min=%s" % ["  ".repeat(depth), c.name, c.visible, c.get_global_rect(), c.get_combined_minimum_size()])
	for ch in n.get_children(): _dump_layout(ch, depth + 1)
