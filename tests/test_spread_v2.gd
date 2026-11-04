extends RefCounted
const Towers := preload("res://scripts/towers.gd")

func _first(program: Dictionary, family: String, status := "") -> Dictionary:
	for op in Towers.walk(program.ops):
		if op.family == family and (status == "" or op.params.get("status", "") == status):
			return op
	return {}

func run(g, t) -> void:
	t.context = "spread-v2"
	var rune: Dictionary = g.rl.parse("electric2{chain:[ice2:chill],electric_hit:[mana2:mana_siphon]}")
	var raw: Dictionary = g.rl.compile_recipe(rune)
	var before := raw.duplicate(true)
	for tier in range(1, 6):
		var item := {"passive": "expanse", "tier": tier}
		var bonus: int = [0, 0, 1, 1, 2][tier - 1]
		var changed := Towers.apply(raw, [item])
		t.check(_first(changed, "ChainTransfer").params.hops == _first(raw, "ChainTransfer").params.hops + bonus, "electric hops use authored spread bonus T%d" % tier)
		t.check(_first(changed, "ChainTransfer").params.power == _first(raw, "ChainTransfer").params.power, "spread does not alter hop power T%d" % tier)
		t.check(_first(changed, "ApplyStatus", "slow").params == _first(raw, "ApplyStatus", "slow").params, "Ice G2 slow unchanged T%d" % tier)
		t.check(_first(changed, "ApplyStatus", "cold").is_empty(), "spread does not unlock Ice G2 cold/shards T%d" % tier)
	var passive := {"passive": "expanse", "tier": 5}
	t.check(Towers.has_effect(raw, passive), "saved Electric/Ice setup now benefits from spread")
	for grade in [3, 4, 5]:
		var ice: Dictionary = g.rl.compile_recipe(t.node("ice", grade))
		var adjusted := Towers.apply(ice, [passive])
		var cold := _first(ice, "ApplyStatus", "cold")
		var after := _first(adjusted, "ApplyStatus", "cold")
		var count: int = int(cold.params.get("shards", 0))
		t.check(int(after.params.get("shards", 0)) == (count + 2 if count > 0 else 0), "only unlocked frozen-death shards get spread G%d" % grade)
	for pair in [["light", "Pierce", "n"], ["stone", "SpawnFragments", "n"], ["meteor", "SpawnFragments", "n"]]:
		var compiled: Dictionary = g.rl.compile_recipe(t.node(pair[0], 5))
		var adjusted := Towers.apply(compiled, [passive])
		t.check(int(_first(adjusted, pair[1]).params[pair[2]]) == int(_first(compiled, pair[1]).params[pair[2]]) + 2, "spread covers generic family " + pair[1] + "/" + pair[0])
	var grafted: Dictionary = g.rl.compile_recipe(g.rl.parse("fire3{fire_hit:[electric3:chain]}"))
	t.check(_first(Towers.apply(grafted, [passive]), "ChainTransfer").params.hops == _first(grafted, "ChainTransfer").params.hops + 2, "spread reaches nested graft propagators")
	var both := Towers.apply(raw, [passive, {"passive": "chain_master", "tier": 5}])
	t.check(_first(both, "ChainTransfer").params.hops == _first(raw, "ChainTransfer").params.hops + 4, "spread and Chain Master counts combine")
	t.check(raw == before, "support application preserves canonical compiler output")
	# Exercise the combat target loop, not only the transformed dictionary.
	var targets: Array = []
	var enough_targets: int = int(_first(raw, "ChainTransfer").params.hops) + int(Towers.value([passive], "expanse", "fragments")) + 1
	for i in enough_targets:
		g._spawn("normal")
		var enemy = g.enemies.back()
		enemy.hp = 100000.0
		enemy.armor = 0.0
		enemy.global_position = Vector3(4.0 + i * 0.4, 0.5, 4.0)
		targets.append(enemy)
	for active in [false, true]:
		for enemy in targets: enemy.st.clear()
		g.combat.stats.clear()
		var event: Dictionary = Towers.apply(raw, [passive] if active else [])
		g.combat.run_event(event.ops, targets[0], targets[0].tile_pos(), g.combat.ctx_new(0))
		var expected: int = int(_first(raw, "ChainTransfer").params.hops) + (int(Towers.value([passive], "expanse", "fragments")) if active else 0)
		t.check(int(g.combat.stats.get("prop.ChainTransfer.hit", 0)) == expected, "actual electric event hits %d additional targets" % expected, str(g.combat.stats))
		var slowed: int = targets.filter(func(enemy): return enemy.has("slow")).size()
		t.check(slowed == expected, "carried Chill reaches each of %d additional targets" % expected)
	for enemy in targets:
		g.enemies.erase(enemy)
		enemy.queue_free()
	t.finish()
