extends RefCounted
## Tower bodies and passives have their own storage and never enter rune crafting.
const Slot := preload("res://ui/slot.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")

const ROW := 8                 # cells per row; each kind owns two rows = 16 cells (AV2, user 2026-11-05)
const PER_KIND := 16
const EvenGrid := preload("res://ui/even_grid.gd")

static func build(hud, parent: Control) -> void:
	# No "Armory" heading (user, 2026-11-05: "remove the armory text, give that room to crafting"); the count label
	# stays for tools / tooltips but is not in the tree.
	hud.armory_count = preload("res://ui/style.gd").label("", 12)
	hud.armory_count.visible = false
	parent.add_child(hud.armory_count)
	# Two titled categories (user, 2026-11-05: "name the passive runes as a category too; put them right under the
	# runes — swap towers and passive runes"): Passive runes, then Towers, each two full-width rows of 8 with even
	# gaps; no row icons. Locked cells are sealed placeholders.
	hud.armory_grid = VBoxContainer.new()
	hud.armory_grid.name = "ArmoryRows"
	hud.armory_grid.add_theme_constant_override("separation", 4)
	parent.add_child(hud.armory_grid)
	var seals := {}
	for kind in ["passive", "tower"]:
		var title: Control = HW.title(T.t("v8_armory_" + kind), 14)     # clear category headings (user, 2026-11-05)
		title.name = kind.capitalize() + "Title"
		hud.armory_grid.add_child(title)
		var grid := EvenGrid.new()
		grid.name = kind.capitalize() + "Cells"
		grid.columns = ROW
		grid.gap = 8.0
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hud.armory_grid.add_child(grid)
		seals[kind] = []
		for i in PER_KIND:
			var sl := Slot.new(hud.game, "armory_locked", -1, Vector2(40, 40))
			sl.locked = true
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sl.visible = false
			grid.add_child(sl)
			seals[kind].append(sl)
	hud.set_meta("armory_seals", seals)
	_sync_slots(hud)
	_artifacts(hud, parent)

## Keep the existing 16 Penpot cells; the runtime cap is eight, owned cells show locale text.
static func _artifacts(hud, parent: Control) -> void:
	var box := VBoxContainer.new()
	box.name = "ArtifactsRow"
	box.add_theme_constant_override("separation", 4)
	box.add_child(HW.title(T.t("v8_artifacts"), 15))
	var cells := EvenGrid.new()
	cells.columns = ROW
	cells.gap = 8.0
	cells.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slots: Array = []
	for i in ROW * 2:
		var sl := Slot.new(hud.game, "artifact", i, Vector2(40, 40))
		sl.locked = true
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label: Label = preload("res://ui/style.gd").label("", 9)
		label.name = "ArtifactName"
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.offset_top = 25
		label.offset_left = 2
		label.offset_right = -4
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sl.add_child(label)
		sl.tooltip_fn = func():
			var id: String = str(sl.get_meta("artifact_id", ""))
			return preload("res://scripts/artifacts.gd").text(id, "name") + "\n" + preload("res://scripts/artifacts.gd").text(id, "desc") if id != "" else ""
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
		var sl := Slot.new(hud.game, "armory", i, Vector2(40, 40))
		sl.can_drop = func(d): return (d.src == "armory" and (d.node.has("tower") or d.node.has("passive"))) or (d.src == "passive" and hud.game.armory[i] == null)
		sl.on_drop = func(d):
			if d.src == "passive":
				hud.game.remove_passive(d.tower, int(d.idx), i)
			elif int(d.idx) != i:
				if preload("res://scripts/towers.gd").same_item(hud.game.armory[i], d.node) and d.node.has("passive"):
					hud.game.store.combine_armory(i, int(d.idx))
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
			return hud.tips.tip_for(item) + ("\n" + T.t("passive_tip_inv") if item.has("passive") else "")
		sl.drop_hint = func(_d): return T.t("drop_move")
		hud.armory_slots.append(sl)
		hud.armory_grid.get_node("TowerCells").add_child(sl)

static func refresh(hud) -> void:
	var g = hud.game
	_sync_slots(hud)
	# Per kind: its items first, then free armory cells up to its unlocked count, then sealed cells to 16.
	var towers: Array = []
	var passives: Array = []
	var empties: Array = []
	for i in g.armory.size():
		if g.armory[i] == null:
			empties.append(i)
		elif g.armory[i].has("tower"):
			towers.append(i)
		else:
			passives.append(i)
	var seals: Dictionary = hud.get_meta("armory_seals")
	var shown := {}
	for kind in ["tower", "passive"]:
		var grid: Container = hud.armory_grid.get_node(kind.capitalize() + "Cells")
		var items: Array = towers if kind == "tower" else passives
		var open: int = maxi(items.size(), g.armory_limit(kind))
		var cells: Array = items.duplicate()
		while cells.size() < mini(open, PER_KIND) and not empties.is_empty():
			cells.append(empties.pop_front())
		var order: Array = []
		for i in cells:
			var slot: Control = hud.armory_slots[i]
			if slot.get_parent() != grid:
				slot.reparent(grid)
			order.append(slot)
			shown[i] = true
		var locked_n := maxi(0, PER_KIND - cells.size())
		for k in seals[kind].size():
			seals[kind][k].visible = k < locked_n
			if k < locked_n:
				order.append(seals[kind][k])
		for k in order.size():
			grid.move_child(order[k], k)
	for i in hud.armory_slots.size():
		hud.armory_slots[i].visible = shown.has(i)
	for i in hud.armory_slots.size():
		hud.armory_slots[i].set_node(g.armory[i], g.selected_body == i)
	var artifacts: Control = hud.get_meta("artifacts_row") if hud.has_meta("artifacts_row") else null
	if artifacts != null:
		var owned: Array = g.artifacts.ids()
		var slots: Array = hud.get_meta("artifact_slots")
		for i in slots.size():
			var sl: Control = slots[i]
			var id: String = str(owned[i]) if i < owned.size() else ""
			sl.locked = id.is_empty()
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE if id.is_empty() else Control.MOUSE_FILTER_STOP
			sl.set_meta("artifact_id", id)
			sl.glyph = preload("res://ui/skin.gd").tex(str(preload("res://scripts/artifacts.gd").data().artifacts[id].icon)) if id != "" else null
			sl.queue_redraw()
			(sl.get_node("ArtifactName") as Label).text = preload("res://scripts/artifacts.gd").text(id, "name") if id != "" else ""
		artifacts.visible = true                                # the fixed 80 % design always has its room
	if hud.armory_count != null:
		hud.armory_count.text = "%d / %d" % [g.armory.size() - g.armory.count(null), g.armory_limit("tower") + g.armory_limit("passive")]
	for cls in hud.tower_shop_slots:
		var blocked: bool = g.buy_base_tower_reason(cls) != ""
		hud.tower_shop_slots[cls].dim = blocked
		hud.tower_shop_slots[cls].locked = blocked
		var price_lbl: Label = hud.tower_shop_prices[cls]
		if price_lbl.has_meta("card"): price_lbl.get_meta("card").set_price(g.tower_cost())
		else: price_lbl.text = str(g.tower_cost())

static func passive_slot(tower) -> int:
	return tower.passives.find(null) if tower != null else -1
