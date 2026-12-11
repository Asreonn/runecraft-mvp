extends RefCounted
## Invoked by tests/test_phase2_interactions.gd; no stepping or user saves.
func run(game, t) -> void:
	var g := FixtureWorld.new()
	g.combat = preload("res://scripts/combat.gd").new(g, game.spec)
	t.context = "phase2_interactions"
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/phase2_interaction_rows.json"))
	for row in rows: g.combat.INTER[row.id] = row
	var victims: Array = []
	for i in range(8):
		var e = preload("res://scripts/enemy.gd").new()
		e.eid = 90000 + i
		game.add_child(e)
		g.enemies.append(e)
		victims.append(e)
	var d := _op("Damage", {"amount": 10.0, "element": "light"})
	var p := _op("Pierce", {"n": 6, "power": 0.9})
	p.slots = {"pierce": [_op("Pierce", {"n": 2, "power": 0.8})]}
	_reset(g, victims, true)
	var ctx: Dictionary = g.combat.ctx_new(0)
	var before := _bounces(g)
	g.combat.run_event([d, p], victims[0], victims[0].tile_pos(), ctx)
	var state: Dictionary = ctx.budget.interaction_retargets.frozen_refracts
	t.check(int(state.left) == 0 and _bounces(g) - before == 2.0, "shared two-bounce limit with native and nested pierce")
	t.check(not state.busy, "iterative retarget exits guard")
	_reset(g, victims, true)
	ctx = g.combat.ctx_new(0)
	g.combat.run_event([d, _op("ChainTransfer", {"hops": 7, "power": 1.0})], victims[0], victims[0].tile_pos(), ctx)
	t.check(is_equal_approx(victims[1].hp, 100000.0 - 7.0), "native chain never revisits first refraction target")
	t.check(is_equal_approx(victims[2].hp, 100000.0 - 4.9), "native chain never revisits second refraction target")
	_reset(g, victims, false)
	ctx = g.combat.ctx_new(0)
	before = _bounces(g)
	g.combat.run_event([d], victims[0], victims[0].tile_pos(), ctx)
	t.check(_bounces(g) == before, "unfrozen source never refracts")
	_reset(g, victims, true)
	d.params.element = "fire"
	g.combat.run_event([d], victims[0], victims[0].tile_pos(), g.combat.ctx_new(0))
	t.check(_bounces(g) == before, "wrong element never refracts")
	d.params.element = "light"
	_reset(g, victims, false)
	victims[0].frozen_until = g.now + 10.0
	ctx = g.combat.ctx_new(0)
	g.combat.run_event([d], victims[0], victims[0].tile_pos(), ctx)
	t.check(_bounces(g) - before == 1.0, "nonfrozen next actor receives hit then stops")
	t.check(ctx.budget.interaction_retargets.frozen_refracts.visited.size() == 2, "no revisited refraction target")
	_reset(g, victims, true)
	ctx = g.combat.ctx_new(0, 0, {"left": 2})
	before = _bounces(g)
	g.combat.run_event([d], victims[0], victims[0].tile_pos(), ctx)
	# vNext: no application budget; the refraction is bounded by its own data (max_bounces) only.
	var maxb: int = int(g.combat.INTER.frozen_refracts.effect.retarget.max_bounces)
	t.check(_bounces(g) - before >= 1.0 and _bounces(g) - before <= maxb, "refraction is bounded by its own max_bounces", str(_bounces(g) - before))
	t.check(is_equal_approx((100000.0 - victims[1].hp) / (100000.0 - victims[0].hp), 0.7), "data decay applies on bounce")
	_reset(g, victims, true)
	g.combat.INTER.frozen_refracts.effect.retarget.range_tiles = 0.0
	before = _bounces(g)
	g.combat.run_event([d], victims[0], victims[0].tile_pos(), g.combat.ctx_new(0))
	t.check(_bounces(g) == before, "refraction respects range")
	g.combat.INTER.frozen_refracts.effect.retarget.range_tiles = 2.5
	_reset(g, victims, true)
	g.combat.run_event([d], victims[0], victims[0].tile_pos(), g.combat.ctx_new(0, int(g.combat.BUD.max_generation_hard)))
	t.check(_bounces(g) == before, "refraction respects hard generation limit")
	_reset(g, victims, false)
	victims[0].st["burn|fixture"] = {"left": 10.0}
	var shred := _op("ApplyStatus", {"status": "shred", "pct": 0.2, "dur": 3.0})
	g.combat.apply_status(victims[0], shred, g.combat.ctx_new(0))
	g.combat.apply_status(victims[1], shred, g.combat.ctx_new(0))
	t.check(is_equal_approx(float(victims[0].st["shred|interaction-test"].pct), 0.3), "burn strengthens generic shred")
	t.check(is_equal_approx(float(victims[1].st["shred|interaction-test"].pct), 0.2), "unburned shred unchanged")
	t.check(is_equal_approx(float(shred.params.pct), 0.2), "interaction preserves compiled params")
	victims[0].armor = 0.7
	victims[0].st["shred|second"] = {"pct": 0.2, "left": 3.0}
	victims[0].st["shred|expired"] = {"pct": 0.9, "left": 0.0}
	t.check(is_equal_approx(victims[0].effective_armor(), 0.4), "strongest active shred wins without stacking")
	_reset(g, victims, false)
	victims[0].st["lit|a"] = {"pct": 0.1, "left": 3.0}
	victims[0].st["lit|b"] = {"pct": 0.15, "left": 3.0}
	victims[0].st["lit|expired"] = {"pct": 0.9, "left": 0.0}
	g.combat.deal(victims[0], 10.0, "physical", g.combat.ctx_new(0))
	t.check(is_equal_approx(100000.0 - victims[0].hp, 11.5), "strongest active lit wins without multiplying")
	for e in victims:
		g.enemies.erase(e)
		e.free()
	g.combat = null
	t.finish()

func _reset(g, victims: Array, frozen: bool) -> void:
	for i in range(victims.size()):
		var e = victims[i]
		e.hp = 100000.0
		e.max_hp = e.hp
		e.armor = 0.0
		e.global_position = Vector3(float(i) * 0.5, 0.0, 0.0)
		e.frozen_until = g.now + 10.0 if frozen else -1.0
		e.st.clear()

func _op(family: String, params: Dictionary) -> Dictionary:
	return {"family": family, "params": params, "uid": "interaction-test", "depth": 0, "grade": 1, "slots": {}}

func _bounces(g) -> float:
	return float(g.combat.stats.get("interaction.frozen_refracts.bounce", 0.0))

class FixtureWorld extends RefCounted:
	var now := 0.0
	var enemies: Array = []
	var towers: Array = []
	var combat
	var vfx := FixtureVFX.new()
	func record_damage(_tower: int, _amount: float) -> void:
		pass

class FixtureVFX extends RefCounted:
	func link(_from: Vector3, _to: Vector3, _element: String, _verb: String) -> void:
		pass
	func damage_number(_enemy, _amount: float, _element: String, _is_crit := false) -> void:
		pass
	func shield_break(_enemy) -> void:
		pass
