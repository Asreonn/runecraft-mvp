extends SceneTree
## Precalculated wave states (BA2 Phase 2): the game's own wave generation and enemy stat scaling for
## every map / wave of one run seed under the active override (RUNECRAFT_BALANCE_OVERRIDE). No combat.
##   godot --headless --path . --script res://tools/phase2_waves.gd -- --seed 3 --maps 3 --out OUT.json
const Enemy := preload("res://scripts/enemy.gd")
const Threat := preload("res://scripts/camp_threat.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ""
	var run_seed := 3
	var maps := 3
	for i in range(0, args.size() - 1):
		match args[i]:
			"--out": out = args[i + 1]
			"--seed": run_seed = int(args[i + 1])
			"--maps": maps = int(args[i + 1])
	seed(run_seed)
	var g = load("res://tools/player_game.gd").new()
	g.player_seed = run_seed
	g.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(g)
	var types: Dictionary = Enemy.get_types(g.spec)
	var threat: Dictionary = Threat.get_threat_values(g.spec)
	var result := {"schema": 1, "seed": run_seed, "override": OS.get_environment("RUNECRAFT_BALANCE_OVERRIDE"),
		"economy": {"mana_regen_per_s": g.mana_regen, "start": g.spec.economy.get("start", {}),
			"mana_per_kill": g.spec.economy.get("mana_per_kill", 8.0)},
		"v2": bool(g.spec.waves.get("enemy_system_v2", false) or g.spec.waves.get("use_camp_templates", false)),
		"waves": []}
	for m in range(1, maps + 1):
		g.campaign.run.map_index = m
		var last: int = maxi(25, g.camps.last_wave())
		for n in range(1, last + 1):
			var kinds: Array = g.wave_schedule(n)[0]
			var counts := {}
			for k in kinds: counts[k] = int(counts.get(k, 0)) + 1
			var per := {}
			var tot := {"hp": 0.0, "ehp": 0.0, "shield": 0.0, "mana": 0.0, "stones": 0, "threat": 0.0}
			for k in counts:
				var t: Dictionary = types[k]
				var base: float = g.wave_hp(n) * g.campaign.multiplier(n, "hp", k == "boss")
				var st: Dictionary = Enemy.scaled_stats(t, base, g.spec, n, m)
				var armor: float = clampf(float(st.armor), 0.0, minf(0.95, float(st.get("armor_cap", 0.95))))
				var c: int = counts[k]
				var mana: float = float(t.get("mana", g.spec.economy.get("mana_per_kill", 8.0)))
				per[k] = {"count": c, "hp": st.hp, "armor": armor, "shield": st.shield, "speed": st.speed,
					"control_resist": st.control_resist, "aura": not st.aura.is_empty(), "support": not st.support.is_empty(),
					"mana": mana, "stones": int(t.stones)}
				tot.hp += c * float(st.hp)
				tot.ehp += c * (float(st.hp) / maxf(0.05, 1.0 - armor) + float(st.shield))
				tot.shield += c * float(st.shield)
				tot.mana += c * mana
				tot.stones += c * int(t.stones)
				tot.threat += c * float(threat.get(k, 1.0))
			result.waves.append({"map": m, "wave": n, "camp": g.camps.owner(n) + 1, "boss": g.campaign.boss_wave(n),
				"count": kinds.size(), "kinds": per, "total": tot, "clear_mana": g.wave_clear_reward(n)})
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "\t"))
	f.close()
	root.remove_child(g)
	g.free()
	print("PHASE2_WAVES_OK ", out)
	quit()
