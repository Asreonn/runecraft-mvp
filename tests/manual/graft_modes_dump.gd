extends SceneTree

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var rl = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var recipes = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var result := {}
	for mode in ["picked", "picked_plus_hit", "all_open"]:
		rl.spec["graft_pick_mode"] = mode
		var out := {}
		for recipe in recipes:
			var compiled: Dictionary = rl.compile_recipe(recipe)
			out[recipe] = {"error": compiled.error.code} if compiled.has("error") else rl.to_json(compiled)
		result[mode] = out
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	file.store_string(JSON.stringify(result))
	file.close()
	quit()
