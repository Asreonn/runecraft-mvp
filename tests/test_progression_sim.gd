extends RefCounted

const Plans := preload("res://tools/progression/account_plan.gd")
const Account := preload("res://scripts/meta/account.gd")
const Progression := preload("res://scripts/meta/progression.gd")
const Trees := preload("res://scripts/meta/tree_engine.gd")
const Obs := preload("res://tools/player_obs.gd")
const Data := preload("res://scripts/data_override.gd")
const Director := preload("res://scripts/world/wave_director.gd")
const Meta := preload("res://scripts/meta/meta_rewards.gd")
const Policy := preload("res://tools/progression/policy.gd")
const Brain := preload("res://tools/policy_brain.gd")


func run(_game, t) -> void:
	t.context = "progression_sim"
	var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Plans.STATES))
	var generated := Plans.fixtures()
	t.check(stored.states.size() == 48, "six account levels with eight spending directions")
	t.check(stored == JSON.parse_string(JSON.stringify(generated)), "committed purchase receipts reproduce")
	for id in stored.states:
		var account = Account.memory()
		var entry: Dictionary = stored.states[id]
		var legal := Plans.replay(account, entry)
		var state := Plans.snapshot(account)
		t.check(legal and state.grace_spent <= state.grace_earned and state.spec_allocated <= state.spec_budget,
			"purchase receipt replays legally " + str(id))

	var saving = Account.memory()
	Progression.settle(saving, "earned-two", Progression.xp_to_next(1) + Progression.xp_to_next(2), "lost")
	var opened := Trees.grace_purchase(saving, "GR_poison")
	saving.stat_add("families_used_in_combat", ["poison"])
	var saved := Plans.spend(saving, "grades")
	t.check(opened.ok and saved.grace.is_empty() and Trees.grace_available(saving) == 1,
		"grade route saves an earned point for an eligible two-point upgrade")
	Progression.settle(saving, "earned-one-more", Progression.xp_to_next(3), "lost")
	t.check("GR_G4" in Plans.spend(saving, "grades").grace,
		"grade route spends the carried points when the legal purchase becomes affordable")

	var g = await t.fresh_director()
	if g == null:
		return
	var file := "res://tests/artifacts/fixtures/progression/account.json"
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file + suffix))
	var account = Account.open(file)
	g.account = account
	g.campaign.run["run_id"] = "progression-test-real-settlement"
	var reward: RefCounted = Meta.new(g, account)
	Progression.begin_run(account, g.campaign.run.run_id)
	var hrp: int = reward.on_camp_boss(0)
	var locked := Plans.spend(account, "grades")
	t.check(hrp > 0 and locked.spec.is_empty(), "real boss HRP and active-run allocation lock")
	var kills := Progression.xp_to_next(1) + Progression.xp_to_next(2)
	g.campaign.run["kills"] = kills
	var settled: Dictionary = g.settle_run("lost")
	t.check(settled.final and settled.credited == kills and settled.levels_gained == 2, "game settlement converts kills to levels")
	var changes := Plans.spend(account, "grades")
	t.check(not changes.grace.is_empty() and not changes.spec.is_empty(), "earned Grace and HRP are spent through both trees")
	var reopened = Account.open(file)
	t.check(Plans.snapshot(reopened) == Plans.snapshot(account), "next process observes the saved purchases")
	t.check(Progression.settle(reopened, g.campaign.run.run_id, kills * 2, "lost").credited == 0,
		"final settlement cannot credit twice")
	t.check(Progression.active_run(reopened) == "", "settlement releases specialization editing")

	g.paused = false
	var first: Dictionary = g.rl.parse("electric3{electric_hit:[water1:water_hit]}")
	var second: Dictionary = g.rl.parse("electric3{chain:[fire1:fire_hit]}")
	t.check(Policy._combine_block(g, first, second) == "", "two crafted same-grade runes generate a legal combine")
	g.inventory[0] = first
	g.inventory[1] = second
	var before_combine: float = g.mana
	var combined: bool = g.combine(0, 1)
	t.check(combined and int(g.inventory[0].grade) == 4 and g.inventory[0].grafts.size() == 2
		and is_equal_approx(before_combine - g.mana, float(g.combine_fee(3))),
		"native G3 plus G3 retains both grafts for the actual combine fee")

	var public_board := Obs.observe(g, {}, false, true)
	var opening_road: int = public_board.next_wave_fronts[0]
	var opening_cell = Brain.choose_build_cell(public_board, opening_road, "adaptive_generalist", "advanced")
	var body := Brain.choose_castle_body(public_board, "attacker", "adaptive_generalist")
	var placed: bool = opening_cell != null and g.buy_body(body, 1) and g.use_tower_body(0, opening_cell)
	var socketed: bool = placed and g.socket(g.towers[0], 0)
	g.stones = int(g.body_price(body, 1))
	var planner := Policy.new()
	planner.decide(g, Obs.observe(g, {}, false, true), "adaptive_generalist", "advanced")
	var reserved := planner.candidates.any(func(c):
		return c.reason == "merge_matching_body" and c.blocked == "reserve_for_opening_front")
	t.check(socketed and reserved, "opening merge protects the next body purchase")
	g.stones *= 2
	planner.decide(g, Obs.observe(g, {}, false, true), "artifact_adapter", "advanced")
	var artifact_reserve := planner.candidates.any(func(c):
		return c.reason == "merge_matching_body" and c.blocked == "establish_opening_fronts_before_paid_merges")
	t.check(artifact_reserve, "artifact route establishes its opening fronts before paid merges raise the body quote")

	var overlay := ProjectSettings.globalize_path("res://tests/artifacts/fixtures/progression/overlay.json")
	var old := OS.get_environment("RUNECRAFT_BALANCE_OVERRIDE")
	OS.unset_environment("RUNECRAFT_BALANCE_OVERRIDE")
	var defaults: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Director.DATA_PATH))
	t.check(Data.load_json(Director.DATA_PATH) == defaults, "overlay inactive by default")
	var patch := {"files": {"data/camps_v2.json": {"economy": {
		"tower_cost_growth": 1.15, "tower_price": {"model": "test", "counters": {"supporter": 2}}
	}}}}
	var f := FileAccess.open(overlay, FileAccess.WRITE)
	f.store_string(JSON.stringify(patch))
	f.close()
	OS.set_environment("RUNECRAFT_BALANCE_OVERRIDE", overlay)
	var applied: Dictionary = Data.load_json(Director.DATA_PATH)
	t.check(is_equal_approx(applied.economy.tower_cost_growth, 1.15) and int(applied.economy.tower_price.counters.supporter) == 2
		and applied.economy.start_stones == defaults.economy.start_stones, "nested overlay preserves adjacent defaults")
	OS.unset_environment("RUNECRAFT_BALANCE_OVERRIDE")
	t.check(Data.load_json(Director.DATA_PATH) == defaults, "next default load cannot inherit the overlay")
	if old != "":
		OS.set_environment("RUNECRAFT_BALANCE_OVERRIDE", old)

	var cell: Vector2i = g.map.castle
	g.merchants.traveling["progression_pack_test"] = {"cell": [cell.x, cell.y], "archetype": "rune_trader",
		"offers": [{"id": "pack", "sold": false, "type": "pack", "price": 1, "currency": "stones",
			"pack": {"size": "small", "quality": "common", "seed": 738813, "options": ["hidden_marker"]}}]}
	var before := Obs.observe(g, {}, false, true)
	var hidden_count := 0
	for camp in g.camps.camps:
		if not camp.discovered:
			hidden_count += 1
			camp["archetype"] = "hidden_marker"
			camp["attacks_left"] = 99999
	if g.camps.schedule.size() > 2:
		g.camps.schedule[2] = []
	g.merchants.traveling["progression_pack_test"].offers[0].pack["seed"] = 938091
	var after := Obs.observe(g, {}, false, true)
	t.check(before.next_wave_fronts == after.next_wave_fronts, "mutating a later wave cannot affect the next-wave indicator")
	t.check(hidden_count > 0 and before.discovered_camps == after.discovered_camps and before.roads == after.roads,
		"hidden camp mutations cannot influence the fair snapshot")
	t.check(not after.has("omniscient") and after.next_wave == int(g.wave) + 1 and not after.has("schedule"),
		"only the visible next-wave front indicator is exported")
	var visible: Array = after.active_merchants.filter(func(m): return m.id == "progression_pack_test")
	t.check(visible.size() == 1 and visible[0].offers[0].pack == {"size": "small", "quality": "common"}
		and before.active_merchants == after.active_merchants, "visible pack quotes omit unopened results and hidden seeds")
	t.finish()
