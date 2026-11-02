extends RefCounted

func run(game, t) -> void:
	for case in [["volcano", "wide_eruption"], ["golem", "ground_slam"], ["hive", "brood"], ["hive", "swarm_focus"]]:
		game = await t.fresh_game()
		t.fill(game, false)
		var tower = t.build(game)
		if tower == null:
			continue
		tower.set_rune(game.rl.parse("fire5{fire_hit:[%s5:%s{%s:[ice2:chill]}]}" % [case[0], case[1], case[1]]))
		game.start_wave()
		game._spawn("normal")
		var enemy = game.enemies.back()
		enemy.position = tower.position + Vector3(0, 0, 2)
		enemy.hp = 999999.0
		var ops: Array = tower.hit_ops.filter(func(o): return o.params.get("mini", 0))
		game.combat.run_event(ops, enemy, enemy.tile_pos(), tower.root_ctx())
		var minis = game.combat.minis
		if not t.check(minis.list.size() == 1, "%s selected mini spawns" % case[1]):
			continue
		var mini: Dictionary = minis.list[0]
		var slot: String = game.rl.picked_slot(case[0], case[1])
		t.check(mini.op.slots.has(slot), "%s nested payload belongs to mini summon" % case[1])
		mini.pos = enemy.position
		mini.cd = 0.0
		if case[0] == "golem":
			game._spawn("normal")
			var other = game.enemies.back()
			other.position = enemy.position
			other.hp = 999999.0
			mini.n = int(mini.P.slam_every) - 1
			var hp: float = other.hp
			minis.step(0.01)
			t.check(other.hp < hp, "selected ground slam damages adjacent target")
			t.check(other.has("slow"), "selected slam delivers nested chill")
		elif case[0] == "volcano":
			var hp: float = enemy.hp
			minis.step(0.01)
			for i in 60:
				game.vfx._update_movers(1.0 / 30.0)
			var multi_damage: float = hp - enemy.hp
			t.check(multi_damage > 0.0, "selected wide eruption delivers blobs")
			t.check(enemy.has("slow"), "selected extra blob delivers nested chill")
			mini.P["blobs"] = 1
			mini.cd = 0.0
			hp = enemy.hp
			minis.step(0.01)
			for i in 60:
				game.vfx._update_movers(1.0 / 30.0)
			t.check(multi_damage > (hp - enemy.hp) * 1.5, "selected wide eruption delivers more than one blob")
		elif case[1] == "brood":
			mini.bpos = enemy.position
			minis.step(0.01)
			t.check(enemy.has("slow"), "selected brood birth delivers nested chill")
			for i in 4:
				if not enemy.alive:
					game._spawn("normal")
					enemy = game.enemies.back()
					enemy.position = mini.bpos
				enemy.hp = 0.01
				mini.t = enemy
				mini.cd = 0.0
				minis.step(0.01)
			t.check(mini.children.size() == int(game.spec.budgets.extra_beetles_from_brood), "selected brood creates children up to existing cap")
		else:
			minis.step(0.01)
			t.check(mini.mark == enemy, "selected swarm focus acquires shared marked target")
			t.check(enemy.has("slow"), "selected focus mark delivers nested chill")
		minis.clear()
		await t.flush_summons()
		t.check(minis.list.is_empty(), "selected mini cleanup")
	t.finish()
