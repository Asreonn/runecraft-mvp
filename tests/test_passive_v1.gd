extends RefCounted
## Passive chain and controlled causal probes using the real compiler and combat runtime.
const Towers = preload("res://scripts/towers.gd")
var rows: Array = []

func _item(id: String, tier: int = 5) -> Dictionary:
	return {"passive": id, "tier": tier}

func _enemy(g: Node, pos: Vector2 = Vector2(5, 5)) -> Node:
	g._spawn("normal")
	var e: Node = g.enemies.back()
	e.hp = 1000000.0
	e.armor = 0.0
	e.position = Vector3(pos.x * 2, 0, pos.y * 2)
	return e

func _clear(g: Node) -> void:
	for e: Node in g.enemies:
		e.free()
	g.enemies.clear()
	g.combat.fields.clear()
	g.combat.membership.clear()
	g.combat.minis.clear()
	g.combat.stats.clear()

func _op(c: Dictionary, family: String, status: String = "") -> Dictionary:
	for o: Dictionary in Towers.walk(c.ops):
		if o.family == family and (status == "" or o.params.get("status", "") == status):
			return o
	return {}

func _damage(g: Node) -> float:
	var total: float = 0.0
	for key: String in g.combat.stats:
		if key.begins_with("real."):
			total += float(g.combat.stats[key])
	return total

func _record(g: Node, name: String, passive: bool, damage: float, extra: Dictionary = {}) -> void:
	rows.append({"case": name, "passive": passive, "damage": damage, "events": g.combat.stats.duplicate(true), "details": extra})

func run(g: Node, t: SceneTree) -> void:
	t.context = "passive-v1"
	var tower: Node = g.place_tower(g.wb.buildable.keys()[0], 0)
	tower.configure("sharpshooter", "epic", {"attack": 1.0, "power": 1.0, "range_add": 0.0})
	tower.set_rune(g.rl.parse("light1{light_beam:[fire1]}"))
	_acquisition(g, tower, t)
	_echo(g, tower, t)
	_echo_carriers(g, tower, t)
	_agony(g, tower, t)
	_bloom(g, tower, t)
	_fracture(g, tower, t)
	var f: FileAccess = FileAccess.open("res://tests/artifacts/passive-v1-controlled.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  "))
	g.sell_tower(tower)
	# tooltips say how Agony works on bleed and what Fracture costs on poison (user, 2026-11-02)
	var HT = preload("res://ui/hud_towers.gd")
	var tip_sd: String = HT.passive_tip({"passive": "swift_decay", "tier": 5})
	var tip_bp: String = HT.passive_tip({"passive": "breaking_point", "tier": 5})
	var tip_cm: String = HT.passive_tip({"passive": "chain_master", "tier": 5})
	t.check(tip_sd.contains("×1,6" if preload("res://ui/i18n.gd").lang == "tr" else "×1.6") and not tip_sd.contains("{"), "Agony tooltip explains the distance-based bleed with its multiplier", tip_sd)
	t.check(tip_bp.contains("1") and tip_bp.to_lower().contains("zehir" if preload("res://ui/i18n.gd").lang == "tr" else "poison") and not tip_bp.contains("{"), "Fracture tooltip says the poison threshold is earlier and the cap stays", tip_bp)
	t.check(not tip_cm.contains("[color=#C4BEB0]"), "passives without a note get no extra line")
	t.finish()

func _acquisition(g: Node, tower: Node, t: SceneTree) -> void:
	var counts: Dictionary = {}
	var tiers: Dictionary = {}
	for serial: int in 100000:
		var p: Dictionary = Towers.roll_pack(3, serial)
		counts[p.passive] = int(counts.get(p.passive, 0)) + 1
		if p.passive == "echo":
			tiers[str(p.tier)] = int(tiers.get(str(p.tier), 0)) + 1
	t.check(counts.size() == 10 and absf(float(counts.echo) / 100000 - 0.1) < 0.01, "Echo obtainable at uniform ten-id rate", str(counts))
	t.check(tiers.size() == 5, "Echo obtainable at every tier", str(tiers))
	rows.append({"case": "pack-rolls", "n": 100000, "ids": counts, "echo_tiers": tiers})
	g.armory.fill(null)
	var spent: float = 0.0
	var acquired: bool = false
	for serial: int in 100:
		var idx: int = g.armory.find(null)
		var before: int = g.stones
		t.check(g.buy_passive_pack(), "pack purchase %d" % serial)
		spent += before - g.stones
		var p: Dictionary = g.armory[idx]
		if p.passive == "echo":
			acquired = true
			t.check(g.equip_passive(tower, 0, idx), "obtained Echo equips via actual inventory")
			break
		g.armory[idx] = null
	t.check(acquired and spent > 0 and fmod(spent, g.passive_pack_cost()) == 0, "pack costs use placeholder mana stone price")
	var grafted: Dictionary = g.rl.compile_recipe(tower.rune)
	t.check(Towers.has_effect(grafted, _item("echo")), "grafted real recipe has Echo effect")
	tower.set_rune(g.rl.parse("light1"))
	t.check(not Towers.has_effect(g.rl.compile_recipe(tower.rune), _item("echo")), "bare real recipe reports no Echo effect")
	g.armory[0] = _item("echo")
	t.check(g.equip_passive(tower, 0, 0), "no-effect Echo is allowed to equip")
	for rarity: String in Towers.data().rarities:
		tower.configure("sharpshooter", rarity)
		g.armory[0] = _item("echo")
		t.check(g.equip_passive(tower, 0, 0) == (rarity != "common"), rarity + " obeys slot availability")
		t.check(not g.equip_passive(tower, tower.passives.size(), 0), rarity + " rejects out-of-range slot")
	tower.configure("sharpshooter", "epic", {"attack": 1.0, "power": 1.0, "range_add": 0.0})
	for invalid: Dictionary in [{"passive": "echo", "tier": 0}, {"passive": "echo", "tier": 2.5}, {"passive": "echo", "tier": 6}, {"passive": "unknown", "tier": 1}, {"rune": "fire", "grade": 1, "grafts": {}}]:
		g.armory[0] = invalid
		t.check(not g.equip_passive(tower, 0, 0), "invalid passive refused " + str(invalid))
	g.armory.fill(null)

func _echo(g: Node, tower: Node, t: SceneTree) -> void:
	tower.set_rune(g.rl.parse("light1{light_beam:[fire1]}"))
	for tier: int in range(1, 6):
		tower.passives = [_item("echo", tier), null]
		var every: int = int(Towers.value(tower.passives, "echo", "every"))
		var damages: Array = []
		for n: int in [every - 1, every, every + 1]:
			_clear(g)
			var e: Node = _enemy(g)
			tower.attacks = n - 1
			tower._begin_attack()
			g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())
			damages.append(float(g.combat.stats.get("dmg.fire", 0)))
			_record(g, "echo-tier-%d-attack-%d" % [tier, n], true, 1000000 - e.hp)
		t.check(float(damages[0]) > 0 and is_equal_approx(float(damages[1]), float(damages[0]) * 2) and is_equal_approx(float(damages[0]), float(damages[2])), "Echo T%d repeats only attack N=%d graft" % [tier, every], str(damages))
	# A native status may carry nested grafts; recurse without quadrupling the inner subtree.
	var nested: Dictionary = g.rl.compile_recipe("fire3{burn:[light1{light_beam:[fire1]}]}")
	var transformed: Array = g.combat._echo_ops(nested.ops)
	var burn: Dictionary = _op({"ops": transformed}, "ApplyStatus", "burn")
	var native_burn: Dictionary = _op(nested, "ApplyStatus", "burn")
	t.check(burn.slots.tick.size() == native_burn.slots.tick.size() * 2, "Echo repeats nested subtree once")
	tower.passives = [_item("echo"), null]
	for cls: String in ["sharpshooter", "volley", "nova", "focus", "trapper"]:
		_clear(g)
		tower.configure(cls, "epic", {"attack": 1.0, "power": 1.0, "range_add": 0.0})
		tower.set_rune(g.rl.parse("light1{light_beam:[fire1]}"))
		tower.attacks = 2
		var victims: Array = []
		for i: int in 8:
			victims.append(_enemy(g, Vector2(tower.position.x, tower.position.z) * 0.5))
		tower.timer = 0
		tower.step(0)
		if cls == "trapper":
			victims[0].position = g.cell_world(tower.traps[0].cell)
			tower._update_traps(0.01)
		var expected: int = 3 if cls == "volley" else (8 if cls == "nova" else 1)
		t.check(tower.attacks == 3 and g.combat.stats.get("graft_trigger", 0) == expected * 2, cls + " one attack repeats graft per delivered target", str(g.combat.stats))
		_record(g, "echo-delivery-" + cls, true, _damage(g))
	# Regression: Echo must not bypass per-node mini/off-carrier ICD.
	_clear(g)
	tower.configure("sharpshooter", "epic")
	tower.set_rune(g.rl.parse("light1{light_beam:[golem1]}"))
	tower.attacks = 3
	var e: Node = _enemy(g)
	var before: int = int(g.combat.minis.spawned.get("golem", 0))
	g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())
	var spawned: int = int(g.combat.minis.spawned.get("golem", 0)) - before
	t.check(spawned == 1, "Echo respects mini per-node ICD (one admitted summon)", str(spawned))
	_record(g, "echo-mini-icd", true, 1000000 - e.hp, {"spawns": spawned})
	g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())
	t.check(int(g.combat.minis.spawned.get("golem", 0)) - before == 1, "Echo mini remains on ICD on subsequent event")
	# Real off-carrier graft, isolated from its tick carrier to inspect admission precisely.
	_clear(g)
	var off_program: Dictionary = g.rl.compile_recipe("fire3{burn:[water3]}")
	var push: Dictionary = _op(off_program, "ForceMove")
	t.check(float(push.params.get("off_carrier", 0)) > 0, "fixture contains a real off-carrier graft")
	e = _enemy(g)
	e.s = 8.0
	g.combat.run_event([push], e, e.tile_pos(), tower.root_ctx())
	t.check(g.combat.stats.get("push", 0) == 1 and g.combat.stats.get("icd.blocked_off_carrier", 0) == 1, "Echo preserves off-carrier ICD")
	_record(g, "echo-off-carrier-icd", true, 1000000 - e.hp)
	var ctx: Dictionary = tower.root_ctx()
	var saved: bool = ctx.echo
	tower._begin_attack()
	t.check(saved and ctx.echo and not tower.root_ctx().echo, "delayed context retains originating attack decision")
	_clear(g)
	var prog: Dictionary = g.rl.compile_recipe("light1{light_beam:[electric3]}")
	e = _enemy(g)
	var other: Node = _enemy(g, Vector2(5.1, 5))
	ctx = g.combat.ctx_new(tower.tid, 0, {"left": 1})
	ctx.echo = true
	g.combat.run_event(prog.ops, e, e.tile_pos(), ctx)
	t.check(ctx.budget.left == 0 and other.hp == 1000000, "Echo preserves shared application budget")
	_clear(g)
	tower.set_rune(g.rl.parse("light1"))
	tower.passives = [_item("echo"), null]
	tower.attacks = 3
	e = _enemy(g)
	g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())
	t.check(g.combat.stats.get("graft_trigger", 0) == 0 and g.combat.stats.get("echo.eligible_event", 0) == 0, "equipped Echo at boundary with no graft does nothing")
	_record(g, "echo-no-graft", true, 1000000 - e.hp)
	_clear(g)
	tower.timer = 0
	tower.step(0)
	t.check(tower.attacks == 3, "no valid target means no new attack or Echo boundary")

func _agony(g: Node, tower: Node, t: SceneTree) -> void:
	for fixture: Array in [["fire3{burn:[light1]}", "burn"], ["poison3{poison_tick:[light1]}", "poison"], ["blood3{bleed:[light1]}", "bleed"]]:
		var values: Array = []
		for enabled: bool in [false, true]:
			_clear(g)
			tower.passives = [_item("swift_decay") if enabled else null, null]
			var c: Dictionary = Towers.apply(g.rl.compile_recipe(fixture[0]), tower.passives)
			var op: Dictionary = _op(c, "ApplyStatus", fixture[1])
			var e: Node = _enemy(g)
			g.combat.apply_status(e, op, g.combat.ctx_new(tower.tid))
			g.combat.stats.clear()
			for i: int in 200:
				if fixture[1] == "bleed":
					g.combat.move(e, 0.01, false)
				else:
					g.combat.tick_statuses(e, 0.01)
			var damage: float = 1000000 - e.hp
			values.append(damage)
			_record(g, "agony-" + str(fixture[1]), enabled, damage, {"rate": g.combat.tick_rate(tower.tid, op), "elapsed_s_or_tiles": 2.0, "duration": op.params.dur})
		t.check(float(values[1]) > float(values[0]), "Agony " + fixture[1] + " real effect and graft delivery", str(values))

func _bloom(g: Node, tower: Node, t: SceneTree) -> void:
	for fixture: Array in [["meteor3", "AreaImpact"], ["volcano4", "CreateGroundField"], ["meteor3", "SpawnFragments"]]:
		var values: Array = []
		for enabled: bool in [false, true]:
			_clear(g)
			tower.passives = [_item("expanse") if enabled else null, null]
			var c: Dictionary = Towers.apply(g.rl.compile_recipe(fixture[0]), tower.passives)
			var op: Dictionary = _op(c, fixture[1])
			var e: Node = _enemy(g)
			for i: int in 6:
				_enemy(g, Vector2((5.65 if fixture[1] == "CreateGroundField" else 5.85) + float(i) * 0.01, 5))
			if fixture[1] == "CreateGroundField":
				g.combat.make_field(e.tile_pos(), op, g.combat.ctx_new(tower.tid))
				g.combat.update_fields(0.01)
			else:
				var damage_op: Dictionary = _op(c, "Damage")
				g.combat.propagate(op, [damage_op], e, e.tile_pos(), g.combat.ctx_new(tower.tid))
			var damaged: int = g.enemies.filter(func(x: Node) -> bool: return x.hp < 1000000).size()
			values.append(damaged)
			_record(g, "bloom-" + str(fixture[1]), enabled, _damage(g), {"damaged_targets": damaged, "params": op.params})
		t.check(int(values[1]) > int(values[0]), "Bloom " + fixture[1] + " reaches additional actual targets", str(values))

func _fracture(g: Node, tower: Node, t: SceneTree) -> void:
	for fixture: Array in [["ice3{freeze:[light1]}", "cold", "threshold"], ["electric4{overload:[light1]}", "charge", "max"], ["poison3{toxic_stack:[light1]}", "poison", "max_stacks"], ["blood4{intensity:[light1],rupture:[light1]}", "bleed", "max_int"]]:
		var base: Dictionary = g.rl.compile_recipe(fixture[0])
		var native: Dictionary = _op(base, "ApplyStatus", fixture[1])
		var n: int = int(native.params[fixture[2]]) - 1
		var triggers: Array = []
		for enabled: bool in [false, true]:
			_clear(g)
			tower.passives = [_item("breaking_point") if enabled else null, null]
			var c: Dictionary = Towers.apply(base, tower.passives)
			var op: Dictionary = _op(c, "ApplyStatus", fixture[1])
			var e: Node = _enemy(g)
			for i: int in n:
				g.combat.apply_status(e, op, g.combat.ctx_new(tower.tid))
			triggers.append(float(g.combat.stats.get("graft_trigger", 0)))
			_record(g, "fracture-" + str(fixture[1]), enabled, 1000000 - e.hp, {"applications": n, "threshold": op.params[fixture[2]]})
		t.check(float(triggers[0]) == 0 and float(triggers[1]) > 0, "Fracture " + fixture[1] + " triggers one application earlier", str(triggers))

		var bonus_damage: Array = []
		for enabled: bool in [false, true]:
			_clear(g)
			var c: Dictionary = Towers.apply(base, [_item("breaking_point")] if enabled else [])
			var op: Dictionary = _op(c, "ApplyStatus", fixture[1])
			var e: Node = _enemy(g)
			for i: int in int(op.params[fixture[2]]):
				g.combat.apply_status(e, op, g.combat.ctx_new(tower.tid))
			bonus_damage.append(1000000 - float(e.hp))
		t.check(float(bonus_damage[0]) > 0 and is_equal_approx(float(bonus_damage[1]), float(bonus_damage[0]) * 1.4), "Fracture " + fixture[1] + " threshold event damage is x1.4 once", str(bonus_damage))

func _echo_carriers(g: Node, tower: Node, t: SceneTree) -> void:
	# Observations of deferred status carriers; these do not define a new Echo timing rule.
	for fixture: Array in [["fire3{burn:[light1]}", "burn"], ["poison3{poison_tick:[light1]}", "poison"], ["blood3{bleed:[light1]}", "bleed"]]:
		for first: int in [1, 3]:
			_clear(g)
			tower.set_rune(g.rl.parse(fixture[0]))
			tower.passives = [_item("echo"), null]
			tower.attacks = first
			var e: Node = _enemy(g)
			g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())
			# Re-apply on boundary 3 after a non-Echo initial application.
			tower.attacks = 3
			g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())
			g.combat.stats.clear()
			var hp0: float = e.hp
			for i: int in 2:
				if fixture[1] == "bleed":
					g.combat.move(e, 1.0, false)
				else:
					g.combat.tick_statuses(e, 1.0)
			t.check(g.combat.stats.get("graft_trigger", 0) > 0, "deferred " + fixture[1] + " carrier executes")
			_record(g, "echo-deferred-" + str(fixture[1]) + "-first-" + str(first), true, hp0 - float(e.hp))
