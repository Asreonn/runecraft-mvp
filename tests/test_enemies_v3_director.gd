extends RefCounted

const Threat := preload("res://scripts/camp_threat.gd")
const Director := preload("res://scripts/world/wave_director.gd")
const Info := preload("res://scripts/enemy_info.gd")
const Enemy := preload("res://scripts/enemy.gd")
const T := preload("res://ui/i18n.gd")


func run(g, t) -> void:
	t.context = "enemies_v3_director"
	var rules := Director.config()
	var values := Threat.get_threat_values(g.spec)
	var valid_composition := true
	var valid_first_sighting := true
	var valid_diagnostics := true
	# Includes parallel camps: the cap applies to a whole wave, with repeated S units legal.
	for seed_value in range(24):
		for biome in [1, 2, 3]:
			for wave in range(1, 17):
				var prior: Array = []
				var total := 0.0
				var high_power := 0.0
				for profile in rules.compositions:
					var camp := {"id": 2, "composition": profile}
					var attack := {"regular": 35.0, "total": 49.0, "index": 3,
						"champion": {"escorts": ["brute", "brute"]}}
					var draw := Threat.director_wave(camp, attack, wave, seed_value, g.spec, rules, biome, prior)
					var actual := 0.0
					var sa := 0.0
					var distinct := {}
					var counts := {}
					for kind in draw.troops:
						actual += 14.0 if kind == "boss" else float(values.get(kind, 1.0))
						counts[kind] = int(counts.get(kind, 0)) + 1
						if str(rules.kind_tiers.get(kind, "")) in ["S", "A"]: sa += float(values[kind])
						if str(rules.kind_tiers.get(kind, "")) == "S":
							distinct[kind] = true
							if kind not in prior: prior.append(kind)
						valid_first_sighting = valid_first_sighting and biome >= int(rules.kind_first_biome.get(kind, 1)) and wave >= int(rules.kind_first_wave.get(kind, 1))
					valid_composition = valid_composition and sa <= actual * 0.35 + 1e-7
					valid_diagnostics = valid_diagnostics and is_equal_approx(draw.threat, actual) and is_equal_approx(draw.sa_power, sa) and int(draw.s_count) == distinct.size()
					for kind in draw.caps:
						valid_composition = valid_composition and int(counts.get(kind, 0)) <= int(draw.caps[kind])
					total += actual
					high_power += sa
				valid_composition = valid_composition and prior.size() <= (2 if biome >= 2 else 1) and high_power <= total * 0.35 + 1e-7
	t.check(valid_composition, "director limits distinct S kinds across camps and S/A actual power, including escorts")
	t.check(valid_first_sighting, "new enemy first-wave and first-biome gates hold across seeds")
	t.check(valid_diagnostics, "director diagnostics match final troops after replacements")
	var repeated := Threat._draw({"weights": {"support": 10}, "minimum": {"support": 2}, "caps": {"support": 3}},
		30.0, 0.0, [], values, 0, 1, 15, 42, false, rules, 1)
	t.check(repeated.troops.count("support") >= 2 and repeated.s_count == 1,
		"biome-one S cap permits multiple units of one S kind")
	var gated := Threat._draw({"weights": {"normal": 1}, "minimum": {"clockwright": 1}, "caps": {"clockwright": 1}},
		30.0, 0.0, [], values, 0, 1, 15, 42, false, rules, 1)
	t.check("clockwright" not in gated.troops, "mandatory teaching rows obey first-biome gates")

	var language := T.lang
	var complete_text := true
	var commander_names := true
	for locale in ["en", "tr"]:
		T.load_lang(locale)
		for kind in Enemy.get_types(g.spec):
			var info := Info.info(str(kind), g)
			complete_text = complete_text and not info.is_empty()
			for field in ["name", "desc", "weak", "strong"]:
				var text := str(info.get(field, ""))
				complete_text = complete_text and not text.is_empty() and "{" not in text and "}" not in text and not text.begins_with("enemy_")
		for champion in rules.champions.values():
			commander_names = commander_names and T.has(champion.name_key) and not T.t(champion.name_key).is_empty()
			commander_names = commander_names and FileAccess.file_exists("res://assets/" + str(champion.glb))
	T.load_lang(language if not language.is_empty() else "en")
	t.check(complete_text, "all enemy EN/TR cards resolve data parameters")
	t.check(commander_names, "all four commanders have localized names and authored models")

	_write_parity_fixture(g, values, rules, t)
	g = await t.fresh_director()
	if not t.check(g != null and g.camps.roads_v1, "director fixture for cached wave save"):
		t.finish()
		return
	if g.camps.roads_v1:
		var completed: int = g.camps.completed_wave
		var next_wave := completed + 1
		var reserve: Dictionary = g.camps.armies(next_wave).duplicate(true)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(g.camps.serialize(completed)))
		var old_rules: Dictionary = g.camps.data.duplicate(true)
		# A subsequent balance edit must not rewrite any previously materialized army.
		for profile in g.camps.data.compositions.values(): profile.weights = {"normal": 1}
		g.camps.restore(saved, completed)
		t.check(JSON.parse_string(JSON.stringify(g.camps.armies(next_wave))) == JSON.parse_string(JSON.stringify(reserve)), "cached army survives JSON save roundtrip unchanged after composition changes")
		g.camps.data = old_rules
		g.camps.camps[0].seen_kinds = ["splitter", "rattle", "portal", "clockwright"]
		var run_save: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
		t.check(g.restore(run_save), "full save codec accepts new seen kinds and cached armies without a version bump")
		var legacy_save: Dictionary = g.serialize()
		legacy_save.camps.erase("wave_armies")
		t.check(g.restore(legacy_save), "pre-V3 saves without army caches still load")

	t.finish()


func _write_parity_fixture(g, values: Dictionary, rules: Dictionary, t) -> void:
	var types := Enemy.get_types(g.spec)
	var cases: Array = []
	for kind in types:
		for wave in [1, 12, 20]:
			for map_index in [1, 2]:
				cases.append({"kind": kind, "wave": wave, "map_index": map_index, "hp_base": 100.0,
					"stats": Enemy.scaled_stats(types[kind], 100.0, g.spec, wave, map_index)})
	var draws: Array = []
	for profile in rules.compositions:
		for biome in [1, 2]:
			for seed_value in [0, 7]:
				for previous: Array in [[], ["support"]]:
					var camp := {"id": 2, "composition": profile}
					var attack := {"regular": 40.0, "total": 48.4, "index": 3,
						"champion": {"escorts": ["brute", "brute"]}}
					draws.append({"camp": camp, "attack": attack, "wave": 15, "seed": seed_value,
						"biome": biome, "previous_s_kinds": previous,
						"result": Threat.director_wave(camp, attack, 15, seed_value, g.spec, rules, biome, previous)})
	var receipt := {"source": "Godot Enemy.scaled_stats and CampThreat.director_wave",
		"spec": g.spec, "types": types, "cases": cases, "power": values, "rules": rules, "director": draws}
	var file := FileAccess.open("res://tests/artifacts/enemies-v3-parity.json", FileAccess.WRITE)
	t.check(file != null, "Godot-to-Python parity fixture can be written inside project")
	if file != null:
		file.store_string(JSON.stringify(receipt, "\t", false))
		file.close()
