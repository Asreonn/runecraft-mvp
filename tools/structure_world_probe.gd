extends SceneTree
## Pure headless placement acceptance, independent of UI startup. Always run under COMMON.md's shared lock.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gen = load("res://scripts/world/world_gen.gd")
	var kinds := {}
	var count := 0
	for seed_value in range(1, 21):
		var m: Dictionary = gen.generate(seed_value)
		var old: Dictionary = gen.generate(seed_value, 64, 64, 6, false)
		assert(m == gen.generate(seed_value), "determinism")
		for key in ["tiles", "path", "river", "plateaus", "mountains", "blocked", "regions"]: assert(m[key] == old[key], key)
		var a := []
		var b := []
		for p in m.pois:
			if p.kind == "merchant": a.append(p)
			else:
				kinds[p.kind] = true
				count += 1
		for p in old.pois:
			if p.kind == "merchant": b.append(p)
		assert(a == b, "merchant anchors")
	print("STRUCTURE_WORLD seeds=20 deterministic=20 legacy_terrain=20 merchant_anchors=20 kinds=", kinds.keys(), " structures=", count)
	quit()
