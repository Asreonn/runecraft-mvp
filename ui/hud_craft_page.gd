extends RefCounted
## Craft tab page: crafting table, rune structure (compact tree + caption), inventory grid and its drag / drop.
## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use
## them), this file holds the code that builds / updates them through `hud`.

const Towers := preload("res://scripts/towers.gd")
const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/slot.gd")
const Bar := preload("res://ui/bar.gd")
const CraftTable := preload("res://ui/craft_table.gd")
const RuneTree := preload("res://ui/rune_tree.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const PANEL_X := 1464
const PANEL_W := 440
const PAD := 26

var hud


func _init(h) -> void:
	hud = h


func _craft_page(content: Rect2) -> Control:
	# Crafting area (top) → rune structure (middle, takes the free height) → inventory (bottom, always fully visible)
	var page = hud._page(content)
	hud.craft_scroll = ScrollContainer.new()
	hud.craft_scroll.name = "CraftScroll"
	hud.craft_scroll.custom_minimum_size = Vector2(0, 280)
	hud.craft_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hud.craft_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(hud.craft_scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.craft_scroll.add_child(v)
	v.add_theme_constant_override("separation", 6)
	v.add_child(HW.title(T.t("rune_table")))
	hud.table = CraftTable.new(hud.game, hud)
	v.add_child(hud.table)
	var sh := HBoxContainer.new()
	var st := HW.title(T.t("rune_structure"), 15)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(st)
	hud.struct_name = S.label("", 13, S.TEXT_DIM, "bold")
	hud.struct_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(hud.struct_name)
	hud.details_btn = HW.btn(T.t("details"), "btn", Vector2(0, 30), "expand", func(): _open_struct_details())
	hud.details_btn.add_theme_font_size_override("font_size", 12)
	hud.details_btn.add_theme_constant_override("icon_max_width", 16)
	sh.add_child(hud.details_btn)
	v.add_child(sh)
	hud.struct_tree = RuneTree.new(hud.game)
	hud.struct_tree.compact = true
	hud.struct_tree.custom_minimum_size = Vector2(0, 140)
	hud.struct_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud.struct_tree.picked.connect(func(it): hud.struct_pick = it; _struct_caption(it))
	hud.struct_tree.hovered.connect(func(it): _struct_caption(it if it != null else hud.struct_pick))
	v.add_child(hud.struct_tree)
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UISkin.box("plaque", Vector4(22, 22, 22, 22), Vector4(16, 12, 16, 12)))
	cap.custom_minimum_size = Vector2(0, 104)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	hud.struct_cap = RichTextLabel.new()
	hud.struct_cap.bbcode_enabled = true
	hud.tips.bind_keywords(hud.struct_cap)
	hud.struct_cap.scroll_active = true
	hud.struct_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.struct_cap.add_theme_font_override("normal_font", S.font("body"))
	hud.struct_cap.add_theme_font_override("bold_font", S.font("bold"))
	hud.struct_cap.add_theme_font_size_override("normal_font_size", 13)
	hud.struct_cap.add_theme_font_size_override("bold_font_size", 14)
	hud.struct_cap.add_theme_color_override("default_color", S.TEXT_DIM)
	ch.add_child(hud.struct_cap)
	hud.struct_act = HW.btn("", "btn", Vector2(0, 34), "", func(): _struct_action())
	hud.struct_act.add_theme_font_size_override("font_size", 12)
	hud.struct_act.size_flags_vertical = Control.SIZE_SHRINK_END
	hud.struct_act.visible = false
	ch.add_child(hud.struct_act)
	cap.add_child(ch)
	v.add_child(cap)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 10)
	hud.inv_title = HW.title(T.t("inventory"), 15)
	ih.add_child(hud.inv_title)
	hud.inv_count = S.label("", 13, S.TEXT_DIM, "bold")
	hud.inv_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ih.add_child(hud.inv_count)
	hud.inv_bar = Bar.new("wave", Vector2(120, 14))
	hud.inv_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.inv_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ih.add_child(hud.inv_bar)
	page.add_child(ih)
	hud.inv_grid = GridContainer.new()
	hud.inv_grid.columns = 6
	hud.inv_grid.add_theme_constant_override("h_separation", 8)
	hud.inv_grid.add_theme_constant_override("v_separation", 8)
	for i in hud.game.INV_SIZE:
		var sl = Slot.new(hud.game, "inv", i, Vector2(56, 56))
		sl.can_drop = func(d): return _can_drop_on_inv(d)
		sl.on_drop = func(d): _drop_on_inv(i, d)
		sl.on_click = func(dbl): _click_inv(i, dbl)
		sl.drop_hint = func(d): return _inv_hint(i, d)
		sl.tooltip_fn = func(): return hud.tips.tip_for(hud.game.inventory[i]) + ("\n[color=#8C877D]%s[/color]" % T.t("tip_inv_actions") if hud.game.inventory[i] != null else "")
		hud.inv_slots.append(sl)
		hud.inv_grid.add_child(sl)
	page.add_child(hud.inv_grid)
	hud.rune_shop_scroll = ScrollContainer.new()
	hud.rune_shop_scroll.name = "RuneShopScroll"
	hud.rune_shop_scroll.custom_minimum_size = Vector2(0, 152)
	hud.rune_shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hud.rune_shop_scroll.add_child(hud.pages_ui.rune_shop())
	page.add_child(hud.rune_shop_scroll)
	return page


func _can_drop_on_inv(d: Dictionary) -> bool:
	if not d.get("node", {}).has("rune"):
		return false
	match d.get("src", ""):
		"inv", "output", "socket":
			return true
		"base":
			return is_same(d.node, hud.game.craft.base) and hud.game.store.can_clear_table()
		"pending":
			var idx = d.get("idx", {})
			if not idx is Dictionary:
				return false
			var donors: Array = hud.game.craft.pending.get(idx.get("ability", ""), [])
			var n := int(idx.get("index", -1))
			return n >= 0 and n < donors.size() and is_same(d.node, donors[n]) and hud.game.store.can_remove_pending(str(idx.ability), n)
		"graft":
			if hud.game.craft.base == null or not d.get("idx") is Dictionary:
				return false
			var donors: Array = hud.game.craft.base.grafts.get(d.idx.get("ability", ""), [])
			var n := int(d.idx.get("index", -1))
			return n >= 0 and n < donors.size() and is_same(d.node, donors[n]) and hud.game.inv_free_slots() > 0
	return false


func _drop_on_inv(i: int, d: Dictionary) -> void:
	if not _can_drop_on_inv(d):
		return
	match d.src:
		"inv":
			var a: int = d.idx
			if a == i:
				return
			var ra = hud.game.inventory[a]
			var rb = hud.game.inventory[i]
			if Towers.same_item(ra, rb):
				if hud.game.combine(i, a):
					HW.pop(hud.inv_slots[i])
					hud.burst_at(hud.inv_slots[i].get_global_rect().get_center())
			else:
				hud.game.store.swap_inventory(i, a)
				hud.game.changed.emit()
		"output":
			hud.game.output_to_slot(i)
		"socket":
			hud.game.unsocket(hud.game.selected_tower)
		"base":
			hud.game.craft_clear()
		"pending":
			hud.game.craft_remove_pending(str(d.idx.ability), int(d.idx.index))
		"graft":
			hud.game.craft_ungraft(str(d.idx.ability), int(d.idx.index))


func _inv_hint(i: int, d: Dictionary) -> String:
	var here = hud.game.inventory[i]
	match d.src:
		"inv":
			var a = hud.game.inventory[d.idx]
			if Towers.same_item(a, here):
				return T.t("drop_combine", {"g": int(a.grade) + 1, "n": hud.game.combine_fee(int(a.grade))}) if int(a.grade) < 5 else T.t("drop_max_grade")
			return T.t("drop_swap") if here != null else T.t("drop_move")
		"output":
			return T.t("drop_take")
		"socket":
			return T.t("drop_unsocket")
		"base":
			return T.t("drop_clear_table") if _can_drop_on_inv(d) else T.t("msg_inv_full")
		"pending", "graft":
			return T.t("take_back") if _can_drop_on_inv(d) else T.t("msg_inv_full")
	return ""


func _click_inv(i: int, dbl: bool) -> void:
	if hud.game.selected_body >= 0:
		hud.game.selected_body = -1
	if hud.game.inventory[i] == null:
		hud.sel_inv = -1
		hud.refresh(false)
		return
	if dbl:
		if hud.game.selected_tower != null:
			hud.game.socket(hud.game.selected_tower, i)
		elif hud.game.craft.base == null:
			hud.game.craft_set_base(i)
		hud.sel_inv = -1
		return
	if hud.sel_inv >= 0 and hud.sel_inv != i and hud.game.inventory[hud.sel_inv] != null:
		var a = hud.game.inventory[hud.sel_inv]
		var b = hud.game.inventory[i]
		if Towers.same_item(a, b):
			if hud.game.combine(i, hud.sel_inv):
				hud.burst_at(hud.inv_slots[i].get_global_rect().get_center())
			hud.sel_inv = -1
			return
	hud.sel_inv = i
	hud.struct_src = "inv"
	hud._struct_sig = ""
	hud.refresh(false)


func show_structure_of(which: String, ability := "") -> void:
	hud.struct_src = which
	hud._struct_sig = ""
	_struct_update(ability)


func _struct_rune():
	match hud.struct_src:
		"output":
			if hud.game.craft.output != null:
				return hud.game.craft.output
		"tower":
			if is_instance_valid(hud.game.selected_tower):
				return hud.game.selected_tower.rune
		"inv":
			if hud.sel_inv >= 0 and hud.game.inventory[hud.sel_inv] != null:
				return hud.game.inventory[hud.sel_inv]
	if hud.game.craft.output != null:
		return hud.game.craft.output
	if hud.game.craft.base != null:
		return hud.game.craft.base
	if hud.sel_inv >= 0 and hud.game.inventory[hud.sel_inv] != null:
		return hud.game.inventory[hud.sel_inv]
	return null


func _struct_update(ability := "") -> void:
	var n = _struct_rune()
	var is_base: bool = n != null and is_same(n, hud.game.craft.base)
	var sig = var_to_str([n, hud.game.craft.pending if is_base else null, hud.struct_src])
	if sig == hud._struct_sig and ability == "":
		return
	hud._struct_sig = sig
	hud.struct_node = n
	hud.details_btn.disabled = n == null
	if n == null:
		hud.struct_tree.set_item(null)
		hud.struct_name.text = ""
		hud.struct_pick = null
		hud.struct_cap.text = "[color=#8C877D]%s[/color]" % T.t("structure_empty")
		hud.struct_act.visible = false
		return
	var it = RV.build(hud.game, n, hud.game.craft.pending if is_base else {})
	var keep = hud.struct_pick
	hud.struct_tree.set_item(it)
	hud.struct_pick = it
	hud.struct_name.text = "%s G%d" % [hud.game.rl.rune_name(n.rune), int(n.grade)]
	hud.struct_name.add_theme_color_override("font_color", RV.grade_color(int(n.grade)).lerp(S.TRIM_LIGHT, 0.45))
	# keep the picked ability across rebuilds (same ability id), or take the requested one
	var want := ability
	if want == "" and keep != null and keep.kind == "ability" and keep.node.rune == n.rune:
		want = keep.ability
	if want != "":
		for ab in it.kids:
			if ab.ability == want:
				hud.struct_pick = ab
				hud.struct_tree.selected = ab
	_struct_caption(hud.struct_pick)


func _struct_caption(it) -> void:
	hud.struct_cap.text = RV.describe(hud.game, it) if it != null else ""
	hud.struct_cap.scroll_to_line(0)
	# actions on the table rune: take a pending donor back, or ungraft an existing donor (fee lost)
	hud.struct_act.visible = false
	if it == null or it.kind != "rune" or it.depth != 1 or hud.struct_node == null or not is_same(hud.struct_node, hud.game.craft.base):
		return
	hud.struct_act.set_meta("item", it)
	hud.struct_act.text = T.t("take_back") if it.pending else T.t("ungraft")
	hud.struct_act.visible = true


func _struct_action() -> void:
	var it = hud.struct_act.get_meta("item", null)
	if it == null or hud.game.craft.base == null:
		return
	# find the ability and the index of this donor on the table rune
	for ab in hud.game.spec.runes[hud.game.craft.base.rune].abilities:
		if it.pending:
			var pend: Array = hud.game.craft.pending.get(ab.id, [])
			for k in pend.size():
				if is_same(pend[k], it.node):
					hud.game.craft_remove_pending(ab.id, k)
					return
		else:
			var ex: Array = hud.game.craft.base.grafts.get(ab.id, [])
			for k in ex.size():
				if is_same(ex[k], it.node):
					hud.game.craft_ungraft(ab.id, k)
					return


func _open_struct_details() -> void:
	if hud.struct_node != null:
		hud.inspect(hud.struct_node)
