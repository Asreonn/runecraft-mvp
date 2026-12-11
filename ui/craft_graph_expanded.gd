extends Control
## Expanded Ritual Graph View for Complex / Deep Multi-Branch Crafting Recipes.
## Uses the EXACT SAME CraftGraphLayout engine, ritual track, octagonal stone collars, family-colored spokes,
## real 3D voxel rune icons, white grade beads, and GraftRing donor picker as the compact CraftTable —
## simply given the spacious canvas beside the right-side Rune Inventory so 5-branch depth-4+ recipes
## remain 100% readable, interactive, zoomable, pannable, and collision-free!
##
## Preserves crafting actions (CRAFT / CANCEL), inventory drag-and-drop & click-to-graft, node selection,
## ancestry path highlighting, branch removal, tooltips, and selection continuity when returning to Compact view.

const Motion := preload("res://ui/ui_motion.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const HW := preload("res://ui/hud_widgets.gd")
const Slot := preload("res://ui/arena_slot_v8.gd")
const Icon := preload("res://ui/rune_icon.gd")
const GraphDraw := preload("res://ui/craft_graph_draw.gd")
const Layout := preload("res://ui/craft_graph_layout.gd")
const GraftRing := preload("res://ui/graft_ring.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
const T := preload("res://ui/i18n.gd")

var game
var hud
var frame_panel: Panel
var graph_canvas: Control
var _title_lbl: Label
var _summary_pill: PanelContainer
var _summary_lbl: Label
var _compact_btn: Button
var _close_btn: Button
var _zoom_lbl: Label
var _sel_title: Label
var _sel_sub: Label
var _remove_btn: Button
var _inspect_btn: Button
var _craft_btn: Button
var _cancel_btn: Button
var _picker
var _base_slot
var _tip_anchor: Control
var _ab_slots: Array = []          # [{slot, ability, ability_id, locked, collar_r, world_center, size}]
var _label_rects: Array[Rect2] = []

var graph_tree: Dictionary = {}
var graph_layout: Dictionary = {}
var zoom := 1.0
var pan := Vector2.ZERO
var selected_uid := ""             # "host" | "ab:<aid>" | donor uid
var hovered_uid := ""
var _dragging := false
var _drag_moved := false
var _drag_start := Vector2.ZERO
var _pan_start := Vector2.ZERO
var _spin := 0.0
var _sig := ""
var _pulses: Array = []              # [{world: Vector2, t: float, col: Color, base_r: float}]


class ExpandedCanvas extends Control:
	var owner_view

	func _init(v) -> void:
		owner_view = v
		clip_contents = true
		set_meta("audit_allow_clip", true)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		owner_view._draw_canvas(self)

	func _gui_input(ev: InputEvent) -> void:
		owner_view._on_canvas_input(ev)


func setup(g, h) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = g
	hud = h
	name = "CraftGraphExpanded"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	# Framed stone panel occupying the generous play-area canvas LEFT of RightPanel (keeps Rune Inventory live!)
	frame_panel = Panel.new()
	frame_panel.name = "CraftExpandedPanel"
	frame_panel.set_meta("audit_rim", RU.PANEL_RIM.hud)
	frame_panel.add_theme_stylebox_override("panel", preload("res://ui/hudv3_parts.gd").body_like(V8.box("hud8_craft_panel")))
	frame_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(frame_panel)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 22)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 34)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_panel.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(vbox)

	# Header bar: title + depth/branch summary + Compact + Close
	var head := HBoxContainer.new()
	head.name = "ExpandedHeader"
	head.custom_minimum_size.y = 40
	head.add_theme_constant_override("separation", 12)
	vbox.add_child(head)

	head.add_child(RU.sigil_icon("prism", 20.0, RU.RUNE, RU.GROOVE, 2.6))
	_title_lbl = S.label(RU.upper_tr(T.t("craft_expand_title")), 18, RU.INK, "head")
	_title_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_title_lbl)

	_summary_pill = PanelContainer.new()
	_summary_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_summary_pill.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#3A4058"), 6, Vector4(10, 3, 10, 3), 1))
	_summary_lbl = S.label("", 12, RU.RUNE, "bold")
	_summary_pill.add_child(_summary_lbl)
	head.add_child(_summary_pill)

	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hsp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(hsp)

	_compact_btn = HW.btn(RU.upper_tr(T.t("craft_compact_btn")), "btn", Vector2(144, 38), "", close)
	_compact_btn.name = "CraftCompactBtn"
	_compact_btn.visible = false                       # K-Kapat (H25): single top-right X closes the expanded view
	head.add_child(_compact_btn)

	_close_btn = preload("res://ui/hudv3_parts.gd").close_button(close, T.t("close_hint"))
	_close_btn.name = "CraftExpandedCloseBtn"
	_close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_close_btn)

	# Center zoomable/pannable ritual canvas
	graph_canvas = ExpandedCanvas.new(self)
	graph_canvas.name = "ExpandedRitualCanvas"
	graph_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(graph_canvas)

	_base_slot = Slot.new(game, "base", -1, Vector2(88, 88))
	_base_slot.arena_kind = "host"
	_base_slot.hint = "+"
	_base_slot.can_drop = func(d): return d.src == "inv" and not d.node.has("tower")
	_base_slot.on_drop = func(d): game.craft_set_base(d.idx); refresh(true)
	_base_slot.on_click = func(_dbl):
		if hud.sel_inv >= 0:
			game.craft_set_base(hud.sel_inv); hud.sel_inv = -1; refresh(true)
		select_node("host")
	_base_slot.tooltip_fn = func(): return hud.table._base_tip() if hud != null and hud.table != null else (hud.tip_for(game.craft.base) if game.craft.base != null else T.t("tip_base_empty"))
	graph_canvas.add_child(_base_slot)

	_picker = preload("res://ui/graft_ring.gd").new(game, hud.table)
	graph_canvas.add_child(_picker)

	_tip_anchor = Control.new()
	_tip_anchor.name = "ExpandedTipAnchor"
	_tip_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_anchor.size = Vector2(36, 36)
	graph_canvas.add_child(_tip_anchor)

	# Zoom controls overlay inside bottom-right of canvas
	var zbox := VBoxContainer.new()
	zbox.name = "ExpandedZoomControls"
	zbox.anchor_left = 1.0; zbox.anchor_right = 1.0; zbox.anchor_top = 1.0; zbox.anchor_bottom = 1.0
	zbox.offset_left = -64; zbox.offset_right = -10
	zbox.offset_top = -176; zbox.offset_bottom = -10
	zbox.add_theme_constant_override("separation", 6)
	graph_canvas.add_child(zbox)
	for spec in [["plus", 1.25], ["minus", 0.8], ["fit", 0.0]]:
		var zb := RU.glyph_button(str(spec[0]), "stone", Vector2(40, 36), func():
			if float(spec[1]) == 0.0:
				fit_view()
			else:
				set_zoom(zoom * float(spec[1]), graph_canvas.size * 0.5))
		zb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		zbox.add_child(zb)
	var pct_p := PanelContainer.new()
	pct_p.custom_minimum_size = Vector2(52, 24)
	pct_p.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#141520"), 5, Vector4(4, 2, 4, 2), 1))
	_zoom_lbl = S.label("%100", 11, RU.INK, "bold")
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct_p.add_child(_zoom_lbl)
	zbox.add_child(pct_p)

	# Dedicated Footer Bar: Left = Selected Node Inspector Strip | Right = Synced CRAFT / CANCEL actions
	var foot := HBoxContainer.new()
	foot.name = "ExpandedFooter"
	foot.custom_minimum_size.y = 48
	foot.add_theme_constant_override("separation", 12)
	vbox.add_child(foot)

	var sel_card := PanelContainer.new()
	sel_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sel_card.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#34394F"), 8, Vector4(12, 6, 12, 6), 1))
	var sel_h := HBoxContainer.new()
	sel_h.add_theme_constant_override("separation", 10)
	sel_card.add_child(sel_h)
	var sel_txt := VBoxContainer.new()
	sel_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sel_txt.alignment = BoxContainer.ALIGNMENT_CENTER
	sel_txt.add_theme_constant_override("separation", 1)
	_sel_title = S.label("", 14, RU.INK, "head")
	_sel_title.clip_text = true
	_sel_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sel_txt.add_child(_sel_title)
	_sel_sub = S.label("", 12, RU.TEXT_DIM, "medium")
	_sel_sub.clip_text = true
	_sel_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sel_txt.add_child(_sel_sub)
	sel_h.add_child(sel_txt)

	_remove_btn = HW.btn(RU.upper_tr(T.t("craft_remove_branch")), "btn_bad", Vector2(138, 34), "", _on_remove_selected)
	_remove_btn.name = "ExpandedRemoveBranchBtn"
	_remove_btn.add_theme_font_size_override("font_size", 12)
	_remove_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_remove_btn.visible = false
	sel_h.add_child(_remove_btn)

	_inspect_btn = HW.btn(RU.upper_tr(T.t("craft_inspect_node")), "btn", Vector2(104, 34), "", _on_inspect_selected)
	_inspect_btn.name = "ExpandedInspectBtn"
	_inspect_btn.add_theme_font_size_override("font_size", 12)
	_inspect_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sel_h.add_child(_inspect_btn)
	foot.add_child(sel_card)

	_craft_btn = RU.action_cost_button(T.t("craft"), "0", "rune/resource__icon__mana", "gold", Vector2(210, 40), func():
		if hud.table != null:
			hud.table._craft()
			refresh(true))
	_craft_btn.name = "ExpandedCraftBtn"
	_craft_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_craft_btn)

	_cancel_btn = HW.btn(T.t("cancel"), "btn", Vector2(132, 40), "", func():
		if _picker != null and _picker.visible:
			_picker.cancel()
		else:
			game.craft_clear()
			refresh(true))
	_cancel_btn.name = "ExpandedCancelBtn"
	_cancel_btn.add_theme_font_override("font", S.font("head"))
	_cancel_btn.add_theme_font_size_override("font_size", 14)
	_cancel_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_cancel_btn)

	if has_meta(&"ui_frame_usec"):
		remove_meta(&"ui_frame_usec")
	set_process(false)
	_layout()


func open(focus_uid := "") -> void:
	if game == null or game.craft.base == null:
		return
	Motion.restore(self)
	var was_open := visible
	visible = true
	set_process(true)
	_layout()
	if focus_uid != "":
		selected_uid = focus_uid
	elif selected_uid == "":
		selected_uid = "host"
	refresh(true)
	fit_view()
	if not was_open: Motion.open(frame_panel)


func show_node_tip(nd: Dictionary) -> void:
	if nd.is_empty() or nd.get("node") == null or hud == null or _tip_anchor == null:
		return
	var sc := _to_screen(nd.center)
	var nr := maxf(18.0, float(nd.r) * zoom)
	_tip_anchor.position = (sc - Vector2(nr, nr)).round()
	_tip_anchor.size = Vector2(nr * 2.0, nr * 2.0).round()
	hud.show_tip(hud.table._sat_tip(nd), _tip_anchor)


func hide_node_tip() -> void:
	if hud != null and _tip_anchor != null:
		hud.hide_tip(_tip_anchor)


func close() -> void:
	if not visible:
		return
	if _picker != null and _picker.visible:
		_picker.cancel()
	Motion.close(self)
	if has_meta(&"ui_frame_usec"):
		remove_meta(&"ui_frame_usec")
	set_process(false)
	hovered_uid = ""
	hide_node_tip()
	if hud != null:
		hud.hide_tip(self)


func _reduced_motion() -> bool:
	return RU.reduced_motion or (game != null and bool(game.settings.get("reduced_motion", false)))


func _spawn_pulse(world_pt: Vector2, col: Color, base_r := 26.0) -> void:
	if _reduced_motion():
		return
	_pulses.append({"world": world_pt, "t": 0.0, "col": col, "base_r": base_r})


func _layout() -> void:
	if hud == null or frame_panel == null:
		return
	var vp: Vector2 = hud.ui_rect().size
	var right_x := (vp.x - float(hud.PANEL_W) - 24.0 - 16.0) if (not hud.panel_collapsed and hud.right_panel != null and hud.right_panel.visible) else (vp.x - 24.0)
	var x0 := RU.EDGE
	var y0 := RU.PANEL_TOP
	var fw := maxf(520.0, right_x - x0)
	var fh := maxf(400.0, vp.y - y0 - 24.0)
	frame_panel.position = Vector2(x0, y0)
	frame_panel.size = Vector2(fw, fh)
	if visible:
		_sync_slot_transforms()
		graph_canvas.queue_redraw()


func refresh(force := false) -> void:
	if not visible or game == null:
		return
	if game.craft.base == null:
		close()
		return
	var sig := var_to_str([game.craft.base, game.craft.get("root_replacement"), game.craft.pending, game.mana, game.inv_free_slots(), selected_uid])
	if not force and sig == _sig:
		return
	_sig = sig

	for a in _ab_slots:
		if is_instance_valid(a.slot):
			a.slot.queue_free()
	_ab_slots.clear()

	var b = hud.table._graph_base() if hud != null and hud.table != null else game.craft.base
	_base_slot.set_node(b)
	graph_tree = Layout.extract_tree(game, b, game.craft.pending)
	var csize := graph_canvas.size if graph_canvas.size.x > 100.0 else Vector2(1280.0, 760.0)
	graph_layout = Layout.compute_layout(graph_tree, csize, true)

	_title_lbl.text = "%s · %s" % [RU.upper_tr(T.t("craft_expand_title")), RU.upper_tr(game.rl.node_label(game.store.merged()))]
	_summary_lbl.text = T.t("craft_depth_summary", {"b": int(graph_tree.active_branches), "d": int(graph_tree.max_depth)})

	for i in graph_layout.root_slots.size():
		var rs: Dictionary = graph_layout.root_slots[i]
		var a: Dictionary = rs.ability
		var locked: bool = bool(rs.locked)
		var sz := float(rs.size)
		var s = Slot.new(game, "graft_add", i, Vector2(sz, sz))
		s.arena_kind = "ability"
		s.glyph = V8.tex("icon_ab_" + str(a.id))
		s.glyph_tint = _rune_col(b)
		var existing: Array = b.grafts.get(a.id, [])
		var pend: Array = game.craft.pending.get(a.id, [])
		if not pend.is_empty():
			s.kind = "pending"
			s.index = {"ability": a.id, "index": pend.size() - 1}
		elif game.craft.get("root_replacement") == null and not game.craft.base.grafts.get(a.id, []).is_empty():
			s.kind = "graft"
			s.index = {"ability": a.id, "index": game.craft.base.grafts[a.id].size() - 1}
		s.locked = locked
		s.stack_existing = existing.size()
		s.stack_pending = pend.size()
		var disp_node = pend.back() if not pend.is_empty() else (existing.back() if not existing.is_empty() else null)
		var my_uid := str(rs.primary.uid) if rs.primary != null else ("ab:" + str(a.id))
		s.set_node(disp_node, selected_uid == my_uid or selected_uid == "ab:" + str(a.id))
		if s.node != null and s.node.has("pick"):
			s.picked_glyph = V8.tex("icon_ab_" + str(s.node.pick))
			s.picked_tint = _rune_col(s.node)
		s.hint = "" if locked else "+"
		s.can_drop = func(d): return not locked and d.src == "inv" and _can_open_picker(b, a.id, d.node)
		s.on_drop = func(d):
			if _picker != null:
				_picker.centre = _to_screen(rs.center)
				_picker.open_for(a.id, d.idx, _to_screen(rs.center))
		s.on_click = func(_dbl):
			if locked:
				return
			if hud.sel_inv >= 0 and _can_open_picker(b, a.id, game.inventory[hud.sel_inv]):
				_picker.centre = _to_screen(rs.center)
				_picker.open_for(a.id, hud.sel_inv, _to_screen(rs.center))
				hud.sel_inv = -1
				return
			select_node(my_uid)
			if hud.table != null:
				hud.table.selected_ability = str(a.id)
		s.tooltip_fn = func(): return hud.table._slot_tip(a, locked) if hud.table != null else ""
		graph_canvas.add_child(s)
		_ab_slots.append({
			"slot": s,
			"ability": a,
			"ability_id": str(a.id),
			"uid": my_uid,
			"locked": locked,
			"collar_r": float(rs.collar_r),
			"world_center": rs.center,
			"size": sz,
			"rs": rs,
		})

	graph_canvas.move_child(_picker, graph_canvas.get_child_count() - 1)
	_sync_slot_transforms()
	_sync_footer()
	graph_canvas.queue_redraw()


func fit_view() -> void:
	if graph_canvas == null or graph_layout.is_empty():
		return
	var csize := graph_canvas.size
	if csize.x < 100.0 or csize.y < 100.0:
		csize = Vector2(1280.0, 760.0)
	var cr: Rect2 = graph_layout.content_rect
	var avail_w := maxf(240.0, csize.x - 100.0)
	var avail_h := maxf(200.0, csize.y - 44.0)
	zoom = clampf(minf(avail_w / maxf(cr.size.x, 1.0), avail_h / maxf(cr.size.y, 1.0)), 0.55, 1.15)
	pan = csize * 0.5 - cr.get_center() * zoom
	_sync_zoom_label()
	_sync_slot_transforms()
	graph_canvas.queue_redraw()


func set_zoom(target_z: float, pivot: Vector2) -> void:
	var old_z := zoom
	var new_z := clampf(target_z, 0.50, 2.20)
	if is_equal_approx(old_z, new_z):
		return
	var world_pt := (pivot - pan) / old_z
	zoom = new_z
	pan = pivot - world_pt * new_z
	_sync_zoom_label()
	_sync_slot_transforms()
	graph_canvas.queue_redraw()


func _sync_zoom_label() -> void:
	if _zoom_lbl != null:
		_zoom_lbl.text = "%%%d" % roundi(zoom * 100.0)


func _to_screen(wp: Vector2) -> Vector2:
	return pan + wp * zoom


func _sync_slot_transforms() -> void:
	if graph_layout.is_empty():
		return
	var hd := float(graph_layout.host_d) * zoom
	if _base_slot != null:
		var hc := _to_screen(graph_layout.center)
		_base_slot.size = Vector2(hd, hd).round()
		_base_slot.position = (hc - _base_slot.size * 0.5).round()
	for a in _ab_slots:
		var sz := float(a.size) * zoom
		var sc := _to_screen(a.world_center)
		a.slot.size = Vector2(sz, sz).round()
		a.slot.position = (sc - a.slot.size * 0.5).round()
	if _picker != null:
		_picker.position = Vector2.ZERO
		_picker.size = graph_canvas.size


func select_node(uid: String) -> void:
	selected_uid = uid
	for a in _ab_slots:
		a.slot.selected = (str(a.uid) == uid or ("ab:" + str(a.ability_id)) == uid)
		a.slot.queue_redraw()
	_sync_footer()
	graph_canvas.queue_redraw()


func _find_node_info(uid: String) -> Dictionary:
	if uid == "host" or uid == "":
		return {"kind": "host", "node": game.craft.base, "label": game.rl.node_label(game.craft.base) if game.craft.base != null else "", "trail": []}
	for a in _ab_slots:
		if str(a.uid) == uid or ("ab:" + str(a.ability_id)) == uid:
			var rs: Dictionary = a.rs
			var d = rs.primary
			return {
				"kind": "root_ability",
				"ability_id": str(a.ability_id),
				"node": d.node if d != null else null,
				"donor": d,
				"label": game.rl.ability_name(str(game.craft.base.rune), str(a.ability_id)) + (" ← " + game.rl.node_label(d.node) if d != null else ""),
				"trail": d.trail if d != null else [game.rl.node_label(game.craft.base), game.rl.ability_name(str(game.craft.base.rune), str(a.ability_id))],
				"pick": str(d.pick) if d != null else "",
				"status": str(d.status) if d != null else "empty",
				"removable": d != null and (str(d.status) == "pending" or game.craft.base.grafts.get(str(a.ability_id), []).size() > 0),
			}
	for nd in graph_layout.get("nodes", []):
		if str(nd.uid) == uid:
			return {
				"kind": "nested",
				"ability_id": str(nd.root_ability),
				"node": nd.node,
				"donor": nd.donor,
				"label": game.rl.node_label(nd.node) if nd.node != null else "",
				"trail": nd.donor.trail if nd.donor is Dictionary else [],
				"pick": str(nd.pick),
				"status": str(nd.status),
				"depth": int(nd.depth),
				"removable": false,
			}
	return {}


func _can_open_picker(base: Dictionary, ability: String, donor: Variant) -> bool:
	return donor is Dictionary and (GraftRing.offers_root_transfer(game.rl.spec, base, donor, ability)
		or game.graft_check(ability, donor)[0])


func _sync_footer() -> void:
	var b = game.craft.base
	var has_root: bool = game.craft.get("root_replacement") != null
	var has_input: bool = has_root or not game.craft.pending.is_empty()
	var needed_slots: int = 1 + (int(game.store.replaced_base_items().size()) if b != null and has_root else 0)
	var fits: bool = game.store.free_slots() >= needed_slots
	var fee: int = game.craft_fee()
	var disabled_now: bool = b == null or not has_input or game.craft.output != null or not fits or game.mana < fee
	RU.update_cost_button(_craft_btn, T.t("craft"), RU.fmt_int(fee), fee > 0, disabled_now, fee > 0 and game.mana < fee)
	_cancel_btn.disabled = not game.store.can_clear_table()

	var info := _find_node_info(selected_uid)
	if info.is_empty():
		_sel_title.text = game.rl.node_label(b) if b != null else ""
		_sel_sub.text = game.rl.rune_summary(game.store.merged()) if b != null else ""
		_remove_btn.visible = false
		return
	_sel_title.text = str(info.get("label", ""))
	var sub_parts: Array[String] = []
	var tr: Array = info.get("trail", [])
	if tr.size() > 1:
		sub_parts.append(" › ".join(tr))
	var pk := str(info.get("pick", ""))
	if pk != "" and info.get("node") is Dictionary and info.node.has("rune"):
		sub_parts.append(T.t("craft_selected_pick", {"ability": game.rl.ability_name(str(info.node.rune), pk)}))
	elif info.get("kind") == "host" and b != null:
		sub_parts.append(game.rl.rune_summary(game.store.merged()))
	_sel_sub.text = "  ·  ".join(sub_parts)
	_remove_btn.visible = bool(info.get("removable", false))


func _on_remove_selected() -> void:
	var info := _find_node_info(selected_uid)
	var aid := str(info.get("ability_id", ""))
	if aid == "":
		return
	var pulse_pt: Vector2 = graph_layout.get("center", Vector2.ZERO)
	for a in _ab_slots:
		if str(a.ability_id) == aid:
			pulse_pt = a.world_center
			break
	var pend: Array = game.craft.pending.get(aid, [])
	if not pend.is_empty():
		game.craft_remove_pending(aid, pend.size() - 1)
		_spawn_pulse(pulse_pt, RU.RUNE, 28.0)
	else:
		var ex: Array = game.craft.base.grafts.get(aid, []) if game.craft.base != null else []
		if not ex.is_empty():
			game.craft_ungraft(aid, ex.size() - 1)
			_spawn_pulse(pulse_pt, RU.GOLD, 28.0)
	refresh(true)


func _on_inspect_selected() -> void:
	var info := _find_node_info(selected_uid)
	var n = info.get("node", game.craft.base)
	if n != null and hud != null:
		hud.inspect(n)


func _hit_nested(sp: Vector2) -> Dictionary:
	for nd in graph_layout.get("nodes", []):
		var sc := _to_screen(nd.center)
		var r := float(nd.r) * zoom + 4.0
		if sp.distance_to(sc) <= r:
			return nd
	return {}


func _on_canvas_input(ev: InputEvent) -> void:
	if _picker != null and _picker.visible:
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			set_zoom(zoom * 1.15, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			set_zoom(zoom / 1.15, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_MIDDLE:
			if ev.pressed:
				_dragging = true
				_drag_moved = false
				_drag_start = ev.position
				_pan_start = pan
			else:
				if _dragging and not _drag_moved and ev.button_index == MOUSE_BUTTON_LEFT:
					var hit := _hit_nested(ev.position)
					if not hit.is_empty() and hit.node != null:
						select_node(str(hit.uid))
				_dragging = false
	elif ev is InputEventMouseMotion:
		if _dragging:
			var d: Vector2 = ev.position - _drag_start
			if d.length() > 4.0:
				_drag_moved = true
			pan = _pan_start + d
			_sync_slot_transforms()
			graph_canvas.queue_redraw()
		else:
			var hit := _hit_nested(ev.position)
			var huid := str(hit.uid) if not hit.is_empty() else ""
			if huid != hovered_uid:
				hovered_uid = huid
				if not hit.is_empty() and hit.node != null and hud != null:
					show_node_tip(hit)
					graph_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				else:
					hide_node_tip()
					graph_canvas.mouse_default_cursor_shape = Control.CURSOR_DRAG
				graph_canvas.queue_redraw()


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	if not visible:
		return
	var dirty := false
	if not _reduced_motion():
		_spin += dt * 0.16
		dirty = true
	if not _pulses.is_empty():
		var next_p: Array = []
		for p in _pulses:
			p.t = float(p.t) + dt / 0.42
			if float(p.t) < 1.0:
				next_p.append(p)
		_pulses = next_p
		dirty = true
	if dirty:
		graph_canvas.queue_redraw()


func _rune_col(node) -> Color:
	return S.TRIM_LIGHT if node == null else S.FAMILY_TINT.get(str(node.rune), Color(game.rune_colors(node.rune).glow))


func _rune_col_by_name(rname: String) -> Color:
	if rname == "":
		return Color("#4A4655")
	return S.FAMILY_TINT.get(rname, Color(game.rune_colors(rname).glow))


func _is_on_active_chain(uid: String) -> bool:
	var target := hovered_uid if hovered_uid != "" else selected_uid
	if target == "" or target == "host":
		return false
	return target == uid or target.begins_with(uid + "/")


func _draw_canvas(ci: CanvasItem) -> void:
	var rect := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(rect, RU.WELL)
	# Close animates after the craft table may already have returned/cleared its base.
	if graph_layout.is_empty() or game == null or game.craft.base == null:
		return

	var c := _to_screen(graph_layout.center)
	var r := float(graph_layout.slot_r) * zoom
	var xa := float(graph_layout.get("x_aspect", 1.0))

	# Subtle warm atmospheric center glow (matching Specialization Web & Grace Tree soft radial language!)
	RU.draw_soft_glow(ci, c, Vector2(r * xa * 2.1, r * 2.1), _rune_col(game.craft.base), 0.08)

	# 1. Carved ritual track (same exact style as compact CraftTable)
	var epts := PackedVector2Array()
	for i in 73:
		var a := TAU * float(i) / 72.0
		epts.append(c + Vector2(cos(a) * r * xa, sin(a) * r))
	ci.draw_polyline(epts, Color("#141520"), 20.0 * zoom, true)
	ci.draw_polyline(epts, Color("#1B1D2A"), 16.0 * zoom, true)

	# Vector rune staves around ritual track
	for i in 16:
		var ang := _spin + TAU * float(i) / 16.0
		var gp := c + Vector2(cos(ang) * r * xa, sin(ang) * r)
		var sname: String = RU.FRIEZE_NAMES[i % RU.FRIEZE_NAMES.size()]
		RU.draw_sigil(ci, sname, gp - Vector2(5.5, 5.5) * zoom, 11.0 * zoom, Color("#7FE3F0", 0.72), Color("#141520", 0.7), 2.5)

	# Inner groove ring + 8 diamonds
	var ir := minf(62.0 * zoom, r * 0.50)
	ci.draw_arc(c, ir, 0.0, TAU, 48, Color("#141520"), 5.0 * zoom, true)
	ci.draw_arc(c, ir, 0.0, TAU, 48, Color("#4A4655"), 2.2 * zoom, true)

	if _picker != null and _picker.visible:
		return

	# 2. Outer concentric depth arcs per active branch
	for arc in graph_layout.get("arcs", []):
		var col := _rune_col_by_name(str(arc.get("rune", "")))
		if bool(arc.get("concentric", false)):
			var arad := float(arc.radius) * zoom
			var axa := float(arc.get("x_aspect", 1.0))
			var steps := maxi(16, int(ceil(absf(float(arc.a1) - float(arc.a0)) * 22.0)))
			var apts := PackedVector2Array()
			for s in steps + 1:
				var a := lerpf(float(arc.a0), float(arc.a1), float(s) / float(steps))
				apts.append(c + Vector2(cos(a) * arad * axa, sin(a) * arad))
			ci.draw_polyline(apts, Color("#141520"), 7.0 * zoom, true)
			ci.draw_polyline(apts, Color("#1B1D2A"), 4.2 * zoom, true)
			ci.draw_polyline(apts, Color(col, 0.48), 1.8 * zoom, true)

	# 3. Host -> Root Ability spokes
	var hd := float(graph_layout.host_d) * zoom
	for a in _ab_slots:
		var pt := _to_screen(a.world_center)
		var dir := (pt - c).normalized()
		var p0 := c + dir * (hd * 0.5)
		var p1 := pt - dir * (float(a.collar_r) * zoom)
		if p0.distance_to(p1) > 2.0:
			var lit := _is_on_active_chain(str(a.uid))
			var col := RU.GOLD if lit else (Color("#4A4655") if a.locked else (_rune_col(a.slot.node) if a.slot.node != null else Color("#7FE3F0")))
			ci.draw_line(p0, p1, Color("#141520"), 7.5 * zoom, true)
			ci.draw_line(p0, p1, col, (3.2 if lit else 2.4) * zoom, true)

	# 4. Curved Bezier edges for ALL depths 2, 3, 4+
	for edge in graph_layout.get("edges", []):
		var p0 := _to_screen(edge.from)
		var ctrl := _to_screen(edge.ctrl)
		var p1 := _to_screen(edge.to)
		var lit := _is_on_active_chain(str(edge.child_uid))
		var col := RU.GOLD if lit else _rune_col_by_name(str(edge.rune))
		var w_in := (3.0 if lit else 2.0) * zoom
		GraphDraw.draw_curve(ci, p0, ctrl, p1, Color("#141520"), w_in + 3.4 * zoom, col, w_in, 12)

	# 5. Root ability stone collars (parallel 0.184 octagon centered cleanly on each slot)
	for a in _ab_slots:
		var slot_ctrl: Control = a.slot as Control
		var pt: Vector2 = (slot_ctrl.position + slot_ctrl.size * 0.5) if is_instance_valid(slot_ctrl) else _to_screen(a.world_center)
		var cr: float = float(a.collar_r) * zoom
		var slot_half: float = slot_ctrl.size.x * 0.5 if is_instance_valid(slot_ctrl) else (float(a.size) * zoom * 0.5)
		var sel := _is_on_active_chain(str(a.uid))
		var has_rune: bool = not a.locked and is_instance_valid(a.slot) and a.slot.node != null and a.slot.node.has("rune")
		var rg := clampi(int(a.slot.node.get("grade", 1)), 1, 5) if has_rune else 1
		if has_rune and rg >= 2:
			RU.draw_soft_glow(ci, pt, Vector2.ONE * (cr * 1.18), Icon.grade_glow_color(rg), 0.10 + 0.05 * float(rg - 1))
		var out_r := Rect2(pt - Vector2(cr + 2.0, cr + 2.0), Vector2((cr + 2.0) * 2.0, (cr + 2.0) * 2.0))
		var col_r := Rect2(pt - Vector2(cr, cr), Vector2(cr * 2.0, cr * 2.0))
		RU.draw_oct_poly(ci, out_r, out_r.size.x * Icon.OUTER_CHAMFER, Color("#141520"))
		RU.draw_oct_poly(ci, col_r, col_r.size.x * Icon.OUTER_CHAMFER, RU.FIELD_ALT if a.locked else RU.FIELD_LIT)
		if not a.locked:
			var trim_r := col_r.grow(-2.2)
			var trim_col := Color("#464C64", 0.50) if (not has_rune or rg == 1) else Color(Icon.grade_bevel_color(rg), 0.38 + 0.11 * float(rg - 2))
			RU.draw_oct_poly(ci, trim_r, trim_r.size.x * Icon.OUTER_CHAMFER, Color(0, 0, 0, 0), trim_col, 1.5)
			if has_rune:
				var fam_col := _rune_col(a.slot.node)
				var diag_d: float = (1.0 - Icon.OUTER_CHAMFER) * ((slot_half + cr) * 0.5)
				for sgn in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
					var dp: Vector2 = pt + sgn * diag_d
					ci.draw_colored_polygon(PackedVector2Array([
						dp + Vector2(0, -2.6), dp + Vector2(2.6, 0),
						dp + Vector2(0, 2.6), dp + Vector2(-2.6, 0),
					]), fam_col)
		if sel:
			var sel_r := col_r.grow(-0.5)
			RU.draw_oct_poly(ci, sel_r, sel_r.size.x * Icon.OUTER_CHAMFER, Color(0, 0, 0, 0), RU.GOLD, 2.4)

	# 6. All depth 2..4+ nested rune nodes (unified grade-styled octagonal sockets sharing one exact center)
	for nd in graph_layout.get("nodes", []):
		var pt := _to_screen(nd.center).round()
		var half := float(nd.r) * zoom
		var uid := str(nd.uid)
		var is_sel := uid == selected_uid
		var is_hov := uid == hovered_uid
		var on_chain := _is_on_active_chain(uid)
		if is_sel or is_hov:
			RU.draw_soft_glow(ci, pt, Vector2.ONE * (half * 2.2), RU.GOLD if is_sel else RU.RUNE, 0.32)
		var outer_r := Rect2(pt - Vector2(half + 1.8, half + 1.8), Vector2((half + 1.8) * 2.0, (half + 1.8) * 2.0))
		var inner_r := Rect2(pt - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
		RU.draw_oct_poly(ci, outer_r, outer_r.size.x * Icon.OUTER_CHAMFER, Color("#141520"))
		RU.draw_oct_poly(ci, inner_r, inner_r.size.x * Icon.OUTER_CHAMFER, RU.FIELD_LIT)
		var ng := clampi(int(nd.grade), 1, 5)
		var rim_col := RU.GOLD if (is_sel or on_chain) else (RU.RUNE if is_hov else Icon.grade_bevel_color(ng).lerp(Color("#7A8298"), 0.45 if ng == 1 else 0.15))
		RU.draw_oct_poly(ci, inner_r.grow(-1.5), inner_r.size.x * Icon.OUTER_CHAMFER, Color(0, 0, 0, 0), rim_col, 2.4 if (is_sel or is_hov) else 1.6)
		if nd.node != null:
			var sock_d := roundf(half * 1.56)
			var sock_r := Rect2(pt - Vector2(sock_d, sock_d) * 0.5, Vector2(sock_d, sock_d))
			Icon.draw_rune_socket(ci, sock_r, nd.node, false, 1.0 if is_hov else 0.0, Icon.RUNE_ICON_RATIO, true)

	# 7. Crisp obstacle-avoiding root ability labels (screen-space fitted, zero overlap with nodes!)
	var f_lbl := S.font("bold")
	var specs: Array = []
	var texts: Array[String] = []
	for a in _ab_slots:
		var txt := ""      # stays empty when the craft was cleared between layout and this redraw
		if a.locked:
			txt = T.t("grade_short", {"g": int(a.ability.grade)})
		elif game.craft.base != null:
			txt = game.rl.ability_name(str(game.craft.base.rune), str(a.ability_id))
		texts.append(txt)
		var tw := f_lbl.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		specs.append({"w": ceilf(tw) + 16.0, "h": 20.0})
	# Project layout centers to screen space for screen-space obstacle-aware label placement
	var screen_layout := {
		"center": c,
		"host_d": hd,
		"root_slots": [],
		"nodes": [],
	}
	for a in _ab_slots:
		screen_layout.root_slots.append({
			"center": _to_screen(a.world_center),
			"ang": float(a.rs.ang),
			"locked": a.locked,
			"collar_r": float(a.collar_r) * zoom,
			"primary": a.rs.primary,
		})
	for nd in graph_layout.get("nodes", []):
		screen_layout.nodes.append({"center": _to_screen(nd.center), "r": float(nd.r) * zoom})
	_label_rects = Layout.compute_label_rects(screen_layout, specs, Rect2(Vector2(6.0, 6.0), ci.size - Vector2(12.0, 12.0)))
	for i in mini(texts.size(), _label_rects.size()):
		var lr := _label_rects[i]
		RU.draw_oct_poly(ci, lr, 5.0, Color("#141520"))
		RU.draw_oct_poly(ci, lr.grow(-1.2), 4.0, RU.FIELD_LIT, Color("#464B64", 0.7), 1.0)
		var tw := f_lbl.get_string_size(texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		ci.draw_string(f_lbl, Vector2(lr.position.x + (lr.size.x - tw) * 0.5, lr.position.y + 14.0), texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RU.INK if not _ab_slots[i].locked else RU.TEXT_DIM)

	# 8. Transient branch add/remove pulse rings (zero idle cost)
	for p in _pulses:
		var t: float = clampf(float(p.t), 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var sc := _to_screen(p.world)
		var rad := (float(p.base_r) + 26.0 * ease_t) * zoom
		var a := (1.0 - t) * 0.72
		var pcol: Color = p.col
		RU.draw_soft_glow(ci, sc, Vector2.ONE * (rad * 1.4), pcol, a * 0.35)
		ci.draw_arc(sc, rad, 0.0, TAU, 36, Color(pcol.r, pcol.g, pcol.b, a), maxf(1.2, (2.6 - 1.4 * t) * zoom), true)


## Quality audit helper for automated Task 4 fixture validation (expanded view).
func audit_graph() -> Dictionary:
	if graph_layout.is_empty():
		return {"ok": false}
	var c := _to_screen(graph_layout.center)
	var hd := float(graph_layout.host_d) * zoom
	var screen_layout := {
		"center": c,
		"host_d": hd,
		"hidden_total": int(graph_layout.get("hidden_total", 0)),
		"root_slots": [],
		"nodes": [],
		"edges": [],
	}
	for a in _ab_slots:
		screen_layout.root_slots.append({"center": _to_screen(a.world_center), "size": float(a.size) * zoom})
	for nd in graph_layout.get("nodes", []):
		screen_layout.nodes.append({"center": _to_screen(nd.center), "r": float(nd.r) * zoom})
	for edge in graph_layout.get("edges", []):
		screen_layout.edges.append({
			"from": _to_screen(edge.from),
			"to": _to_screen(edge.to),
			"parent_uid": edge.parent_uid,
			"child_uid": edge.child_uid,
		})
	return Layout.audit_layout(screen_layout, _label_rects, Rect2(Vector2.ZERO, graph_canvas.size))
