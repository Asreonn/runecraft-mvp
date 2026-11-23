extends RefCounted
## Exercise picked delivery with real enemies, lethal reactions and shared runtime guards.

func _enemy(game, along: float = 8.0):
	game._spawn("normal")
	var enemy = game.enemies.back()
	enemy.hp = 1000000.0
	enemy.armor = 0.0
	enemy.s = along
	enemy.sync_position()
	return enemy

func _reset(cb) -> void:
	cb.membership.clear()
	cb.fields.clear()
	cb.membership.invalidate()
	cb.minis.icd.clear()
	cb.stats.clear()
	for old in cb.game.enemies:
		old.alive = false

func _field(rl, recipe: String) -> Dictionary:
	for op in rl.walk(rl.compile_recipe(recipe).ops):
		if op.family == "CreateGroundField":
			return op
	return {}

func run(game, t) -> void:
	var cb = game.combat
	var rl = game.rl
	game.start_wave()
	_reset(cb)
	var example: String = "ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}"
	var program: Dictionary = rl.compile_recipe(example)
	var cold: Dictionary = {}
	for op in program.ops:
		if op.params.get("status", "") == "cold":
			cold = op
	var victim = _enemy(game)
	victim.st["cold|" + cold.uid] = {"op": cold, "stacks": int(cold.params.threshold) - 1, "left": 4.0}
	cb.run_event(program.ops, victim, victim.tile_pos(), cb.ctx_new(301))
	t.check(cb.stats.get("freeze", 0) == 1 and cb.fields.size() == 1, "picked trail is created by actual freeze")
	if not cb.fields.is_empty():
		t.check(cb.fields[0].pos == cb._cellv(victim.tile_pos()) and cb.fields[0].kind == "fire_field", "freeze field uses event position")
	var inside = _enemy(game)
	var outside = _enemy(game, 12.0)
	var before: float = inside.hp
	var tick_s: float = float(game.spec.reference.get("field_tick_s", 1.0)) + 0.05
	game.now += tick_s
	cb.update_fields(tick_s)
	t.check(inside.hp < before and inside.has("slow"), "field tick burns and applies nested chill to inside enemy")
	t.check(outside.hp == 1000000.0 and not outside.has("slow"), "field payload does not reach outside enemy")

	# A lethal enclosing hit still has an event position after its freeze reaction settles.
	_reset(cb)
	victim = _enemy(game)
	victim.hp = 1.0
	victim.st["cold|" + cold.uid] = {"op": cold, "stacks": int(cold.params.threshold) - 1, "left": 4.0}
	cb.run_event(program.ops, victim, victim.tile_pos(), cb.ctx_new(302))
	t.check(not victim.alive and cb.fields.size() == 1, "lethal freeze creates field without damaging corpse")

	_reset(cb)
	var field: Dictionary = _field(rl, example)
	var ctx: Dictionary = cb.ctx_new(303)
	cb.run_event([field], null, Vector2(10, 10), ctx)
	t.check(cb.fields.size() == 1 and cb.fields[0].pos == Vector2(10, 10), "position-only field event creates its field")
	cb.run_event([field], null, Vector2(11, 11), ctx)
	t.check(cb.fields.size() == 2, "vNext: no event budget, the next position gets its own field")
	cb.run_event([field], null, Vector2(11, 11), cb.ctx_new(303, 50))
	t.check(cb.fields.size() == 2, "the same source on the same cell refreshes (no generation cap involved)")

	# Two nodes on the same cell must both keep their distinct authored sub-programs.
	_reset(cb)
	victim = _enemy(game)
	var second: Dictionary = field.duplicate(true)
	second.uid += ".other"
	second.slots.trail = rl.compile_recipe("water2:wet").ops
	cb.run_event([field, second], victim, victim.tile_pos(), cb.ctx_new(304))
	game.now += tick_s
	cb.update_fields(tick_s)
	t.check(cb.fields.size() == 2 and victim.has("slow") and victim.has("wet"), "distinct picked sources retain both sub-programs on same cell")
	cb.run_event([field], victim, victim.tile_pos(), cb.ctx_new(304))
	t.check(cb.fields.size() == 2, "same source refreshes without duplicating field")

	_reset(cb)
	var crowd: Array = []
	for i in 18:
		crowd.append(_enemy(game))
	cb.run_event([field], crowd[0], crowd[0].tile_pos(), cb.ctx_new(305))
	game.now += tick_s
	cb.update_fields(tick_s)
	var damaged: int = 0
	for actor in crowd:
		if actor.hp < 1000000.0:
			damaged += 1
	t.check(damaged == crowd.size(), "vNext: one picked field tick reaches the whole crowd (no shared budget)", str(damaged))

	# Picked field lifecycle carriers can be authored without also running them every tick.
	_reset(cb)
	victim = _enemy(game)
	var arrival: Dictionary = field.duplicate(true)
	arrival.slot_meta.trail.carrier = "field_enter"
	cb.run_event([arrival], victim, victim.tile_pos(), cb.ctx_new(306, 0, null, 0.25))
	t.check(victim.has("slow") and cb.field_event_counts.get("field_enter", 0) > 0, "picked field accepts M09 enter carrier")
	victim.st.clear()
	game.now += tick_s
	cb.update_fields(tick_s)
	t.check(not victim.has("slow"), "M09 enter payload does not repeat on field tick")

	_reset(cb)
	victim = _enemy(game)
	var lava: Dictionary = _field(rl, "ice4{freeze:[volcano4:lava_pool]}")
	cb.run_event([lava], victim, victim.tile_pos(), cb.ctx_new(307))
	before = victim.hp
	game.now += tick_s
	cb.update_fields(tick_s)
	t.check(cb.fields.size() == 1 and cb.fields[0].kind == "lava_pool" and victim.hp < before, "picked lava pool ticks native lava damage")
	t.check(cb.minis.list.is_empty(), "picked lava pool never spawns volcano")

	# Every source still participates in the existing per-tower cap.
	for i in 10:
		var extra: Dictionary = field.duplicate(true)
		extra.uid += str(i)
		cb.run_event([extra], null, Vector2(i + 20, 10), cb.ctx_new(307))
	t.check(cb.fields.filter(func(f): return f.tower == 307).size() == 11, "vNext: no per-tower field cap (10 new + the pool)")
	t.finish()
