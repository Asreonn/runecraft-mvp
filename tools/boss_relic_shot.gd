extends SceneTree
## Camp-warlord relic screen capture (Claude 2026-11-27, ui/relic_reward.gd): opens a final-boss offer holding one
## common, one epic and one legendary relic in the real game and saves the deal / flip / rarity-light frames, the
## picked state and the HUD relic belt.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/boss_relic_shot.gd -- DIR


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
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for _f in 30:
		await process_frame
	if game.unlocks != null:
		game.unlocks.all_open = true
	var A := preload("res://scripts/artifacts.gd")
	var pick := {}
	for id in A.known_ids():
		var r := str(A.data().artifacts[id].rarity)
		if not pick.has(r):
			pick[r] = id
	game.artifacts.add(str(pick.rare))
	game.structures.meta().bosses["30"] = {"offers": [], "picked": "", "artifact_ids": [], "artifact_done": false, "artifact_source": "boss_final"}
	game.structures._open_artifact([pick.common, pick.epic, pick.legendary], "boss_final", {"boss": "30"})
	var t0 := Time.get_ticks_msec()
	for at in [0.25, 0.55, 0.95, 1.35, 1.85, 2.6]:
		while Time.get_ticks_msec() - t0 < int(at * 1000.0):
			await process_frame
		await _shot(dir, "reveal_%03d" % int(at * 100.0))
	var rr = game.hud.structure_decision.relic
	rr._select(2)
	await _wait(450)
	await _shot(dir, "picked")
	rr._take()
	await _wait(300)
	var HA := preload("res://ui/hud_armory.gd")
	HA.refresh(game.hud)
	HA.relic_menu(game.hud, game.hud.get_meta("artifact_slots")[1])
	await _wait(300)
	await _shot(dir, "belt")
	print("BOSS_RELIC_SHOT_OK")
	quit()
