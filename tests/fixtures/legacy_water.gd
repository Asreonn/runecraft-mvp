extends RefCounted
## Frozen definition for regression tests of the generic ForceMove and Replay families.

static func compiler(game):
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://tests/fixtures/crafting_v4/archive/legacy_water.json"))
	var rl = game.rl.get_script().new("res://data/rune_mechanics_v1.json")
	rl.set_locale("res://scripts/locale/%s.json" % game.rl.locale_id)
	rl.spec.ability_migrations.erase("water")
	rl.spec.runes.water = old.rune
	rl._index_rune("water", old.rune)
	rl._locale.runes.water = old.locale[rl.locale_id]
	return rl
