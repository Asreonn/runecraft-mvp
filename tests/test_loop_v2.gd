extends RefCounted
## Gameplay V2 Stage A (docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md D1–D6, D21): unlimited preparation without passive mana,
## manual wave start, read-only combat through one command-level gate, genuine pause, direct-grade castle purchases.


func _advance(g, seconds: float) -> void:
	var was: bool = g.paused
	g.paused = false
	var step := 1.0 / 30.0
	var n := int(seconds / step)
	for i in n:
		g._sim_step(step)
	g.paused = was


func run(_g, t) -> void:
	t.context = "loop_v2"
	t.fresh_loop_v2 = true
	var g = await t.fresh_game()
	if g == null:
		t.fresh_loop_v2 = false
		t.finish(); return
	g.mana = 500.0
	# --- D2 / D6: waiting changes nothing
	var before: float = g.mana
	_advance(g, 90.0)
	t.check(g.wave_state == "build" and g.wave == 0, "90 s of preparation never starts a wave by itself", "%s w%d" % [g.wave_state, g.wave])
	t.check(is_equal_approx(g.mana, before), "no mana is earned by waiting", "%.2f -> %.2f" % [before, g.mana])
	t.check(g.early_call_bonus() == 0.0, "no early-call bonus exists")
	t.check(g.can_act("buy_rune"), "preparation allows actions")
	# --- prep actions
	var tower = t.build(g)
	t.check(tower != null, "building works in preparation")
	t.check(g.buy_rune("fire"), "buying a rune works in preparation")
	# --- D4 Model A (user 2026-12-01, final): no tactical pause at all; Esc opens the pause menu, which stops the
	# simulation and locks every gameplay action
	g.paused = false
	t.check(not g.has_method("toggle_pause"), "no tactical pause entry point exists")
	t.check(g.hud.ctrl_btns.all(func(b): return not str(b.name).contains("Pause")), "the HUD has no pause key, only speeds")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	g.hud._input(space)
	g._unhandled_input(space)
	t.check(not g.paused and g.time_mult() > 0.0, "Space does nothing")
	g.hud.open_menu()
	t.check(g.paused and g.time_mult() == 0.0 and g.genuinely_paused(), "the Esc pause menu stops the simulation")
	var mana_p: float = g.mana
	t.check(not g.buy_rune("fire") and is_equal_approx(g.mana, mana_p) and not g.can_act("try_build"), "the pause menu locks gameplay actions")
	g.hud.close_menu()
	t.check(not g.paused and g.can_act("buy_rune"), "closing the menu resumes and unlocks")
	g.set_menu_pause(true, "structure")
	t.check(g.can_act("structure_choice"), "a structure decision's own modal pause is not a genuine pause")
	g.set_menu_pause(false, "structure")
	g.paused = true
	t.check(g.can_act("buy_rune"), "a tool/test simulation freeze is not a genuine pause")
	# --- D3: combat is read-only
	g.start_wave()
	t.check(g.wave_state == "spawning" and g.wave == 1, "the player starts the wave")
	var mana_c: float = g.mana
	var stones_c: int = g.stones
	var towers_c: int = g.towers.size()
	var inv_c: Array = g.inventory.duplicate(true)
	var refused := {}
	refused["buy_rune"] = not g.buy_rune("ice")
	refused["buy_body"] = not g.buy_body("hunter", 1)
	var cells: Array = g.wb.buildable.keys()
	var free_cell = null
	for c in cells:
		if g.tower_at_cell(c) == null and g.cell_visible(c):
			free_cell = c
			break
	refused["try_build"] = free_cell == null or not g.try_build(free_cell)
	refused["sell_tower"] = tower == null or not g.sell_tower(tower)
	refused["set_tower_policy"] = tower == null or not g.set_tower_policy(tower, "strongest")
	refused["set_run_policy"] = not g.set_run_policy("strongest")
	var rune_idx := -1
	for i in g.inventory.size():
		if g.inventory[i] != null:
			rune_idx = i
			break
	refused["socket"] = tower == null or rune_idx < 0 or not g.socket(tower, rune_idx)
	g.inventory[g.first_free_inv()] = {"rune": "fire", "grade": 1, "grafts": {}}
	var a := -1
	var b := -1
	for i in g.inventory.size():
		if g.inventory[i] != null and g.inventory[i].rune == "fire" and int(g.inventory[i].grade) == 1:
			if a < 0: a = i
			elif b < 0: b = i
	refused["combine"] = a < 0 or b < 0 or not g.combine(a, b)
	refused["do_craft"] = not g.store.craft()
	refused["merchant"] = not g.can_act("merchant") and not g.merchants.recruit("x")
	refused["structure"] = not g.can_act("structure") and not g.structures.interact("x")
	var not_refused: Array = refused.keys().filter(func(k): return not refused[k])
	t.check(not_refused.is_empty(), "combat refuses build, sell, buy, socket, combine, craft, policy, merchant and structure commands", str(not_refused))
	t.check(is_equal_approx(g.mana + 0.0, mana_c) and g.stones == stones_c and g.towers.size() == towers_c, "refused commands change no wallet or tower")
	t.check(not g.can_act("scout"), "combat refuses the scout wisp")
	t.check(tower != null and tower.target_policy != "strongest" or tower == null, "the tower kept its targeting policy")
	# --- D21: direct-grade purchase = exact manual assembly cost
	g.wave_state = "build"
	g.enemies.clear()
	g.economy.rune_buys.clear()
	var p1: Array = []
	for i in 4:
		p1.append(g.rune_cost("ice"))
		g.economy.on_rune_bought("ice")
	g.economy.rune_buys.clear()
	var manual_g2: int = p1[0] + p1[1] + g.combine_fee(1)
	var manual_g3: int = p1[0] + p1[1] + p1[2] + p1[3] + 2 * g.combine_fee(1) + g.combine_fee(2)
	t.check(g.rune_grade_cost("ice", 2) == manual_g2, "G2 price = two G1 prices + the G2 combine fee", "%d vs %d" % [g.rune_grade_cost("ice", 2), manual_g2])
	t.check(g.rune_grade_cost("ice", 3) == manual_g3, "G3 price = four G1 prices + three combine fees (10+10+20)", "%d vs %d" % [g.rune_grade_cost("ice", 3), manual_g3])
	t.check(g.economy.combine_fees(4) == 110 and g.economy.combine_fees(5) == 260, "combine fee totals G4 110 and G5 260")
	t.check(g.economy.rune_buys.is_empty(), "quoting a price leaves the purchase counter unchanged")
	g.mana = 5000.0
	g.store.inventory_version += 0
	for i in g.inventory.size():
		g.inventory[i] = null
	var cost3: int = g.rune_grade_cost("ice", 3)
	t.check(g.buy_rune("ice", 3) and is_equal_approx(g.mana, 5000.0 - cost3), "buying a G3 rune charges its quoted price")
	var got = g.inventory[g.inventory.find(g.inventory.filter(func(x): return x != null)[0])]
	t.check(got != null and int(got.grade) == 3 and got.grafts.is_empty(), "the bought rune is a plain G3 (no grafts)")
	t.check(is_equal_approx(float(g.economy.rune_buys.get("ice", 0.0)), 4.0), "a G3 purchase advances the counter by four", str(g.economy.rune_buys))
	if g.unlocks != null:
		t.check(not g.buy_rune("ice", g.shop_grade_cap() + 1), "grades above the unlocked cap are not sold")
	# --- D6: the cleared-wave reward folds the provisional regen equivalent
	var rw: Dictionary = g.spec.economy.wave_clear_mana
	t.check(is_equal_approx(g.wave_clear_reward(3), float(rw.base) + float(rw.per_wave) * 3 + float(g.spec.economy.mana_regen_per_s) * float(rw.get("regen_equivalent_s", 0.0))),
		"wave reward = base + per wave + folded regen equivalent")
	t.fresh_loop_v2 = false
	t.finish()
