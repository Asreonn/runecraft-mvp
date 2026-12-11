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
const RU := preload("res://ui/rune_ui.gd")
const PANEL_X := 1424
const PANEL_W := 472
const PAD := 23

var hud
var rune_head
var inv_scroll: ScrollContainer
var inv_content: Control


func _init(h) -> void:
	hud = h


func _craft_page(content: Rect2) -> Control:
	var page: VBoxContainer = hud._page(content)
	page.name = "CraftPage"
	page.add_theme_constant_override("separation", 12)
	# Region 1 (Fixed): Crafting Wheel + CRAFT / CANCEL action row (never scrolled or pushed outside RightPanel)
	hud.table = CraftTable.new(hud.game, hud)
	hud.table.size_flags_vertical = Control.SIZE_EXPAND_FILL   # 30 Nov (UI_RULES §4): the altar takes the free height
	page.add_child(hud.table)
	# Structure API remains available to tools; the full inspector owns the expanded tree.
	var hidden := Control.new()
	hidden.name = "StructureAPI"
	hidden.visible = false
	page.add_child(hidden)
	hud.struct_tree = RuneTree.new(hud.game)
	hud.struct_tree.compact = true
	hud.struct_tree.picked.connect(func(it): hud.struct_pick = it; _struct_caption(it))
	hud.struct_tree.hovered.connect(func(it): _struct_caption(it if it != null else hud.struct_pick))
	hidden.add_child(hud.struct_tree)
	hud.struct_name = S.label("", 13)
	hidden.add_child(hud.struct_name)
	hud.details_btn = HW.btn(T.t("details"), "btn", Vector2.ZERO, "", _open_struct_details)
	hidden.add_child(hud.details_btn)
	hud.struct_cap = RichTextLabel.new()
	hud.struct_cap.bbcode_enabled = true
	hud.tips.bind_keywords(hud.struct_cap)
	hidden.add_child(hud.struct_cap)
	hud.struct_act = HW.btn("", "btn", Vector2.ZERO, "", _struct_action)
	hidden.add_child(hud.struct_act)

	# Region 2 (Constrained Inventory): Runes (8x3) -> Towers (8x2) -> Artifacts (8x2).
	# Fits 100% unclipped at 1920x1080 & 2560x1440 with generous bottom air; scrolls cleanly with a subtle
	# scrollbar affordance on shorter screens so every slot stays reachable and interactive.
	inv_scroll = ScrollContainer.new()
	inv_scroll.name = "CraftInventoryScroll"
	inv_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_scroll.size_flags_vertical = Control.SIZE_SHRINK_END   # the inventory sits on the bottom edge, exactly its height
	inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inv_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var sb_theme := Theme.new()
	sb_theme.set_stylebox("scroll", "VScrollBar", RU.flat_box(Color("#181A26", 0.55), Color(0, 0, 0, 0), 3, Vector4(2, 2, 2, 2), 0))
	sb_theme.set_stylebox("grabber", "VScrollBar", RU.flat_box(Color("#5E6680", 0.85), Color("#141520", 0.6), 3, Vector4(2, 2, 2, 2), 1))
	sb_theme.set_stylebox("grabber_highlight", "VScrollBar", RU.flat_box(RU.GOLD, Color("#141520", 0.6), 3, Vector4(2, 2, 2, 2), 1))
	sb_theme.set_stylebox("grabber_pressed", "VScrollBar", RU.flat_box(RU.GOLD_HI, Color("#141520", 0.6), 3, Vector4(2, 2, 2, 2), 1))
	inv_scroll.theme = sb_theme
	page.add_child(inv_scroll)

	var inv_pad := MarginContainer.new()
	inv_content = inv_pad
	inv_pad.name = "CraftInventoryPad"
	inv_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_pad.add_theme_constant_override("margin_left", 3)
	inv_pad.add_theme_constant_override("margin_right", 3)
	inv_pad.add_theme_constant_override("margin_top", 2)
	inv_pad.add_theme_constant_override("margin_bottom", 2)
	inv_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_scroll.add_child(inv_pad)
	# the scroll is exactly as tall as its content (no scrolling, no empty strip under the artifacts)
	inv_pad.minimum_size_changed.connect(func(): inv_scroll.custom_minimum_size.y = inv_pad.get_combined_minimum_size().y)

	var inv_stack := VBoxContainer.new()
	inv_stack.name = "CraftInventoryStack"
	inv_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_stack.add_theme_constant_override("separation", 12)
	inv_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_pad.add_child(inv_stack)

	var runes_sec := VBoxContainer.new()
	runes_sec.name = "RunesSection"
	runes_sec.add_theme_constant_override("separation", 6)
	rune_head = RU.section_head(T.t("runes"), "0 / 24", "prism", 14)
	runes_sec.add_child(rune_head)
	hud.inv_title = HW.title(T.t("runes"), 15)
	hud.inv_title.visible = false
	hidden.add_child(hud.inv_title)
	hud.inv_count = S.label("", 12, S.TEXT_DIM)
	hud.inv_count.visible = false
	hidden.add_child(hud.inv_count)
	hud.inv_bar = Bar.new("wave", Vector2(1, 1))
	hud.inv_bar.visible = false
	hidden.add_child(hud.inv_bar)
	hud.inv_grid = preload("res://ui/even_grid.gd").new()
	hud.inv_grid.name = "Runes8x3"
	hud.inv_grid.columns = 8
	hud.inv_grid.gap = 6.0
	hud.inv_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in hud.game.INV_SIZE:
		var slot := Slot.new(hud.game, "inv", i, Vector2(48, 48))
		slot.can_drop = func(d): return hud.game.inv_open(i) and _can_drop_on_inv(d)
		slot.on_drop = func(d): _drop_on_inv(i, d)
		slot.on_click = func(dbl): _click_inv(i, dbl)
		slot.drop_hint = func(d): return _inv_hint(i, d)
		slot.tooltip_fn = func(): return _inv_tip(i)
		hud.inv_slots.append(slot)
		hud.inv_grid.add_child(slot)
	runes_sec.add_child(hud.inv_grid)
	inv_stack.add_child(runes_sec)
	preload("res://ui/hud_armory.gd").build(hud, inv_stack)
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


func _inv_tip(i: int) -> String:
	var here = hud.game.inventory[i]
	if here == null:
		return ""
	var out: String = hud.tips.tip_for(here)
	if hud.sel_inv >= 0 and hud.sel_inv != i and hud.sel_inv < hud.game.inventory.size():
		var sel = hud.game.inventory[hud.sel_inv]
		if Towers.same_item(sel, here) and int(here.grade) < 5:
			var fee: int = hud.game.combine_fee(int(here.grade))
			var col := "#FF9EA8" if hud.game.mana < float(fee) else "#9FD6FF"
			out += "\n[b][color=%s]%s[/color][/b]" % [col, T.t("drop_combine", {"g": int(here.grade) + 1, "n": fee})]
	return out


func _inv_hint(i: int, d: Dictionary) -> Variant:
	var here = hud.game.inventory[i]
	match d.src:
		"inv":
			var a = hud.game.inventory[d.idx]
			if Towers.same_item(a, here):
				if int(a.grade) >= 5:
					return {"text": T.t("drop_max_grade"), "ok": false}
				var fee: int = hud.game.combine_fee(int(a.grade))
				var raw: String = T.t("drop_combine", {"g": int(a.grade) + 1, "n": fee})
				var clean := raw.get_slice("(", 0).strip_edges()
				return {"text": clean, "cost": fee, "currency": "mana", "ok": hud.game.mana >= float(fee)}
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
	if not hud.game.guide_gate("inventory"): return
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
