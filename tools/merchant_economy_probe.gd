extends SceneTree
## Finite consignment quotes and wave supply, no combat or income simulation.
const Merchants := preload("res://scripts/merchants.gd")
var spec: Dictionary
var economy
var seed_value := 0
var wave := 0

func _initialize() -> void:
	spec = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_mechanics_v1.json"))
	economy = preload("res://scripts/economy.gd").new(self)
	var m := Merchants.new(self)
	var args := OS.get_cmdline_user_args()
	var legacy := args.has("--legacy")
	var by_archetype := {}
	var total := {"castle_stones": 0.0, "visit_stones": 0.0, "visit_mana": 0.0, "visit_items": 0, "visit_native_stones": 0.0, "samples": 0}
	for seed_id in 256:
		seed_value = seed_id
		for w in range(1, 26):
			wave = w
			for offer in m._stock("castle", wave, false):
				total.castle_stones += int(offer.price)
			if w in [1, 7, 13, 19]:
				var id := "probe_%d" % w
				var modern: bool = not legacy and m.has_method("visit_stock")
				var rows: Array = m.visit_stock(id) if modern else m._stock(id, 0, true)
				var archetype: String = preload("res://scripts/merchant_pools.gd").archetype(seed_value, id) if modern else "legacy"
				if not by_archetype.has(archetype):
					by_archetype[archetype] = {"visits": 0, "stones": 0.0, "mana": 0.0, "items": 0}
				by_archetype[archetype].visits += 1
				for offer in rows:
					total["visit_" + str(offer.currency)] += int(offer.price)
					by_archetype[archetype][offer.currency] += int(offer.price)
					if offer.currency == "stones":
						total.visit_native_stones += preload("res://scripts/packs.gd").price(offer.pack, economy.tower_cost(0)) if offer.type == "pack" else int(offer.price)
					var kept: int = int(preload("res://scripts/packs.gd").data().sizes[offer.pack.size].kept) if offer.type == "pack" else 1
					total.visit_items += kept
					by_archetype[archetype].items += kept
				total.samples += 1
	var result := {"legacy": legacy, "by_archetype": by_archetype, "seeds": 256, "waves": 25, "visits_per_run": 4, "measurement": "new finite supply at quotes; unlimited castle rune/tower catalogue excluded", "totals": total,
		"castle_stones_per_wave": total.castle_stones / 6400.0, "visit_stones_per_wave": total.visit_stones / 6400.0, "visit_mana_per_wave": total.visit_mana / 6400.0, "visit_items_per_wave": total.visit_items / 6400.0}
	var path: String = args[0] if not args.is_empty() else "res://tests/artifacts/merchant-economy.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	print("MERCHANT_ECONOMY " + JSON.stringify(result))
	economy = null
	quit()
