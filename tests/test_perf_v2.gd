extends RefCounted
## Revision routing must cover every rune writer, including in-place ungrafts and save restoration.
func run(g, t) -> void:
	t.context = "perf_v2"
	g = await t.fresh_game()
	var h = g.hud
	g.craft = {"base": t.node("fire", 3), "pending": {"fire_hit": [t.node("ice")]}, "output": null}
	g.store.invalidate()
	g.mana = 0.0
	h.refresh()
	var slot = h.table.ab_slots[0].slot
	var counts: Dictionary = h.refresh_ui.counts.duplicate()
	for i in 100:
		g.changed.emit()
		h._process(0.0)
	t.check(h.refresh_ui.counts == counts, "unrelated notifications perform no structural refresh")
	g.mana = 10000.0 # regen/siphon can change mana without game.changed
	h._process(0.0)
	t.check(h.table.ab_slots[0].slot == slot, "affordability crossing preserves ability slots")
	t.check(h.refresh_ui.counts.inventory == counts.inventory and h.refresh_ui.counts.craft == counts.craft and h.refresh_ui.counts.tower == counts.tower, "money does not refresh inventory/craft/tower")
	t.check(h.table.status.text == preload("res://ui/i18n.gd").t("status_ready", {"n": 1}), "craft readiness follows money without notification")
	var rid: String = h.shop_prices.keys()[0]
	g.mana = 0.0
	h._process(0.0)
	t.check(h.shop_prices[rid].get_theme_color("font_color") == preload("res://ui/style.gd").BAD, "shop becomes unaffordable without structural refresh")
	t.check(h.table.ab_slots[0].slot == slot, "downward money crossing also preserves slots")
	var stable: Dictionary = h.refresh_ui.counts.duplicate()
	g.mana = 0.1
	h._process(0.0)
	t.check(h.refresh_ui.counts == stable, "same affordability band does not restyle")
	t.check(not h.inv_slots[0].is_processing(), "idle slot has no process callback")
	h.inv_slots[0]._notification(Control.NOTIFICATION_DRAG_BEGIN)
	t.check(h.inv_slots[0].is_processing(), "drag notification wakes idle slot")
	h.inv_slots[0]._process(0.0)
	t.check(not h.inv_slots[0].is_processing(), "settled slot sleeps again")

	for scenario in ["put", "socket", "socket_output", "unsocket", "combine", "set_base", "clear_table", "add_pending", "remove_pending", "ungraft", "craft", "take_output", "output_to_slot", "equip_passive", "remove_passive", "swap_inventory"]:
		t.context = "perf_v2/" + scenario
		g._clear_run()
		g.mana = 10000.0
		g.stones = 10000
		var tower = t.build(g)
		g.inventory[0] = t.node("fire")
		g.inventory[1] = t.node("fire")
		g.craft = {"base": t.node("fire", 3, {"fire_hit": [t.node("water")]}), "pending": {"fire_hit": [t.node("ice")]}, "output": t.node("water")}
		tower.set_rune(t.node("ice"))
		if scenario == "craft":
			g.craft.output = null
		if scenario in ["equip_passive", "remove_passive"]:
			tower.passives.resize(1)
			g.armory[0] = {"passive": "echo", "tier": 1}
			if scenario == "remove_passive":
				tower.passives[0] = g.armory[0]
		g.store.invalidate()
		h.refresh()
		var iv: int = g.store.inventory_version
		var cv: int = g.store.craft_version
		var av: int = g.store.armory_version
		var old_inventory_refreshes: int = h.refresh_ui.counts.inventory
		var ok := true
		match scenario:
			"put": ok = g.store.put(t.node("ice"))
			"socket": ok = g.store.socket(tower, 0)
			"socket_output": ok = g.store.socket_output(tower)
			"unsocket": ok = g.store.unsocket(tower)
			"combine": ok = g.store.combine(0, 1)
			"set_base": ok = g.store.set_base(0)
			"clear_table": ok = g.store.clear_table()
			"add_pending": ok = g.store.add_pending("fire_hit", 0)
			"remove_pending": ok = g.store.remove_pending("fire_hit", 0)
			"ungraft": ok = g.store.ungraft("fire_hit", 0)
			"craft": ok = g.store.craft()
			"take_output": ok = g.store.take_output()
			"output_to_slot": ok = g.store.output_to_slot(2)
			"equip_passive": ok = g.store.equip_passive(tower, 0, 0)
			"remove_passive": ok = g.store.remove_passive(tower, 0)
			"swap_inventory": g.store.swap_inventory(0, 1)
		t.check(ok, "mutation succeeds")
		var changes_craft: bool = scenario in ["socket_output", "set_base", "clear_table", "add_pending", "remove_pending", "ungraft", "craft", "take_output", "output_to_slot"]
		var changes_armory: bool = scenario in ["equip_passive", "remove_passive"]
		t.check((g.store.armory_version > av) == changes_armory, "armory revision is scoped to armory mutations")
		t.check((g.store.inventory_version > iv) == (scenario != "craft" and not changes_armory), "rune inventory revision is scoped to rune mutations")
		t.check((g.store.craft_version > cv) == changes_craft, "craft revision is scoped to table mutations")
		if scenario == "craft":
			t.check(g.store.inventory_version == iv, "crafting changes table without invalidating inventory")
		h._process(0.0)
		if scenario == "craft":
			t.check(h.refresh_ui.counts.inventory == old_inventory_refreshes, "craft output preserves inventory widgets")
		t.check(h.refresh_ui.inventory_version == g.store.inventory_version and h.refresh_ui.craft_version == g.store.craft_version, "HUD consumes revisions without notification")
		iv = g.store.inventory_version
		cv = g.store.craft_version
		t.check(not g.store.socket(null, -1), "invalid move fails")
		t.check(iv == g.store.inventory_version and cv == g.store.craft_version, "failed move does not invalidate")
		await t.process_frame

	t.context = "perf_v2/dependencies"
	g = await t.fresh_game()
	h = g.hud
	h.refresh()
	var initial: Dictionary = h.refresh_ui.counts.duplicate()
	g.wave += 1
	g.wave_state = "fighting"
	h._process(0.0)
	t.check(h.refresh_ui.wave == g.wave and h.refresh_ui.wave_state == "fighting", "wave state consumed even without notification")
	t.check(h.refresh_ui.counts == initial, "wave does not refresh rune surfaces")
	t.check(h.save_btn.disabled, "mid-wave disables saving")
	g.wave_state = "build"
	h._process(0.0)
	t.check(not h.save_btn.disabled, "build phase enables saving")
	var built = t.build(g)
	g.select_tower(built)
	h._process(0.0)
	t.check(h.tower_card.visible and h.tower_ring.visible, "selection opens tower surfaces")
	var cached_tower: int = h.refresh_ui.counts.tower
	var cached_craft: int = h.refresh_ui.counts.craft
	built.set_rune(t.node("ice", 2))
	h._process(0.0)
	t.check(h.sock_slot.node == built.rune and not h.tower_ring.buttons[0].disabled, "tower revision refreshes socket and ring without notification")
	t.check(h.refresh_ui.counts.tower == cached_tower + 1 and h.refresh_ui.counts.craft == cached_craft, "tower revision leaves crafting untouched")
	g.select_tower(null)
	h._process(0.0)
	t.check(not h.tower_card.visible and not h.tower_ring.visible, "deselection hides tower surfaces")
	var quoted: int = g.rune_cost("fire")
	t.check(g.buy_rune("fire"), "shop purchase succeeds")
	h._process(0.0)
	t.check(int(h.shop_prices.fire.text) == g.rune_cost("fire") and g.rune_cost("fire") > quoted, "purchase revision updates shop price")
	initial = h.refresh_ui.counts.duplicate()
	g.ui_settings_version += 1
	h._process(0.0)
	t.check(h.refresh_ui.counts.inventory == initial.inventory + 1 and h.refresh_ui.counts.craft == initial.craft + 1, "settings revision refreshes affected surfaces")
	# In-place recipe edits must update an already open slot tooltip.
	g.inventory[0] = t.node("fire", 3, {"fire_hit": [t.node("ice")]})
	g.store.invalidate(true, false)
	h._process(0.0)
	var inv_slot = h.inv_slots[0]
	inv_slot._tip(true)
	var old_tip: String = h.tip_text.text
	g.inventory[0].grafts.clear()
	g.store.invalidate(true, false)
	h._process(0.0)
	t.check(h.tip_owner == inv_slot and h.tip_text.text != old_tip, "in-place revision refreshes open slot tooltip")
	h.hide_tip(inv_slot)
	var dying_tower = t.build(g)
	g.select_tower(dying_tower)
	h._process(0.0)
	t.check(g.sell_tower(dying_tower), "selected tower sells")
	await t.process_frame
	h._process(0.0)
	t.check(not h.tower_card.visible and not h.tower_ring.visible, "freed selection leaves no stale HUD reference")

	t.context = "perf_v2/restore"
	g = await t.fresh_game()
	g.inv_put(t.node("fire"))
	var saved: Dictionary = g.serialize()
	g._clear_run()
	g.hud.refresh()
	var revision: int = g.store.inventory_version
	t.check(g.restore(saved), "saved inventory restores")
	t.check(g.store.inventory_version > revision, "restore invalidates revisions")
	g.hud._process(0.0)
	t.check(g.hud.inv_slots[0].node != null and g.hud.inv_slots[0].node.rune == "fire", "restore refreshes inventory content")
	t.finish()
