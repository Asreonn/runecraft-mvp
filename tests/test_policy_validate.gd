extends RefCounted
## Automated Policy Validation CI test (Gameplay V2 Stage D1 — Anti-Cheat A1-A4 + Held-Out V1-V9).

const Suite := preload("res://tools/policy_validation_suite.gd")


func run(_game, t) -> void:
	t.context = "policy_validate"
	var director_game = await t.fresh_director()
	if director_game == null:
		return
	var res: Dictionary = Suite.run_suite(director_game)
	for c in res.checks:
		t.check(bool(c.ok), "%s %s" % [str(c.id), str(c.name)], str(c.detail))
	t.check(int(res.v_passed) >= 8, "held-out scenarios meet >=8/9 hard gate", "%d/%d" % [int(res.v_passed), int(res.v_total)])
	t.finish()
