extends RefCounted
## Run v3 İP 0–1 (docs/design/RUN_V3_MASTER_PLAN.md): data helpers, open slots, map-end salvage, price reset rule.

const RunV3 = preload("res://scripts/run_v3.gd")


func run(game, t) -> void:
	# --- data helpers (data/run_v3.json)
	t.check(RunV3.map_count() == 6, "six maps", str(RunV3.map_count()))
	t.check(not RunV3.is_boss_map(1) and RunV3.is_boss_map(2) and RunV3.is_boss_map(6), "maps 2/4/6 are boss maps", "")
	t.check(RunV3.tier(1) == 1 and RunV3.tier(2) == 2 and RunV3.tier(3) == 3 and RunV3.tier(5) == 6 and RunV3.tier(6) == 7, "tier = biome base [1,3,6] + boss step",
		"%d %d %d %d %d" % [RunV3.tier(1), RunV3.tier(2), RunV3.tier(3), RunV3.tier(5), RunV3.tier(6)])
	t.check(RunV3.tier(1, 2, 1) == 4, "seal and start tier add", str(RunV3.tier(1, 2, 1)))
	t.check(is_equal_approx(RunV3.hp_mult(1, 1), 2.4), "tier 1 wave 1 HP = enemy_hp_scale (2.4)", str(RunV3.hp_mult(1, 1)))
	var hg: float = float(RunV3.cfg().tier.hp_growth)                  # 1.35 since 10 Dec 2026 (balance_calc v2)
	t.check(is_equal_approx(hg, 1.35) and is_equal_approx(RunV3.hp_mult(2, 1), hg * 2.4), "tier HP growth 1.35", str(RunV3.hp_mult(2, 1)))
	t.check(is_equal_approx(RunV3.hp_mult(1, 2), 1.16 * 2.4), "in-map wave HP growth 1.16", str(RunV3.hp_mult(1, 2)))
	t.check(is_equal_approx(RunV3.count_mult(2), 1.1), "tier count growth 1.10", str(RunV3.count_mult(2)))
	t.check(is_equal_approx(RunV3.wave_clear_mana(1, 1), 59.0) and is_equal_approx(RunV3.kill_mana(1), 5.0), "B1 economy: wave_clear 45+14*w, kill_mana 5", "")
	t.check(RunV3.waves_in_map(1) == 5 and RunV3.waves_in_map(2) == 6, "normal 5 waves, boss 6", "")
	t.check(RunV3.champion_leak("fortress", 1.0) == 5 and RunV3.champion_leak("fortress", 0.1) == 1 and RunV3.champion_leak("outpost", 0.5) == 1,
		"champion leak scales with HP left", "%d %d %d" % [RunV3.champion_leak("fortress", 1.0), RunV3.champion_leak("fortress", 0.1), RunV3.champion_leak("outpost", 0.5)])
	t.check(RunV3.faith_level(99) == 0 and RunV3.faith_level(100) == 1 and RunV3.faith_level(220) == 2 and RunV3.faith_level(360) == 3,
		"faith level thresholds 100/220/360", "%d %d %d" % [RunV3.faith_level(100), RunV3.faith_level(220), RunV3.faith_level(360)])
	var s := RunV3.salvage(100.0, 10.0)
	t.check(s.mana == 60.0 and s.stones == 6, "salvage 60 %", str(s))
	# --- the flag is off for new runs until v3 is playable; old games are untouched
	t.check(not RunV3.active(game), "fresh test games are not v3", "")
	var inv_before: int = game.inventory_limit()
	# --- turn the running game into a v3 run (as a new run would)
	game.campaign.run.modifiers["run_v3"] = true
	t.check(RunV3.active(game), "run_v3 modifier activates v3", "")
	var old_tower_buys: int = int(game.economy.tower_buys)
	game.economy.tower_buys = 0
	var first_quote: int = game.merchants.v3_castle_body_price("sentinel")
	game.economy.tower_buys = 1
	var next_quote: int = game.merchants.v3_castle_body_price("sentinel")
	game.economy.tower_buys = old_tower_buys
	t.check(first_quote == 6 and next_quote == 7, "NEW-05: live castle tower price 6, x1.18", "%d %d" % [first_quote, next_quote])
	t.check(game.inventory_limit() == game.INV_SIZE, "v3: every inventory slot open", "%d (was %d)" % [game.inventory_limit(), inv_before])
	t.check(game.artifacts.slot_limit() == game.artifacts.slot_count(), "v3: every artifact slot open", str(game.artifacts.slot_limit()))
	# --- salvage: a tower with a G2 fire rune and an inventory rune come back as mana and stones
	t.fill(game, false)
	game.inventory[0] = t.node("fire", 2)
	var tower = t.build(game)
	t.check(tower != null, "fixture tower built", "")
	if tower != null:
		tower.set_meta("paid", 10)
		game.inventory[1] = t.node("ice", 1)
		var all_mana := 0.0
		var all_stones := 0.0
		for tw in game.towers:
			all_stones += float(tw.get_meta("paid", 0))
			all_mana += RunV3.rune_value(tw.rune, game.economy)
		for item in game.inventory:
			if item is Dictionary and item.has("rune"): all_mana += RunV3.rune_value(item, game.economy)
		for item in game.armory:
			if item is Dictionary and item.has("tower"): all_stones += float(item.get("paid", 0))
		t.check(RunV3.rune_value(game.inventory[1], game.economy) == float(game.economy.rune_grade_cost("ice", 1)), "rune value of a G1 rune = its shop price", "")
		var m0: float = game.mana
		var st0: int = game.stones
		game._v3_salvage()
		var k := RunV3.tier(int(game.campaign.run.map_index))
		var bonus: Dictionary = RunV3.cfg().economy.map_bonus
		var want_mana: float = floorf(all_mana * 0.6) + float(bonus.mana) * RunV3.money_mult(k)
		var want_stones: int = floori(all_stones * 0.6) + roundi(float(bonus.stones) * RunV3.money_mult(k))
		t.check(is_equal_approx(game.mana - m0, want_mana), "salvage mana = 60 % of every rune's value + bonus", "got %.1f want %.1f" % [game.mana - m0, want_mana])
		t.check(game.stones - st0 == want_stones, "salvage stones = 60 % of body prices + bonus", "got %d want %d" % [game.stones - st0, want_stones])
	# seals (K2)
	var seals := RunV3.roll_seals(42, 2)
	t.check(seals.size() == 3 and int(seals[0].tier_add) == 0 and (seals[0].mods as Array).is_empty(), "seals v2: three paths, the first is always plain", str(seals))
	t.check(float(seals[2].reward) > float(seals[1].reward) and int(seals[2].relic_choices) == 1, "the doom seal pays the most and one more relic card", str(seals[2]))
	t.check(float(seals[1].reward) > 0.0, "second seal pays a reward", str(seals[1]))
	t.check(seals == RunV3.roll_seals(42, 2), "seals are seeded", "")
	game.v3_apply_seal({"tier_add": 1, "mods": ["castle15", "hp30"], "reward": 0.45})
	t.check(game.castle_max == 15 and game.v3_state().seal_add == 1 and is_equal_approx(float(game.v3_state().seal_mult), 1.45), "seal applies castle HP, tier step, reward", "")
	t.check(is_equal_approx(game.hp_curve(1), RunV3.hp_mult(game.v3_tier(), 1) * 1.3), "seal hp30 scales enemy HP", "")
	game.v3_apply_seal({"tier_add": 0, "mods": [], "reward": 0.0})
	t.check(game.castle_max == 20, "plain seal restores 20 HP", str(game.castle_max))
	# seal choice panel (structures "seal" mode)
	t.check(game.structures.open_seal(), "seal panel opens", "")
	var sv: Dictionary = game.structures.decision_view()
	t.check(sv.get("is_seal", false) and (sv.options as Array).size() == 3 and not sv.cancel, "seals v2: three seals, no cancel", str(sv.get("options", [])))
	t.check(not game.structures.cancel(), "the seal cannot be skipped", "")
	t.check(game.structures.choose(1) and int(game.v3_state().get("seal_pick", -1)) == 1, "choice stored for the transition", "")
	t.check(not game.structures.is_open(), "panel closed after the choice", "")
	# start relic (K5)
	game.v3_state().erase("start_artifact")
	game.v3_state().erase("start_offers")
	t.check(game.structures.open_start_artifact(), "start relic panel opens", "")
	var st: Dictionary = game.structures.decision_view()
	t.check(st.get("is_start", false) and (st.options as Array).size() == 3 and not bool(st.get("reroll_disabled", true)) and int(st.get("reroll_index", -1)) == 3, "three relic cards, reroll is its own button", str((st.get("options", []) as Array).size()))
	var first: Array = (game.v3_state().start_offers as Array).duplicate()
	t.check(game.structures.choose(3) and game.v3_state().start_offers != first, "reroll draws new offers", "")
	t.check(game.structures.decision_view().get("reroll_disabled", false), "the one reroll is spent", "")
	var pick := str(game.v3_state().start_offers[0])
	t.check(game.structures.choose(0) and game.artifacts.has(pick) and game.v3_state().start_artifact == pick, "chosen start relic is owned", pick)
	game.artifacts.remove(pick)
	# start tier (K2): offered once a tier is unlocked; the choice feeds the tier
	game.account.data["v3"] = game.account.data.get("v3", {})
	game.account.data.v3["max_tier"] = 2
	game.v3_state().erase("start_tier_chosen")
	t.check(game.structures.open_run_start(), "run start opens the tier choice", "")
	t.check((game.structures.decision_view().options as Array).size() == 3, "tiers 0..2 offered", "")
	t.check(game.structures.choose(2) and int(game.v3_state().start_tier) == 2, "start tier stored", "")
	t.check(game.v3_tier() == RunV3.tier(int(game.campaign.run.map_index), int(game.v3_state().get("seal_add", 0)), 2), "tier includes the start tier", "")
	if game.structures.is_open(): game.structures.choose(0)
	game.v3_state()["start_tier"] = 0
	game.account.data.v3["max_tier"] = 0
	game.campaign.run.modifiers.erase("run_v3")
	t.finish()
