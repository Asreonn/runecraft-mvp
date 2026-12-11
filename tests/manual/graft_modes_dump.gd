extends SceneTree

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] == args[1]:
		printerr("GRAFT_DUMP_ERROR expected distinct recipe input and output paths")
		quit(2)
		return
	var recipes = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not recipes is Array or recipes.is_empty() or not recipes.all(func(recipe): return recipe is String):
		printerr("GRAFT_DUMP_ERROR expected a nonempty array of recipe strings")
		quit(2)
		return
	var rl = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var result := {}
	for mode in ["picked", "picked_plus_hit", "all_open"]:
		rl.spec["graft_pick_mode"] = mode
		var compiled_recipes := {}
		for recipe in recipes:
			var compiled: Dictionary = rl.compile_recipe(recipe)
			compiled_recipes[recipe] = {"error": compiled.error.code} if compiled.has("error") else rl.to_json(compiled)
		result[mode] = compiled_recipes
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(result)):
		printerr("GRAFT_DUMP_ERROR cannot write ", args[1])
		quit(1)
		return
	file.close()
	quit()
