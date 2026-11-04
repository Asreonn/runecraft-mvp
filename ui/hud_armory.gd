extends RefCounted
## Tower bodies and passives have their own storage and never enter rune crafting.
const Slot := preload("res://ui/slot.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")

const ROW := 8                 # slots per row (user, 2026-11-04: "more tower and passive slots in the workbench")
const PAGE := ROW * 2
const ROW_ICONS := {"tower": "icon_tower", "passive": "icon_pk_passive_wild"}

static func build(hud, parent: Control) -> void:
	var header := HBoxContainer.new()
	header.add_child(HW.title(T.t("armory"), 15))
	hud.armory_count = preload("res://ui/style.gd").label("", 12)
	header.add_child(hud.armory_count)
	var pager := HBoxContainer.new()
	pager.name = "LegacyArmoryPages"
	for direction in [-1, 1]:
		var button: Button = HW.btn("‹" if direction < 0 else "›", "btn", Vector2(28, 28), "", func():
			var current: int = int(hud.armory_grid.get_meta("page", 0))
			var pages: int = maxi(1, ceili(float(hud.game.armory.size()) / float(PAGE)))
			hud.armory_grid.set_meta("page", posmod(current + direction, pages))
			refresh(hud))
		pager.add_child(button)
	header.add_child(pager)
	parent.add_child(header)
	hud.armory_grid = GridContainer.new()
	hud.armory_grid.name = "ArmoryRows"
	hud.armory_grid.columns = 1
	hud.armory_grid.add_theme_constant_override("v_separation", 6)
	hud.armory_grid.set_meta("pager", pager)
	parent.add_child(hud.armory_grid)
	for category in ["tower", "passive"]:
		var row := HBoxContainer.new()
		row.name = category.capitalize() + "Row"
		row.add_theme_constant_override("separation", 8)
		# an icon instead of the word, so eight slots fit the 552 px row; the name stays in its tooltip
		var label := TextureRect.new()
		label.name = "RowIcon"
		label.texture = preload("res://ui/skin.gd").tex(ROW_ICONS[category])
		label.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		label.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		label.custom_minimum_size = Vector2(24, 24)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.modulate = Color("#B9B2C4")
		label.tooltip_text = T.t("v8_armory_" + category)
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(label)
		var cells := HBoxContainer.new()
		cells.name = "Cells"
		cells.add_theme_constant_override("separation", 6)
		row.add_child(cells)
		hud.armory_grid.add_child(row)
	_sync_slots(hud)
	_artifacts(hud, parent)

## Artifacts: a decorative row for the coming artifact system — heading + eight sealed slots, no interaction yet
## (user, 2026-11-04). Shown at UI scale <= 90 % (default 85 %), whose extra height it uses; hidden at 100 %.
static func _artifacts(hud, parent: Control) -> void:
	var box := VBoxContainer.new()
	box.name = "ArtifactsRow"
	box.add_theme_constant_override("separation", 4)
	box.add_child(HW.title(T.t("v8_artifacts"), 15))
	var cells := HBoxContainer.new()
	cells.add_theme_constant_override("separation", 6)
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in ROW:
		var sl := Slot.new(hud.game, "artifact", -1, Vector2(58, 58))
		sl.locked = true
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cells.add_child(sl)
	box.add_child(cells)
	box.visible = false                                     # refresh() shows it once the canvas has the room
	parent.add_child(box)
	hud.set_meta("artifacts_row", box)

static func _sync_slots(hud) -> void:
	while hud.armory_slots.size() > hud.game.armory.size():
		var sl = hud.armory_slots.pop_back()
		sl.get_parent().remove_child(sl)
		sl.queue_free()
	while hud.armory_slots.size() < hud.game.armory.size():
		var i: int = hud.armory_slots.size()
		var sl := Slot.new(hud.game, "armory", i, Vector2(58, 58))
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
		hud.armory_grid.get_child((i / ROW) % 2).get_node("Cells").add_child(sl)

static func refresh(hud) -> void:
	var g = hud.game
	_sync_slots(hud)
	# Legacy saves can own more recovered items than one page. Page those slots without deleting,
	# reindexing ownership or making the ordinary two-row layout scroll.
	var pages: int = maxi(1, ceili(float(g.armory.size()) / float(PAGE)))
	var current: int = clampi(int(hud.armory_grid.get_meta("page", 0)), 0, pages - 1)
	hud.armory_grid.set_meta("page", current)
	var pager: Control = hud.armory_grid.get_meta("pager")
	pager.visible = pages > 1
	pager.tooltip_text = T.t("v8_armory_page", {"n": current + 1, "max": pages})
	var tower_indices: Array = []
	var passive_indices: Array = []
	var empties: Array = []
	for i in g.armory.size():
		if g.armory[i] == null:
			empties.append(i)
		elif g.armory[i].has("tower"):
			tower_indices.append(i)
		else:
			passive_indices.append(i)
	var ordered: Array = tower_indices + passive_indices + empties
	var visible_indices: Array = ordered.slice(current * PAGE, (current + 1) * PAGE)
	var first: Array = visible_indices.filter(func(i): return g.armory[i] != null and g.armory[i].has("tower")).slice(0, ROW)
	var second: Array = visible_indices.filter(func(i): return g.armory[i] != null and g.armory[i].has("passive")).slice(0, ROW)
	var remainder: Array = visible_indices.filter(func(i): return not first.has(i) and not second.has(i))
	while first.size() < ROW and not remainder.is_empty():
		first.append(remainder.pop_front())
	while second.size() < ROW and not remainder.is_empty():
		second.append(remainder.pop_front())
	for i in hud.armory_slots.size():
		hud.armory_slots[i].visible = visible_indices.has(i)
	for row_index in 2:
		var cells: Node = hud.armory_grid.get_child(row_index).get_node("Cells")
		var indices: Array = first if row_index == 0 else second
		for order in indices.size():
			var i: int = int(indices[order])
			var slot: Control = hud.armory_slots[i]
			if slot.get_parent() != cells:
				slot.reparent(cells)
			cells.move_child(slot, order)
	for i in hud.armory_slots.size():
		hud.armory_slots[i].set_node(g.armory[i], g.selected_body == i)
	var artifacts: Control = hud.get_meta("artifacts_row") if hud.has_meta("artifacts_row") else null
	if artifacts != null:
		artifacts.visible = float(hud.ui_scale_factor) <= 0.9   # the room the smaller UI opens (default 85 %)
	if hud.armory_count != null:
		hud.armory_count.text = "%d / %d" % [g.armory.size() - g.armory.count(null), g.ARMORY_SIZE]
	for cls in hud.tower_shop_slots:
		var blocked: bool = g.buy_base_tower_reason(cls) != ""
		hud.tower_shop_slots[cls].dim = blocked
		hud.tower_shop_slots[cls].locked = blocked
		var price_lbl: Label = hud.tower_shop_prices[cls]
		if price_lbl.has_meta("card"): price_lbl.get_meta("card").set_price(g.tower_cost())
		else: price_lbl.text = str(g.tower_cost())

static func passive_slot(tower) -> int:
	return tower.passives.find(null) if tower != null else -1
