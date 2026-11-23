extends SceneTree
## Read-only story fixture producer. Numeric-only review/application is a separate step.
func _initialize() -> void:
	var rl = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/recipes.json"))
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/craft_explain/player-tower.json"))
	var result := {}
	for lang in ["en", "tr"]:
		rl.set_locale("res://scripts/locale/%s.json" % lang)
		result[lang] = {}
		for recipe in recipes + ["player_tower"]:
			result[lang][recipe] = rl.rune_summary(saved if recipe == "player_tower" else recipe)
	var out := FileAccess.open("res://tests/artifacts/meteor_graft/golden-candidate.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(result, "  ")); out.close()
	quit()
