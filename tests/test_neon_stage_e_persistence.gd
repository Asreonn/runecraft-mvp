extends RefCounted

const Pools := preload("res://scripts/merchant_pools.gd")


func _find_poi(game, kind: String, hidden := false) -> Dictionary:
	for poi in game.map.pois:
		if str(poi.kind) == kind and (not hidden or not game.cell_visible(poi.cell)):
			return poi
	return {}


func _reveal(game, cell: Vector2i, physical := true) -> void:
	if game.world_rt.vis.explore(cell):
		var cells: Array[Vector2i] = [cell]
		game.world_rt._on_revealed(cells, physical)


func _royal(game, merchant_id: String) -> Dictionary:
	for offer in game.merchants.offers_for(merchant_id):
		if offer.get("royal", false):
			return offer
	return {}


func run(_game, t) -> void:
	var game = await t.fresh_director()
	t.context = "neon_stage_e_persistence"
	game.paused = false

	var watchtower := _find_poi(game, "watchtower")
	var forge := _find_poi(game, "forge")
	var physical := _find_poi(game, "caravan", true)
	var merchant: Dictionary = {}
	var remote: Dictionary = {}
	for poi in game.map.pois:
		if merchant.is_empty() and poi.kind == "merchant" and Pools.archetype(game.seed_value, str(poi.id), true) != "artifact_keeper":
			merchant = poi
		if remote.is_empty() and poi not in [physical, watchtower, forge] and not game.cell_visible(poi.cell):
			remote = poi
	if not t.check(not watchtower.is_empty() and not forge.is_empty() and not merchant.is_empty() and not physical.is_empty() and not remote.is_empty(), "seed has all required POIs, including two in fog"):
		t.finish()
		return
	t.check(game.artifacts.add("N18"), "equip Roadside Fortune")
	var remote_cell: Vector2i = remote.cell
	var physical_cell: Vector2i = physical.cell
	t.check(not game.cell_visible(remote_cell) and not game.cell_visible(physical_cell), "remote and physical POIs start in fog")
	_reveal(game, remote_cell, false)
	_reveal(game, physical_cell)
	t.check(game.artifacts.roadside_discovery_count() == 1, "physical reveal does not retroactively count a remotely revealed POI", str(game.artifacts.map_state.get("roadside_discoveries", [])))

	_reveal(game, watchtower.cell)
	var discovery_count: int = game.artifacts.roadside_discovery_count()
	var before_camps: Array = game.camps.camps.map(func(c): return c.discovered)
	t.check(game.structures.interact(str(watchtower.id)) and game.structures.choose(0) and game.structures.choose(0), "activate and close Watchtower")
	var after_camps: Array = game.camps.camps.map(func(c): return c.discovered)
	t.check(after_camps.count(true) - before_camps.count(true) in [1, 2], "Watchtower reveals 1–2 camps")
	t.check(game.artifacts.roadside_discovery_count() == discovery_count, "Watchtower does not increase discovery count")

	var build_cell: Vector2i = game.wb.buildable.keys().filter(func(c):
		return game.cell_visible(c) and game.structures.at_cell(c) == "" and game.merchants.at_cell(c) == ""
	)[0]
	t.check(game.buy_body("hunter") and game.use_tower_body(0, build_cell), "buy and place a tower body")
	var tower = game.tower_at_cell(build_cell)
	var paid: int = int(tower.get_meta("paid", 0))
	tower.set_rune(game.rl.parse("water3"))
	_reveal(game, forge.cell)
	discovery_count = game.artifacts.roadside_discovery_count()
	t.check(game.structures.interact(str(forge.id)) and game.structures.choose(0) and game.structures.choose(0), "dismantle and close Forge")
	t.check(game.armory[0].paid == paid and game.inventory[0].rune == "water", "Forge returns paid body and socketed rune")

	_reveal(game, merchant.cell)
	discovery_count = game.artifacts.roadside_discovery_count()
	game.merchants.discover()
	var merchant_id := str(merchant.id)
	t.check(game.artifacts.add("L06"), "equip Merchant Kingdom")
	var stock: Array = game.merchants.traveling[merchant_id].offers.duplicate(true)
	var royal := _royal(game, merchant_id)
	if not t.check(not royal.is_empty(), "discovered merchant has Royal Offer"):
		t.finish()
		return
	var royal_id := str(royal.id)
	t.check(game.merchants.buy_offer(merchant_id, royal_id), "buy Royal Offer through merchant API")
	t.check(game.merchants.traveling[merchant_id].offers == stock, "Royal purchase leaves ordinary stock intact")
	t.check(game.artifacts.remove("L06") and _royal(game, merchant_id).is_empty(), "removal hides Royal Offer")
	t.check(game.artifacts.add("L06") and bool(_royal(game, merchant_id).sold), "re-equipping retains the sold receipt")

	t.check(game.artifacts.add("N10"), "equip Mint Licence")
	t.check(game.merchants.buy_offer("castle", "castle_mint_exchange") and game.merchants.buy_offer("castle", "castle_mint_exchange"), "buy two conversions through merchant API")
	var mana: float = game.mana
	var stones: int = game.stones
	game.wave_state = "fighting"
	var path: String = t.fixture_dir + "/neon-v14-roundtrip.json"
	t.check(not game.saves.save(path, true), "live combat and enemy head are outside the save window")
	game.wave_state = "build"
	if not t.check(game.saves.save(path, true), "v14 save validates and publishes to disk"):
		t.finish()
		return
	var damaged: Dictionary = game.serialize()
	damaged.merchants.traveling[merchant_id].royal_offer.erase("item")
	t.check(game.saves.check(damaged) != "", "save validation rejects a Royal Offer with a missing item")
	t.check(game.artifacts.remove("N10") and game.artifacts.remove("L06"), "change live belt before loading")
	t.check(game.load_game(path), "load v14 from disk through game entry point")
	t.check(game.mana == mana and game.stones == stones, "wallet survives exactly")
	t.check(game.artifacts.mint_remaining() == 2 and game.artifacts.mint_price() == 16, "two conversions and next price survive")
	t.check(str(_royal(game, merchant_id).get("id", "")) == royal_id and bool(_royal(game, merchant_id).get("sold", false)), "sold Royal Offer survives")
	t.check(game.camps.camps.map(func(c): return c.discovered) == after_camps, "Watchtower camp discovery survives")
	t.check(game.artifacts.roadside_discovery_count() == discovery_count, "Roadside Fortune count survives")
	t.check(bool(game.structures.state(str(forge.id)).used) and not game.structures.interact(str(forge.id)), "Forge remains spent")
	t.check(game.tower_at_cell(build_cell) == null and int(game.armory[0].paid) == paid and game.inventory[0].rune == "water", "recovered assets survive without restoring the tower")
	t.finish()
