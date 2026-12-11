extends RefCounted
## Tower bodies + Artifacts inventory under the Craft tab (summary_r8_1_zanaat.png).
## 8 columns × 48px octagonal slots with 6px gap = 426px = panel inner width.
const Slot := preload("res://ui/slot.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const RU := preload("res://ui/rune_ui.gd")
const Artifacts := preload("res://scripts/artifacts.gd")
const UISkin := preload("res://ui/skin.gd")

const ROW := 8
const PER_KIND := 16
const EvenGrid := preload("res://ui/even_grid.gd")


static func build(hud, parent: Control) -> void:
	hud.armory_count = preload("res://ui/style.gd").label("", 12)
	hud.armory_count.visible = false
	parent.add_child(hud.armory_count)

	hud.armory_grid = VBoxContainer.new()
	hud.armory_grid.name = "ArmoryRows"
	hud.armory_grid.add_theme_constant_override("separation", 6)
	parent.add_child(hud.armory_grid)

	var seals: Array = []
	var tower_head = RU.section_head(T.t("v8_armory_tower"), "0 / 16", "sentinel", 14)
	tower_head.name = "TowerTitle"
	hud.armory_grid.add_child(tower_head)
	hud.set_meta("tower_head", tower_head)

	var grid := EvenGrid.new()
	grid.name = "TowerCells"
	grid.columns = ROW
	grid.gap = 6.0
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.armory_grid.add_child(grid)
	for i in PER_KIND:
		var sl := Slot.new(hud.game, "armory_locked", -1, Vector2(48, 48))
		sl.locked = true
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sl.visible = false
		grid.add_child(sl)
		seals.append(sl)
	hud.set_meta("armory_seals", {"tower": seals})
	_sync_slots(hud)
	_artifacts(hud, parent)


static func _artifacts(hud, parent: Control) -> void:
	var box := VBoxContainer.new()
	box.name = "ArtifactsRow"
	box.add_theme_constant_override("separation", 6)
	var art_head = RU.section_head(T.t("v8_artifacts"), "0 / %d" % preload("res://scripts/artifacts.gd").slot_count(), "harvest", 14)
	art_head.name = "ArtifactTitle"
	box.add_child(art_head)
	hud.set_meta("artifact_head", art_head)

	var cells := EvenGrid.new()
	cells.columns = ROW
	cells.gap = 6.0
	cells.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slots: Array = []
	# the data's slot count (8: the run limit opens 6, Grace the last two) — one row (user 30 Nov: "8, not 16")
	for i in preload("res://scripts/artifacts.gd").slot_count():
		var sl := _belt_slot(hud, i)
		cells.add_child(sl)
		slots.append(sl)
	hud.set_meta("artifact_slots", slots)
	box.add_child(cells)
	parent.add_child(box)
	hud.set_meta("artifacts_row", box)

static func _belt_slot(hud, index: int, interactive := true) -> Control:
	var sl := Slot.new(hud.game, "artifact", index, Vector2(48, 48))
	sl.locked = true
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hidden text alias kept for tools.
	var label: Label = preload("res://ui/style.gd").label("", 9)
	label.name = "ArtifactName"
	label.visible = false
	sl.add_child(label)
	sl.tooltip_fn = func():
		var id: String = str(sl.get_meta("artifact_id", ""))
		if id.is_empty(): return ""
		return hud.game.structures.curse_tooltip(id) if sl.get_meta("cursed", false) else hud.game.artifacts.tooltip(id)
	if interactive: sl.on_click = func(_double): relic_menu(hud, sl)
	return sl

static func _show_belt_item(hud, slot: Control, id: String, locked: bool) -> void:
	var cursed: bool = hud.game.structures.is_curse(id)
	var relic: Dictionary = Artifacts.data().artifacts.get(id, {})
	slot.set_meta("cursed", cursed)
	slot.set_meta("artifact_id", id)
	slot.locked = locked or cursed
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE if id.is_empty() else Control.MOUSE_FILTER_STOP
	slot.glyph = UISkin.tex(str(relic.icon)) if not relic.is_empty() else null
	slot.rarity = str(relic.get("rarity", ""))
	slot.glyph_tint = Color("#ECE6D6")
	slot.stack_existing = hud.game.artifacts.trade_favours() if (id == "N18" and hud.game.artifacts != null) else 0
	(slot.get_node("ArtifactName") as Label).text = hud.game.structures.curse_title(id) if cursed else (Artifacts.text(id, "name") if not id.is_empty() else "")
	slot.queue_redraw()
	if hud.tip_owner == slot: hud.show_tip(slot.tooltip_fn.call(), slot)

static func belt_summary(hud, ids: Array) -> Control:
	var grid := EvenGrid.new()
	grid.columns = ROW
	grid.gap = 6.0
	for i in ids.size():
		var slot := _belt_slot(hud, i, false)
		grid.add_child(slot)
		_show_belt_item(hud, slot, str(ids[i]), false)
	return grid

static func _sync_slots(hud) -> void:
	while hud.armory_slots.size() > hud.game.armory.size():
		var sl = hud.armory_slots.pop_back()
		sl.get_parent().remove_child(sl)
		sl.queue_free()
	while hud.armory_slots.size() < hud.game.armory.size():
		var i: int = hud.armory_slots.size()
		var sl := Slot.new(hud.game, "armory", i, Vector2(48, 48))
		sl.can_drop = func(d): return d.src == "armory" and d.node.has("tower")
		sl.on_drop = func(d):
			if int(d.idx) != i:
				if hud.game.store.armory_combine_match(hud.game.armory[i], d.node):
					if hud.game.store.combine_armory(i, int(d.idx)):
						HW.pop(sl)
						hud.burst_at(sl.get_global_rect().get_center(), preload("res://ui/rune_ui.gd").GOLD)
				else:
					hud.game.store.swap_armory(i, int(d.idx))
				hud.game.changed.emit()
		sl.on_click = func(_dbl):
			if not hud.game.guide_gate("select_body"): return
			var item = hud.game.armory[i]
			var prev: int = hud.game.selected_body
			if prev >= 0 and prev != i and prev < hud.game.armory.size() and item != null and hud.game.store.armory_combine_match(hud.game.armory[prev], item):
				if hud.game.store.combine_armory(prev, i):
					HW.pop(hud.armory_slots[prev])
					hud.burst_at(hud.armory_slots[prev].get_global_rect().get_center(), preload("res://ui/rune_ui.gd").GOLD)
				hud.game.selected_body = -1
				hud.game.changed.emit()
				return
			hud.game.selected_body = i if item != null and item.has("tower") else -1
			hud.game.changed.emit()
		sl.tooltip_fn = func():
			var item = hud.game.armory[i]
			if item == null:
				return ""
			return hud.tips.tip_for(item)
		sl.drop_hint = func(_d): return T.t("drop_move")
		hud.armory_slots.append(sl)
		hud.armory_grid.get_node("TowerCells").add_child(sl)


static func refresh(hud) -> void:
	var g = hud.game
	_sync_slots(hud)
	var towers: Array = []
	var empties: Array = []
	for i in g.armory.size():
		if g.armory[i] == null:
			empties.append(i)
		elif g.armory[i].has("tower"):
			towers.append(i)
	var seals: Dictionary = hud.get_meta("armory_seals")
	var grid: Container = hud.armory_grid.get_node("TowerCells")
	var open: int = maxi(towers.size(), g.armory_limit("tower"))
	var cells: Array = towers.duplicate()
	while cells.size() < mini(open, PER_KIND) and not empties.is_empty():
		cells.append(empties.pop_front())
	var order: Array = []
	for i in cells:
		var slot: Control = hud.armory_slots[i]
		if slot.get_parent() != grid:
			slot.reparent(grid)
		order.append(slot)
	var locked_n := maxi(0, PER_KIND - cells.size())
	for k in seals["tower"].size():
		seals["tower"][k].visible = k < locked_n
		if k < locked_n:
			order.append(seals["tower"][k])
	for k in order.size():
		grid.move_child(order[k], k)
	for i in hud.armory_slots.size():
		hud.armory_slots[i].visible = cells.has(i)
	var shown_bodies := 0
	for i in hud.armory_slots.size():
		var item = hud.reward_fly.displayed_item("body", g.armory[i], i) if hud.reward_fly != null else g.armory[i]
		hud.armory_slots[i].set_meta("reward_pending", not is_same(item, g.armory[i]))
		hud.armory_slots[i].set_node(item, g.selected_body == i)
		if item != null:
			shown_bodies += 1
	var tower_head = hud.get_meta("tower_head") if hud.has_meta("tower_head") else null
	if tower_head != null:
		tower_head.set_values(T.t("v8_armory_tower"), "%d / %d" % [shown_bodies, PER_KIND])

	var artifacts: Control = hud.get_meta("artifacts_row") if hud.has_meta("artifacts_row") else null
	if artifacts != null:
		var layout: Array = g.artifacts.belt_slots()
		var art_cap: int = g.artifacts.slot_limit() if g.artifacts != null else 8
		var slots: Array = hud.get_meta("artifact_slots")
		var belt_grid: Control = slots[0].get_parent()
		var visible_cells := layout.size()
		while slots.size() < visible_cells:
			var extra := _belt_slot(hud, slots.size())
			belt_grid.add_child(extra)
			slots.append(extra)
		while slots.size() > visible_cells:
			var extra: Control = slots.pop_back()
			if _menu_slot(hud) == extra: close_relic_menu(hud)
			belt_grid.remove_child(extra)
			extra.queue_free()
		for i in slots.size():
			var sl: Control = slots[i]
			var live_id: String = str(layout[i])
			var id: String = hud.reward_fly.displayed_item("relic", live_id, i) if hud.reward_fly != null else live_id
			sl.set_meta("reward_pending", id != live_id)
			_show_belt_item(hud, sl, id, id.is_empty() and i >= art_cap)
			if (id.is_empty() or sl.get_meta("cursed", false)) and _menu_slot(hud) == sl: close_relic_menu(hud)
		artifacts.visible = true
		var art_head = hud.get_meta("artifact_head") if hud.has_meta("artifact_head") else null
		if art_head != null:
			var shown: int = slots.filter(func(sl): return str(sl.get_meta("artifact_id", "")) != "").size()
			art_head.set_values(T.t("v8_artifacts"), "%d / %d" % [shown, art_cap])

	if hud.armory_count != null:
		hud.armory_count.text = "%d / %d" % [shown_bodies, g.armory_limit("tower")]
	for body_id in hud.tower_shop_slots:
		var blocked: bool = g.buy_body_reason(body_id, 1) != ""
		hud.tower_shop_slots[body_id].dim = blocked
		hud.tower_shop_slots[body_id].locked = blocked
		var price_lbl: Label = hud.tower_shop_prices[body_id]
		var bcost: int = g.castle_body_price(body_id, 1)
		if price_lbl.has_meta("card"): price_lbl.get_meta("card").set_price(bcost)
		else: price_lbl.text = str(bcost)


# ------------------------------------------------------------------ relic belt actions (user 2026-11-27)

## Click a relic in the belt: a small carved bar above it with a trash button (the second click on it discards the
## relic for the run — one click alone never loses a relic) and, for C01, its supply cache when it is ready.
## Clicking the same relic again, or another empty spot, closes it. Works while the camp-warlord reward is open too.
static func relic_menu(hud, sl: Control) -> void:
	var id := str(sl.get_meta("artifact_id", ""))
	if id == "" or hud.game.artifacts == null or sl.get_meta("cursed", false) or hud.game.structures.meta().decision.get("mode") == "curse_replace":
		close_relic_menu(hud)
		return
	if _menu_slot(hud) == sl:
		close_relic_menu(hud)
		return
	var bar: PanelContainer = hud.get_meta("relic_menu") if hud.has_meta("relic_menu") and is_instance_valid(hud.get_meta("relic_menu")) else null
	if bar == null:
		bar = PanelContainer.new()
		bar.name = "RelicMenu"
		bar.mouse_filter = Control.MOUSE_FILTER_STOP
		bar.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, RU.GROOVE, 8, Vector4(5, 4, 5, 4), 2))
		var hb := HBoxContainer.new()
		hb.name = "Buttons"
		hb.add_theme_constant_override("separation", 6)
		bar.add_child(hb)
		hud.root.add_child(bar)
		hud.set_meta("relic_menu", bar)
	var hb: HBoxContainer = bar.get_node("Buttons")
	for c in hb.get_children():
		hb.remove_child(c)
		c.queue_free()
	if id == "C01" and not hud.game.artifacts.supply_options().is_empty():
		var supply_cb := func() -> void:
			close_relic_menu(hud)
			hud.game.artifacts.request_supply()
		var sup := RU.glyph_button("plus", "gold", Vector2(40, 36), supply_cb, T.t("artifact_C01_name"))
		sup.name = "RelicSupply"
		hb.add_child(sup)
	var trash := RU.glyph_button("trash", "danger", Vector2(40, 36), Callable(), T.t("relic_discard"))
	trash.name = "RelicDiscard"
	trash.pressed.connect(func(): _discard_press(hud, trash, id, sl))
	hb.add_child(trash)
	bar.set_meta("slot", sl)
	bar.reset_size()
	var sz: Vector2 = bar.get_combined_minimum_size()
	var r: Rect2 = sl.get_global_rect()
	bar.global_position = Vector2(r.get_center().x - sz.x * 0.5, r.position.y - sz.y - 6.0).round()
	bar.visible = true
	bar.move_to_front()
	preload("res://ui/ui_motion.gd").open(bar)


static func _discard_press(hud, trash: Button, id: String, sl: Control) -> void:
	if not bool(trash.get_meta("armed", false)):
		trash.set_meta("armed", true)
		trash.tooltip_text = T.t("relic_discard_confirm")
		RU.nudge_invalid(trash)
		trash.modulate = Color(1.35, 1.1, 1.1)
		return
	var rarity := str(preload("res://scripts/artifacts.gd").data().artifacts.get(id, {}).get("rarity", "common"))
	var at: Vector2 = sl.get_global_rect().get_center()
	close_relic_menu(hud)
	if hud.game.artifacts.discard(id):
		hud.burst_at(at, preload("res://ui/style_v8.gd").RARITY.get(rarity, RU.INK))
		hud.game.notify_key("relic_discarded", T.t("relic_discarded", {"name": preload("res://scripts/artifacts.gd").text(id, "name")}))
		hud.game.changed.emit()


static func _menu_slot(hud) -> Control:
	if not hud.has_meta("relic_menu"):
		return null
	var bar = hud.get_meta("relic_menu")
	if not is_instance_valid(bar) or not bar.visible:
		return null
	var sl = bar.get_meta("slot", null)
	return sl if is_instance_valid(sl) else null


static func close_relic_menu(hud) -> void:
	if hud.has_meta("relic_menu") and is_instance_valid(hud.get_meta("relic_menu")):
		hud.get_meta("relic_menu").visible = false

