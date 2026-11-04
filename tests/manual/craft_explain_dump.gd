extends SceneTree
## Reviewable text snapshots for crafting; all output stays in tests/artifacts.
func _initialize() -> void:
	var rl = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/recipes.json"))
	var output: Dictionary = {}
	for lang in ["en", "tr"]:
		rl.set_locale("res://scripts/locale/%s.json" % lang)
		var texts: Dictionary = {}
		for recipe in recipes:
			texts[recipe] = rl.rune_summary(recipe)
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/player-tower.json"))
		texts["player_tower"] = rl.rune_summary(saved)
		output[lang] = texts
	var out := FileAccess.open("res://tests/artifacts/craft-explain-text.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(output, "  "))
	quit()
