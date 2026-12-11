extends RefCounted

const Account := preload("res://scripts/meta/account.gd")


func run(game, t) -> void:
	var path: String = t.fixture_dir.path_join("transaction.json")
	var legacy_path: String = t.fixture_dir.path_join("transaction-v4.json")
	var account_path: String = t.fixture_dir.path_join("transaction-account.json")
	for file in [path, legacy_path, legacy_path + ".pre_v13.json", account_path, account_path + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	game.account = Account.open(account_path)
	t.check(game.account.save(), "writes an isolated persistent account fixture")
	var account_data: Dictionary = game.account.data.duplicate(true)
	var account_bytes := FileAccess.get_file_as_bytes(account_path)
	var cell: Vector2i = game.wb.buildable.keys()[0]
	var saved_tower = game.place_tower(cell, 8)
	saved_tower.configure_body("hunter", 2)
	saved_tower.set_rune(t.node("water"))
	var candidate: Dictionary = game.serialize()
	game._clear_run()
	candidate.mana = 456.25
	candidate.stones = 27
	candidate.wave = 2
	candidate.camps = {"completed_wave": 2, "next_wave": 3}
	_write(path, JSON.stringify(candidate))
	var current_bytes := FileAccess.get_file_as_bytes(path)
	var legacy: Dictionary = candidate.duplicate(true)
	legacy.version = 4
	_write(legacy_path, JSON.stringify(legacy))
	var legacy_bytes := FileAccess.get_file_as_bytes(legacy_path)

	var tower = t.build(game)
	tower.set_rune(t.node("fire"))
	game.wave = 3
	game.start_wave()
	var before: String = JSON.stringify(game.serialize())
	var live_state: Array = [game.wave, game.wave_state, game.to_spawn.duplicate(), game.wb, game.combat, game.camps]

	var bad_path: String = t.fixture_dir.path_join("transaction-malformed.json")
	var bad: Dictionary = candidate.duplicate(true)
	bad.damage = {"run": {"1": 42}}
	_write(bad_path, JSON.stringify(bad))
	var bad_bytes := FileAccess.get_file_as_bytes(bad_path)
	t.check(not game.load_game(bad_path), "rejects a parseable malformed save before commit")
	t.check(JSON.stringify(game.serialize()) == before and is_same(game.towers[0], tower),
		"malformed load preserves the active tower and serialized run")
	t.check(FileAccess.get_file_as_bytes(bad_path) == bad_bytes and game.account.data == account_data
		and FileAccess.get_file_as_bytes(account_path) == account_bytes, "malformed load preserves account and save bytes")

	game.saves.test_fault = "after_preflight"
	for row in [[path, current_bytes], [legacy_path, legacy_bytes]]:
		t.check(not game.load_game(row[0]), "post-preflight fault rejects " + str(row[0]).get_file())
		t.check(JSON.stringify(game.serialize()) == before and is_same(game.towers[0], tower),
			"post-preflight fault preserves towers, recipes and serialized run")
		t.check([game.wave, game.wave_state, game.to_spawn, game.wb, game.combat, game.camps] == live_state,
			"post-preflight fault preserves wave queues and live collaborators")
		t.check(game.account.data == account_data and FileAccess.get_file_as_bytes(account_path) == account_bytes,
			"post-preflight fault preserves account data and bytes")
		t.check(FileAccess.get_file_as_bytes(row[0]) == row[1] and not FileAccess.file_exists(row[0] + ".pre_v13.json"),
			"post-preflight fault preserves save bytes and creates no backup")

	game.saves.test_fault = ""
	t.check(game.load_game(path), "the identical candidate commits after the injected failure is removed")
	t.check(game.towers.size() == 1 and game.towers[0].cell == cell and game.towers[0].rune.rune == "water"
		and game.towers[0].body_grade == 2 and game.mana == 456.25 and game.stones == 27 and game.wave == 2
		and game.wave_state == "build" and game.to_spawn.is_empty(), "commit installs the prepared tower and wallet at the saved wave")
	t.check(game.combat.ledger == game.damage_ledger, "combat credits the committed damage ledger")
	t.check(game.load_game(legacy_path) and FileAccess.get_file_as_bytes(legacy_path + ".pre_v13.json") == legacy_bytes,
		"successful legacy load retains the original bytes in its backup")

	var modified: Dictionary = candidate.duplicate(true)
	modified.run.modifiers["crit_v1"] = true
	var modified_path: String = t.fixture_dir.path_join("transaction-modified-map.json")
	_write(modified_path, JSON.stringify(modified))
	var live_builder = game.wb
	var route: Array = game.map.path.duplicate()
	var live_save := JSON.stringify(game.serialize())
	game.saves.test_fault = "after_preflight"
	t.check(not game.load_game(modified_path) and game.wb == live_builder and JSON.stringify(game.serialize()) == live_save,
		"failure after generating a candidate map leaves the current map attached")
	game.saves.test_fault = ""
	t.check(game.load_game(modified_path) and game.wb != live_builder and game.map.path == route and game.crit_on,
		"same-seed rebuild attaches the candidate map and saved modifiers")
	t.check(game.towers.size() == 1 and game.towers[0].cell == cell and game.towers[0].rune.rune == "water",
		"the regenerated map uses the prepared tower placement")
	t.finish()


func _write(path: String, content: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(content)
	f.close()
