extends RefCounted
## Rune Kit vNext family identity (2026-11-09). The grade budget (8/18/41/93/210 per 1.5 s attack) is shared, so the
## per-second value of a G1 attack is close for every projectile rune (spec §4.1: G1 Stone must not be overpowered nor
## G1 Fire too weak); identity lives in the mechanics and in the shape of one attack: Stone is the heavy single hit,
## Burn outlasts its hit. Moving DoT/intent checks live in intent_combo_probe.
const PROJECTILES := ["fire", "ice", "electric", "water", "stone", "light", "mana"]

func run(g, t) -> void:
	t.context = "family_identity"
	var b1: float = float(g.spec.vnext.grade_budget[0]) / 1.5
	for rid in PROJECTILES:
		var r: Dictionary = g.spec.runes[rid]
		var per_s: float = float(g.rl.grade_stats(rid, 1).hit) / float(r.get("attack_s", g.spec.reference.attack_period_s))
		t.check(per_s >= b1 * 0.65 and per_s <= b1 * 1.35, "G1 %s attack value per second within the shared budget" % rid, "%.2f vs %.2f" % [per_s, b1])
	for grade in range(1, 6):
		var stone: float = float(g.rl.grade_stats("stone", grade).hit)
		for rid in PROJECTILES:
			if rid != "stone":
				t.check(stone >= float(g.rl.grade_stats(rid, grade).hit), "G%d Stone is the heaviest single hit (vs %s)" % [grade, rid])
		if grade >= 2:
			var fire: Dictionary = g.rl.grade_stats("fire", grade)
			t.check(float(fire.burn_dps) * float(fire.burn_dur) >= float(fire.hit), "G%d burn lifetime >= root hit" % grade)
	var enemy_script = load("res://scripts/enemy.gd")
	var e = enemy_script.new()
	e.eid = 100001; e.hp = 10000; e.max_hp = 10000
	g.add_child(e)
	var op: Dictionary = g.rl.compile_recipe("ice5").ops.filter(func(o): return o.family == "ApplyStatus" and o.params.status == "cold")[0]
	var cb = load("res://scripts/combat.gd").new(g, g.spec)
	cb.freeze(e, op, 2.5, cb.ctx_new(0), false)
	var end: float = e.frozen_until
	cb.freeze(e, op, 2.5, cb.ctx_new(0), false)
	t.check(e.frozen_until == end and cb.stats.get("freeze.reapply_denied", 0) == 1, "freeze window does not refresh during immunity")
	e.free(); cb.minis.combat = null
	t.finish()
