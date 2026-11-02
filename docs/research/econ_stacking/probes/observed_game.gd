extends "res://scripts/game.gd"
## Observation only: each override delegates unchanged to the production method.
var observed_damage: Dictionary = {}
var observed_kills: int = 0
var observed_stones: int = 0
var observed_mana: Dictionary = {}

func record_damage(tower_id: int, amount: float) -> void:
	super.record_damage(tower_id, amount)
	observed_damage[str(tower_id)] = float(observed_damage.get(str(tower_id), 0.0)) + amount

func on_enemy_killed(e: Variant) -> void:
	observed_kills += 1
	super.on_enemy_killed(e)

func add_stones(n: int, at: Vector3) -> void:
	observed_stones += n
	super.add_stones(n, at)

func add_mana(x: float, at: Vector3, why: String = "") -> void:
	observed_mana[why] = float(observed_mana.get(why, 0.0)) + x
	super.add_mana(x, at, why)
