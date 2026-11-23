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
			for op in compiled.get("ops", []):
				if op.depth == 1:
					if int(ability.grade) == 1:
						check(ability.id in op.abilities, "V4 Mode B wrapper owns G1 ability " + recipe)
					else:
						check(op.abilities == [ability.id], "picked ability isolation " + recipe)
	# V4 design table: a Mode A (G2-G5 add) grafted ability compiles exactly its spec graft definition - its own params plus
	# the compiler's bookkeeping - and nothing of the donor's other abilities.
	var bookkeeping := ["event_phase", "event_order", "pressure", "scale", "mini", "picked", "tick_slot", "birth_delivery", "anchor_fallback", "adapter"]
	for rid in rl.spec.runes:
		for ability in rl.spec.runes[rid].abilities:
			var g: Dictionary = ability.graft
			if str(g.mode) != "add" or g.has("summon_patch"):
				continue
			var c: Dictionary = rl.compile_recipe("ice5{ice_hit:[%s5:%s]}" % [rid, ability.id])
			var top: Array = c.ops.filter(func(o): return int(o.depth) == 1)
			var want: Array = []
			for key in g.ops:
				var d: Dictionary = g.ops[key]
				var names: Array = d.keys().filter(func(k): return k not in bookkeeping and k not in ["family", "under", "attack", "impact", "then"])
				names.sort()
				want.append(names)
			var got: Array = []
			for op in top:
				var names: Array = op.params.keys().filter(func(k): return k not in bookkeeping)
				names.sort()
				got.append(names)
			check(got == want, "vNext design table exact parameters " + str(ability.id))
	var poison_mode_b: Array = rl.compile_recipe("ice5{ice_hit:[poison5:poison_tick]}").ops.filter(func(o): return o.depth == 1)
	check(poison_mode_b.size() == 1 and poison_mode_b[0].family == "InvokeNativeAttack" and poison_mode_b[0].slots.attack[0].params.max_stacks == rl.spec.runes.poison.grades["5"].max_stacks, "V4 Mode B: Poison Tick invokes native poison at donor grade cap")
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
		# vNext (picked only): the picked "chill" is the whole contribution; no donor G1 hit rides along.
		var trail_status = field.slots.trail.filter(func(o): return o.family == "ApplyStatus")
		check(field.slots.has("trail") and field.slots.trail.size() == 1 and trail_status.size() == 1 and trail_status[0].params.status == "slow", "selected slot payload (picked mechanic only)")
		check(field.slot_meta.trail.carrier == "field", "field slot metadata")
	var burn: Dictionary = rl.compile_recipe("fire1{fire_hit:[fire5:burn]}")
	check(not burn.ops[-1].params.has("trail_dps"), "picked burn excludes trail")
	t.check(game != null, "crafting compiler game fixture")

	t.finish()
