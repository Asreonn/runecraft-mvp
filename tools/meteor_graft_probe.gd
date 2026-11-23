extends "res://tools/sandbox.gd"
## One real chain attack, high-HP stationary victims; per-bounce diagnostic, no GPU.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	game.set_process(false); game.hud.set_process(false); game.vfx.set_process(false)
	game.paused = true
	game.sandbox = true
	game.sandbox_hp = 1e8
	game.combat = load("res://tools/meteor_graft_trace_combat.gd").new(game, game.spec)
	var recipe := "electric5{chain:[meteor3:meteor_strike]}"
	var compiled: Dictionary = game.rl.compile_recipe(recipe)
	for i in 6:
		game._spawn("normal", 4.0 + 0.4 * i)
		var e = game.enemies.back()
		e.hp = 1e8; e.max_hp = 1e8; e.armor = 0.0
	var first = game.enemies[0]
	var ctx: Dictionary = game.combat.ctx_new(0, 0, null, 1.0)
	game.combat.run_event(compiled.ops, first, first.tile_pos(), ctx)
	var first_attack: Array = game.combat.trace.duplicate(true)
	game.now = 0.8
	game.vfx._update_movers(0.8)
	var result := {"recipe": recipe, "chain_hits": game.combat.stats.get("prop.ChainTransfer.hit", 0),
		"first_attack": first_attack, "trace": game.combat.trace, "stats": game.combat.stats,
		"spawned": game.combat.minis.spawned, "remaining_budget": ctx.budget.left,
		"spec_sha256": FileAccess.get_sha256("res://data/rune_mechanics_v1.json")}
	var path := OS.get_environment("METEOR_PROBE_OUT")
	if path == "": path = "res://tests/artifacts/meteor_graft/trigger-probe.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  ")); f.close()
	print("METEOR_GRAFT_PROBE " + JSON.stringify(result))
	root.remove_child(game); game.free()
	quit()
