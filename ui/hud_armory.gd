extends RefCounted
## Tower bodies and passives have their own storage and never enter rune crafting.
const Slot := preload("res://ui/slot.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")

static func build(hud, parent: Control) -> void:
	parent.add_child(HW.btn(T.t("merchant_open"), "btn_rune", Vector2(0, 52), "shop", func(): hud.open_merchant()))
	parent.add_child(HW.title(T.t("armory")))
	hud.armory_count = preload("res://ui/style.gd").label("", 13)
	parent.add_child(hud.armory_count)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	hud.armory_grid = grid
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	parent.add_child(scroll)
	_sync_slots(hud)

static func _sync_slots(hud) -> void:
	while hud.armory_slots.size() > hud.game.armory.size():
		var sl = hud.armory_slots.pop_back()
		hud.armory_grid.remove_child(sl)
		sl.queue_free()
	while hud.armory_slots.size() < hud.game.armory.size():
		var i: int = hud.armory_slots.size()
		var sl := Slot.new(hud.game, "armory", i, Vector2(56, 56))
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
		hud.armory_grid.add_child(sl)

static func refresh(hud) -> void:
	var g = hud.game
	_sync_slots(hud)
	for i in hud.armory_slots.size():
		hud.armory_slots[i].set_node(g.armory[i], g.selected_body == i)
	if hud.armory_count != null:
		hud.armory_count.text = "%d / %d" % [g.armory.size() - g.armory.count(null), g.ARMORY_SIZE]
	for cls in hud.tower_shop_slots:
		var blocked: bool = g.buy_base_tower_reason(cls) != ""
		hud.tower_shop_slots[cls].dim = blocked
		hud.tower_shop_slots[cls].locked = blocked
		hud.tower_shop_prices[cls].text = str(g.tower_cost())

static func passive_slot(tower) -> int:
	return tower.passives.find(null) if tower != null else -1
