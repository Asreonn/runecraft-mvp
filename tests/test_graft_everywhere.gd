extends RefCounted
## Decision 16: every donor works on every ability. Grafted summons spawn mini summons (bounded: one per graft
## node at a time, cooldown, they leave with the rune); off-carrier ops run at most once per cooldown per tower.

func run(game, t) -> void:
	t.context = "graft_everywhere/compile"
	var rl = game.rl
	for rid in ["volcano", "golem", "hive", "meteor"]:
		var c: Dictionary = rl.compile_recipe(t.node("fire", 3, {"fire_hit": [t.node(rid, 3)]}))
		var mini: Array = rl.walk(c.ops).filter(func(o): return o.family in rl.SUMMONS and o.params.get("mini", 0))
		t.check(c.rejected.is_empty(), "%s donor: nothing rejected" % rid, str(c.rejected))
		t.check(mini.size() == 1, "%s donor compiles one mini summon" % rid)
		if mini.size() == 1:
			var nat: Array = mini[0].params.get("native", [])
			t.check(nat.size() == 1 and float(nat[0].amount) > 0.0, "%s mini summon carries the donor's damage" % rid)
			t.check(float(mini[0].params.icd) > float(mini[0].params.get("life", 0.0)), "%s cooldown outlives the mini summon" % rid)
		t.check(rl.describe(c).find("Summons cannot") < 0, "%s: no 'cannot be grafted' text" % rid)
	var oc: Dictionary = rl.compile_recipe(t.node("fire", 3, {"burn": [t.node("water", 3)]}))
	var push: Array = rl.walk(oc.ops).filter(func(o): return o.family == "ForceMove")
	t.check(oc.rejected.is_empty() and push.size() == 1 and float(push[0].params.get("off_carrier", 0)) > 0.0,
		"push on a burn tick runs off-carrier instead of being rejected")
	var ok: Array = rl.check_graft("golem2", "stone_skin", "electric3")
	t.check(ok[0], "craft table accepts Electric on Golem's Stone Skin", str(ok[1]))

	for rid in ["volcano", "golem", "hive", "meteor"]:
		t.context = "graft_everywhere/runtime/" + rid
		game = await t.fresh_game()
		t.fill(game, false)
		var tower = t.build(game)
		if tower == null:
			continue
		tower.call("set_rune", t.node("fire", 3, {"fire_hit": [t.node(rid, 3)]}))
		game.call("start_wave")
		game.call("_spawn", "normal")
		var enemy = game.enemies.back()
		enemy.position = tower.position + Vector3(0, 0, 2)
		enemy.hp = 999999.0
		var minis = game.combat.minis
		var spawned_before := int(minis.spawned.get(rid, 0))
		var mini_op: Array = tower.hit_ops.filter(func(o): return o.params.get("mini", 0))
		if not t.check(mini_op.size() == 1, "the grafted summon stays in the tower's hit ops"):
			continue
		t.check(tower.summon == null, "a grafted summon never becomes the tower's own summon")
		game.combat.run_event(tower.hit_ops, enemy, enemy.tile_pos(), tower.root_ctx())
		t.check(int(minis.spawned.get(rid, 0)) == spawned_before + 1, "a hit spawns a mini %s" % rid)
		game.combat.run_event(tower.hit_ops, enemy, enemy.tile_pos(), tower.root_ctx())
		t.check(int(minis.spawned.get(rid, 0)) == spawned_before + 1, "the next hit within the cooldown spawns none")
		if rid == "meteor":
			t.check(minis.list.is_empty(), "a mini meteor is a single impact, not a standing summon")
			continue
		t.check(minis.list.size() == 1, "one mini %s alive" % rid)
		var hp0: float = enemy.hp
		for i in 120:                                   # the suite keeps the simulation paused: step by hand
			minis.step(1.0 / 30.0)
			game.vfx._update_movers(1.0 / 30.0)         # lava blobs land through the VFX movers
			game.now += 1.0 / 30.0
		t.check(enemy.hp < hp0, "the mini %s attacks" % rid, "hp %.1f → %.1f" % [hp0, enemy.hp])
		var node: Node = minis.list[0].node if not minis.list.is_empty() else null
		var ref = weakref(node) if node != null else null
		tower.call("set_rune", t.node("fire", 1))
		await t.flush_summons()
		t.check(minis.list.is_empty(), "the mini %s leaves with the rune" % rid)
		t.check(ref == null or ref.get_ref() == null, "its node is freed")
	t.finish()
