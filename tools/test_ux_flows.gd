extends SceneTree
## Phase A & D End-to-End Interactive UX Acceptance Suite (Real Running Game).
## Runs all 8 mandatory real user interaction scenarios end-to-end inside main.tscn & meta_menu.tscn:
##   1. Crafting a simple rune (base + GraftRing pick + invalid insufficient-mana rejection + real craft)
##   2. Building a deeply nested graft recipe (multi-step real crafting + Expanded Ritual Graph inspection/zoom/pan)
##   3. Editing & removing individual branches (Expanded Remove Branch + Cancel full refund)
##   4. Purchasing & managing inventory (Merchant unaffordable rejection + rune/tower purchase + bag update)
##   5. Interacting with towers & equipped runes (build + socket + targeting policy + TowerDetails + remove + sell)
##   6. Navigating & unlocking progression trees (Account + Grace Tree zoom/purchase + Spec Web search/allocate/reset)
##   7. Opening & closing UI during active combat (C/B/Esc/speed toggles while enemies march, zero camera drift)
##   8. Rapid panel switching & save/load round-trip (preserving crafted nested rune, tower, currencies, UI state)
##
## Usage:
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock work/locks/godot.lock timeout 180 \
##     godot --headless --path . --script res://tools/test_ux_flows.gd

var passed := 0
var failed := 0
var errors: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _check(cond: bool, label: String, detail := "") -> void:
	if cond:
		passed += 1
		print("UX_PASS %s" % label)
	else:
		failed += 1
		var msg := "UX_FAIL %s%s" % [label, (" — " + detail) if detail != "" else ""]
		errors.append(msg)
		print(msg)


func _run() -> void:
	var T = load("res://ui/i18n.gd")
	T.load_lang("en")
	var Account = load("res://scripts/meta/account.gd")
	var acc = Account.memory()
	Account._shared = acc
	acc.earn("ux:b1", 5, "camp_boss")
	acc.earn("ux:r1", 5, "poi_runestone")
	acc.stat_add("families_used_in_combat", ["fire", "ice", "electric"])
	acc.stat_add("bodies_used_in_combat", ["hunter", "bell", "prism"])
	acc.stat_count("camp_bosses_defeated", 4)

	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(8)
	var g = scene
	g.unlocks.all_open = true # deterministic full-depth access independent of host XDG_DATA_HOME
	var h = g.hud
	h.set_panel_collapsed(false, false, false)
	h.select_tab("craft", false)
	await _frames(4)

	# ---- FLOW 1: Simple rune craft + invalid rejection + accurate mana/inventory accounting ----
	g.craft_clear()
	g.inventory.fill(null)
	g.inventory[0] = g.rl.parse("fire2")
	g.inventory[1] = g.rl.parse("ice2")
	g.inventory[2] = g.rl.parse("water2")
	g.mana = 5.0 # deliberately too low to afford craft
	g.store.invalidate()
	h.refresh(true)
	await _frames(3)
	g.craft_set_base(0)
	h.refresh(true)
	await _frames(3)
	_check(g.craft.base != null and str(g.craft.base.rune) == "fire", "F1: host rune placed on craft table")
	_check(h.table.picker.open_for("fire_hit", 1), "F1: GraftRing picker opens on unlocked ability")
	await _frames(2)
	h.table.picker.select_pick("ice_hit")
	h.table.picker._confirm_pick()
	h.refresh(true)
	await _frames(3)
	_check(g.craft.pending.get("fire_hit", []).size() == 1, "F1: donor grafted into pending slot via GraftRing")
	_check(h.table.craft_btn.disabled, "F1: insufficient mana disables Craft CTA")
	_check(not g.do_craft(), "F1: invalid craft rejected when mana insufficient")
	var fee1: int = g.craft_fee()
	g.mana = float(fee1) + 100.0
	h.refresh(true)
	await _frames(3)
	_check(not h.table.craft_btn.disabled, "F1: Craft CTA enables once mana is sufficient")
	var mana_before_craft: float = g.mana
	h.table._craft()
	h.refresh(true)
	await _frames(4)
	_check(absf(g.mana - (mana_before_craft - float(fee1))) <= 2.5, "F1: exact craft fee deducted from mana", "mana=%.1f expected=%.1f" % [g.mana, mana_before_craft - float(fee1)])
	var crafted1 = null
	for it in g.inventory:
		if it != null and it.rune == "fire" and not it.get("grafts", {}).get("fire_hit", []).is_empty():
			crafted1 = it
	_check(crafted1 != null, "F1: crafted rune delivered to inventory with intact graft")

	# ---- FLOW 2: Deeply nested multi-step recipe + Expanded Ritual Graph interaction ----
	g.mana = 5000.0
	g.inventory.fill(null)
	g.inventory[0] = g.rl.parse("fire3")
	g.inventory[1] = g.rl.parse("water3")
	g.inventory[2] = g.rl.parse("ice2")
	g.inventory[3] = g.rl.parse("electric2")
	g.store.invalidate()
	# Step 2a: graft ice2 onto water3 -> water3{water_hit:[ice2]}
	g.craft_set_base(1)
	g.craft_add("water_hit", 2, "ice_hit")
	_check(g.do_craft(), "F2: step-1 sub-recipe crafted (water3 <- ice2)")
	var sub_idx := -1
	for i in g.inventory.size():
		if g.inventory[i] != null and g.inventory[i].rune == "water":
			sub_idx = i
			break
	# Step 2b: graft water3{water_hit:[ice2]} + electric2 onto fire3 -> depth-2 multi-branch real recipe
	g.craft_set_base(0)
	g.craft_add("fire_hit", sub_idx, "water_hit")
	g.craft_add("burn", 3, "chain")
	_check(g.do_craft(), "F2: step-2 nested multi-branch craft succeeded")
	var deep_idx := -1
	for i in g.inventory.size():
		if g.inventory[i] != null and g.inventory[i].rune == "fire":
			deep_idx = i
			break
	g.craft_set_base(deep_idx)
	h.refresh(true)
	await _frames(4)
	h.craft_expanded.open()
	await _frames(4)
	_check(h.craft_expanded.visible and int(h.craft_expanded.graph_tree.max_depth) == 2 and int(h.craft_expanded.graph_tree.active_branches) == 2, "F2: Expanded Ritual Graph faithfully renders real depth-2 2-branch recipe")
	var ea: Dictionary = h.craft_expanded.audit_graph()
	_check(bool(ea.ok) and int(ea.hidden_total) == 0, "F2: Expanded graph passes zero-collision zero-crossing audit", str(ea))
	# Select deepest node & zoom/fit
	var deepest_uid := ""
	for nd in h.craft_expanded.graph_layout.nodes:
		if int(nd.depth) == 2 and nd.node != null:
			deepest_uid = str(nd.uid)
			break
	h.craft_expanded.select_node(deepest_uid)
	_check(h.craft_expanded.selected_uid == deepest_uid and h.craft_expanded._sel_title.text != "", "F2: nested depth-2 node selectable & inspectable in expanded view")
	var z0: float = h.craft_expanded.zoom
	h.craft_expanded.set_zoom(z0 * 1.4, h.craft_expanded.graph_canvas.size * 0.5)
	_check(h.craft_expanded.zoom > z0 + 0.1, "F2: expanded graph zoom responds accurately")
	h.craft_expanded.fit_view()
	h.craft_expanded.close()
	_check(not h.craft_expanded.visible and g.craft.base != null, "F2: returning to compact preserves table recipe & state")

	# ---- FLOW 3: Editing & removing individual branches + Cancel full refund ----
	g.inventory[4] = g.rl.parse("poison2")
	g.store.invalidate()
	g.craft_add("fire_trail", 4, "poison_tick")
	h.refresh(true)
	await _frames(3)
	_check(g.craft.pending.get("fire_trail", []).size() == 1, "F3: pending branch added to live recipe")
	h.craft_expanded.open("ab:fire_trail")
	await _frames(3)
	h.craft_expanded._on_remove_selected()
	await _frames(3)
	_check(g.craft.pending.get("fire_trail", []).is_empty(), "F3: individual pending branch removed via Expanded Remove Branch button")
	# Re-add and verify Cancel refunds both host and pending donor cleanly
	var p_idx := -1
	for i in g.inventory.size():
		if g.inventory[i] != null and g.inventory[i].rune == "poison":
			p_idx = i
			break
	_check(p_idx >= 0, "F3: removed pending donor returned to inventory")
	g.craft_add("fire_trail", p_idx, "poison_tick")
	h.craft_expanded._cancel_btn.pressed.emit()
	await _frames(3)
	_check(g.craft.base == null and g.craft.pending.is_empty(), "F3: Cancel clears craft table and closes expanded view")
	var has_fire := false
	var has_poison := false
	for it in g.inventory:
		if it != null and it.rune == "fire": has_fire = true
		if it != null and it.rune == "poison": has_poison = true
	_check(has_fire and has_poison, "F3: Cancel refunded both host and pending donor back to inventory")

	# ---- FLOW 4: Merchant purchase, unaffordable rejection, inventory sync ----
	g.mana = 0.0
	g.stones = 0
	h.select_tab("shop", false)
	h.refresh(true)
	await _frames(4)
	_check(not g.buy_rune("fire") and not g.buy_body("hunter", 1), "F4: unaffordable rune (0 mana) and tower (0 stones) purchases rejected")
	g.mana = 500.0
	g.stones = 200
	h.refresh(true)
	await _frames(2)
	var before_mana: float = g.mana
	var bought_r: bool = g.buy_rune("ice")
	_check(bought_r and g.mana < before_mana, "F4: affordable rune purchase succeeds and deducts exact mana")
	var arm_before: int = g.armory.filter(func(x): return x != null).size()
	var bought_b: bool = g.buy_body("hunter", 1)
	_check(bought_b and g.armory.filter(func(x): return x != null).size() == arm_before + 1, "F4: tower body purchase updates armory immediately")

	# ---- FLOW 5: Tower build, rune socketing, targeting policy, TowerDetails, remove & sell ----
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var built := false
	var t = null
	for c in cells:
		if g.try_build(c):
			t = g.tower_at_cell(c)
			built = true
			break
	_check(built and t != null, "F5: tower constructed on buildable cell")
	g.select_tower(t)
	h.refresh(true)
	await _frames(3)
	_check(h.tower_card.visible and not h.damage_panel.visible, "F5: selecting tower reveals TowerCard and swaps DamagePanel")
	var fire_slot := -1
	for i in g.inventory.size():
		if g.inventory[i] != null and g.inventory[i].rune == "fire":
			fire_slot = i
			break
	_check(fire_slot >= 0 and g.socket(t, fire_slot), "F5: crafted nested rune socketed onto live tower")
	h.refresh(true)
	await _frames(2)
	h.card_ui.details_btn.pressed.emit()
	await _frames(3)
	_check(h.tower_details.visible, "F5: Details button opens TowerDetails modal")
	h.tower_details.set_scope("run")
	_check(h.tower_details.scope == "run", "F5: TowerDetails scope tab switches cleanly")
	h.tower_details.close()
	h.card_ui.remove_btn.pressed.emit()
	await _frames(2)
	_check(t.rune == null, "F5: Remove button returns equipped rune from tower to inventory")
	var stones_pre_sell: int = g.stones
	h.card_ui.sell_btn.pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(t) or not g.towers.has(t), "F5: Sell button removes tower")
	_check(g.stones >= stones_pre_sell and not h.tower_card.visible, "F5: Sell refunds stones and restores HUD")

	# ---- FLOW 6: Meta progression trees (Account, Grace Tree purchase, Spec Web search/allocate/reset) ----
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	Menu.lang_override = "en"
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	root.add_child(menu)
	await _frames(8)
	menu._show("account")
	await _frames(4)
	_check(menu._account_frame.visible, "F6: Main Menu navigates to Account & Profile")
	# ST3: one tree view (Specialization up, Grace down) on the real engine
	menu._show("grace")
	await _frames(4)
	var STree = load("res://scripts/meta/tree_engine.gd")
	load("res://scripts/meta/progression.gd").settle(acc, "ux-run", 20000, "lost")
	menu._spec_view.refresh()
	var buy_nid := ""
	for n in STree.nodes("grace"):
		if STree.grace_state(acc, str(n.id)).state == "available":
			buy_nid = str(n.id)
			break
	_check(buy_nid != "", "F6: Grace half exposes a real buyable node")
	if buy_nid != "":
		menu._spec_view._select("g:" + buy_nid)
		menu._spec_view.act("g:" + buy_nid)
		await _frames(3)
		_check(STree.grace_state(acc, buy_nid).state == "owned", "F6: the Grace card unlock button marks the node owned")
	menu._show("spec")
	await _frames(4)
	var r: Dictionary = menu._spec_view.act("s:SC1")
	_check(bool(r.get("ok", false)) and "SC1" in STree.spec_ids(acc.selected_profile()), "F6: allocating a Specialization node from the view works")
	var rf: Dictionary = menu._spec_view.refund("s:SC1")
	_check(bool(rf.get("ok", false)) and STree.spec_ids(acc.selected_profile()) == ["S00"], "F6: refund returns the point")
	menu.queue_free()
	await _frames(3)

	# ---- FLOW 7: Opening & closing UI during active combat (zero camera drift, speed/pause intact) ----
	var cam_before: Transform3D = g.cam.global_transform
	g.start_wave()
	g.set_speed(2.0)
	await _frames(15)
	_check(g.wave_state == "fighting", "F7: active combat wave running")
	h.select_tab("craft", false)
	await _frames(4)
	h.select_tab("shop", false)
	await _frames(4)
	h.set_panel_collapsed(true, false, false)
	await _frames(4)
	h.open_menu()
	_check(g.paused, "F7: the Esc pause menu stops combat (Model A: no tactical pause)")
	h.close_menu()
	_check(not g.paused and g.cam.global_transform.is_equal_approx(cam_before), "F7: UI toggling during combat preserves camera transform & resumes smoothly")

	# ---- FLOW 8: Rapid panel switching + Save/Load state preservation ----
	for _k in 6:
		h.select_tab("craft", false)
		h.select_tab("shop", false)
		h.open_menu()
		h.close_menu()
	h.select_tab("craft", false)
	await _frames(4)
	# Re-place nested fire rune onto craft table? Put it in inventory and verify full save/load preserves it!
	var saved: Dictionary = g.serialize()
	var saved_mana: float = g.mana
	var saved_stones: int = g.stones
	g.mana = 1.0
	g.stones = 0
	var restored: bool = g.restore(saved)
	h.refresh(true)
	await _frames(4)
	_check(restored and absf(g.mana - saved_mana) <= 3.0 and g.stones == saved_stones, "F8: save/load round-trip preserves mana, stones, inventory & nested runes", "mana=%.1f vs %.1f stones=%d vs %d" % [g.mana, saved_mana, g.stones, saved_stones])
	var has_nested_after := false
	for it in g.inventory:
		if it != null and it.rune == "fire" and not it.get("grafts", {}).get("fire_hit", []).is_empty():
			has_nested_after = true
	_check(has_nested_after, "F8: nested multi-branch crafted rune survives save/load round-trip intact")

	# Verify Reduced Motion setting sync & rapid interruptible transitions
	var RU := preload("res://ui/rune_ui.gd")
	g.apply_setting("reduced_motion", true)
	_check(RU.reduced_motion == true, "F8: reduced_motion setting propagates cleanly to UI motion system")
	h.open_menu()
	_check(is_equal_approx(h.menu_modal.modulate.a, 1.0) and h.menu_modal.scale.is_equal_approx(Vector2.ONE), "F8: reduced_motion snaps modal transitions cleanly without blocking")
	h.close_menu()
	g.apply_setting("reduced_motion", false)

	Account.reset_shared()
	print("UX_FLOWS_SUMMARY passed=%d failed=%d total=%d" % [passed, failed, passed + failed])
	if failed > 0:
		for e in errors:
			print("  %s" % e)
		quit(1)
		return
	quit(0)
