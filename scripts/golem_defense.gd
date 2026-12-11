extends RefCounted
## Incoming summon damage only. Never participates in enemy navigation or collision.
const Enemy := preload("res://scripts/enemy.gd")
const SummonRuntime := preload("res://scripts/summon_runtime.gd")
var combat
var game

func _init(c) -> void:
	combat = weakref(c)
	game = c.game

## Use the same HP curve, normal type curve and campaign multiplier as spawned enemies.
## Normalize against W1/M1, so authored grade HP remains meaningful in the opening wave.
func hp_scale() -> float:
	var spec: Dictionary = game.spec
	var normal: Dictionary = Enemy.get_types(spec).normal
	var wave: int = maxi(1, int(game.wave))
	var map_index: int = game.enemy_map_index()
	var mult: float = game.campaign.multiplier(wave, "hp") if game.campaign != null else 1.0
	var current := Enemy.scaled_stats(normal, game.wave_hp(wave) * mult, spec, wave, map_index)
	var base: float = float(spec.waves.hp_base) * float(spec.waves.get("initial_hp_mult", 1.0)) * game.pace("enemy_hp")
	var first := Enemy.scaled_stats(normal, base, spec, 1, 1)
	return float(current.hp) / maxf(0.001, float(first.hp))

func start(state: Dictionary, params: Dictionary, ops: Array, intercept_reactions: Array = []) -> void:
	var hp_mult: float = preload("res://scripts/v3_artifacts.gd").golem_hp_mult(game)
	state["max_hp"] = float(params.hp) * hp_scale() * hp_mult
	state["hp"] = state.max_hp
	state["incoming"] = ops.filter(func(o): return o.family == "ModifyIncomingDamage")
	state["intercept_reactions"] = intercept_reactions.duplicate()
	state["reaction_until"] = {}
	state["born"] = game.now
	state["alive"] = true
	SummonRuntime.start_decay(state, game.spec, float(params.life))
	game.vfx.summon_health(state.get("health_node", state.node), 1.0, false)
	combat.get_ref().count("golem.spawn")

## Called even without a target. Wear is not an enemy hit and never triggers Stone Skin grafts.
func decay(state: Dictionary, dt: float) -> bool:
	var was_alive: bool = bool(state.alive)
	var alive: bool = SummonRuntime.decay(state, dt)
	game.vfx.summon_health(state.get("health_node", state.node), float(state.hp) / float(state.max_hp), false)
	if was_alive and not alive:
		combat.get_ref().count("golem.death")
	return alive

## Snapshot the contacts before reactions (a graft may push or kill its attacker).
## Frozen/stunned enemies cannot attack; neither HP loss nor retaliation moves an enemy by itself.
func step(state: Dictionary, dt: float, tower: int, power: float) -> bool:
	var cb = combat.get_ref()
	var pos := Vector2(state.pos.x, state.pos.z) * 0.5
	var radius: float = float(game.spec.summon_defense.contact_radius_tiles)
	var reduction := 0.0
	var reactions: Array = []
	for op in state.incoming:
		reduction = maxf(reduction, float(op.params.pct))
		reactions.append_array(op.slots.get("defense", []))
	reactions.append_array(state.get("intercept_reactions", []))
	var guard: Dictionary = state.get("guard", {})
	if not guard.is_empty():
		if game.now < float(guard.until):
			reduction = maxf(reduction, float(guard.pct))
			reactions.append_array(guard.get("reactions", []))
		else:
			state.erase("guard")
	reduction = clampf(reduction, 0.0, 1.0)
	# Snapshot contacts in the original enemy order before any defensive callback.
	# An empty reaction clock needs no second all-enemy scan or ID dictionary.
	var contacts: Array = []
	var active_ids: Dictionary = {}
	var clocks: Dictionary = state.get("reaction_until", {})
	for enemy in game.enemies:
		if not enemy.alive or enemy.leaked:
			continue
		if not clocks.is_empty():
			active_ids[int(enemy.eid)] = true
		if enemy.tile_pos().distance_to(pos) <= radius:
			contacts.append(enemy)
	for eid in clocks.keys():
		if not active_ids.has(int(eid)) or float(clocks[eid]) <= game.now:
			clocks.erase(eid)
	var contact_window: float = maxf(0.01, float(game.spec.summon_defense.get("contact_window_s", 1.0)))
	var hit := false
	for enemy in contacts:
		if not enemy.alive or enemy.leaked or game.now < maxf(enemy.frozen_until, enemy.stun_until):
			continue
		var raw: float = enemy.contact_dps * dt
		var amount := minf(float(state.hp), maxf(0.0, raw * (1.0 - reduction)))
		if amount <= 0.0:
			continue
		state.hp = maxf(0.0, float(state.hp) - amount)
		hit = true
		cb.count("golem.incoming", amount)
		cb.count("golem.prevented", raw * reduction)
		cb.count("golem.damaged")
		for op in state.incoming:
			if float(op.params.pct) > 0.0:
				cb.ability_sound(op, enemy, pos, {"tower": tower}, "defense")
		react(state, enemy, tower, power, reactions, contact_window)
		if state.hp <= 0.0:
			state.alive = false
			cb.count("golem.death")
			break
	game.vfx.summon_health(state.get("health_node", state.node), float(state.hp) / float(state.max_hp), hit)
	return bool(state.alive)

## One defensive contact per attacker/cycle, shared by incoming hits and successful holds.
func react(state: Dictionary, enemy, tower: int, power: float, reactions: Array, window := -1.0) -> void:
	if reactions.is_empty():
		return
	var cb = combat.get_ref()
	if game.now + 0.000001 < float(state.get("reaction_until", {}).get(int(enemy.eid), -INF)):
		cb.count("golem.defense_rate_limited")
		return
	var contact_window: float = maxf(0.01, float(game.spec.summon_defense.get("contact_window_s", 1.0))) if window < 0.0 else window
	if not state.has("reaction_until"):
		state["reaction_until"] = {}
	state.reaction_until[int(enemy.eid)] = game.now + contact_window
	var ctx: Dictionary = cb.ctx_new(tower, 0, null, power, str(state.get("element", "")))
	ctx["golem_damaged"] = true
	cb.run_event(reactions, enemy, Vector2(state.pos.x, state.pos.z) * 0.5, ctx)

func ended(state: Dictionary) -> void:
	state.alive = false
	state.get("reaction_until", {}).clear()
	var cb = combat.get_ref()
	cb.count("golem.ended")
	cb.count("golem.lifetime", game.now - float(state.born))
