extends "res://scripts/economy.gd"
var observed_by_tower: Dictionary = {}
var observed_by_source: Dictionary = {}
var observed_requested: Dictionary = {}
var observed_by_reason: Dictionary = {}

func rune_income(amount: float, src: String, grade: int, tower_id: int, at: Vector3, why: String) -> float:
	var gained: float = super.rune_income(amount, src, grade, tower_id, at, why)
	observed_by_tower[str(tower_id)] = float(observed_by_tower.get(str(tower_id), 0.0)) + gained
	observed_by_source[src] = float(observed_by_source.get(src, 0.0)) + gained
	observed_requested[src] = float(observed_requested.get(src, 0.0)) + amount
	observed_by_reason[why] = float(observed_by_reason.get(why, 0.0)) + gained
	return gained
