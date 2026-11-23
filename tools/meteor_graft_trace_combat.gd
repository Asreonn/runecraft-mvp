extends "res://scripts/combat.gd"
## Diagnostic subclass only: the production admission and propagation code runs unchanged.
var trace: Array = []

func run_event(ops: Array, target, pos: Vector2, ctx: Dictionary) -> void:
	var rows: Array = []
	for op in ops:
		if not op.params.get("mini", 0): continue
		var key := "%d|%s" % [int(ctx.tower), op.uid]
		rows.append({"time": game.now, "uid": op.uid, "family": op.family,
			"target": target.eid if target != null else -1,
			"target_alive": target.alive if target != null else false,
			"gen": ctx.gen, "power": ctx.power, "budget_before": ctx.budget.left,
			"icd_until": minis.icd.get(key, -1.0), "spawned_before": minis.spawned.duplicate()})
	var damage_before := damage_real
	super.run_event(ops, target, pos, ctx)
	for row in rows:
		var kind: String = minis.KINDS[row.family]
		row["fired"] = int(minis.spawned.get(kind, 0)) - int(row.spawned_before.get(kind, 0))
		row.erase("spawned_before")
		row["reason"] = "spawned" if row.fired > 0 else ("budget" if int(row.budget_before) <= 0 else ("icd" if game.now + 1e-9 < float(row.icd_until) else ("generation" if int(row.gen) >= int(BUD.max_generation_hard) else "quota_or_other")))
		trace.append(row)
	if ctx.get("mini_attack", false):
		trace.append({"time": game.now, "stage": "mini_impact", "target": target.eid if target != null else -1,
			"damage_real": damage_real - damage_before, "power": ctx.power})
