extends "res://tools/sandbox.gd"
## VN3 (user 2026-11-19): measure the builds recovered from the user's lost run (tools/vn3/recover_run_strings.py →
## tests/artifacts/run_recovery_builds.json) on real, fixed-placement standard waves 1..N: kills, leaks, real damage,
## damage per tower, per op uid (rune ability / graft branch) and the CC counters. Classic geometry (fixed placement),
## campaign map 1 scaling. One JSON row per wave on stdout ("RECOVERED_BUILD ...").
##   godot --headless --path . --script res://tools/vn3/recovered_build_probe.gd -- [--waves 25] [--body hunter] [--grade 1]

const Bodies := preload("res://scripts/bodies.gd")
const RECIPES := ["electric5{chain:[fire5:heat_wave],conductive:[ice5:frost_nova]}",
	"water5{wet:[ice5:frost_nova],push:[electric5:conductive]}",
	"fire5{burn:[electric5:chain],fire_trail:[ice5:freeze]}"]


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, fallback: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(name)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else fallback


func _run() -> void:
	var waves := int(_arg("--waves", "25"))
	var body := _arg("--body", "")
	var grade := int(_arg("--grade", "1"))
	seed(int(_arg("--seed", "3")))
	Bodies.legacy_body_hit = "--legacy" in OS.get_cmdline_user_args()                 # same map seed and army draws for every compared run
	game = load("res://tools/army_balance_game.gd").new()
	root.add_child(game)
	game.set_process(false); game.vfx.set_process(false)
	game.sandbox = true; game.mana = 1e9; game.stones = 1000000; game.speed = 1.0
	game.combat.intent_measure = true
	var list := []
	for i in RECIPES.size():
		list.append({"recipe": RECIPES[i], "at": 4.0 + i * 3.0})
	var placed := _place_towers(list)
	if placed.size() != RECIPES.size():
		print("RECOVERED_BUILD_ERROR placement"); quit(2); return
	if body != "":
		for t in placed: t.configure_body(body, grade)
	game.wave = 0; game.wave_state = "build"; game.countdown = 0.0
	for n in range(1, waves + 1):
		var stats0: Dictionary = game.combat.stats.duplicate()
		var real0: float = game.combat.damage_real
		var begin: float = game.now
		game.start_wave()
		var frames := 0
		while game.wave_state != "build" and frames < 16000:
			game._process(0.05); game.vfx._process(0.05)
			frames += 1
			if frames % 200 == 0: await process_frame
		var d := {}
		for k in game.combat.stats:
			var v := float(game.combat.stats[k]) - float(stats0.get(k, 0.0))
			if absf(v) > 1e-6: d[k] = v
		var per_tower := {}
		var per_uid := {}
		var cc := {}
		var events := {}
		for k in d:
			if k.begins_with("intent.real.tower."): per_tower[k.trim_prefix("intent.real.tower.")] = snappedf(d[k], 0.1)
			elif k.begins_with("intent.real.uid."): per_uid[k.trim_prefix("intent.real.uid.")] = snappedf(d[k], 0.1)
			elif k.begins_with("intent.event.uid."): events[k.trim_prefix("intent.event.uid.")] = int(d[k])
			elif k.begins_with("attack.") or k.begins_with("body."):
				cc[k] = d[k]
			elif k in ["freeze", "kill_frozen", "slow", "stun", "push", "shield_hit", "shield_break"] or k.begins_with("status.") or k.begins_with("cc."):
				cc[k] = d[k]
		var row := {"wave": n, "body": body, "grade": grade, "total": game.wave_plan_count(n),
			"killed": int(d.get("kill", 0)), "leaked": int(d.get("leak", 0)), "castle_hp": game.castle_hp,
			"seconds": snappedf(game.now - begin, 0.1), "real_damage": snappedf(game.combat.damage_real - real0, 0.1),
			"per_tower": per_tower, "per_uid": per_uid, "events": events, "cc": cc, "complete": frames < 16000}
		print("RECOVERED_BUILD " + JSON.stringify(row))
		if game.castle_hp <= 0: break
	quit(0)
