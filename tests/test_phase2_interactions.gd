extends RefCounted
## tests/run_all.gd discovers test_*.gd in tests/ automatically.
func run(g, t) -> void:
	preload("res://tests/fixtures/phase2_interactions.gd").new().run(g, t)
