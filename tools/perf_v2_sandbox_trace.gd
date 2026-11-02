extends "res://tools/sandbox.gd"
## Run the unchanged sandbox and hash unrounded gameplay state each simulation frame.
## Invoke this same absolute script with --path pointing at either tree; res:// follows that tree.
var _trace: HashingContext = HashingContext.new()
var _trace_frames: int = 0
var _trace_time: float = -1.0

func _initialize() -> void:
	_trace.start(HashingContext.HASH_SHA256)
	super._initialize()

## Stable IDs replace process-local Object IDs; floats remain binary doubles in var_to_bytes.
func _plain(value: Variant) -> Variant:
	# Testing `is Dictionary` on a freed Node is itself an error in GDScript.
	if typeof(value) == TYPE_OBJECT and not is_instance_valid(value):
		return null
	if value is Dictionary:
		var result: Dictionary = {}
		var keys: Array = value.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		for key: Variant in keys:
			result[key] = _plain(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item: Variant in value:
			result.append(_plain(item))
		return result
	if value is Object:
		if not is_instance_valid(value):
			return null
		if value is WeakRef:
			return _plain(value.get_ref())
		var script: Script = value.get_script()
		var path: String = script.resource_path if script != null else value.get_class()
		if path == "res://scripts/tower.gd":
			return [path, value.tid]
		if path == "res://scripts/enemy.gd":
			return [path, value.eid]
		return path
	return value

func _process(_dt: float) -> bool:
	if game == null or game.now == _trace_time:
		return false
	_trace_time = game.now
	var enemies: Array = []
	for enemy: Node in game.enemies:
		enemies.append([enemy.eid, enemy.kind, enemy.hp, enemy.max_hp, enemy.s, enemy.alive, enemy.leaked,
			enemy.frozen_until, enemy.frozen_tower, enemy.frozen_by, enemy.stun_until, enemy.stun_icd, enemy.st])
	var towers: Array = []
	for tower: Node in game.towers:
		towers.append([tower.tid, tower.timer, tower.attacks, tower.target, tower.blood_oath,
			tower.lock_id, tower.lock_time, tower.entity, tower.beetles, tower.traps])
	var state: Array = [game.now, game.mana, game.stones, game.castle_hp, game.wave, game.wave_state,
		game.countdown, game.spawn_timer, game.to_spawn, game.spawn_gaps, game.next_eid,
		game.combat.damage_total, game.combat.damage_real, game.combat.stats, game.combat.fields,
		game.combat.minis.list, game.combat.minis.icd, enemies, towers]
	_trace.update(var_to_bytes(_plain(state)))
	_trace_frames += 1
	return false

func _finalize() -> void:
	print("COMBAT_TRACE " + JSON.stringify({"frames": _trace_frames, "last_sim_s": _trace_time, "sha256": _trace.finish().hex_encode()}))
