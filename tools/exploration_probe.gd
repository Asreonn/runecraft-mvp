extends SceneTree
## Replay a measured econ_bot income trace through REAL large-world wisp movement.
## Isolates the tariff from purchase feedback and combat tuning. Never claims a campaign survival rate.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g); current_scene = g
	g.set_process(false); g.vfx.set_process(false); g.paused = true
	var trace: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/artifacts/aq-new-econ.json"))
	var rows: Array = []
	var income: float = 0.0
	g.mana = 80.0
	for row in trace.waves:
		g.wave = int(row.wave) - 1
		g.camps.preview(g.wave + 1)
		preload("res://tools/exploration_policy.gd").order(g)
		var steps: int = ceili(float(row.duration) / 0.05)
		for i in steps:
			g.mana += float(row.gross_mana) / steps
			var fresh: Array[Vector2i] = g.world_rt.probe.step(float(row.duration) / steps)
			if not fresh.is_empty(): g.world_rt._on_revealed(fresh)
			if i % 100 == 0: await process_frame
		income += float(row.gross_mana)
		rows.append({"wave": row.wave, "income": income, "exploration": g.world_rt.probe.mana_spent, "tiles": g.world_rt.probe.tiles_flown, "net_available": income - g.world_rt.probe.mana_spent, "explored": g.world_rt.vis.count_explored() if g.world_rt.vis.has_method("count_explored") else g.world_rt.revealed_total})
	var f: FileAccess = FileAccess.open("res://tests/artifacts/exploration.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"policy": "12 tiles per wave toward closest unexplored camp/POI, real wisp, measured economy income replay, no purchases/combat", "rows": rows}, "  ")); f.close()
	print("EXPLORATION_RESULT ", JSON.stringify(rows.filter(func(r): return int(r.wave) in [5,10,15,20,25])))
	g.combat.minis.combat = null
	root.remove_child(g); g.free()
	await process_frame
	quit()
