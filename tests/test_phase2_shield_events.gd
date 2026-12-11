extends RefCounted
## Isolated real combat delivery regression; the parent agent runs this through run_all.
const Enemy := preload("res://scripts/enemy.gd")

func _op(family: String, params: Dictionary, slots: Dictionary = {}) -> Dictionary:
	return {"family": family, "params": params, "uid": "shield-test", "depth": 0, "grade": 1, "slots": slots}

func _reset(w, e, shield := 10.0) -> void:
	e.hp = 100.0
	e.max_hp = 100.0
	e.shield = shield
	e.shield_broken = false
	e.st.clear()
	e.position = Vector3.ZERO
	w.combat.stats.clear()
	w.combat.seen.clear()

func run(game, t) -> void:
	t.context = "phase2_shield_events"
	var w := FixtureWorld.new()
	w.combat = TracedCombat.new(w, game.spec)
	var e := Enemy.new()
	e.eid = 98001
	e.armor = 0.0
	game.add_child(e)
	w.enemies.append(e)
	var damage := _op("Damage", {"amount": 15.0, "element": "physical"})
	for status in ["burn", "poison", "cold", "stun", "wet", "blind", "shred", "slow", "lit", "bleed"]:
		_reset(w, e)
		var ctx: Dictionary = w.combat.ctx_new(0, 0, {"left": 100})
		w.combat.run_event([damage, _op("ApplyStatus", {"status": status})], e, e.tile_pos(), ctx)
		t.check(is_equal_approx(e.hp, 95.0) and e.st.is_empty(), "breaking hit blocks %s and keeps HP overflow" % status)
		t.check(int(ctx.budget.left) == 99, "blocked %s creates no new graft event" % status)
		t.check(w.combat.seen == [[98001, "shield_hit", 98001]], "damage carries shield_hit context for %s" % status)
		t.check(not ctx.has("hit_event"), "delivery classification does not leak into reusable root context")
	_reset(w, e)
	var wet := _op("ApplyStatus", {"status": "wet", "dur": 2.0}, {"apply": [_op("Damage", {"amount": 50.0, "element": "physical"})]})
	wet.depth = 1
	var push := _op("ForceMove", {"dist": 2.0})
	var ctx: Dictionary = w.combat.ctx_new(0, 0, {"left": 100})
	w.combat.run_event([damage, wet, push], e, e.tile_pos(), ctx)
	t.check(e.st.is_empty() and e.position == Vector3.ZERO and is_equal_approx(e.hp, 95.0), "breaking hit blocks status subtree and push")
	t.check(int(w.combat.stats.get("graft_trigger", 0)) == 0, "blocked status does not report a graft trigger")
	t.check(int(w.combat.stats.get("shield_break", 0)) == 1 and int(ctx.budget.left) == 99, "break emitted once without a root loop")
	w.combat.run_event([_op("ApplyStatus", {"status": "wet", "dur": 2.0})], e, e.tile_pos(), ctx)
	t.check(e.has("wet"), "next independent delivery sharing the root budget can apply status")
	t.check(int(w.combat.stats.get("shield_break", 0)) == 1, "later HP delivery does not repeat break")
	_reset(w, e)
	w.combat.apply_payload([_op("Damage", {"amount": 10.0, "element": "physical"}), _op("Damage", {"amount": 7.0, "element": "physical"}), _op("ApplyStatus", {"status": "wet"})], e, w.combat.ctx_new(0))
	t.check(is_equal_approx(e.hp, 93.0) and e.st.is_empty(), "multiple damage ops retain shield classification after exact break")
	_reset(w, e)
	var trail := _op("CreateGroundField", {"delivery": "event_position", "tick_slot": "trail", "dur": 3.0, "r": 1.0})
	w.combat.run_event([damage, trail], e, e.tile_pos(), w.combat.ctx_new(0))
	t.check(e.st.is_empty() and w.combat.fields.is_empty(), "shield delivery cannot attach a trailing negative condition")
	_reset(w, e)
	var position_field := _op("CreateGroundField", {"delivery": "event_position", "tick_slot": "field", "kind": "fire_field", "dur": 3.0, "r": 1.0})
	w.combat.run_event([damage, position_field], e, e.tile_pos(), w.combat.ctx_new(0))
	t.check(w.combat.fields.size() == 1 and e.st.is_empty(), "shield delivery retains unrelated positional fields")
	w.combat.fields.clear()
	_reset(w, e)
	w.combat.run_event([_op("ApplyStatus", {"status": "shred"}), damage], e, e.tile_pos(), w.combat.ctx_new(0))
	t.check(is_equal_approx(e.hp, 95.0) and e.st.is_empty(), "pre-damage status stays blocked without altering overflow")
	_reset(w, e, 0.0)
	var early_wet := _op("ApplyStatus", {"status": "wet", "dur": 2.0}, {"apply": [_op("Damage", {"amount": 3.0, "element": "physical"})]})
	w.combat.run_event([early_wet, damage], e, e.tile_pos(), w.combat.ctx_new(0))
	t.check(e.has("wet") and is_equal_approx(e.hp, 82.0), "unshielded pre-damage status graft retains its original ordering")
	_reset(w, e)
	var other := Enemy.new()
	other.eid = 98002
	other.hp = 100.0
	other.armor = 0.0
	game.add_child(other)
	other.position = Vector3(0.5, 0, 0)
	w.enemies.append(other)
	w.combat.run_event([damage, _op("ApplyStatus", {"status": "wet", "dur": 2.0}), _op("ChainTransfer", {"hops": 1, "power": 1.0})], e, e.tile_pos(), w.combat.ctx_new(0))
	t.check(not e.has("wet") and other.has("wet"), "chain recipient independently gets HP status delivery")
	t.check(w.combat.seen == [[98001, "shield_hit", 98001], [98002, "hp_hit", 98002]], "real chain delivery carries distinct target event context")
	other.free()
	_reset(w, e, 0.0)
	e.s = 12.0
	w.combat.push(e, push, w.combat.ctx_new(0))
	w.combat.push(e, push, w.combat.ctx_new(0))
	var decay: float = float(game.spec.push_resistance.decay_seconds)
	var multiplier: float = float(game.spec.push_resistance.distance_multiplier)
	t.check(e.push_stacks == 2 and is_equal_approx(e.s, 12.0 - 2.0 * (1.0 + multiplier)),
		"Godot applies the shared push multiplier before adding a stack")
	w.now = decay - 0.01
	w.combat.tick_statuses(e, 0.01)
	t.check(e.push_stacks == 2, "push resistance retains both stacks before the first decay boundary")
	w.now = decay
	w.combat.tick_statuses(e, 0.01)
	t.check(e.push_stacks == 1, "one push stack decays at the first simulation boundary")
	w.now = decay * 3.0
	w.combat.tick_statuses(e, 0.01)
	t.check(e.push_stacks == 0, "catch-up decay stops at zero")
	e.shield = 10.0
	w.combat.push(e, push, w.combat.ctx_new(0))
	e.shield = 0.0
	w.combat.push(e, _op("ForceMove", {"dist": 0.0}), w.combat.ctx_new(0))
	t.check(e.push_stacks == 0, "a shielded or zero-distance push adds no resistance")
	e.free()
	var shielded := Enemy.new()
	shielded.setup(98003, "shielded", 100.0, game.wb.curve, game.spec)
	game.add_child(shielded)
	shielded.hp = shielded.max_hp * 0.65
	shielded.shield = shielded.max_hp * 1.2
	shielded.refresh_visual(game.now, 0.0)
	var quad := shielded.shield_bar.mesh as QuadMesh
	t.check(shielded.shield_bar.visible and is_equal_approx(quad.size.x, shielded.bar_w * 1.2),
		"shield segment uses max HP, including shield larger than max HP")
	t.check(is_equal_approx(quad.center_offset.x - quad.size.x * 0.5, shielded.bar_w * 0.15),
		"shield segment starts at the HP fill end")
	var rest := shielded.shield_bar.material_override
	shielded.flash_shield_bar()
	t.check(shielded.shield_bar.material_override != rest, "a shield hit switches to the flash material")
	shielded._shield_flash.custom_step(0.081)
	t.check(shielded.shield_bar.material_override == rest, "flash resets after 80 ms")
	shielded.shield = 0.0
	shielded.refresh_visual(game.now, 0.0)
	t.check(not shielded.shield_bar.visible, "a broken shield has no segment")
	shielded.free()
	w.combat = null
	t.finish()

class TracedCombat extends "res://scripts/combat.gd":
	var seen: Array = []
	func _init(g, spec_dict: Dictionary) -> void:
		super(g, spec_dict)
	func deal(e, amount: float, element: String, ctx: Dictionary, armor_bypass: float = 0.0, is_crit := false) -> void:
		seen.append([e.eid, ctx.get("hit_event", ""), ctx.get("hit_target", -1)])
		super.deal(e, amount, element, ctx, armor_bypass, is_crit)

class FixtureWorld extends RefCounted:
	var now := 0.0
	var enemies: Array = []
	var towers: Array = []
	var combat
	var vfx := FixtureVFX.new()
	func record_damage(_tower: int, _amount: float) -> void:
		pass

class FixtureVFX extends RefCounted:
	func field_start(_field: Dictionary) -> void:
		pass
	func link(_from: Vector3, _to: Vector3, _element: String, _verb: String) -> void:
		pass
	func damage_number(_enemy, _amount: float, _element: String, _is_crit := false) -> void:
		pass
	func shield_break(_enemy) -> void:
		pass
	func burst(_pos: Vector3, _element: String, _power: float) -> void:
		pass

	func push(_enemy) -> void:
		pass
