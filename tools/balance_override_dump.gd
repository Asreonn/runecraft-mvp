extends SceneTree
func _initialize() -> void:
	var result := {}
	for path in ["data/rune_mechanics_v1.json", "data/towers_v1.json", "data/world_v1.json", "data/shop_v1.json", "data/merchants_v1.json", "data/structures_v1.json"]:
		result[path] = preload("res://scripts/data_override.gd").load_json("res://" + path)
	var rl := preload("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	result["_readers"] = {"mana_regen": rl.spec.economy.mana_regen_per_s,
		"depth_damage": rl.spec.coefficients.depth_damage,
		"volley_targets": preload("res://scripts/towers.gd").data().classes.volley.targets,
		"passive_mult": preload("res://scripts/packs.gd").data().prices.passive_mult,
		"map_hp": preload("res://scripts/world/world_rules.gd").config().campaign.ramp.per_map.hp,
		"merchant_probe": preload("res://scripts/merchant_pools.gd").data().get("_measurement_probe"),
		"structure_cost": preload("res://scripts/structures.gd").data().tribe.stones_cost,
		"enemy_brute_hp": preload("res://scripts/enemy.gd").get_types().brute.hp}
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--out":
			var file := FileAccess.open(args[i + 1], FileAccess.WRITE)
			file.store_string(JSON.stringify(result))
	quit()
