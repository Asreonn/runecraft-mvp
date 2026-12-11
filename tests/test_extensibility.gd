extends RefCounted
## Extensibility proof suite (Phase D3 & D6): verifies that synthetic runes, custom payload/propagator
## families, synthetic tower bodies (reusing built-in mechanics AND custom mechanics), and unimplemented
## planned meta nodes work cleanly through the real compiler, presentation, combat and progression engines
## without modifying central gameplay tables. Restores all registries cleanly on exit.

const Combat := preload("res://scripts/combat.gd")
const CombatPropagators := preload("res://scripts/combat_propagators.gd")
const Bodies := preload("res://scripts/bodies.gd")
const BodyView := preload("res://scripts/body_view.gd")
const Style := preload("res://ui/style.gd")
const Account := preload("res://scripts/meta/account.gd")
const Describe := preload("res://scripts/rune_describe.gd")


func _spawn_at(game, s_tiles: float, hp := 500.0):
	game.sandbox_hp = hp
	game._spawn("normal", s_tiles)
	var e = game.enemies.back()
	e.max_hp = hp
	e.hp = hp
	e.base_speed = 0.0
	return e


func run(game, t) -> void:
	# 1. Spec schema validation across all built-in runes
	var spec_errs: Array[String] = game.rl.validate_spec()
	t.check(spec_errs.is_empty(), "built-in rune spec validates cleanly", str(spec_errs))

	# 2. Register synthetic rune + custom payload + custom propagator (no core-file edits)
	var solar_def := {
		"element": "light",
		"kind": "projectile",
		"buy": "elemental",
		"attack_s": 1.0,
		"grades": {
			"1": {"hit": 20.0, "mark_dmg": 8.0, "echo_frac": 0.5, "echo_range": 2.5},
			"2": {"hit": 30.0, "mark_dmg": 12.0, "echo_frac": 0.6, "echo_range": 3.0},
			"3": {"hit": 40.0, "mark_dmg": 16.0, "echo_frac": 0.7, "echo_range": 3.0},
			"4": {"hit": 50.0, "mark_dmg": 20.0, "echo_frac": 0.8, "echo_range": 3.5},
			"5": {"hit": 60.0, "mark_dmg": 24.0, "echo_frac": 0.9, "echo_range": 3.5},
		},
		"ops": {
			"ray": {"family": "Damage", "amount": "$hit", "element": "@element"},
			"mark": {"family": "SolarMark", "bonus": "$mark_dmg", "element": "@element"},
			"echo": {"family": "SolarEcho", "frac": "$echo_frac", "range": "$echo_range"},
		},
		"abilities": [
			{"id": "solar_ray", "grade": 1, "ops": ["ray"], "slot": "event", "carrier": "projectile_hit"},
			{"id": "solar_flare", "grade": 2, "ops": ["mark", "echo"], "slot": "echo_hit", "carrier": "retarget"},
		],
	}
	var unbound: Array[String] = game.rl.register_rune("solar", solar_def)
	var admission_log := "\n".join(unbound)
	t.check(admission_log.contains("unknown family 'SolarMark'") and admission_log.contains("unknown family 'SolarEcho'")
		and not game.rl.spec.runes.has("solar"), "unregistered families reject the rune with paths", admission_log)
	var wrong: Dictionary = game.rl.spec.runes.ice.duplicate(true)
	wrong.abilities[0].v4.operator = "InvokeNativeAtack"
	var issues: Array[String] = game.rl.register_rune("wrong", wrong)
	t.check("UNRESOLVED_SUPPORT_PROJECTION wrong.ice_hit (operator InvokeNativeAtack)" in issues
		and not game.rl.spec.runes.has("wrong"), "unknown Supporter operator rejects the rune with its ability path", str(issues))
	var hit: Dictionary = game.rl.spec.runes.fire.ops.hit
	var family: String = hit.family
	hit.family = "Dammage"
	var invalid: Dictionary = game.rl.compile_recipe("fire1")
	hit.family = family
	t.check(invalid.get("error", {}).get("code") == "catalog" and str(invalid).contains("fire.ops.hit"),
		"compiler rejects a catalog mutation instead of emitting an undeliverable op", str(invalid))

	Combat.register_payload("SolarMark", func(cb, e, o: Dictionary, ctx: Dictionary, _pos):
		cb.count("ext.solar_mark")
		cb.deal(e, float(o.params.bonus) * float(ctx.power), str(o.params.get("element", "light")), ctx)
	)
	Combat.register_propagator("SolarEcho", func(cb, p: Dictionary, carry: Array, target, pos: Vector2, ctx: Dictionary,
			deferred: Array, visited: Dictionary, _natives: Array, subs: Array, _el: String, scale: float):
		var from: Vector2 = target.tile_pos() if target != null else pos
		var nxt = cb.nearest(from, visited, float(p.params.get("range", 2.5)))
		if nxt == null:
			return
		visited[nxt.eid] = true
		cb.count("prop.SolarEcho.hit")
		var c: Dictionary = cb.child_ctx(ctx, ctx.gen + 1, float(ctx.power) * float(p.params.get("frac", 0.5)) * scale)
		CombatPropagators.transfer(cb, deferred, carry, subs, nxt, c)
	)

	var reg_errs: Array[String] = game.rl.register_rune("solar", solar_def)
	t.check(reg_errs.is_empty(), "synthetic rune registered with its runtime handlers", str(reg_errs))

	# Compile, validate, describe, and check color fallbacks for the synthetic rune
	var recipe := "solar2{solar_flare:[fire2:burn]}"
	var compiled: Dictionary = game.rl.compile_recipe(recipe)
	t.check(not compiled.has("error"), "synthetic grafted rune compiles", str(compiled.get("error", "")))
	t.check(str(compiled.get("canonical", "")) == recipe, "synthetic canonical preserved", str(compiled.get("canonical", "")))
	var desc: String = game.rl.describe(compiled)
	var summary: String = game.rl.rune_summary(compiled)
	t.check(not desc.is_empty() and desc.contains("Solar"), "synthetic rune describe works", desc.left(80))
	t.check(not summary.is_empty(), "synthetic rune summary works")
	t.check(game.rune_colors("solar").has("core"), "synthetic rune color lookup falls back safely")
	t.check(Style.family_tint("solar") == Style.ICON_FG, "Style.family_tint falls back safely for synthetic rune")

	# Execute synthetic rune + grafted donor in real combat
	var tower = t.build(game)
	var e1 = _spawn_at(game, 2.0, 500.0)
	var e2 = _spawn_at(game, 3.0, 500.0)
	var ctx: Dictionary = game.combat.ctx_new(tower.tid, 0, null, 1.0)
	game.combat.run_event(compiled.ops, e1, e1.tile_pos(), ctx)
	t.check(float(game.combat.stats.get("ext.solar_mark", 0.0)) >= 1.0, "custom payload SolarMark executed")
	t.check(float(game.combat.stats.get("prop.SolarEcho.run", 0.0)) == 1.0, "custom propagator SolarEcho executed")
	t.check(float(game.combat.stats.get("prop.SolarEcho.hit", 0.0)) == 1.0, "custom propagator hopped to second enemy")
	t.check(e1.hp < 500.0 and e2.hp < 500.0, "both primary and echoed enemy took damage", "e1=%.1f e2=%.1f" % [e1.hp, e2.hp])
	t.check(float(game.combat.stats.get("graft_trigger", 0.0)) >= 1.0 and e2.has("burn"),
		"grafted burn ran on the SolarEcho hop")

	# Lineage loop guard on custom propagator
	var loop_ctx: Dictionary = game.combat.with_lineage(game.combat.ctx_new(tower.tid), str(compiled.ops[-1].uid))
	var runs_before := float(game.combat.stats.get("prop.SolarEcho.run", 0.0))
	game.combat.run_event([compiled.ops[-1]], e1, e1.tile_pos(), loop_ctx)
	t.check(float(game.combat.stats.get("prop.SolarEcho.run", 0.0)) == runs_before, "lineage guard blocks re-entry for custom propagator")
	t.check(float(game.combat.stats.get("lineage.blocked", 0.0)) >= 1.0, "lineage.blocked counter incremented")

	# 3. Synthetic tower body reusing built-in 'bounce' mechanic (proving zero hardcoded body IDs)
	var prev_instant := Bodies.instant
	Bodies.instant = true
	Bodies.register_body("prism_lance", {
		"name_en": "Prism Lance", "name_tr": "Prizma Mızrağı", "rarity": "rare",
		"damage": 12.0, "aps": 1.0, "dmg_mult": [1.0, 1.2, 1.4, 1.6, 1.8], "aps_mult": [1.0, 1.0, 1.0, 1.0, 1.0],
		"mechanic": "bounce",
		"values": {"bounces": [1, 2, 2, 3, 3], "falloff": 0.75, "range": 3.0},
		"idle": [0.05, 0.02, 1.4, 0.5],
	})
	tower.configure_body("prism_lance", 2)
	tower.set_rune({"rune": "fire", "grade": 1, "grafts": {}})
	var tpos: Vector3 = game.cell_world(tower.cell)
	var b1 = _spawn_at(game, 4.0, 400.0)
	var b2 = _spawn_at(game, 5.0, 400.0)
	b1.global_position = tpos
	b2.global_position = tpos + Vector3(1.5, 0.0, 0.0)
	Bodies.attack(tower, b1, false, 1.0)
	t.check(b1.hp < 400.0 and b2.hp < 400.0, "synthetic bounce body hits primary and bounces using its own values", "b1=%.1f b2=%.1f" % [b1.hp, b2.hp])

	# Verify BodyView reads data-driven idle config cleanly
	var dummy_view := Node3D.new()
	dummy_view.set_meta("body", "prism_lance")
	dummy_view.set_meta("idle_y", 1.0)
	var dummy_idle := Node3D.new()
	dummy_idle.name = "Idle"
	dummy_view.add_child(dummy_idle)
	BodyView.step(dummy_view, 1.0, 0.1)
	t.check(absf(dummy_idle.rotation.y - 0.5) < 0.001, "BodyView reads data-driven idle turn speed from body definition")
	dummy_view.free()

	# Synthetic tower body reusing built-in 'death_wave' mechanic
	Bodies.register_body("soul_bell", {
		"name_en": "Soul Bell", "name_tr": "Ruh Çanı", "rarity": "epic",
		"damage": 10.0, "aps": 1.0, "dmg_mult": [1.0, 1.2, 1.4, 1.6, 1.8], "aps_mult": [1.0, 1.0, 1.0, 1.0, 1.0],
		"mechanic": "death_wave",
		"values": {"wave_frac": [0.25, 0.3, 0.35, 0.4, 0.5], "radius": 3.0},
	})
	tower.configure_body("soul_bell", 1)
	var dw_before := float(game.combat.stats.get("body.death_wave", 0.0))
	var d1 = _spawn_at(game, 1.0, 50.0)
	var d2 = _spawn_at(game, 1.5, 400.0)
	# Move enemies right next to the tower so they are guaranteed inside range_tiles()
	d1.global_position = tpos
	d2.global_position = tpos + Vector3(1.0, 0.0, 0.0)
	game.combat.deal(d1, 200.0, "fire", game.combat.ctx_new(tower.tid))
	t.check(float(game.combat.stats.get("body.death_wave", 0.0)) > dw_before, "synthetic death_wave body fires on nearby kill")
	t.check(d2.hp < 400.0, "synthetic death_wave damaged neighbour enemy", "d2=%.1f" % d2.hp)

	# 4. Synthetic tower body with a custom registered mechanic
	Bodies.register_mechanic("overcharge", {
		"hit_mult": func(_t, _e, _p, _echo): return 2.0,
		"on_hit": func(tw, _e, _ctx): tw.game.combat.count("ext.overcharge_hit"),
	})
	Bodies.register_body("tesla_coil", {
		"name_en": "Tesla Coil", "name_tr": "Tesla Bobini", "rarity": "legendary",
		"damage": 10.0, "aps": 1.0, "dmg_mult": [1.0, 1.2, 1.4, 1.6, 1.8], "aps_mult": [1.0, 1.0, 1.0, 1.0, 1.0],
		"mechanic": "overcharge",
		"values": {},
	})
	tower.configure_body("tesla_coil", 1)
	var oc_target = _spawn_at(game, 6.0, 400.0)
	Bodies.attack(tower, oc_target, false, 1.0)
	t.check(float(game.combat.stats.get("ext.overcharge_hit", 0.0)) == 1.0, "custom body mechanic on_hit executed")
	t.check(oc_target.hp < 400.0, "custom body mechanic dealt amplified rune hit")

	# 5. ST3 skill trees: generic tags, no per-rune node code. A rune's tags come from its spec row (summon = its kind);
	#    build modifiers filter on op context, so a NEW status / rune with the same tags gets the general nodes for free.
	var STree = load("res://scripts/meta/tree_engine.gd")
	var BuildMods = load("res://scripts/meta/build_mods.gd")
	t.check("summon" in STree.rune_tags("golem") and "summon" in STree.rune_tags("hive") and not "summon" in STree.rune_tags("fire") and "element:fire" in STree.rune_tags("fire"), "rune tags are derived from the spec (kind / element)")
	var bm = BuildMods.from_ids(["S00", "SD1"])
	t.check(bm.value("damage", 1.0, {"dot": true, "status": "future_rot", "element": "solar", "rune": "solar", "native": true, "summon": false}) > 1.0, "a DoT node boosts a brand-new DoT status of a new rune automatically")
	t.check(bm.value("damage", 1.0, {"dot": false, "status": "", "element": "solar", "rune": "solar", "native": true, "summon": false}) == 1.0, "…and not its hits")

	# 6. Clean teardown: restore every runtime registry so no state leaks
	Bodies.instant = prev_instant
	Bodies.unregister_body("prism_lance")
	Bodies.unregister_body("soul_bell")
	Bodies.unregister_body("tesla_coil")
	Bodies.unregister_mechanic("overcharge")
	Combat.unregister_payload("SolarMark")
	Combat.unregister_propagator("SolarEcho")
	game.rl.unregister_rune("solar")
	t.check(not game.rl.spec.runes.has("solar"), "synthetic rune cleanly unregistered")
	t.check(not Bodies.has("prism_lance") and not Bodies.has("tesla_coil"), "synthetic bodies cleanly unregistered")
	check_v4_rune(game, t)
	t.finish()


## P7: a full fourteenth family using only existing V4 operators and default display names.
static func check_v4_rune(game, t) -> void:
	var original_families: int = game.rl.spec.runes.size()
	var hosts: Array = []
	for rid in game.rl.spec.runes:
		for ability in game.rl.spec.runes[rid].abilities:
			hosts.append([rid, ability.id])
	t.check(hosts.size() == original_families * 5, "P7 enumerates every built-in host ability")
	var ops := {
		"aether_bolt": {"family": "Damage", "amount": 20.0, "element": "@element"},
		"aether_prime": {"family": "ApplyStatus", "status": "prime", "prime_bonus": 0.25, "dur": 2.0, "element": "@element"},
		"aether_ring": {"family": "ExpandingRing", "r": 1.5, "speed": 2.8, "front_width": 0.35, "frac": 0.5},
		"aether_counter": {"family": "ThresholdCounter", "counter_kind": "rupture", "threshold": 3, "burst": 8.0, "element": "@element"},
		"aether_wave": {"family": "TravelingWave", "shape": "fan", "length": 1.8, "fan_deg": 75.0, "speed": 3.0, "frac": 0.55},
	}
	var abilities: Array = []
	var grades := {}
	for id in ops:
		var grade := abilities.size() + 1
		var entry := {"id": id, "grade": grade, "ops": [id], "slot": "event", "carrier": "projectile_hit"}
		if grade > 1:
			entry["graft"] = {"mode": "add", "ops": {id: ops[id]}}
		abilities.append(entry)
		grades[str(grade)] = {"hit": 20.0}
	var errors: Array[String] = game.rl.register_rune("aether", {"element": "arcane", "kind": "projectile",
		"buy": "elemental", "attack_s": 1.0, "grades": grades, "ops": ops, "abilities": abilities})
	if not t.check(errors.is_empty() and game.rl.spec.runes.size() == original_families + 1, "P7 registers a five-ability extension rune", str(errors)):
		game.rl.unregister_rune("aether")
		return
	for h in hosts:
		for ability in abilities:
			var recipe := "%s5{%s:[aether5:%s]}" % [h[0], h[1], ability.id]
			var c: Dictionary = game.rl.compile_recipe(recipe)
			var expected: String = "InvokeNativeAttack" if ability.grade == 1 else ops[ability.id].family
			var found: bool = not c.has("error") and c.rejected.is_empty() and game.rl.walk(c.ops).any(func(op):
				return op.rune == "aether" and op.depth == 1 and op.family == expected and ability.id in op.abilities)
			t.check(found, "P7 compiles " + recipe, str(c.get("error", c.get("rejected", []))))
	var root_recipe := "aether4=(aether3{aether_ring:[aether2:aether_prime]})"
	var chained_recipe := "aether5{aether_bolt:[%s:aether_bolt]}" % root_recipe
	var root_result: Dictionary = game.rl.compile_recipe(root_recipe)
	var chained: Dictionary = game.rl.compile_recipe(chained_recipe)
	t.check(root_result.get("canonical") == root_recipe and root_result.get("rejected", [false]).is_empty()
		and game.rl.walk(root_result.ops).any(func(op): return op.family == "ApplyStatus" and op.depth == 1),
		"P7 Mode C preserves the prepared Aether G3 branch")
	if t.check(chained.get("canonical") == chained_recipe and chained.get("rejected", [false]).is_empty(), "P7 Mode C carrier grafts through Mode B"):
		var wrappers: Array = game.rl.walk(chained.ops).filter(func(op): return op.family == "InvokeNativeAttack")
		t.check(wrappers.size() == 1 and int(wrappers[0].params.donor_grade) == 3
			and game.rl.walk(wrappers[0].slots.attack).any(func(op): return op.family == "ApplyStatus" and op.depth == 2),
			"P7 M-ROOT triggers one prepared G3 attack including its nested branch")
		var source: Dictionary = game.rl.parse(root_recipe)
		var host: Dictionary = game.rl.parse("fire2")
		var preview := Describe.craft_mode_summary(game.rl, host, "fire_hit", source, "aether_bolt")
		t.check(preview.ok and str(preview.summary).contains("Aether G3"), "P7 previews Aether with registry-generated names")
	game.rl.unregister_rune("aether")
	t.check(game.rl.spec.runes.size() == original_families and not game.rl._locale.runes.has("aether"), "P7 restores all original families and the locale")
