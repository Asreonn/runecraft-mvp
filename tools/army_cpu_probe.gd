extends "res://tools/sandbox.gd"
## Deterministic REAL runtime waves; fixed placements, common unmodified towers.
## Inclusive instrumentation costs are included; nested CPU categories overlap.
## RUNE_CPU_BASELINE=1 chooses the historical lanes snapshot. RUNE_AP_OUT is required.
const Audit := preload("res://tools/army_cpu_combat.gd")
const WAVES := [25]
const DT := 1.0 / 60.0
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var spec_path := OS.get_environment("RUNE_AP_SPEC")
	if spec_path == "": spec_path = "res://data/rune_mechanics_v1.json"
	var source_hashes := {}
	for path in [spec_path, "res://scripts/game.gd", "res://scripts/combat.gd", "res://scripts/rune_lib.gd", "res://scripts/enemy_lanes.gd", "res://tools/army_cpu_probe.gd", "res://tools/army_cpu_lanes.gd", "res://tools/army_cpu_combat.gd", "res://tools/army_cpu_baseline_lanes.gd", "res://tools/army_cpu_baseline_profile.gd"]:
		source_hashes[path] = FileAccess.get_sha256(path)
	var rows := []
	for archetype in ["mixed"]:
		game = load("res://scripts/game.gd").new()
		root.add_child(game)
		game.set_process(false); game.vfx.set_process(false)
		game.lanes = load("res://tools/army_cpu_lanes.gd").new(game)
		if OS.get_environment("RUNE_CPU_BASELINE") == "1": game.lanes = load("res://tools/army_cpu_baseline_profile.gd").new(game)
		game.sandbox = true; game.paused = false; game.speed = 1.0
		game.mana = 1e9; game.stones = 1000000
		if spec_path != "res://data/rune_mechanics_v1.json":
			game.rl = load("res://scripts/rune_lib.gd").new(spec_path)
			game.spec = game.rl.spec
		game.combat.minis.combat = null
		game.combat = Audit.new(game, game.spec)
		if game.world_rt != null:
			for y in range(game.world_rt.vis.rect.position.y, game.world_rt.vis.rect.end.y):
				for x in range(game.world_rt.vis.rect.position.x, game.world_rt.vis.rect.end.x): game.world_rt.vis.explore(Vector2i(x,y))
		var length: float = game.wb.curve.get_baked_length() * 0.5
		var list := []
		for i in 8: list.append({"recipe": "light1", "class": "sharpshooter", "rarity": "common", "at": maxf(3.0, length - 20.0) + i * 2.0})
		var placed := _place_towers(list)
		if placed.size() != 8: quit(2); return
		for n in WAVES:
			var grade: int = mini(5, 1 + (n - 1) / 5)
			var recipes := []
			for i in placed.size():
				var rid := "light" if archetype == "single" else ("meteor" if archetype == "area" else "fire")
				if archetype == "mixed": rid = ["light", "meteor", "fire", "electric"][i % 4]
				var recipe := rid + str(grade)
				placed[i].set_rune(game.rl.parse(recipe)); placed[i].timer = 0.0
				recipes.append(recipe)
			game.combat.stats.clear(); game.combat.samples.clear(); game.combat.born.clear()
			game.wave = n - 1; game.wave_state = "build"; game.countdown = 0.0
			var damage0: float = game.combat.damage_real
			var begin: float = game.now
			game.start_wave()
			var frames := 0
			var alive_samples := []
			var frame_us := []
			var person_time := 0.0
			var frozen_time := 0.0
			while game.wave_state != "build" and frames < 12000:
				for e in game.enemies:
					if e.alive and not e.leaked:
						person_time += DT
						if game.now < e.frozen_until: frozen_time += DT
				var tick := Time.get_ticks_usec()
				game._process(DT); game.vfx._process(DT)
				frame_us.append(Time.get_ticks_usec() - tick)
				alive_samples.append(game.enemies.size())
				frames += 1
				if game.to_spawn.is_empty() and game.enemies.is_empty(): break
				if frames % 100 == 0: await process_frame
			alive_samples.sort(); frame_us.sort()
			var stats: Dictionary = game.combat.stats.duplicate()
			var elapsed: float = game.now - begin
			var row := {"wave": n, "archetype": archetype, "grade": grade, "recipes": recipes,
				"total": game.wave_plan_count(n), "killed": stats.get("kill",0), "leaked": stats.get("leak",0),
				"complete": game.to_spawn.is_empty() and game.enemies.is_empty() and int(stats.get("kill", 0) + stats.get("leak", 0)) == game.wave_plan_count(n), "simulation_seconds": elapsed,
				"alive_median": alive_samples[alive_samples.size()/2], "alive_peak": alive_samples.back(),
				"process_ms_median": frame_us[frame_us.size()/2] / 1000.0,
				"process_ms_p95": frame_us[int(frame_us.size() * 0.95)] / 1000.0, "process_ms_peak": frame_us.back()/1000.0,
				"real_damage": game.combat.damage_real-damage0, "real_dps": (game.combat.damage_real-damage0)/elapsed,
				"frozen_share": frozen_time/maxf(person_time,0.001), "stats": stats,
				"field_targets_per_tick": float(stats.get("field.hit",0))/maxf(1.0,float(stats.get("field.tick",0))),
				"ttk_by_kind": game.combat.summarize_ttk(), "cpu_lanes_us": game.lanes.timings, "cpu_combat_us": game.combat.timings}
			rows.append(row)
			print("ARMY_FEEL " + JSON.stringify(row))
			if not row.complete or int(row.killed + row.leaked) != int(row.total): quit(3); return
		root.remove_child(game); game.combat.minis.combat = null; game.free()
		await process_frame
	var payload := {"world": str(game.world_kind) if is_instance_valid(game) else OS.get_environment("RUNE_AP_WORLD"), "seed": 3,
		"dt": DT, "spec": spec_path, "rows": rows, "source_hashes": source_hashes, "source_unchanged": true,
		"timing_note": "CPU headless wall process time; 60 Hz simulation steps, no GPU evidence; first spawn/asset loads included"}
	for path in source_hashes:
		if source_hashes[path] != FileAccess.get_sha256(path): payload.source_unchanged = false
	var out_path := OS.get_environment("RUNE_AP_OUT")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(payload,"  ")); f.close(); quit()
