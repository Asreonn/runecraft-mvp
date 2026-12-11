extends SceneTree
## Finite consignment quotes and wave supply, no combat or income simulation.
const Merchants := preload("res://scripts/merchants.gd")
const Game := preload("res://scripts/game.gd")
const SEEDS := 256
const WAVES := 25
const VISIT_WAVES := [1, 7, 13, 19]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var legacy := args.has("--legacy")
	var path := "res://tests/artifacts/merchant-economy.json"
	for arg in args:
		if arg != "--legacy": path = arg
	var game := Game.new()
	game.world_kind = "classic"
	root.add_child(game)
	game.set_process(false)
	var merchant = game.merchants
	var by_archetype := {}
	var total := {"castle_stones": 0.0, "visit_stones": 0.0, "visit_mana": 0.0, "visit_items": 0, "visit_native_stones": 0.0, "samples": 0}
	for seed_id in SEEDS:
		game.seed_value = seed_id
		for wave in range(1, WAVES + 1):
			game.wave = wave
			merchant.refresh_castle()
			for offer in merchant.offers_for("castle"):
				total.castle_stones += merchant.price_for("castle", str(offer.id))
			if wave not in VISIT_WAVES: continue
			var id := "probe_%d" % wave
			if legacy:
				merchant.traveling[id] = {"offers": merchant._stock(id, 0, true), "cell": [0, 0]}
			else:
				merchant.traveling[id] = merchant._v2_merchant(id, Vector2i.ZERO)
			var archetype: String = "legacy" if legacy else str(merchant.traveling[id].v2.type)
			if not by_archetype.has(archetype):
				by_archetype[archetype] = {"visits": 0, "stones": 0.0, "mana": 0.0, "items": 0}
			var bucket: Dictionary = by_archetype[archetype]
			bucket.visits += 1
			for offer in merchant.offers_for(id):
				var price: int = merchant.price_for(id, str(offer.id))
				total["visit_" + str(offer.currency)] += price
				bucket[offer.currency] += price
				if offer.currency == "stones": total.visit_native_stones += price
				var kept: int = int(Merchants.pack_counts(offer.pack).kept) if offer.type == "pack" else 1
				total.visit_items += kept
				bucket.items += kept
			total.samples += 1
	var denominator := float(SEEDS * WAVES)
	var result := {"legacy": legacy, "mana_per_stone": game.spec.economy.mana_per_stone,
		"by_archetype": by_archetype, "seeds": SEEDS, "waves": WAVES, "visits_per_run": VISIT_WAVES.size(),
		"measurement": "native quotes for finite stock; unlimited castle rune/tower catalogue excluded", "totals": total,
		"castle_stones_per_wave": total.castle_stones / denominator, "visit_stones_per_wave": total.visit_stones / denominator,
		"visit_mana_per_wave": total.visit_mana / denominator, "visit_items_per_wave": total.visit_items / denominator}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("MERCHANT_ECONOMY_ERROR cannot write " + path)
		quit(2)
		return
	file.store_string(JSON.stringify(result, "  "))
	file.close()
	print("MERCHANT_ECONOMY " + JSON.stringify(result))
	game.free()
	quit()
