extends SceneTree
## Isolate the map's first world update from first-wave spawning; headless diagnostic only.
func _initialize() -> void:
	_run.call_deferred()
func _disable(n: Node) -> void:
	n.set_process(false)
	for c in n.get_children(): _disable(c)
func _run() -> void:
	var game = load("res://tools/crowd_cpu_game.gd").new()
	root.add_child(game)
	_disable(game)
	game.sandbox = true; game.paused = false; game.speed = 3.0
	for y in range(game.world_rt.vis.rect.position.y,game.world_rt.vis.rect.end.y):
		for x in range(game.world_rt.vis.rect.position.x,game.world_rt.vis.rect.end.x): game.world_rt.vis.explore(Vector2i(x,y))
	var stamp := Time.get_ticks_usec()
	game.world_rt.process(0.05/3.0,0.0)
	var world_us := Time.get_ticks_usec()-stamp
	game.cpu.clear()
	game.start_wave()
	stamp = Time.get_ticks_usec()
	game._process(0.05/3.0)
	game.vfx._process(0.05/3.0)
	game.hud._process(0.05/3.0)
	var result := {"world_first_update_ms":world_us/1000.0,"wave_first_step_after_world_ms":(Time.get_ticks_usec()-stamp)/1000.0,"spawn_us":game.cpu.get("_spawn",0),"spawned":game.enemies.size()}
	var f := FileAccess.open("res://tests/artifacts/cpu_crowd/boot.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"  "))
	print("CROWD_BOOT ",JSON.stringify(result))
	game.combat.minis.combat = null
	root.remove_child(game); game.free()
	quit()
