extends RefCounted

var failures: int = 0
var checks: int = 0
var runner: Variant

func check(ok: bool, label: String) -> void:
	checks += 1
	runner.check(ok, label)
	if not ok:
		failures += 1
		print("FAIL " + label)

func run(game: Node, t: Variant) -> void:
	runner = t
	var rl: RefCounted = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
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
	# Independent design-table expectations, rather than comparing the compiler to its own schema.
	# Poison carries armor_bypass since the Phase 2 counters (user: "poison ignore armour"), locked in BA18.
	var status_rows: Array = [
		["fire", "burn", "status dps dur"],
		["ice", "freeze", "status per_hit threshold freeze"],
		["ice", "ice_shards", "status per_hit threshold freeze shards shard_dmg"],
		["ice", "frost_nova", "status per_hit threshold freeze nova_r"],
		["poison", "poison_tick", "status dps dur max_stacks stack_bonus armor_bypass"],
		["poison", "toxic_stack", "status dps dur max_stacks stack_bonus armor_bypass"],
		["poison", "heal_suppression", "status dps dur heal_supp max_stacks stack_bonus armor_bypass"],
		["poison", "contagion", "status dps dur contagion max_stacks stack_bonus armor_bypass"],
		["blood", "bleed", "status per_tile dur"],
		["blood", "intensity", "status per_tile dur max_int int_step"],
		["blood", "rupture", "status per_tile dur max_int int_step rupture"],
		["mana", "mana_mark", "status mark_pct r dur"],
		["mana", "crystallize", "status mark_pct r dur crystal"]]
	for row in status_rows:
		var picked: Dictionary = rl.compile_recipe("%s5:%s" % [row[0], row[1]])
		var keys: Array = picked.ops[0].params.keys()
		keys.erase("event_phase")
		keys.erase("event_order")
		keys.sort()
		var expected: Array = Array(str(row[2]).split(" "))
		expected.sort()
		check(keys == expected, "design table exact parameters " + row[1])
	check(rl.compile_recipe("poison5:poison_tick").ops[0].params.max_stacks == rl.spec.runes.poison.grades["1"].max_stacks, "basic poison uses base stacking cap")
	check(rl.compile_recipe("poison5:toxic_stack").ops[0].params.max_stacks == rl.spec.runes.poison.grades["5"].max_stacks, "toxic stack uses donor grade cap")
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
		# Default mode (picked_plus_hit): the picked "chill" status rides with donor ice2's own G1 hit.
		var trail_status = field.slots.trail.filter(func(o): return o.family == "ApplyStatus")
		check(field.slots.has("trail") and field.slots.trail.size() == 2 and trail_status.size() == 1 and trail_status[0].params.status == "slow", "selected slot payload")
		check(field.slot_meta.trail.carrier == "field", "field slot metadata")
	var burn: Dictionary = rl.compile_recipe("fire1{fire_hit:[fire5:burn]}")
	check(not burn.ops[-1].params.has("trail_dps"), "picked burn excludes trail")
	t.check(game != null, "crafting compiler game fixture")

	t.finish()
