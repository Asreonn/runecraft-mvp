extends SceneTree
## Re-renders tests/fixtures/craft_explain golden summaries with the live data (after a reviewed balance change).
##   godot --headless --path . --script res://tools/craft_golden_dump.gd -- --out tests/artifacts/golden-new.json
const T := preload("res://ui/i18n.gd")

func _initialize() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--out": out = args[i + 1]
	var rl = preload("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/recipes.json"))
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/player-tower.json"))
	var result := {}
	for lang in ["en", "tr"]:
		rl.set_locale("res://scripts/locale/%s.json" % lang)
		T.load_lang(lang)
		result[lang] = {}
		for recipe in recipes + ["player_tower"]:
			var node: Dictionary = saved if recipe == "player_tower" else rl.parse(recipe)
			result[lang][recipe] = rl.rune_summary(rl.compile_recipe(node))
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	f.close()
	quit()
