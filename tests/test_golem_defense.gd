extends RefCounted

func _enemy(g, pos: Vector3, kind := "normal"):
	g._spawn(kind)
	var e = g.enemies.back()
	e.global_position = pos
	e.hp = 1000000.0
	e.max_hp = e.hp
	e.armor = 0.0
	return e

func _state(g, recipe: String, pos: Vector3, tower := 70) -> Dictionary:
	var c: Dictionary = g.rl.compile_recipe(recipe)
	var summon: Dictionary = c.ops.filter(func(o): return o.family == "SummonGolem" and int(o.depth) == 0)[0]
	var s := {"node": g.vfx.summon("summons/golem.glb", pos, 1.0), "pos": pos}
	g.combat.golem_defense.start(s, summon.params, c.ops, summon.slots.get("intercept", []))
	return s

func run(g, t) -> void:
	g.wave = 1
	var cb = g.combat
	var defense = cb.golem_defense
	var p := Vector3(2, 0, 2)
	for old in g.enemies: old.alive = false
	var e = _enemy(g, p)
	var s := _state(g, "golem1", p)
	t.check(is_equal_approx(s.hp, 60.0), "G1 authored HP at W1 M1")
	t.check(is_equal_approx(e.contact_dps, 1.0), "normal contact DPS from spec")
	var enemy_s: float = e.s
	defense.step(s, 1.0, 70, 1.0)
	t.check(is_equal_approx(s.hp, 59.0), "touch deals DPS times dt")
	t.check(e.s == enemy_s and e.global_position == p, "contacts never alter enemy movement")
	var bar: Node3D = s.node.get_node("SummonHealth")
	t.check(bar.visible and s.node.get_meta("damage_flash_until", 0.0) > g.now, "damaged summon bar and flash exist")
	e.global_position = p + Vector3(1.01, 0, 0)
	defense.step(s, 1.0, 70, 1.0)
	t.check(is_equal_approx(s.hp, 59.0), "outside punch reach cannot deal contact damage")
	e.global_position = p
	e.frozen_until = g.now + 1.0
	defense.step(s, 1.0, 70, 1.0)
	t.check(is_equal_approx(s.hp, 59.0), "frozen attacker cannot attack")
	e.frozen_until = -1.0
	e.stun_until = g.now + 1.0
	defense.step(s, 1.0, 70, 1.0)
	t.check(is_equal_approx(s.hp, 59.0), "stunned attacker cannot attack")
	e.stun_until = -1.0
	e.leaked = true
	defense.step(s, 1.0, 70, 1.0)
	t.check(is_equal_approx(s.hp, 59.0), "leaked attacker cannot attack")
	e.leaked = false
	var armored := _state(g, "golem3", p)
	defense.step(armored, 1.0, 71, 1.0)
	var skin: float = float(g.rl.grade_stats("golem", 3).armor)
	t.check(is_equal_approx(armored.hp, 90.0 - (1.0 - skin)), "stone skin reduces incoming contact by its grade's share")
	var lethal := _state(g, "golem2{stone_skin:[fire1:fire_hit]}", p)
	var other = _enemy(g, p + Vector3(1.1, 0, 0))
	e.hp = 1.0
	cb.stats.clear()
	cb.minis.icd.clear()
	defense.step(lethal, 0.1, 72, 1.0)
	t.check(not e.alive and other.hp == 1000000.0, "DAMAGED graft hits attacker only and can kill")
	t.check(cb.stats.get("golem.defense_trigger", 0) == 1, "DAMAGED starts one admitted defense event")
	# Player save recipe: poison on stone skin, nested cold on its tick.
	e = _enemy(g, p)
	s = _state(g, "golem3{stone_skin:[poison4{poison_tick:[ice2]}]}", p)
	cb.minis.icd.clear()
	cb.stats.clear()
	defense.step(s, 0.1, 73, 1.0)
	t.check(e.has("poison") and not other.has("poison"), "stone skin poison attaches to attacker")
	# The status runtime advances the nested donor under its usual event budget and ICD.
	cb.tick_statuses(e, 1.0)
	t.check(e.has("slow") or cb.stats.get("status.slow", 0) > 0, "nested poison tick delivers G2 chill")
	var triggers: float = cb.stats.get("golem.defense_trigger", 0)
	defense.step(s, 0.1, 73, 1.0)
	t.check(cb.stats.get("golem.defense_trigger", 0) == triggers, "same attacker cannot repeat the defense reaction inside its contact window")
	t.check(cb.stats.get("golem.defense_rate_limited", 0) == 1, "blocked repeat is recorded for this attacker")
	g.now += 2.01
	defense.step(s, 0.1, 73, 1.0)
	t.check(cb.stats.get("golem.defense_trigger", 0) == triggers + 1, "same attacker can react again after the contact window")
	var intercept := _state(g, "golem4{intercept:[fire1:fire_hit]}", p)
	cb.stats.clear()
	var intercept_hp_before: float = e.hp
	defense.step(intercept, 0.1, 74, 1.0)
	t.check(e.hp < intercept_hp_before and cb.stats.get("golem.defense_trigger", 0) == 1, "Intercept graft reacts to incoming body contact")
	defense.step(intercept, 0.1, 74, 1.0)
	t.check(cb.stats.get("golem.defense_trigger", 0) == 1, "Intercept reaction also obeys one reaction per attacker window")
	var cycle_before: float = cb.stats.get("golem.defense_trigger", 0)
	e.global_position = p + Vector3(4, 0, 0)
	defense.step(intercept, 0.1, 74, 1.0)
	e.global_position = p
	defense.step(intercept, 0.1, 74, 1.0)
	t.check(cb.stats.get("golem.defense_trigger", 0) == cycle_before, "leaving contact cannot reset the same attack cycle")
	g.now += 1.01
	e.frozen_until = -1.0
	e.stun_until = -1.0
	cb.minis.hold(e, 0.2, 74, "hold.test", {"slots": {"intercept": intercept.intercept_reactions}}, intercept)
	cb.minis.hold(e, 0.2, 74, "hold.test", {"slots": {"intercept": intercept.intercept_reactions}}, intercept)
	t.check(cb.stats.get("golem.defense_trigger", 0) == cycle_before + 1, "successful Intercept hold delivers once per attacker cycle")
	# Dead golem immediately leaves gameplay and cannot swing on the death step.
	for old in g.enemies: old.alive = false
	var tower = t.build(g)
	tower.set_rune(t.node("golem", 3))
	var at: Vector3 = tower.global_position
	e = _enemy(g, at)
	tower.timer = 0.0
	tower._golem(0.0)
	t.check(tower.entity != null and tower.entity.has("hp"), "native golem spawn owns HP")
	var original: Dictionary = tower.entity
	original.pos = at
	original.hp = 0.01
	var old_attacks: int = tower.attacks
	tower._golem(0.1)
	t.check(tower.entity == null and is_equal_approx(tower.timer, 1.5), "zero HP unsummons early with normal cooldown")
	t.check(not original.node.is_in_group("summons") and original.node.get_meta("unsummoning", false), "death begins visual unsummon immediately")
	t.check(tower.attacks == old_attacks and not original.alive, "dead golem never punches")
	tower.set_rune(t.node("golem", 1, {"golem_punch": [t.node("fire", 1)]}))
	e = _enemy(g, at)
	tower.timer = 0.0
	tower._golem(0.0)
	var relay_fire_ops: Array = tower.hit_ops + tower.summon.slots.get("attack", [])
	t.check(g.rl.walk(relay_fire_ops).any(func(op): return op.family == "Damage" and op.params.element == "fire"), "native Golem attack graft remains attached to its body")
	var relay_hp_before: float = e.hp
	cb.minis.relay_attack({"native_owner": tower}, e, cb.ctx_new(tower.tid))
	t.check(e.hp < relay_hp_before, "native Relay strike lands from the living Golem body")
	# Mini whole donors retain armor and defense branches; selected punch does not invent stone skin.
	for old in g.enemies: old.alive = false
	e = _enemy(g, p)
	# V4 (K-V4-09): Mode C prepares a Golem carrying its Stone Skin graft; Mode B (G1) summons it intact.
	var mini_prog: Dictionary = g.rl.compile_recipe("fire3{fire_hit:[golem3=(golem3{stone_skin:[poison2]}):golem_punch]}")
	var mini: Dictionary = mini_prog.ops.filter(func(o): return o.family == "SummonGolem")[0]
	t.check(mini.slots.incoming.size() == 1 and not mini.slots.incoming[0].slots.defense.is_empty(), "grafted golem keeps its incoming modifier and defense grafts")
	cb.minis.spawn(mini, e, e.tile_pos(), cb.ctx_new(81))
	var m: Dictionary = cb.minis.list.back()
	m.pos = p
	m.node.position = p
	var hp_before: float = m.hp
	cb.minis.icd.clear()
	cb.minis.step(0.1)
	t.check(m.hp < hp_before and e.has("poison"), "mini takes contact and retaliates with its own branch")
	m.hp = 0.01
	cb.minis.step(0.1)
	t.check(not cb.minis.list.has(m) and not m.node.is_in_group("summons"), "mini death removes state and unsummons")
	var picked: Dictionary = g.rl.compile_recipe("fire3{fire_hit:[golem3:golem_punch]}")
	var picked_mini: Dictionary = picked.ops.filter(func(o): return o.family == "SummonGolem")[0]
	t.check(picked_mini.slots.get("incoming", []).size() == 1 and picked_mini.slots.incoming[0].family == "ModifyIncomingDamage", "Mode B punch mini brings Golem G3 native stone skin (K-V4-09)")
	var saved_locale: String = g.rl.locale_id
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		var description: String = g.rl.op_text(picked_mini)
		t.check(description.contains(g.rl._f(picked_mini.params.hp)) and description.contains("zero health" if lang == "en" else "canı biterse"), "mini tooltip explains HP and early fade in " + lang)
	g.rl.set_locale("res://scripts/locale/%s.json" % saved_locale)
	# The defense carrier's explicit 2s floor also covers the generic field family's 0.25s exception.
	var field_program: Dictionary = g.rl.compile_recipe("golem3{stone_skin:[fire3:fire_trail]}")
	var field: Dictionary = g.rl.walk(field_program.ops).filter(func(o): return o.family == "CreateGroundField")[0]
	t.check(not field.params.has("off_carrier"), "vNext: defense fields have no carrier cooldown")
	# Both sides of contact use identical normal HP ratio, including table and map growth.
	var scale_rows: Array = []
	for map_index in [1, 2, 3]:
		g.campaign.run.map_index = map_index
		for wave in [1, 5, 13, 23, 30]:
			g.wave = wave
			var scale: float = defense.hp_scale()
			var scaled = _enemy(g, p, "brute")
			t.check(is_equal_approx(scaled.contact_dps, float(g.spec.enemies.brute.contact_dps) * scale), "HP/contact scale W%d M%d" % [wave, map_index])
			scale_rows.append({"wave": wave, "map": map_index, "scale": scale})
	var f := FileAccess.open("res://tests/artifacts/golem-defense-scales.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(scale_rows))
	g.campaign.run.map_index = 1
	g.wave = 1
	# Persist the recipe/progression; ephemeral summons are intentionally absent from save v10.
	var recipe: Dictionary = t.node("golem", 3, {"stone_skin": [t.node("poison", 4, {"poison_tick": [t.node("ice", 2)]})]})
	tower.set_rune(recipe)
	var raw: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	var saved_version: int = raw.version
	var restored = await t.fresh_game()
	t.check(restored.restore(raw), "golem defense save restores")
	var loaded = restored.towers[0]
	t.check(loaded.rune == recipe and loaded.entity == null, "save retains nested defense recipe and no ephemeral unit")
	t.check(restored.SAVE_VERSION == saved_version, "save schema/version unchanged")
	restored.wave = 1
	for old in restored.enemies: old.alive = false
	_enemy(restored, loaded.global_position)
	loaded.timer = 0.0
	loaded._golem(0.0)
	t.check(loaded.entity != null and is_equal_approx(loaded.entity.hp, loaded.entity.max_hp), "loaded recipe summons fresh full-health golem")
	t.finish()
