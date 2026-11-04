extends SceneTree

func _init():
	var rl = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/recipes.json"))
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/player-tower.json"))
	var out := {}
	for lang in ["en", "tr"]:
		rl.set_locale("res://scripts/locale/%s.json" % lang)
		load("res://ui/i18n.gd").load_lang(lang)
		out[lang] = {}
		for recipe in recipes + ["player_tower"]:
			var node = saved if recipe == "player_tower" else rl.parse(recipe)
			var compiled = rl.compile_recipe(node)
			if compiled.has("error"):
				out[lang][recipe] = {"error": compiled.error}
				continue
			out[lang][recipe] = rl.rune_summary(compiled)
	var f = FileAccess.open("res://tests/artifacts/army_balance/golden-dump.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	print("DUMP_OK")
	quit()
