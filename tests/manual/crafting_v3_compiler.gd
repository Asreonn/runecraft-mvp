extends SceneTree

var failures: int = 0
var checks: int = 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL " + label)

func _initialize() -> void:
	var rl: RefCounted = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/artifacts/crafting-v3-legacy-original.json"))
	for recipe in baseline:
		check(JSON.stringify(JSON.parse_string(JSON.stringify(rl.to_json(rl.compile_recipe(recipe)))), "", true) == JSON.stringify(baseline[recipe], "", true), "legacy byte structure " + recipe)
	for rid in rl.spec.runes:
		for ability in rl.spec.runes[rid].abilities:
			var recipe: String = "fire1{fire_hit:[%s5:%s]}" % [rid, ability.id]
			var parsed: Dictionary = rl.parse(recipe)
			check(not parsed.has("error") and rl.canonical(parsed) == recipe, "round trip " + recipe)
			var compiled: Dictionary = rl.compile_recipe(recipe)
			check(not compiled.has("error"), "picked compile " + recipe)
			for op in rl.walk(compiled.get("ops", [])):
				if op.depth == 1:
					check(op.abilities == [ability.id], "picked ability isolation " + recipe)
	check(rl.parse("fire1:burn").has("error"), "locked pick rejected")
	check(rl.parse("fire5:unknown").has("error"), "unknown pick rejected")
	var example: Dictionary = rl.compile_recipe("ice4{freeze:[fire3:fire_trail{fire_hit:[mana1],trail:[ice2:chill]}]}")
	var field: Dictionary = {}
	for op in rl.walk(example.ops):
		if op.family == "CreateGroundField":
			field = op
	check(not field.is_empty(), "example delivers field")
	if not field.is_empty():
		check(field.params.kind == "fire_field" and field.params.delivery == "event_position" and field.params.tick_slot == "trail", "event field metadata")
		check(field.slots.has("trail") and field.slots.trail.size() == 1 and field.slots.trail[0].params.status == "slow", "selected slot payload")
		check(field.slot_meta.trail.carrier == "field", "field slot metadata")
	var burn: Dictionary = rl.compile_recipe("fire1{fire_hit:[fire5:burn]}")
	check(not burn.ops[-1].params.has("trail_dps"), "picked burn excludes trail")
	print("Crafting v3 compiler: %d/%d passed; %d legacy recipes" % [checks - failures, checks, baseline.size()])
	quit(1 if failures else 0)
