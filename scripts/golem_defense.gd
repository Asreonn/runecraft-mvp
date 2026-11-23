extends RefCounted
## Incoming summon damage only. Never participates in enemy navigation or collision.
const Enemy := preload("res://scripts/enemy.gd")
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
	var map_index: int = int(game.campaign.run.map_index) if game.campaign != null else 1
	var mult: float = game.campaign.multiplier(wave, "hp") if game.campaign != null else 1.0
	var current := Enemy.scaled_stats(normal, game.wave_hp(wave) * mult, spec, wave, map_index)
	var base: float = float(spec.waves.hp_base) * float(spec.waves.get("initial_hp_mult", 1.0)) * game.pace("enemy_hp")
	var first := Enemy.scaled_stats(normal, base, spec, 1, 1)
	return float(current.hp) / maxf(0.001, float(first.hp))

func start(state: Dictionary, params: Dictionary, ops: Array) -> void:
	state["max_hp"] = float(params.hp) * hp_scale()
	state["hp"] = state.max_hp
	state["incoming"] = ops.filter(func(o): return o.family == "ModifyIncomingDamage")
	state["born"] = game.now
	state["alive"] = true
	game.vfx.summon_health(state.node, 1.0, false)
	combat.get_ref().count("golem.spawn")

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
	var guard: Dictionary = state.get("guard", {})
	if not guard.is_empty():
		if game.now < float(guard.until):
			reduction = maxf(reduction, float(guard.pct))
			reactions.append_array(guard.get("reactions", []))
		else:
			state.erase("guard")
	reduction = clampf(reduction, 0.0, 1.0)
	var contacts: Array = cb.alive().filter(func(e): return e.tile_pos().distance_to(pos) <= radius)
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
		if not reactions.is_empty():
			var ctx: Dictionary = cb.ctx_new(tower, 0, null, power, str(state.get("element", "")))
			ctx["golem_damaged"] = true
			cb.run_event(reactions, enemy, enemy.tile_pos(), ctx)
		if state.hp <= 0.0:
			state.alive = false
			cb.count("golem.death")
			break
	game.vfx.summon_health(state.node, float(state.hp) / float(state.max_hp), hit)
	return bool(state.alive)

func ended(state: Dictionary) -> void:
	state.alive = false
	var cb = combat.get_ref()
	cb.count("golem.ended")
	cb.count("golem.lifetime", game.now - float(state.born))
