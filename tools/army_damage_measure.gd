extends "res://tools/sandbox.gd"
## Controlled, fixed-placement standard waves, independent of purchases and survival.
## Inherits the existing sandbox tower placement and spec-override path.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var mode := OS.get_environment("RUNE_BALANCE_MODE")
	var builds := {
		"single": ["light2", "light2", "light2", "light2", "light2", "light2", "light2", "light2"],
		"area": ["meteor3", "meteor3", "meteor3", "meteor3", "meteor3", "meteor3", "meteor3", "meteor3"],
		"field": ["fire3", "fire3", "fire3", "fire3", "fire3", "fire3", "fire3", "fire3"],
		"mixed": ["light2", "meteor3", "light2", "meteor3", "light2", "meteor3", "light2", "meteor3"]}
	var rows := []
	for archetype in builds:
		if OS.get_environment("RUNE_BUILD_ONLY") != "" and archetype != OS.get_environment("RUNE_BUILD_ONLY"): continue
		game = load("res://tools/army_balance_game.gd").new()
		root.add_child(game)
		game.combat.minis.combat = null
		game.combat = load("res://tools/army_damage_audit.gd").new(game, game.spec)
		game.set_process(false); game.vfx.set_process(false)
		game.sandbox = true; game.mana = 1e9; game.stones = 1000000; game.speed = 1.0
		var list := []
		var recipes: Array = builds[archetype]
		for i in recipes.size(): list.append({"recipe": recipes[i], "class": "sharpshooter", "rarity": "common", "at": 3.0 + i * 2.0})
		var placed := _place_towers(list)
		if placed.size() != recipes.size(): quit(2); return
		game.wave = 0; game.wave_state = "build"; game.countdown = 0.0
		for n in range(1, 16):
			var damage0: float = game.combat.damage_real
			var killed0: int = game.combat.stats.get("kill", 0)
			var leaked0: int = game.combat.stats.get("leak", 0)
			var begin: float = game.now
			var delivery0: Dictionary = game.combat.delivery.duplicate()
			game.start_wave()
			var frames := 0
			var by_role := {"single": 0.0, "area": 0.0, "field": 0.0}
			while game.wave_state != "build" and frames < 12000:
				game._process(0.05); game.vfx._process(0.05)
				for tower in placed:
					var role := "area" if str(game.rl.canonical(tower.rune)).begins_with("meteor") else ("field" if archetype == "field" else "single")
					for hit in game.dmg_log.get(tower.tid, []):
						if is_equal_approx(float(hit[0]), game.now): by_role[role] += float(hit[1])
				frames += 1
				if frames % 100 == 0: await process_frame
			var seconds: float = game.now - begin
			var delivery := {}
			for key in delivery0: delivery[key] = float(game.combat.delivery[key]) - float(delivery0[key])
			var row := {"mode": mode, "archetype": archetype, "wave": n, "total": game.wave_plan_count(n),
				"killed": int(game.combat.stats.get("kill", 0)) - killed0, "leaked": int(game.combat.stats.get("leak", 0)) - leaked0,
				"seconds": seconds, "real_damage": game.combat.damage_real - damage0,
				"real_dps": (game.combat.damage_real - damage0) / maxf(seconds, 0.001), "damage_by_role": by_role,
				"damage_by_delivery": delivery,
				"effective_balance": {"hp_base": game.spec.waves.get("hp_base", 14.0), "hp_growth": game.spec.waves.get("hp_growth", 1.22),
					"depth_damage": game.spec.coefficients.depth_damage, "area_secondary_damage": game.spec.coefficients.get("area_secondary_damage", 1.0)},
				"complete": frames < 12000, "recipes": recipes}
			rows.append(row)
			if not row.complete:
				row["survivors"] = game.enemies.map(func(e): return {"id": e.eid, "kind": e.kind, "s": e.s, "lane": e.lane, "offset": e.lateral_offset, "rank": e.get_meta("army_rank", -1), "hp": e.hp})
			print("ARMY_DAMAGE " + JSON.stringify(row))
			if not row.complete or row.killed + row.leaked != row.total: quit(3); return
		root.remove_child(game); game.combat.minis.combat = null; game.free()
		await process_frame
	var f := FileAccess.open(OS.get_environment("RUNE_BALANCE_OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	quit()
