extends RefCounted
## M09 lifecycle invariants and SUMMON-REWORK feedable field delivery.

func _enemy(game, along := 8.0):
	game._spawn("normal")
	var e = game.enemies.back()
	e.hp = 1000000.0
	e.armor = 0.0
	e.s = along
	e.sync_position()
	return e

func _op(payload: Array, reasons: Array = ["walked_out", "pushed_out", "field_expired"], allow_dead := false,
		charge_cap := 0, merge_owner_cell := false, uid := "m09.fixture", duration := 20.0) -> Dictionary:
	return {"family": "CreateGroundField", "uid": uid, "depth": 0,
		"params": {"kind": "m09", "r": 0.1, "dur": duration, "native": [],
			"field_charge_cap": charge_cap, "merge_owner_cell": merge_owner_cell},
		"slots": {"field_enter": payload, "field_exit": payload},
		"slot_meta": {"field_enter": {"carrier": "field_enter"},
			"field_exit": {"carrier": "field_exit", "exit_reasons": reasons, "allow_dead": allow_dead}}}

func _reset(cb) -> void:
	cb.membership.clear()
	cb.fields.clear()
	cb.membership.invalidate()
	for old in cb.game.enemies:
		old.alive = false
	cb.field_event_counts.clear()
	cb.stats.clear()

func run(game, t) -> void:
	var cb = game.combat
	game.start_wave()
	_reset(cb)
	var payload: Array = game.rl.compile_recipe("stone1").ops.filter(func(o): return o.family == "Damage")
	var e = _enemy(game)
	cb.make_field(e.tile_pos(), _op(payload), cb.ctx_new(901))
	cb.update_fields(0.0)
	var hp_enter: float = e.hp
	t.check(cb.field_event_counts.get("field_enter", 0) == 1 and hp_enter < 1000000.0, "M09 initial membership emits one enter payload")
	cb.update_fields(0.0)
	cb.update_fields(0.1)
	t.check(e.hp == hp_enter and cb.field_event_counts.get("field_enter", 0) == 1, "M09 stationary member does not repeat enter or payload")
	cb.move(e, 2.0, true)
	var hp_exit: float = e.hp
	t.check(cb.field_event_counts.get("field_exit.pushed_out", 0) == 1 and hp_exit < hp_enter, "M09 forced move synchronously exits once")
	cb.update_fields(0.0)
	t.check(e.hp == hp_exit, "M09 following field step cannot duplicate forced exit")
	cb.move(e, 2.0, false)
	cb.move(e, 2.0, true)
	t.check(cb.field_event_counts.get("field_enter", 0) == 2 and cb.field_event_counts.get("field_exit.pushed_out", 0) == 2, "M09 ICD still observes denied membership transitions")
	t.check(e.hp == hp_exit, "M09 denied reentry suppresses both enter and matching exit payload")
	game.now += 1.01
	cb.move(e, 2.0, false)
	t.check(e.hp < hp_exit, "M09 reentry after ICD delivers enter again")
	cb.move(e, 2.0, false)
	t.check(cb.field_event_counts.get("field_exit.walked_out", 0) == 1, "M09 ordinary movement reports walked_out")

	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op(payload, ["died"]), cb.ctx_new(902))
	cb.update_fields(0.0)
	var before_death: float = e.hp
	cb.kill(e, cb.ctx_new(902))
	cb.update_fields(0.0)
	t.check(cb.field_event_counts.get("field_exit.died", 0) == 1, "M09 death inside exits exactly once")
	t.check(e.hp == before_death, "M09 default terminal exit skips payload")

	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op(payload), cb.ctx_new(903))
	cb.update_fields(0.0)
	var before_expiry: float = e.hp
	cb.update_fields(21.0)
	cb.update_fields(0.0)
	t.check(cb.fields.is_empty() and cb.field_event_counts.get("field_exit.field_expired", 0) == 1, "M09 expiry flushes membership once")
	t.check(e.hp < before_expiry, "M09 authored expiry exit delivers payload to living member")

	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op(payload), cb.ctx_new(904))
	cb.update_fields(0.0)
	var before_leak: float = e.hp
	game._leak(e)
	cb.update_fields(0.0)
	t.check(cb.field_event_counts.get("field_exit.leaked", 0) == 1 and e.hp == before_leak, "M09 leak cleans membership without default payload")

	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op(payload), cb.ctx_new(905))
	cb.update_fields(0.0)
	cb.remove_field_enemy(e)
	cb.remove_field_enemy(e)
	t.check(cb.field_event_counts.get("field_exit.despawned", 0) == 1, "M09 explicit removal is idempotent")

	_reset(cb)
	e = _enemy(game)
	# vNext: generations no longer cap events (lineage does); a deep-generation field still delivers its enter event.
	var capped: Dictionary = cb.ctx_new(906, 50)
	cb.make_field(e.tile_pos(), _op(payload), capped)
	cb.update_fields(0.0)
	t.check(e.hp < 1000000.0 and cb.field_event_counts.get("field_enter", 0) == 1, "vNext: a deep-generation field event still runs (no generation cap)")

	_reset(cb)
	e = _enemy(game)
	var legacy := _op(payload)
	legacy.slots = {}
	legacy.slot_meta = {}
	cb.make_field(e.tile_pos(), legacy, cb.ctx_new(907))
	cb.update_fields(0.0)
	cb.move(e, 2.0, true)
	t.check(e.hp == 1000000.0, "M09 legacy fields without new slots gain no payload")

	_reset(cb)
	var capacity: int = 18                          # vNext: no shared application budget; every member is reached
	var crowd: Array = []
	for i in capacity:
		crowd.append(_enemy(game))
	cb.make_field(crowd[0].tile_pos(), _op(payload), cb.ctx_new(908))
	var damaged := 0
	for actor in crowd:
		if actor.hp < 1000000.0:
			damaged += 1
	t.check(damaged == capacity and cb.field_event_counts.get("field_enter", 0) == capacity, "vNext: a field batch reaches and records every member", str(damaged))

	# Creating another field from a callback cannot mint a fresh root budget.
	_reset(cb)
	e = _enemy(game)
	var nested_field := _op(payload)
	nested_field.params.kind = "m09_nested"
	var recursive_payload: Array = payload.duplicate()
	recursive_payload.append(nested_field)
	var one_application: Dictionary = cb.ctx_new(910)
	one_application.budget.left = 1
	cb.make_field(e.tile_pos(), _op(recursive_payload), one_application)
	var single_damage: float = 1000000.0 - hp_enter
	t.check(is_equal_approx(1000000.0 - e.hp, single_damage) and one_application.budget.left == 0, "M09 nested field creation shares exhausted callback budget")
	t.check(cb.fields.size() == 2 and cb.field_event_counts.get("field_enter", 0) == 2, "M09 recursive field still observes its member after budget exhaustion")

	# Explicit terminal opt-in may propagate from a corpse; default gating cannot.
	for opt_in in [false, true]:
		_reset(cb)
		e = _enemy(game)
		var neighbor = _enemy(game, 8.3)
		var chain: Dictionary = game.rl.compile_recipe("electric3{chain:[stone1]}").ops.filter(func(o): return o.family == "ChainTransfer")[0]
		var terminal := _op([], ["died"], opt_in)
		terminal.slots.field_exit = [chain]
		cb.make_field(e.tile_pos(), terminal, cb.ctx_new(909))
		cb.kill(e, cb.ctx_new(909))
		t.check((neighbor.hp < 1000000.0) == opt_in, "M09 terminal propagation requires explicit allow_dead=" + str(opt_in))

	# Multiple authored aliases retain independent filters even on one carrier.
	_reset(cb)
	e = _enemy(game)
	var stronger: Array = payload.duplicate(true)
	stronger[0].params.amount *= 3.0
	var aliases := _op([])
	aliases.slots = {"on_walk": payload, "on_expiry": stronger}
	aliases.slot_meta = {"on_walk": {"carrier": "field_exit", "exit_reasons": ["walked_out"]},
		"on_expiry": {"carrier": "field_exit", "exit_reasons": ["field_expired"]}}
	cb.make_field(e.tile_pos(), aliases, cb.ctx_new(911))
	cb.move(e, 2.0, false)
	t.check(is_equal_approx(1000000.0 - e.hp, single_damage), "M09 same-carrier aliases run only walked_out payload once")
	game.now += 1.01
	cb.move(e, 2.0, true)
	cb.update_fields(21.0)
	t.check(is_equal_approx(1000000.0 - e.hp, single_damage * 4.0), "M09 same-carrier aliases run only expiry payload once")

	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op([], ["field_replaced"]), cb.ctx_new(912))
	var evicted: Dictionary = cb.fields[0]
	for i in 12:
		var replacement := _op([])
		replacement.params.kind = "m09_cap_" + str(i)
		cb.make_field(e.tile_pos(), replacement, cb.ctx_new(912))
	t.check(cb.fields.size() == 13 and cb.field_event_counts.get("field_exit.field_replaced", 0) == 0, "vNext: no per-tower field cap, nothing is replaced")
	t.check(cb.fields.has(evicted), "vNext: the first field still exists")

	for freed in [false, true]:
		_reset(cb)
		e = _enemy(game)
		cb.make_field(e.tile_pos(), _op([]), cb.ctx_new(913))
		var orphan: Dictionary = cb.fields[0]
		game.enemies.erase(e)
		if freed:
			e.free()
		cb.update_fields(0.0)
		cb.update_fields(0.0)
		t.check(orphan.members.is_empty() and orphan.reentry.is_empty() and cb.field_event_counts.get("field_exit.despawned", 0) == 1, "M09 absent actor cleaned exactly once freed=" + str(freed))
		if not freed:
			e.free()

	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op([]), cb.ctx_new(914))
	var visited: Dictionary = cb.fields[0]
	cb.move(e, 2.0, false)
	t.check(visited.reentry.has(e.eid), "M09 departed visitor retains active ICD")
	game.now += 1.01
	cb.update_fields(0.0)
	t.check(visited.reentry.is_empty(), "M09 expired visitor cooldown is pruned")

	_reset(cb)
	e = _enemy(game)
	var exhausted: Dictionary = cb.ctx_new(915)
	exhausted.budget.left = 0
	cb.make_field(e.tile_pos(), _op(payload), exhausted)
	t.check(e.hp == 1000000.0 and cb.field_event_counts.get("field_enter", 0) == 1, "M09 creation with exhausted incoming budget observes without payload")

	# Private spec override tests arbitrary slot names routed by carrier metadata.
	var rl = game.rl
	var shipped: Dictionary = rl.spec
	rl.spec = shipped.duplicate(true)
	var rune: Dictionary = rl.spec.runes.fire
	rune.ops["test_field"] = {"family": "CreateGroundField", "r": 1, "dur": 2, "kind": "test", "native": []}
	for carrier in ["field_enter", "field_exit"]:
		var ability := {"id": "test_" + carrier, "grade": 5, "tr": "test", "ops": ["test_field"],
			"slot": "custom_" + carrier, "carrier": carrier, "exit_reasons": ["died"], "allow_dead": true}
		rune.abilities.append(ability)
		rune.ability_by_id[ability.id] = ability
	var program: Dictionary = rl.compile_recipe("fire5{test_field_enter:[stone1],test_field_exit:[stone1]}")
	var authored: Array = program.ops.filter(func(o): return o.family == "CreateGroundField")
	t.check(authored.size() == 1, "M09 private compiler fixture authors one field")
	if authored.size() == 1:
		var field: Dictionary = authored[0]
		t.check(field.slots.has("custom_field_enter") and field.slot_meta.custom_field_enter.carrier == "field_enter", "M09 arbitrary enter slot retains carrier")
		t.check(field.slot_meta.custom_field_exit.exit_reasons == ["died"] and field.slot_meta.custom_field_exit.allow_dead, "M09 compiler preserves terminal exit filters and opt-in")
	rl.spec = shipped
	# Status-produced trails use the same lifecycle-slot adapter as CreateGroundField.
	_reset(cb)
	rl.spec = shipped.duplicate(true)
	var trail_ability: Dictionary = {"id": "test_trail_enter", "grade": 3, "tr": "test",
		"ops": ["burn"], "slot": "trail_arrival", "carrier": "field_enter"}
	rl.spec.runes.fire.abilities.append(trail_ability)
	rl.spec.runes.fire.ability_by_id[trail_ability.id] = trail_ability
	var trail_program: Dictionary = rl.compile_recipe("fire3{test_trail_enter:[stone1]}")
	rl.spec = shipped
	var burn: Dictionary = trail_program.ops.filter(func(o): return o.family == "ApplyStatus" and o.params.status == "burn")[0]
	e = _enemy(game)
	cb.apply_status(e, burn, cb.ctx_new(920))      # 2026-11-24: the first trail piece is born at ignition (no walk needed)
	var trail_hp: float = e.hp
	t.check(cb.fields.size() == 1 and cb.fields[0].kind == "fire_trail" and trail_hp < 1000000.0,
		"M09 test-spec lifecycle graft reaches status-produced trail")
	cb.update_fields(0.0)
	t.check(e.hp == trail_hp and cb.field_event_counts.get("field_enter", 0) == 1,
		"M09 trail lifecycle graft delivers once without changing native tick")

	_reset(cb)
	var charged_crowd: Array = []
	for _i in 4:
		charged_crowd.append(_enemy(game))
	var charged := _op(payload, ["walked_out", "pushed_out", "field_expired"], false, 3, true, "m09.charge")
	cb.make_field(charged_crowd[0].tile_pos(), charged, cb.ctx_new(921))
	var charged_field: Dictionary = cb.fields[0]
	var charged_damaged := charged_crowd.filter(func(actor): return actor.hp < 1000000.0).size()
	t.check(charged_field.field_charge == 0 and charged_field.field_discharged and cb.stats.get("field.discharge", 0) == 1,
		"first eligible entry discharges once without waiting for the charge cap")
	t.check(charged_damaged == 1 and cb.field_event_counts.get("field_enter", 0) == 4,
		"field charge cap admits one payload; later entries do not repeat the discharge", str(charged_damaged))

	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op([], [], false, 3, true, "m09.merge_a", 2.0), cb.ctx_new(922))
	var merged_field: Dictionary = cb.fields[0]
	merged_field.field_charge = 2
	merged_field.left = 1.0
	cb.make_field(e.tile_pos(), _op([], [], false, 3, true, "m09.merge_b", 20.0), cb.ctx_new(922))
	t.check(cb.fields.size() == 1 and merged_field.left == 20.0, "same owner and cell merge refreshes one field")
	t.check(merged_field.field_charge == 2 and merged_field.event_entries.field_enter.size() == 2,
		"field merge preserves charge and unions distinct graft sources")
	_reset(cb)
	e = _enemy(game)
	cb.make_field(e.tile_pos(), _op([], [], false, 3, true, "m09.feed"), cb.ctx_new(923))
	var fed_field: Dictionary = cb.fields[0]
	var shared_feed: Dictionary = cb.ctx_new(923)
	shared_feed.valid_hit_uid = "one.contact"
	cb.run_event(payload, e, e.tile_pos(), shared_feed)
	cb.run_event(payload, e, e.tile_pos(), shared_feed)
	cb.run_event(payload, e, e.tile_pos(), cb.ctx_new(999))
	t.check(fed_field.field_charge == 1, "one owner contact feeds once; another owner cannot feed it")
	var own_tick: Dictionary = cb.ctx_new(923)
	own_tick.field_id = fed_field.fid
	cb.run_event(payload, e, e.tile_pos(), cb.child_ctx(own_tick, 1, 1.0))
	t.check(fed_field.field_charge == 1, "field ticks and their children cannot feed fields")
	fed_field.event_ops.field_enter = payload
	fed_field.event_entries.field_enter[0].ops = payload
	cb.run_event(payload, e, e.tile_pos(), cb.ctx_new(923))
	cb.run_event(payload, e, e.tile_pos(), cb.ctx_new(923))
	t.check(fed_field.field_charge == 3 and fed_field.field_discharged and cb.stats.get("field.discharge", 0) == 1,
		"accepted owner events feed an occupied cell and release a single stored payload at the cap")
	var feed_after: float = e.hp
	cb.run_event(payload, e, e.tile_pos(), cb.ctx_new(923))
	t.check(is_equal_approx(feed_after - e.hp, single_damage), "discharged field never repeats its graft")
	t.finish()
