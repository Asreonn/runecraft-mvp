extends RefCounted
## Presentation metadata follows the real V4 compiler/runtime across all rune donors and delayed roots.
const V := preload("res://scripts/dev/vnext_validation.gd")
const Tower := preload("res://scripts/tower.gd")
const Prop := preload("res://scripts/combat_propagators.gd")
const Status := preload("res://scripts/combat_statuses.gd")
const Monitor := preload("res://scripts/vfx/vfx_monitor.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")


func run(g, t) -> void:
	g.vfx.set_process(false)
	g.vfx.set_quality("medium")
	g.vfx.set_cosmetics(true)
	for rid in g.spec.runes:
		var definition: Dictionary = g.spec.runes[rid]
		var element: String = definition.element
		var host := "fire" if element == "water" else "water"
		var host_slot := "fire_hit" if host == "fire" else "water_hit"
		var native_slot: String = definition.abilities[0].id
		var fusion_slot: String = definition.abilities[1].id
		t.context = "vfx_element/ModeA/" + rid
		var es := _reset(g)
		var c: Dictionary = g.rl.compile_recipe("%s2{%s:[%s5:%s]}" % [host, host_slot, rid, fusion_slot])
		t.check(c.get("rejected", []).is_empty() and not c.ops.is_empty(), "real Mode A recipe compiles")
		var ctx: Dictionary = g.combat.ctx_new(-100, 0, null, 1.0, host)
		g.combat.run_event(c.ops, es[0], es[0].tile_pos(), ctx)
		_advance(g, 1.2)
		# 2026-11-24 (user): a grafted STATUS keeps its own element (water host + fire burn → water hit, fire burn);
		# every other Mode A payload plays in the host element.
		var keeps := false
		for k in definition.abilities[1].get("graft", {}).get("ops", {}):
			var gop: Dictionary = definition.abilities[1].graft.ops[k]
			keeps = keeps or (str(gop.get("family", "")) == "ApplyStatus" and gop.has("element"))
		if keeps:
			var plays: Dictionary = g.vfx.kit.element_plays
			t.check(int(plays.get(host, 0)) > 0 and plays.keys().all(func(el): return el == host or el == element), "fusion: host hit + the status in its own element", str(plays))
		else:
			_check_plays(g, t, host, "fusion keeps host element")
		t.check(g.combat.child_ctx(ctx, 1, 0.5).element == host, "child context preserves host colour")

		t.context = "vfx_element/ModeB/" + rid
		es = _reset(g)
		c = g.rl.compile_recipe("%s1{%s:[%s3:%s]}" % [host, host_slot, rid, native_slot])
		var invocations: Array = g.rl.walk(c.ops).filter(func(o): return int(o.params.get("native_attack", 0)) == 1)
		t.check(invocations.size() == 1, "real Mode B has one native donor entry")
		if invocations.size() == 1:
			ctx = g.combat.ctx_new(-100, 0, null, 1.0, host)
			g.combat.run_event(invocations, es[0], es[0].tile_pos(), ctx)
			_advance(g, 2.5)
			for enemy in es:
				g.combat.move(enemy, 1.0, false)
			_check_plays(g, t, element, "native donor overrides contrasting host colour")
			for mini in g.combat.minis.list:
				t.check(mini.element == element and g.combat.minis.attack_ctx(mini).element == element,
					"summon birth and attack retain donor element")

		t.context = "vfx_element/ModeC/" + rid
		es = _reset(g)
		var tower := Tower.new()
		g.add_child(tower)
		tower.setup(g, -100, Vector2i.ZERO)
		g.towers.append(tower)
		var recipe: Dictionary = g.rl.parse("%s5=(%s3)" % [rid, rid])
		tower.set_rune(recipe)
		t.check(tower.root_ctx().element == element, "replacement root context has rune element")
		var expected := preload("res://scripts/glb.gd").instance("runes/%s_g3.glb" % g.color_id(rid))
		var actual_meshes: Array = tower.rune_node.find_children("*", "MeshInstance3D", true, false).map(func(n): return n.mesh)
		var expected_meshes: Array = expected.find_children("*", "MeshInstance3D", true, false).map(func(n): return n.mesh)
		t.check(not actual_meshes.is_empty() and actual_meshes == expected_meshes, "rune model shares prepared grade 3 mesh resources")
		expected.free()
		g.vfx.kit.element_plays.clear()
		g.vfx.projectile(tower.global_position + Vector3.UP * Tower.RUNE_Y, es[0], element, rid, Callable())
		t.check(int(g.vfx.movers.back().grade) == 3, "projectile intensity uses prepared grade 3")
		g.vfx._update_movers(10.0)
		t.check(g.vfx.last_arrival.el == element, "replacement projectile arrives in expected element")
		_check_plays(g, t, element, "replacement plays expected palette")
		g.towers.erase(tower)
		tower.free()

	_check_roots(g, t)
	_check_links(g, t)
	# The full combat trace invariant also runs in test_vfx_system; this one includes V4 modes and field/mark paths.
	t.context = "vfx_element/trace"
	var off := _trace(g, false)
	var on := _trace(g, true)
	t.check(off == on and not off.is_empty(), "V4/field/status combat trace identical with cosmetics off/on", str([off, on]))
	t.finish()


func _reset(g) -> Array:
	V.reset(g)
	g.vfx.drop_movers()
	g.vfx.links.clear()
	g.vfx.kit.step(5.0)
	g.vfx.kit.element_plays.clear()
	g.vfx.last_link.clear()
	g.vfx.last_family.clear()
	var es := V.enemies(g, 4, 6.0, 0.25)
	for e in es: e.visible = true
	return es


func _advance(g, seconds: float) -> void:
	for i in ceili(seconds / 0.1):
		g.now += 0.1
		for e in g.enemies:
			if e.alive: g.combat.tick_statuses(e, 0.1)
		g.combat.step_scheduled(0.1)
		g.combat.update_fields(0.1)
		g.combat.minis.step(0.1)
		g.vfx._update_movers(0.1)
		g.vfx.kit.step(0.1)


func _check_plays(g, t, element: String, label: String) -> void:
	var plays: Dictionary = g.vfx.kit.element_plays
	t.check(int(plays.get(element, 0)) > 0 and plays.keys().all(func(el): return el == element), label, str(plays))


func _op(family: String, params: Dictionary, slots: Dictionary = {}) -> Dictionary:
	return {"family": family, "uid": "vfx.element." + family, "depth": 1, "params": params, "slots": slots}


func _check_roots(g, t) -> void:
	for element in Styles.data().elements:
		if element == "shield": continue
		t.context = "vfx_element/new_roots/" + element
		var es := _reset(g)
		var ctx: Dictionary = g.combat.ctx_new(-100, 0, null, 1.0, element)
		for status_kind in ["burn", "poison", "slow", "cold", "bleed", "wet", "stun", "prime", "shred", "mana_mark"]:
			var status_op := _op("ApplyStatus", {"status": status_kind, "element": element})
			t.check(Prop.carry_element([status_op], [], {"element": "arcane"}) == element,
				status_kind + " explicit status element wins over status name and outer context")
			status_op.params.erase("element")
			t.check(Prop.carry_element([status_op], [], ctx) == element, status_kind + " falls back to carried context")
		# Deliberately no damage payload: only ctx can supply this propagator's palette.
		var chain := _op("ChainTransfer", {"hops": 1, "range": 2.0, "power": 1.0, "verb": "seker"})
		var field := _op("LeaveField", {"kind": "fire_field", "r": 0.8, "dur": 3.0, "tick_interval": 0.1}, {"field": [chain]})
		g.combat.make_field(es[0].tile_pos(), field, ctx)
		t.check(g.combat.fields.back().element == element, "field stores carried colour")
		g.now += 0.2
		g.combat.update_fields(0.2)
		t.check(g.vfx.last_link.get("el") == element and g.vfx.last_family.get("kind") == "link_impact", "field tick restores ctx for payload-free link", str(g.vfx.last_link))
		t.check(g.vfx.last_family.get("el") == element, "field link contact plays carried colour")
		var mat: ShaderMaterial = g.vfx.field_nodes[int(g.combat.fields.back().fid)].mat
		t.check(mat.get_shader_parameter("hot_color") == Styles.duo(element, true), "field shader uses carried palette")
		# Every field branch (picked, artifact-child and lifecycle membership) opens its own root.
		for variant in [{"delivery": "event_position"}, {"artifact_child": true}]:
			g.combat.reset()
			var fc := ctx.duplicate(false)
			var field_op := field.duplicate(true)
			if variant.has("delivery"): field_op.params.delivery = variant.delivery
			if variant.has("artifact_child"): fc.artifact_child = true
			g.combat.make_field(es[0].tile_pos(), field_op, fc)
			g.now += 0.2
			g.vfx.last_link.clear()
			g.combat.update_fields(0.2)
			t.check(g.vfx.last_link.get("el") == element, "picked/artifact field tick restores presentation element")
		g.combat.reset()
		var lifecycle := field.duplicate(true)
		lifecycle.slots = {"enter": [chain]}
		lifecycle["slot_meta"] = {"enter": {"carrier": "field_enter"}}
		g.vfx.last_link.clear()
		g.combat.make_field(es[0].tile_pos(), lifecycle, ctx)
		t.check(g.vfx.last_link.get("el") == element, "field_enter membership root preserves element")
		g.combat.reset()
		g.combat._grant_trailing(es[0], field, ctx)
		var trail: Dictionary = es[0].get_all("trailing")[0]
		g.combat.reset()  # force a new field; a same-cell merge must not hide a lost context
		g.combat._trailing_drop(es[0], trail)
		t.check(trail.element == element and g.combat.fields.back().element == element, "trailing drop preserves stored element")
		# MeteorFall must override a contrasting outer context even with a payload-free impact.
		var meteor := _op("MeteorFall", {"element": element, "n": 1, "delay": 0.1}, {"impact": [chain]})
		var other := "water" if element != "water" else "fire"
		g.combat.propagate(meteor, [], es[0], es[0].tile_pos(), g.combat.ctx_new(-100, 0, null, 1.0, other))
		g.vfx.last_link.clear()
		g.now += 0.2
		g.combat.step_scheduled(0.2)
		t.check(g.vfx.last_link.get("el") == element, "MeteorFall impact overrides outer host context")
		g.combat.deal(es[0], 1.0, element, ctx)
		g.vfx.death(es[0])
		t.check(g.vfx.last_death.get("el") == element and g.vfx.kit.last_play.get("el") == element, "bare hit death plays last damage element")
		# DoT tick, contagion and echo each open a fresh root; the stored status owns its palette.
		var dot := _op("ApplyStatus", {"status": "imprint", "element": element, "dur": 3.0, "max_stacks": 1, "contagion_n": 1, "echo_n": 1}, {"tick": [chain], "infect": [chain], "echo": [chain]})
		g.combat.apply_status(es[0], dot, ctx)
		var key: String = es[0].st.keys().filter(func(k): return str(k).begins_with("imprint|"))[0]
		var status: Dictionary = es[0].st[key]
		dot.params.erase("element")  # only the stored status can restore this delayed root
		g.vfx.last_link.clear()
		Status.dot_tick(g.combat, es[0], key, status)
		t.check(g.vfx.last_link.get("el") == element, "DoT root preserves element without damage")
		Status.spread_on_death(g.combat, es[0], key, status)
		t.check(g.vfx.last_link.get("el") == element, "contagion root and nested link preserve element")
		Status.echo_on_death(g.combat, es[0], key, status)
		t.check(g.vfx.last_link.get("el") == element, "echo root and nested link preserve element")
		t.check(Monitor.kinds_of(es[0], g.now).has("imprint") and Monitor.status_element(es[0], "imprint") == element, "imprint monitor reads runtime colour")
		g.vfx.monitor._statuses(es[0], g.now, 0.12)
		t.check(g.vfx.kit.last_play.get("el") == element, "imprint aura actually plays runtime colour")
		# Birth and first-contact events need metadata before the summon has ever attacked.
		# A unit's G1/birth slots can fire before attack_ctx; both immediate and deferred delivery keep colour.
		for family in ["SummonGolem", "SummonHive", "SummonVolcano"]:
			var spawn := _op(family, {"element": element, "life": 4.0, "hp": 1000.0}, {"attack": [], "birth": [chain]})
			spawn.params["birth_delivery"] = {"radius": 20.0}
			g.vfx.last_link.clear()
			g.combat.minis._spawn_one(spawn, es[0], es[0].tile_pos(), g.combat.ctx_new(-100, 0, null, 1.0, "physical"), 0)
			t.check(g.vfx.last_link.get("el") == element, family + " immediate birth keeps donor colour")
			var born: Dictionary = g.combat.minis.list.back()
			born["pending_birth"] = [chain]
			g.vfx.last_link.clear()
			g.combat.minis._strike(born, es[0])
			t.check(g.vfx.last_link.get("el") == element, family + " first contact keeps donor colour")
		var call := _op("MeteorCall", {"element": element, "delay": 0.1}, {"attack": [chain]})
		g.combat.minis._spawn_one(call, es[0], es[0].tile_pos(), ctx, 0)
		g.vfx.last_link.clear()
		g.vfx._update_movers(0.2)
		g.now += 0.2                                  # L4 (30 Nov): the impact lands from the combat scheduler
		g.combat.step_scheduled(0.2)
		t.check(g.vfx.last_link.get("el") == element, "grafted meteor call retains birth element")
		var helper := _op("OnKill", {"life": 3.0}, {"attack": []})
		g.combat.minis.spawn_helper(helper, es[0].tile_pos(), ctx)
		var unit: Dictionary = g.combat.minis.list.back()
		t.check(unit.element == element and unit.bug.get_meta("vfx_element") == element, "helper birth stores and plays host element")
		g.vfx.lava_blob(es[0].global_position, es[1], 0.1, Callable(), element)
		g.vfx._update_movers(0.2)
		t.check(g.vfx.last_arrival.el == element, "blob arrival uses mover element")
		g.vfx.meteor(es[0].global_position, 0.1, Callable(), element)
		g.vfx._update_movers(0.2)
		t.check(g.vfx.last_arrival.el == element, "meteor arrival uses mover element")
	# mana_mark has no damaging status element to infer: preserve arcane on real spread.
	t.context = "vfx_element/mana_mark"
	var es := _reset(g)
	var mark := _op("ApplyStatus", {"status": "mana_mark", "r": 0.5, "dur": 3.0, "contagion_n": 1})
	g.combat.apply_status(es[0], mark, g.combat.ctx_new(-100, 0, null, 1.0, "arcane"))
	var key: String = es[0].st.keys()[0]
	t.check(es[0].st[key].element == "arcane", "mana mark records arcane")
	Status.spread_on_death(g.combat, es[0], key, es[0].st[key])
	t.check(g.vfx.last_link.get("el") == "arcane", "mana mark contagion stays arcane")


func _check_links(g, t) -> void:
	t.context = "vfx_element/link_impact"
	var es := _reset(g)
	for element in Styles.data().elements:
		for verb in ["seker", "çatal", "çatlak", "aktarım", "yankı", "dalga", "bulaşma", "bağ", "ışın", "mermi", "lav", "parça"]:
			g.vfx.links.clear()
			g.vfx.kit.element_plays.clear()
			g.vfx.kit.step(1.0)
			g.vfx.kit.reset_extent()
			g.vfx.link(es[0].global_position, es[1].global_position, element, verb)
			g.vfx._update_movers(1.0)
			t.check(g.vfx.last_link.el == element, element + "/" + verb + " uses carried palette")
			_check_plays(g, t, element, element + "/" + verb + " contact actually plays carried palette")
			t.check(g.vfx.kit.extent <= preload("res://scripts/vfx/vfx_kit.gd").limit("fast") + 0.0001,
				element + "/" + verb + " contact stays within smallest body", str(g.vfx.kit.extent))


func _trace(g, cosmetics: bool) -> String:
	_reset(g)
	g.vfx.set_cosmetics(cosmetics)
	var cb = g.combat
	var recipe := "fire2{burn:[meteor3:meteor_strike,water2:wet,poison4:contagion]}"
	var c: Dictionary = g.rl.compile_recipe(recipe)
	cb.run_event(c.ops, g.enemies[0], g.enemies[0].tile_pos(), cb.ctx_new(-100, 0, null, 1.0, "fire"))
	_advance(g, 3.0)
	return JSON.stringify([g.enemies.map(func(e): return [snappedf(e.hp, 0.001), e.st.keys()]), cb.stats])
