extends RefCounted

const Account := preload("res://scripts/meta/account.gd")
const LEGACY := "res://tests/fixtures/water_pre_migration_v5.json"


func run(game, t) -> void:
	t.context = "water_save_migration"
	var raw := FileAccess.get_file_as_string(LEGACY)
	var original: Dictionary = JSON.parse_string(raw)
	var path: String = t.write_fixture("water-v5.json", raw)
	var why: String = game.saves.check(original)
	if not t.check(why == "" and game.load_game(path), "pre-migration run loads from disk", why):
		t.finish()
		return
	var live: Dictionary = game.serialize()
	t.check(live.mana == original.mana and live.stones == original.stones and live.wave == original.wave, "wallet and wave are preserved")
	var restored: Dictionary = live.towers[0]
	t.check(restored.paid == original.towers[0].paid and Vector2i(restored.cell[0], restored.cell[1]) == Vector2i(original.towers[0].cell[0], original.towers[0].cell[1])
		and restored.serial == original.towers[0].serial, "tower ownership, position and paid price are preserved", str(restored))
	var migrated: Dictionary = restored.rune
	t.check(migrated.grade == 5 and migrated.blessed and migrated.grafts.size() == 3, "all host branches, grade and blessing retained")
	t.check(migrated.grafts.decompression[0].pick == "decompression"
		and migrated.grafts.decompression[0].grafts.decompression[0].pick == "confluence",
		"nested legacy donor and host slots migrate")
	t.check(live.inventory[0].grafts.pressure_wave[0].pick == "hydrostatic_head", "inventory tree migrates")
	t.check(live.craft.pending.hydrostatic_head[0].pick == "pressure_wave" and live.craft.pending.has("decompression")
		and live.craft.output == migrated, "craft pending and output migrate")
	t.check(FileAccess.get_file_as_string(path + ".pre_v13.json") == raw, "legacy backup keeps original bytes")
	var new_path: String = t.fixture_dir.path_join("water-v5-resaved.json")
	t.check(game.saves.save(new_path, true) and game.load_game(new_path) and game.serialize().towers[0].rune == migrated,
		"resaved IDs load without a schema bump")
	# An account extension can contain a tree even though the current account UI stores only build metadata.
	var account_save: Dictionary = Account.fresh_data()
	account_save["saved_build"] = original.towers[0].rune
	var account_path: String = t.write_fixture("water-account-v2.json", JSON.stringify(account_save))
	var account = Account.open(account_path)
	t.check(game.rl.canonical(account.data.saved_build) == game.rl.canonical(migrated)
		and account.data.saved_build.grafts.has("pressure_wave"), "account load normalises stored tree")
	t.finish()
