extends SceneTree
## Dumps rune_lib.to_json(compile_recipe(r)) for every recipe in a JSON list (Godot ↔ Python compiler parity).
##   godot --headless --path . --script res://tests/manual/compile_dump.gd -- IN.json OUT.json

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rl = load("res://scripts/rune_lib.gd").new(a[2] if a.size() > 2 else "res://data/rune_mechanics_v1.json")
	if a.size() > 2:
		# Fixture-only names; no shipped locale keys or UI are added.
		for rid in rl.spec.runes:
			for ability in rl.spec.runes[rid].abilities:
				if not rl._locale.runes[rid].abilities.has(ability.id):
					rl._locale.runes[rid].abilities[ability.id] = {"name": ability.tr, "desc": "test"}
	var recipes = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var out := {}
	for r in recipes:
		var c: Dictionary = rl.compile_recipe(r)
		out[r] = rl.to_json(c) if not c.has("error") else {"error": c.error.code}
		if a.size() > 2 and not c.has("error"):
			_slot_metadata(c.ops, out[r].ops)
	var f := FileAccess.open(a[1], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit(0)


func _slot_metadata(ops: Array, serialized: Array) -> void:
	for i in ops.size():
		serialized[i]["slot_meta"] = ops[i].slot_meta
		for slot in ops[i].slots:
			_slot_metadata(ops[i].slots[slot], serialized[i].slots[slot])
