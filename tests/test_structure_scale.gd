extends RefCounted
const Structures = preload("res://scripts/structures.gd")
const Towers = preload("res://scripts/towers.gd")

func run(g, t) -> void:
	t.context = "structure_scale"
	var original: Dictionary = Structures.data()
	Structures._data = original.duplicate(true)
	var cfg: Dictionary = Structures.data()
	cfg.erase("progression")
	cfg.erase("pools_by_depth")
	cfg.cave.erase("depth_stones_costs")
	var c = g.structures
	var original_map: int = int(g.campaign.run.map_index)
	var original_wave: int = int(g.wave)
	var original_phase: String = str(g.wave_state)
	g.campaign.run.map_index = 2
	g.wave = 10
	g.wave_state = "build"
	var camp: int = int(g.camps.owner(11)) + 1
	t.check(c.progress() == {"map": 2, "camp": camp}, "build progress uses next wave's real camp owner")
	for kind in cfg.rewards:
		t.check(c.reward_config(str(kind), 4) == cfg.rewards[kind], "absent progression preserves reward " + str(kind))
	t.check(c.costs("cave", 1) == {"mana": float(cfg.cave.depth_costs[1]), "stones": 0}, "absent progression preserves cave quote")
	t.check(c.costs("tribe").stones == int(cfg.tribe.stones_cost), "absent progression preserves tribe quote")
	t.check(Structures.scaled_value(100, {"per_map": 0.5, "per_camp": 0.25, "per_depth": 0.2}, 2, 3, 1) == 220, "growth formula matches Python reference")
	t.check(Structures.scaled_value(1, {"per_camp": 0.5}, 1, 2, 0) == 2, "half rounds away from zero")
	t.check(Structures.scaled_value(10, {"per_depth": -2.0}, 1, 1, 1) == 0, "negative growth clips to zero")
	cfg.rewards.mana.amount = 100
	cfg.rewards.stones.amount = 8
	cfg.rewards.rune.grade = 1
	cfg.rewards.stones_quote.tier = 1
	cfg.rewards.body.rarity = "common"
	cfg.progression = {"rewards": {
		"mana": {"amount": {"per_map": 1.0, "per_depth": 0.5}},
		"rune": {"grade": {"per_map": 1.0}},
		"stones_quote": {"tier": {"per_map": 1.0}},
		"body": {"rarity": {"per_map": 1.0}}},
		"tribe_stones_cost": {"per_map": 1.0}, "cave_stones_cost": {"per_map": 1.0}}
	t.check(c.reward_config("mana", 2).amount == 300, "currency reward scales from map and cave depth")
	t.check(c.reward_config("rune").grade == 2 and c.reward_config("stones_quote").tier == 2, "rune grade and quoted-value tier scale from progress")
	t.check(c.reward_config("body").rarity == "uncommon", "body rarity scales through supported rarity order")
	t.check(c.costs("tribe").stones == 2 * int(cfg.tribe.stones_cost), "tribe quote scales from map")
	g.campaign.run.map_index = 99
	t.check(c.reward_config("rune").grade == 5 and c.reward_config("stones_quote").tier == 5 and c.reward_config("body").rarity == Towers.data().rarities.keys().back(), "all item progression respects supported rank cap")
	g.campaign.run.map_index = 1
	g.wave = 0
	cfg.cave.depth_costs = [30, 55]
	cfg.cave.depth_stones_costs = [5]
	cfg.pools_by_depth = {"cave": [[{"kind": "empty", "weight": 1}], [{"kind": "mana", "weight": 1}]]}
	t.check(c.reward_pool("cave", 0)[0].kind == "empty" and c.reward_pool("cave", 9)[0].kind == "mana", "depth pools repeat final authored pool without inventing guaranteed loot")
	t.check(c.costs("cave", 1) == {"mana": 55.0, "stones": 5}, "short stone price list repeats its last value")
	cfg.pools.caravan = [{"kind": "mana", "weight": 1}, {"kind": "trap", "weight": 1}]
	cfg.rewards.trap.amount = 50
	# The caravan pool always carries the artifact token (weight w): mana 100 and trap 50 share 2/(2+w).
	var w: float = float(preload("res://scripts/artifacts.gd").source_config("caravan").reward_weight)
	t.check(is_equal_approx(c.expected_rewards("caravan").mana, 50.0 / (2.0 + w)) and is_equal_approx(c.expected_rewards("caravan").trap, 1.0 / (2.0 + w)), "weighted expectation subtracts trap mana without converting stones")
	t.check(c.expected_rewards("stones").stones == 8.0, "selected runestone reward has deterministic public expected amount")
	# VN3-2b: the removed passive reward pays its shop value; the expectation is stones, never an item count.
	t.check(c.expected_rewards("stones_quote").stones == float(c._quote_stones(c.reward_config("stones_quote"))), "stones-quote expectation equals its shop value at the scaled tier")
	# Exercise native UI quote and atomic payment together, with a controlled pool.
	var fixture: Dictionary = {}
	for p in g.map.get("pois", []):
		if cfg.kinds.has(str(p.kind)):
			fixture = p
			break
	t.check(not fixture.is_empty(), "real structure fixture exists")
	if not fixture.is_empty():
		fixture.kind = "cave"
		fixture.seraph = false
		var id: String = str(fixture.id)
		g.world_rt.content.erase(id)
		g.world_rt.vis.explore(fixture.cell)
		g.mana = 100.0
		g.stones = 4
		c.meta().decision = {}
		t.check(c.interact(id), "scaled cave opens through native interaction")
		var view: Dictionary = c.decision_view()
		t.check(view.options[0].disabled and str(view.options[0].cost).contains("30") and str(view.options[0].cost).contains("5"), "view quotes both real wallet costs and disables unaffordable choice")
		t.check(not c.choose(0) and g.mana == 100.0 and g.stones == 4 and c.state(id).depth == 0, "missing stones refuses atomically before charging mana")
		g.stones = 5
		t.check(c.choose(0) and g.mana == 70.0 and g.stones == 0, "first depth pays both wallets and grants authored empty outcome")
		var history: Dictionary = c.state(id).history[0]
		t.check(history.cost == 30.0 and history.stone_cost == 5 and history.rewards == [{"kind": "empty"}], "history records gross costs and rewards for exact economy ledger")
		c.choose(0)
		c.cancel()
	Structures._data = original
	g.campaign.run.map_index = original_map
	g.wave = original_wave
	g.wave_state = original_phase
	t.finish()
