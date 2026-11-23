extends RefCounted
## Tower bodies + Artifacts inventory under the Craft tab (summary_r8_1_zanaat.png).
## 8 columns × 48px octagonal slots with 6px gap = 426px = panel inner width.
const Slot := preload("res://ui/slot.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const RU := preload("res://ui/rune_ui.gd")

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
	var tower_head = RU.section_head(T.t("v8_armory_tower"), "0 / 16", "sentinel", 17)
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
	var art_head = RU.section_head(T.t("v8_artifacts"), "0 / 16", "harvest", 17)
	art_head.name = "ArtifactTitle"
	box.add_child(art_head)
	hud.set_meta("artifact_head", art_head)

	var cells := EvenGrid.new()
	cells.columns = ROW
	cells.gap = 6.0
	cells.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slots: Array = []
	for i in ROW * 2:
		var sl := Slot.new(hud.game, "artifact", i, Vector2(48, 48))
		sl.locked = true
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Hidden text alias kept for tools; slot shows clean icon only (summary_r8_1_zanaat.png)
		var label: Label = preload("res://ui/style.gd").label("", 9)
		label.name = "ArtifactName"
		label.visible = false
		sl.add_child(label)
		sl.tooltip_fn = func():
			var id: String = str(sl.get_meta("artifact_id", ""))
			return hud.game.artifacts.tooltip(id) if id != "" else ""
		sl.on_click = func(_double):
			if str(sl.get_meta("artifact_id", "")) == "C01": hud.game.artifacts.request_supply()
		cells.add_child(sl)
		slots.append(sl)
	hud.set_meta("artifact_slots", slots)
	box.add_child(cells)
	parent.add_child(box)
	hud.set_meta("artifacts_row", box)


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
				if preload("res://scripts/towers.gd").same_item(hud.game.armory[i], d.node):
					if hud.game.store.combine_armory(i, int(d.idx)):
						HW.pop(sl)
						hud.burst_at(sl.get_global_rect().get_center(), preload("res://ui/rune_ui.gd").GOLD)
				else:
					hud.game.store.swap_armory(i, int(d.idx))
				hud.game.changed.emit()
		sl.on_click = func(_dbl):
			var item = hud.game.armory[i]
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
	for i in hud.armory_slots.size():
		hud.armory_slots[i].set_node(g.armory[i], g.selected_body == i)
	var tower_head = hud.get_meta("tower_head") if hud.has_meta("tower_head") else null
	if tower_head != null:
		tower_head.set_values(T.t("v8_armory_tower"), "%d / %d" % [towers.size(), PER_KIND])

	var artifacts: Control = hud.get_meta("artifacts_row") if hud.has_meta("artifacts_row") else null
	if artifacts != null:
		var owned: Array = g.artifacts.ids()
		var art_cap: int = g.artifacts.slot_limit() if g.artifacts != null else 8
		var slots: Array = hud.get_meta("artifact_slots")
		for i in slots.size():
			var sl: Control = slots[i]
			var id: String = str(owned[i]) if i < owned.size() else ""
			sl.locked = id.is_empty() and i >= art_cap
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE if id.is_empty() else Control.MOUSE_FILTER_STOP
			sl.set_meta("artifact_id", id)
			sl.glyph = preload("res://ui/skin.gd").tex(str(preload("res://scripts/artifacts.gd").data().artifacts[id].icon)) if id != "" else null
			sl.glyph_tint = Color("#F2C14E")
			sl.queue_redraw()
			if hud.tip_owner == sl: hud.show_tip(sl.tooltip_fn.call(), sl)
			(sl.get_node("ArtifactName") as Label).text = preload("res://scripts/artifacts.gd").text(id, "name") if id != "" else ""
		artifacts.visible = true
		var art_head = hud.get_meta("artifact_head") if hud.has_meta("artifact_head") else null
		if art_head != null:
			art_head.set_values(T.t("v8_artifacts"), "%d / %d" % [owned.size(), PER_KIND])

	if hud.armory_count != null:
		hud.armory_count.text = "%d / %d" % [g.armory.size() - g.armory.count(null), g.armory_limit("tower")]
	for body_id in hud.tower_shop_slots:
		var blocked: bool = g.buy_body_reason(body_id, 1) != ""
		hud.tower_shop_slots[body_id].dim = blocked
		hud.tower_shop_slots[body_id].locked = blocked
		var price_lbl: Label = hud.tower_shop_prices[body_id]
		if price_lbl.has_meta("card"): price_lbl.get_meta("card").set_price(g.body_price(body_id, 1))
		else: price_lbl.text = str(g.body_price(body_id, 1))
