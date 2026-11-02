extends "res://tools/graft_targeted.gd"
## Common paid preparation: eight towers at W10, two purchased supports after W10; 1600 reserve.
func _shop() -> void:
	var previous_budget: float = budget
	if game.wave >= 10: budget = spent+maxf(0.0,game.mana-1600.0)
	super._shop()
	if game.wave >= 10 and game.towers.size() >= 8:
		while game.towers.size() < 10:
			var rid: String = "electric" if game.towers.size() >= 8 else "ice"
			if not _execute({"kind":"build","rune":rid,"class":"volley","mana_position":-1}): break
		super._shop()
	if game.wave >= 10 and game.towers.size() >= 8:
		for iteration in 24:
			var candidates: Array = game.towers.duplicate()
			candidates.sort_custom(func(a,b): return int(a.rune.grade) < int(b.rune.grade) if int(a.rune.grade) != int(b.rune.grade) else int(a.tid) < int(b.tid))
			var upgraded: bool = false
			for t in candidates:
				if int(t.rune.grade) >= 4: continue
				if _execute({"kind":"upgrade","tower":t.tid}):
					upgraded = true
					break
			if not upgraded: break
	if game.wave >= 12 and game.towers.size() >= 8:
		var indices: Array = [0,4] if game.wave < 15 else [0,4,1,7,3,5,6]
		for j in indices:
			while int(game.towers[j].rune.grade) < 5:
				if not _execute({"kind":"upgrade","tower":game.towers[j].tid}): break
	budget = previous_budget

func _hashes() -> Dictionary:
	var hashes: Dictionary = super._hashes()
	hashes["res://tools/graft_checkpoint_probe.gd"] = FileAccess.get_sha256("res://tools/graft_checkpoint_probe.gd")
	return hashes
