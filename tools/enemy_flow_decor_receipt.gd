extends SceneTree
## Explicit remeasurement of ONLY runtime camp dressing hashes after route redistribution.
## All terrain, POI, original decor and merchant hashes remain frozen in the fixture.
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var path := "res://tests/fixtures/decor_baseline.json"
	var source := FileAccess.get_file_as_string(path)
	var fixture: Dictionary = JSON.parse_string(source)
	var receipts := []
	for row in fixture.rows:
		var game = load("res://scripts/game.gd").new()
		game.world_kind = row.world
		game.seed_value = int(row.seed)
		root.add_child(game); game.set_process(false); game.vfx.set_process(false); game.paused = true
		# _ready honours the CLI seed; rebuild explicitly with the fixture's identity.
		game.seed_value = int(row.seed); game.campaign.run.seed = int(row.seed)
		game.rebuild_map()
		var camps := []
		for camp in game.camps.camps: camps.append([camp.cell, camp.cells])
		var measured := JSON.stringify(camps).sha256_text()
		receipts.append({"world": row.world, "seed": row.seed, "before": row.camp_cells_hash, "after": measured, "changed": measured != row.camp_cells_hash})
		row.camp_cells_hash = measured
		root.remove_child(game); game.combat.minis.combat = null; game.free()
		await process_frame
	var f := FileAccess.open("res://tests/artifacts/d1-decor-receipt.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(receipts, "  ")); f.close()
	if "--refresh" in OS.get_cmdline_user_args():
		f = FileAccess.open(path, FileAccess.WRITE)
		for receipt in receipts:
			source = source.replace('"camp_cells_hash": "' + str(receipt.before) + '"', '"camp_cells_hash": "' + str(receipt.after) + '"')
		f.store_string(source); f.close()
	print("D1_DECOR_RECEIPT ", JSON.stringify(receipts))
	quit()
