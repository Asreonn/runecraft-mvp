extends RefCounted
const LegacyWater := preload("res://tests/fixtures/legacy_water.gd")
## Event-local evidence: lethal thresholds, first movement, held births and isolated mini attacks.

func _status(rl, ops: Array, name: String) -> Dictionary:
	for op in rl.walk(ops):
		if op.family == "ApplyStatus" and op.params.status == name:
			return op
	return {}

func _enemy(game):
	game._spawn("normal")
	var e = game.enemies.back()
	e.hp = 1000000.0
	e.armor = 0.0
	return e

func _prime(e, cold: Dictionary) -> void:
	e.st["cold|" + cold.uid] = {"op": cold, "stacks": int(cold.params.threshold) - 1, "left": 4.0}

func run(game, t) -> void:
	var rl = game.rl
	var cb = game.combat
	game.start_wave()
	var lethal: Dictionary = rl.compile_recipe("ice5{freeze:[mana1]}")
	var cold := _status(rl, lethal.ops, "cold")
	t.check(cold.params.get("event_phase") == "pre_damage", "cold has compiled pre_damage phase")
	var e = _enemy(game)
	_prime(e, cold)
	e.hp = 1.0
	cb.stats.clear()
	var mana_before: float = game.economy.total_rune_income
	cb.run_event(lethal.ops, e, e.tile_pos(), cb.ctx_new(31))
	t.check(not e.alive and cb.stats.get("freeze", 0) == 1 and cb.stats.get("kill_frozen", 0) == 1, "C31 lethal hit contributes threshold and kills frozen", str(cb.stats))
	t.check(cb.stats.get("status.cold", 0) == 1, "C31 cold executes once")
	t.check(game.economy.total_rune_income > mana_before, "C31 lethal freeze reaction pays mana")

	var tick: Dictionary = rl.compile_recipe("fire3{burn:[ice3]}")
	var burn := _status(rl, tick.ops, "burn")
	var tick_cold := _status(rl, burn.slots.tick, "cold")
	t.check(tick_cold.params.get("event_phase") == "pre_tick_damage", "tick cold has compiled pre_tick_damage phase")
	e = _enemy(game)
	cb.apply_status(e, burn, cb.ctx_new(40))
	_prime(e, tick_cold)
	e.hp = 1.0
	cb.stats.clear()
	cb.tick_statuses(e, 1.0)
	t.check(not e.alive and cb.stats.get("freeze", 0) == 1 and cb.stats.get("kill_frozen", 0) == 1, "C40 lethal burn tick contributes cold before death", str(cb.stats))
	t.check(cb.stats.get("status.cold", 0) == 1 and cb.stats.get("phase.pre_tick_damage", 0) > 0, "C40 cold tick delivered once")

	var push_prog: Dictionary = LegacyWater.compiler(game).compile_recipe("water3{push:[blood3]}")
	var push_op: Dictionary = {}
	for op in push_prog.ops:
		if op.family == "ForceMove":
			push_op = op
	e = _enemy(game)
	e.s = 8.0
	e.sync_position()
	var hp0: float = e.hp
	cb.stats.clear()
	cb.run_event([push_op], e, e.tile_pos(), cb.ctx_new(19))
	t.check(cb.stats.get("push.with_bleed", 0) == 1 and cb.stats.get("push.without_bleed", 0) == 0, "C19 first push already has bleed", str(cb.stats))
	t.check(e.hp < hp0 and cb.stats.get("phase.before_force_move", 0) > 0, "C19 first forced movement deals bleed damage")

	# V4 (K-V4-03): Mode A water2:wet compiles to generic PrimeStatus (status phase), while native water2 wet stays pre_damage.
	var prime_prog: Dictionary = rl.compile_recipe("electric5{electric_hit:[water2:wet]}")
	var prime := _status(rl, prime_prog.ops, "prime")
	var wet := _status(rl, rl.compile_recipe("water2").ops, "wet")
	t.check(prime.params.get("event_phase") == "status" and not wet.is_empty(), "grafted prime is status phase while native water2 retains wet")
	var electric: Dictionary = {}
	for op in prime_prog.ops:
		if op.family == "Damage" and op.params.element == "electric":
			electric = op
	e = _enemy(game)
	cb.run_event([electric, prime], e, e.tile_pos(), cb.ctx_new(41))
	var dry: float = 1000000.0 - e.hp
	t.check(e.has("prime") and not e.has("wet"), "C41 Mode A soak applies prime, never wet")
	game.now += 0.05                              # the next attack (2026-11-24: never consumed in its own instant)
	cb.run_event([electric, prime], e, e.tile_pos(), cb.ctx_new(41))
	var primed_hit: float = (1000000.0 - e.hp) - dry
	t.check(primed_hit > dry, "C41 primed next electric hit receives prime bonus", "dry=%f primed=%f" % [dry, primed_hit])
	e = _enemy(game)
	cb.run_event([wet, electric], e, e.tile_pos(), cb.ctx_new(41))
	var amplified: float = 1000000.0 - e.hp
	t.check(amplified > dry, "C41 first electric hit uses same-event native wet", "dry=%f wet=%f" % [dry, amplified])
	var shred := _status(rl, rl.compile_recipe("stone3").ops, "shred")
	t.check(shred.params.get("event_phase") != "pre_damage", "shred stays outside pre_damage; statuses are not globally promoted")

	# C23: the inner cold must precede a lethal transferred chain payload as well.
	for old in game.enemies:
		old.alive = false
	var shard_prog: Dictionary = rl.compile_recipe("ice5{ice_shards:[electric3{chain:[ice3]}]}")
	var shard_cold := _status(rl, shard_prog.ops, "cold")
	var chain: Dictionary = {}
	for op in shard_cold.slots.shards:
		if op.family == "ChainTransfer":
			chain = op
	var nested_cold := _status(rl, chain.slots.jump, "cold")
	var carry: Array = shard_cold.slots.shards.filter(func(op): return op.family in cb.PAYLOAD)
	var origin = _enemy(game)
	origin.s = 6.0
	origin.sync_position()
	e = _enemy(game)
	e.s = 6.4
	e.sync_position()
	e.hp = 1.0
	_prime(e, nested_cold)
	cb.stats.clear()
	var chain_ctx: Dictionary = cb.ctx_new(23)
	cb.propagate(chain, carry, origin, origin.tile_pos(), chain_ctx)
	t.check(not e.alive and cb.stats.get("freeze", 0) == 1 and cb.stats.get("kill_frozen", 0) == 1, "C23 lethal chain hit includes nested cold before transferred damage", str(cb.stats))
	t.check(cb.stats.get("status.cold", 0) == 1, "C23 nested cold executes once")
	# vNext keeps counting applications (never capping them): the pre-phase still rides the same single application.
	t.check(int(chain_ctx.budget.left) == int(cb.UNLIMITED) - 1, "C23 pre-phase shares one target application with carried payload")

	# A genuine high-generation delivery still lands. The nested copy has the
	# same uid and must terminate by ancestry even with the vNext caps removed.
	var recursive := chain.duplicate(true)
	recursive.params.hops = 1
	var repeat := recursive.duplicate(true)
	repeat.slots.clear()
	recursive.slots = {"jump": [repeat]}
	var receiver = _enemy(game)
	receiver.s = 6.4
	receiver.sync_position()
	cb.stats.clear()
	cb.run_event([recursive], origin, origin.tile_pos(), cb.ctx_new(23, 40))
	t.check(cb.stats.get("prop.ChainTransfer.hit", 0) == 1 and cb.stats.get("prop.ChainTransfer.run", 0) == 1
		and cb.stats.get("lineage.blocked", 0) == 1, "vNext high-generation chain lands once and terminates on repeated ancestry", str(cb.stats))

	# Birth records are delivered once, retained on invalid contact, and owned by the unit.
	var birth_prog: Dictionary = rl.compile_recipe("hive3{brood:[ice3]}")
	var summon: Dictionary = {}
	for op in birth_prog.ops:
		if op.family == "SummonHive":
			summon = op
	var pending: Array = cb.birth_pending(summon, Vector2(-1000, -1000), cb.ctx_new(17))
	t.check(not pending.is_empty(), "C17 no birth target creates pending record")
	var unit := {"pending_birth": pending}
	cb.stats.clear()
	cb.first_contact(unit, null, cb.ctx_new(17))
	t.check(not unit.pending_birth.is_empty() and cb.stats.get("birth.delivered_first_contact", 0) == 0, "invalid first contact does not consume birth")
	e = _enemy(game)
	cb.first_contact(unit, e, cb.ctx_new(17))
	cb.first_contact(unit, e, cb.ctx_new(17))
	t.check(unit.pending_birth.is_empty() and cb.stats.get("birth.delivered_first_contact", 0) == 1, "C17 first valid contact delivers exactly once", str(cb.stats))
	t.check(cb.stats.get("status.cold", 0) == 1, "C17 birth cold is delivered once")
	var dead = _enemy(game)
	dead.alive = false
	unit = {"pending_birth": pending.duplicate()}
	cb.first_contact(unit, dead, cb.ctx_new(17))
	t.check(not unit.pending_birth.is_empty(), "dead target cannot consume pending birth")

	# Fresh scene prevents root attacks or another mini from supplying C45's cold.
	game = await t.fresh_game()
	t.fill(game, false)
	var tower = t.build(game)
	if tower != null:
		rl = game.rl
		cb = game.combat
		tower.set_rune(rl.parse("fire3{fire_hit:[golem3{golem_punch:[ice3]}]}"))
		game.start_wave()
		e = _enemy(game)
		e.position = tower.position + Vector3(0, 0, 2)
		var minis: Array = tower.hit_ops.filter(func(op): return op.params.get("mini", 0))
		if t.check(minis.size() == 1, "C45 compiles one mini golem"):
			var mini: Dictionary = minis[0]
			var attack: Array = mini.slots.get("attack", [])
			var shown: Dictionary = preload("res://ui/rune_view.gd").build(game, tower.rune)
			var shown_ice: Dictionary = shown.kids[0].kids[0].kids[0].kids[0]
			t.check(shown_ice.ops.size() == 3, "C45 inspector presents each authored ice op once", str(shown_ice.ops))
			var authored: Array = []
			for path_ops in rl.presentation_index(rl.compile_recipe(tower.rune).ops).values():
				authored.append_array(path_ops)
			var cold_text: String = rl.op_text(authored.filter(func(o): return o.family == "ApplyStatus" and o.params.status == "cold")[0])
			t.check(rl.describe(rl.compile_recipe(tower.rune)).count(cold_text) == 1, "C45 plain description presents original cold once, not its half-power attack copy")
			t.check(not _status(rl, attack, "cold").is_empty(), "C45 mini attack carries grafted cold")
			t.check(rl.walk(attack).all(func(op): return op.family not in rl.SUMMONS), "mini attack recursively excludes summon families")
			var ctx: Dictionary = tower.root_ctx()
			var gated: Array = cb.minis.gate([mini], ctx)
			cb.stats.clear()
			cb.minis.spawn(gated[0], e, e.tile_pos(), ctx)
			t.check(cb.stats.get("mini_payload.status.cold", 0) == 0 and not e.has("cold"), "C45 spawn alone supplies no attack cold")
			t.check(cb.minis.gate([mini], ctx).size() == 1, "vNext: no node cooldown - the next event may spawn again")
			for i in 120:
				cb.minis.step(1.0 / 30.0)
				game.now += 1.0 / 30.0
			t.check(cb.stats.get("mini_payload.attack", 0) > 0 and cb.stats.get("mini_payload.status.cold", 0) > 0, "C45 isolated actual mini step delivers attack cold", str(cb.stats))
			t.check(game.dmg_log.has(int(ctx.tower)) and game.dmg_log.size() == 1, "mini attack damage belongs only to owning tower", str(game.dmg_log.keys()))
			var cold_before: float = cb.stats.get("status.cold", 0)
			cb.run_event(attack, e, e.tile_pos(), cb.ctx_new(int(ctx.tower)))
			t.check(cb.stats.get("status.cold", 0) > cold_before, "vNext: unit attack payload is never budget-blocked")
			cb.minis.clear_owner(int(ctx.tower))
			t.check(cb.minis.list.is_empty(), "clearing owner drops mini units and pending records")
	# Graft cue (user, 2026-11-02): triggers are grouped per tower and donor family for the badges above the
	# tower's rune; a burst inside GRAFT_GROUP_S is one pop; the target gets no per-trigger cue.
	var cb2 = game.combat
	cb2.graft_recent.clear()
	var g_op := {"depth": 1, "rune": "ice", "grade": 3}
	game.now += 1.0
	var bursts0: float = cb2.stats.get("graft_burst", 0)
	for i in 30:
		cb2.graft_trigger(g_op, null, {"tower": 7})
	t.check(cb2.stats.get("graft_burst", 0) - bursts0 == 1, "30 triggers in one instant are one burst", str(cb2.stats.get("graft_burst", 0) - bursts0))
	var pop0: float = cb2.graft_recent[7]["ice"].pop
	game.now += cb2.GRAFT_GROUP_S * 0.5
	cb2.graft_trigger(g_op, null, {"tower": 7})
	t.check(cb2.graft_recent[7]["ice"].pop == pop0, "a trigger inside the group window keeps the same pop")
	game.now += cb2.GRAFT_GROUP_S * 2.0
	cb2.graft_trigger(g_op, null, {"tower": 7})
	t.check(cb2.graft_recent[7]["ice"].pop > pop0, "a later trigger starts a new pop")
	cb2.graft_trigger({"depth": 2, "rune": "electric", "grade": 3}, null, {"tower": 7})
	cb2.graft_trigger({"depth": 0, "rune": "fire", "grade": 5}, null, {"tower": 7})
	t.check(cb2.graft_recent[7].size() == 2, "families are grouped; root ops (depth 0) are not grafts", str(cb2.graft_recent[7].keys()))
	t.check(game.vfx.get_child_count() >= 0 and not "graft_pool" in game.vfx, "no per-target graft ring remains in the VFX layer")
	# the path is assembled so tools/verify_layout.py does not read this absence check as a live res:// reference
	t.check(not FileAccess.file_exists("res://ui/" + "graft_badges.gd"), "graft family drawing removed; combat events remain available")
	# T01 readability (user, 2026-11-02): one ice shell per frozen enemy, removed the frame the freeze ends
	var fz = _enemy(game)
	var vf = game.vfx
	fz.frozen_until = game.now + 1.0
	vf.freeze(fz, 1.0)
	fz.frozen_until = game.now + 1.5
	vf.freeze(fz, 0.5)
	var shells: Array = vf.fx.filter(func(f): return f.kind == "shell" and f.get("e") == fz)
	t.check(shells.size() == 1, "a re-freeze extends the one ice shell instead of stacking another", str(shells.size()))
	game.now += 1.2
	vf._update_fx(0.0)
	t.check(vf.fx.filter(func(f): return f.kind == "shell" and f.get("e") == fz).size() == 1, "the shell stays while the enemy is still frozen")
	game.now += 0.4
	vf._update_fx(0.0)
	t.check(vf.fx.filter(func(f): return f.kind == "shell" and f.get("e") == fz).is_empty() and not fz.has_meta("ice_shell"), "the shell is gone the frame the freeze ends")
	t.finish()
