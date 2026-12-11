extends RefCounted
## Every donor works on every ability (decision 16, kept) under Rune Kit vNext: a grafted summon is a REAL unit
## spawned on EVERY host event with its full lifetime and its own attack in the host element - no node cooldown,
## no "one at a time"; a grafted Meteor Call drops a real meteor per event. Nothing is rejected and no family runs
## "off-carrier" any more. Units still leave with the rune.

const V := preload("res://scripts/dev/vnext_validation.gd")


func run(game, t) -> void:
	t.context = "graft_everywhere/compile"
	var rl = game.rl
	for rid in ["volcano", "golem", "hive", "meteor"]:
		var c: Dictionary = rl.compile_recipe(t.node("fire", 3, {"fire_hit": [t.node(rid, 3)]}))
		t.check(c.rejected.is_empty(), "%s donor: nothing rejected" % rid, str(c.rejected))
		var units: Array = rl.walk(c.ops).filter(func(o): return o.family in rl.SUMMONS and o.params.get("mini", 0))
		var falls: Array = rl.walk(c.ops).filter(func(o): return o.family == "MeteorFall")
		t.check(units.size() + falls.size() >= 1, "%s donor compiles its real unit / meteor" % rid)
		for u in units:
			var dmg: Array = u.slots.get("attack", []).filter(func(o): return o.family == "Damage")
			var native_el: String = str(rl.spec.runes[rid].element)
			t.check(not dmg.is_empty() and str(dmg[0].params.element) == native_el, "%s unit attacks in its native Mode B element (K-V4-02)" % rid)
			t.check(not u.params.has("icd"), "%s unit has no node cooldown" % rid)
		t.check(rl.describe(c).find("Summons cannot") < 0, "%s: no 'cannot be grafted' text" % rid)
	# Water G3 exports Hydrostatic Head since 2026-12-02 (push retired): a donor on a burn tick compiles cleanly; ticks are
	# not direct hits, so the reader only counts on direct hits (WATER_MIGRATION.md).
	var oc: Dictionary = rl.compile_recipe(t.node("fire", 3, {"burn": [t.node("water", 3)]}))
	var reader: Array = rl.walk(oc.ops).filter(func(o): return o.family == "HeadReader")
	t.check(oc.rejected.is_empty() and reader.size() == 1 and rl.walk(oc.ops).filter(func(o): return o.family == "ForceMove").is_empty(), "Water G3 on a burn tick exports one Head reader, no ForceMove (push retired)")
	var ok: Array = rl.check_graft("golem2", "stone_skin", "electric3")
	t.check(ok[0], "craft table accepts Electric on Golem's Stone Skin", str(ok[1]))

	for rid in ["volcano", "golem", "hive", "meteor"]:
		t.context = "graft_everywhere/runtime/" + rid
		game = await t.fresh_game()
		t.fill(game, false)
		var tower = t.build(game)
		if tower == null:
			continue
		var pick: String = {"volcano": "lava_blob", "golem": "golem_punch", "hive": "beetle_bite", "meteor": "meteor_strike"}[rid]
		tower.call("set_rune", game.rl.parse("fire3{fire_hit:[%s3:%s]}" % [rid, pick]))
		V.reset(game)
		var es: Array = V.enemies(game, 2, 6.0, 0.3)
		var cb = game.combat
		t.check(tower.summon == null, "a grafted unit never becomes the tower's own summon")
		for i in 3:
			cb.run_event(tower.hit_ops, es[0], es[0].tile_pos(), tower.root_ctx())
		if rid == "meteor":
			t.check(cb.stats.get("meteor.graft.scheduled", 0) == 3, "three hits drop three meteors")
			V.advance(game, 1.0, 0.1)
			t.check(cb.stats.get("meteor.graft.impact", 0) + cb.stats.get("meteor.graft.miss", 0) == 3, "all three land")
			continue
		t.check(cb.minis.list.size() == 3, "three hits spawn three live %s units" % rid, str(cb.minis.list.size()))
		var hp0: float = es[0].hp
		V.advance(game, 4.0, 1.0 / 30.0, true)
		t.check(es[0].hp < hp0, "the grafted %s attacks" % rid, "hp %.1f → %.1f" % [hp0, es[0].hp])
		var node: Node = cb.minis.list[0].node if not cb.minis.list.is_empty() else null
		var ref = weakref(node) if node != null else null
		tower.call("set_rune", t.node("fire", 1))
		await t.flush_summons()
		t.check(cb.minis.list.is_empty(), "the %s units leave with the rune" % rid)
		t.check(ref == null or ref.get_ref() == null, "their nodes are freed")
	t.finish()
