extends CanvasLayer
## RuneCraft HUD v8 — Penpot floating plaques and one closed-by-default side panel.
## Craft owns the workbench and both inventories; Merchant shares the same shell.
## The camera always uses the full viewport. Menu and paid-pack ritual are independent modals.

const Motion := preload("res://ui/ui_motion.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/slot.gd")
const Bar := preload("res://ui/bar.gd")
const CraftTable := preload("res://ui/craft_table.gd")
const RuneInspector := preload("res://ui/rune_inspector.gd")
const RuneTree := preload("res://ui/rune_tree.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")

const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const Fx := preload("res://ui/ui_fx.gd")
const PANEL_X := 1424
const PANEL_W := 472
const PAD := 23
const TAB_GAP := 8.0

var game
## Authoritative Rune Language (Rün Dili) 1:1 1920×1080 scale (summary_r8_3_olcek_lejant.png).
const DESIGN_SCALE := 1.0
var ui_scale_factor := DESIGN_SCALE
var root: Control
var world_input: Control
var fx_layer: Control
# top-left
var bars := {}
var shown_mana := 0.0
var shown_stones := 0.0
# top-centre
var wave_lbl: Label
var left_lbl: Label
var ctrl_btns: Array = []
var next_row: Control
var next_lbl: Label
var start_btn: Button
var next_mix: HBoxContainer          # VN3-7a: next wave preview under the start button (build phase, icon + count)
var _next_mix_wave := -1
var banner: Label
var _last_wave_state := ""
# right panel
var tabs := {}
var pages := {}
var current_tab := "craft"
var right_panel: Control
var panel_handle: Button
var panel_collapsed := true
var craft_scroll: ScrollContainer
var rune_shop_scroll: ScrollContainer
var _panel_slide: Tween
var tip_layer: CanvasLayer
var fx_canvas: CanvasLayer
var table
var craft_expanded
var struct_tree
var struct_cap: RichTextLabel
var struct_name: Label
var struct_act: Button
var details_btn: Button
var struct_src := "base"                # which rune the structure view shows: base | output | inv
var struct_pick = null                  # picked tree item
var struct_node = null
var _struct_sig := ""
var inv_grid: Container          # ui/even_grid.gd (AV3)
var inv_title: Label
var inv_count: Label
var inv_bar
var inv_slots: Array = []
var sel_inv := -1
var armory_slots: Array = []
var armory_grid: Container       # ui/even_grid.gd (AV3)
var tower_shop_slots := {}
var tower_shop_prices := {}
var armory_count: Label
var shop_count: Label
var shop_slots := {}
var shop_prices := {}                   # rune id -> Label (live price)
var save_btn: Button
var inspector
var settings_box: VBoxContainer
var autosave_box: VBoxContainer             # menu's rolling-autosave load list (hud_pages.refresh_autosaves)
var veil: ColorRect
var menu_button: Button
var menu_modal: PanelContainer
var menu_layer: CanvasLayer
var run_end                              # ui/run_end.gd
var menu_open := false
var _menu_focus: Control
# tower card
var camp_inspector
var tower_card: Control
var damage_panel                        # VN3-5c: ui/damage_panel.gd (bottom left while no card is shown)
var tower_details                       # VN3-5d: ui/tower_details.gd ("Extra Details", centre)
var damage_report                       # QoL: ui/damage_report.gd (all towers, centre; opened from the panel)
## VN3-2b: the selected tower's world strip (tower_ring.gd, passive slots only) was removed with the
## passive system; the bottom-left card alone carries tower identity and actions.
var counters: Dictionary = {}           # top-left stock counters: key -> [number label, small label]
var castle_bar: Control                 # castle HP bar above the castle (castle_bar.gd)
var sock_slot
var tower_name: Label
var tower_info: Label
var tower_dps: Label
var tower_mana: Label
# misc
var _toast_message := ""
var _toast_time := 0.0
var _card_motion_key := ""
var toast: Label
var tip: PanelContainer
var tip_text: RichTextLabel
var tip_owner = null
var ui_sparks: Array = []
var drag_hint := ""
var drag_hint_ok := true
var drag_hint_owner = null
var _dirty := false
var merchant_panel
var pack_stage
var structure_decision
var refresh_ui = preload("res://ui/hud_refresh.gd").new(self)

# parts of the HUD (code split out of this file; the members above stay here)
var status = preload("res://ui/hud_status.gd").new(self)
var pages_ui = preload("res://ui/hud_pages.gd").new(self)
var card_ui = preload("res://ui/hud_tower_card.gd").new(self)
var tips = preload("res://ui/hud_tooltip.gd").new(self)
var craft_ui = preload("res://ui/hud_craft_page.gd").new(self)


func setup(g) -> void:
	game = g
	layer = 10
	root = Control.new()
	var th := Theme.new()
	th.default_font = S.font("medium")
	th.default_font_size = 15
	root.theme = th
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_world_input()
	var fps := preload("res://ui/fps_label.gd").new(); root.add_child(fps); fps.setup(game)
	_veil()
	status._top_left()
	status._top_center()
	_right_panel()
	card_ui._tower_card()
	damage_panel = preload("res://ui/damage_panel.gd").new()
	root.add_child(damage_panel)
	damage_panel.setup(self)
	camp_inspector = preload("res://ui/camp_inspector.gd").new()
	card_ui.margin.add_child(camp_inspector)
	camp_inspector.setup(game)
	status._toast()
	status._banner()
	inspector = RuneInspector.new(game, self)
	root.add_child(inspector)
	craft_expanded = preload("res://ui/craft_graph_expanded.gd").new()
	root.add_child(craft_expanded)
	craft_expanded.setup(game, self)
	tower_details = preload("res://ui/tower_details.gd").new()
	root.add_child(tower_details)
	tower_details.setup(self)
	damage_report = preload("res://ui/damage_report.gd").new()
	root.add_child(damage_report)
	damage_report.setup(self)
	tips._tooltip()
	_build_menu()
	get_window().focus_exited.connect(func(): tips.set_alt(false))
	fx_layer = Control.new()
	fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.material = Fx.additive()             # sparks are light; child sprites keep their own blending
	fx_layer.draw.connect(_draw_fx)
	fx_canvas = CanvasLayer.new()
	fx_canvas.layer = 90
	add_child(fx_canvas)
	fx_canvas.add_child(fx_layer)
	shown_mana = game.mana
	shown_stones = game.stones
	game.changed.connect(func(): _dirty = true)     # coalesced: at most one refresh per frame
	merchant_panel = preload("res://ui/merchant_panel.gd").new()
	pages["shop"].add_child(merchant_panel)
	merchant_panel.setup(self)
	pack_stage = preload("res://ui/pack_stage.gd").new()
	root.add_child(pack_stage)
	pack_stage.setup(self)
	structure_decision = preload("res://ui/structure_decision.gd").new()
	menu_layer.add_child(structure_decision)
	structure_decision.setup(game)
	run_end = preload("res://ui/run_end.gd").new()       # F5: run-end panel (castle fell)
	menu_layer.add_child(run_end)
	run_end.setup(game)
	refresh()
	_intro()
	select_tab("craft", false)
	game.settings["panel_collapsed"] = true
	set_panel_collapsed(true, false, false)
	get_viewport().size_changed.connect(_resize_ui)
	_apply_design_scale()


# ------------------------------------------------------------------ helpers

## Canvas scale only: the world/camera keep the full viewport and their original projection.
func ui_rect() -> Rect2:
	return Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size / ui_scale_factor)

func viewport_to_ui(point: Vector2) -> Vector2:
	return point / ui_scale_factor

func _apply_design_scale() -> void:
	ui_scale_factor = DESIGN_SCALE
	scale = Vector2.ONE * ui_scale_factor
	for canvas in [tip_layer, menu_layer, fx_canvas]:
		if canvas != null: canvas.scale = scale
	_resize_ui()
	if tip != null: tips.close_all()

func _resize_ui() -> void:
	if root == null: return
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root.size = ui_rect().size
	if fx_layer != null:
		fx_layer.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		fx_layer.size = root.size
	if veil != null:
		veil.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		veil.size = root.size
	if merchant_panel != null:
		merchant_panel._layout_stock()
	if status != null:
		status.layout_top_bar(root.size.x)
	_fit_panel()
	if craft_expanded != null:
		craft_expanded._layout()
	_layout_menu()
	if run_end != null and run_end.visible: run_end._layout()


# ------------------------------------------------------------------ builders

func _world_input() -> void:
	world_input = Control.new()
	world_input.set_anchors_preset(Control.PRESET_FULL_RECT)
	world_input.mouse_filter = Control.MOUSE_FILTER_STOP
	world_input.set_script(load("res://ui/world_input.gd"))
	world_input.game = game
	root.add_child(world_input)


func _veil() -> void:
	veil = ColorRect.new()
	veil.color = Color(0.03, 0.03, 0.05, 0.55)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP      # menu open: the world is not clickable
	veil.visible = false
	root.add_child(veil)


func _right_panel() -> void:
	right_panel = Control.new()
	right_panel.name = "RightPanel"
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.offset_left = -PANEL_W - 24
	right_panel.offset_right = -24
	right_panel.offset_top = V8.PANEL_TOP
	right_panel.offset_bottom = 1056
	right_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(right_panel)
	var panel := Panel.new()
	panel.name = "PanelArt"
	panel.add_theme_stylebox_override("panel", V8.box("hud8_craft_panel"))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.add_child(panel)
	var i := 0
	# Tabs always share the full width from the panel's left edge to the menu button, however many there are.
	var tab_keys := ["craft", "shop"]
	var tab_w: float = floorf((PANEL_W - 44.0 - TAB_GAP * tab_keys.size()) / tab_keys.size())   # 206 + 8 + 206 + 8 + 44 = 472
	for key in tab_keys:
		var button := HW.btn("", "btn", Vector2(tab_w, 44), "", func(): tab_pressed(key))
		button.name = "Tab_" + key
		button.toggle_mode = true
		button.anchor_left = 1.0
		button.anchor_right = 1.0
		button.offset_left = -PANEL_W - 24 + i * (tab_w + TAB_GAP)
		button.offset_right = button.offset_left + tab_w
		button.offset_top = V8.TOP_EDGE
		button.offset_bottom = button.offset_top + 44
		for state in ["normal", "hover"]:
			button.add_theme_stylebox_override(state, _rune_tab(key, "off"))
		for state in ["pressed", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(state, _rune_tab(key, "on"))
		# button__tab-craft / button__tab-merchant PNGs already carry the carved left emblem and right hotkey box.
		var caption := S.label(RU.upper_tr(T.t("v8_tab_" + key).get_slice(" (", 0)), 16, RU.INK, "head")
		caption.name = "TabCaption"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.position = Vector2(44, 7)
		caption.size = Vector2(tab_w - 84, 30)
		var tf := caption.get_theme_font("font")
		var tfs := 16
		while tfs > 11 and tf.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x > caption.size.x - 4.0:
			tfs -= 1
		caption.add_theme_font_size_override("font_size", tfs)
		caption.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
		button.add_child(caption)
		var hotkey := S.label("C" if key == "craft" else "B", 13, RU.CARVED, "bold")
		hotkey.name = "HotkeyBadge"
		hotkey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hotkey.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hotkey.position = Vector2(tab_w - 37, 11)
		hotkey.size = Vector2(24, 22)
		hotkey.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
		button.add_child(hotkey)
		button.toggled.connect(func(on: bool):
			caption.add_theme_color_override("font_color", RU.CARVED if on else RU.INK)
			hotkey.add_theme_color_override("font_color", RU.INK if on else RU.CARVED))

		root.add_child(button)
		tabs[key] = button
		i += 1
	var content := Rect2(PAD, 24, PANEL_W - 2 * PAD, 924)
	pages["craft"] = craft_ui._craft_page(content)
	pages["shop"] = _page(content)
	for key in ["craft", "shop"]:
		right_panel.add_child(pages[key])
		pages[key].minimum_size_changed.connect(_fit_panel.call_deferred)


func _page(content: Rect2) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 20.0
	page.offset_top = 24.0
	page.offset_right = -20.0
	page.offset_bottom = -32.0
	page.add_theme_constant_override("separation", 10)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return page


## Old "shop" identifier and new "merchant" both select the same tab.
## animate=false is the idempotent public API for callers restoring a surface.
func select_tab(key: String, animate := true) -> void:
	if key == "menu":
		open_menu()
		return
	if key in ["merchant", "towers", "armory"]:
		key = "shop"
	if not tabs.has(key):
		return
	close_menu()
	if animate and not panel_collapsed and current_tab == key:
		set_panel_collapsed(true, animate)
		return
	if key != "craft" and table != null and table.picker.visible:
		table.picker.cancel()
	if key != "craft" and craft_expanded != null and craft_expanded.visible:
		craft_expanded.close()
	var switching := not panel_collapsed and current_tab != key
	current_tab = key
	set_panel_collapsed(false, animate)
	for tab in tabs:
		tabs[tab].button_pressed = tab == key
		pages[tab].visible = tab == key
	if merchant_panel != null:
		merchant_panel.is_open = key == "shop"
		merchant_panel.visible = key == "shop"
		if key == "shop":
			merchant_panel.refresh()
	_fit_panel()
	if switching and animate: Motion.open(pages[key])
	if not animate: Motion.open(pages[key], false)
	_dirty = true


func _fit_panel() -> void:
	if panel_collapsed: return
	if right_panel != null: Motion.restore(right_panel)
	if right_panel != null and pages.has(current_tab):
		var page: Control = pages[current_tab]
		var art := right_panel.get_node("PanelArt")
		var texture_key := "hud8_craft_panel" if current_tab == "craft" else ("hud8_merchant_panel" if merchant_panel == null or merchant_panel.merchant_id == "castle" else "hud8_travel_panel")
		if art.get_meta("texture_key", "") != texture_key:
			art.add_theme_stylebox_override("panel", V8.box(texture_key))
			art.set_meta("texture_key", texture_key)
		# Align right panel cleanly to bottom-edge 24px margin (980px design height at 1080p)
		# with 24px bottom stone rim + 8px safe dark-well air (page offset_bottom = -32).
		var bottom_y: float = ui_rect().size.y - 24.0
		right_panel.offset_bottom = bottom_y
		if table != null:
			var panel_inner_h: float = maxf(320.0, (bottom_y - V8.PANEL_TOP) - 56.0)
			# Content-aware vertical budget: measure actual Runes + Towers + Artifacts combined minimum height
			# and transfer all unused vertical budget directly to the upper crafting arena without compressing slots.
			var inv_need_h: float = 474.0
			if craft_ui != null and craft_ui.inv_content != null:
				inv_need_h = maxf(320.0, ceilf(craft_ui.inv_content.get_combined_minimum_size().y))
			var craft_page: VBoxContainer = pages.get("craft") as VBoxContainer
			var page_sep: float = float(craft_page.get_theme_constant("separation")) if craft_page != null else 12.0
			# +4px scroll viewport slack guarantees VScrollBar never flickers on a 0.5px height boundary at 1080p.
			var craft_h := clampf(panel_inner_h - page_sep - (inv_need_h + 4.0), 280.0, 480.0)
			if not is_equal_approx(table.custom_minimum_size.y, craft_h):
				table.custom_minimum_size = Vector2(RU.RP_IW, craft_h)


## Kept for bots/save tools: collapsed now means completely closed, with no handle.
func set_panel_collapsed(value: bool, _animate := true, persist := true) -> void:
	if value and merchant_panel != null and not game.structures.is_open(): game.merchants.leave(merchant_panel.merchant_id)
	var changed_state: bool = panel_collapsed != value
	panel_collapsed = value
	if right_panel == null:
		return
	if not value or not _animate: Motion.restore(right_panel)
	if value:
		Motion.close(right_panel, _animate)
	elif changed_state or not _animate:
		Motion.open(right_panel, _animate)
	else:
		right_panel.show()
	if not value:
		_fit_panel()
	for key in tabs:
		var on: bool = not value and key == current_tab
		tabs[key].button_pressed = on
		var cap: Label = tabs[key].get_node_or_null("TabCaption")
		var hk: Label = tabs[key].get_node_or_null("HotkeyBadge")
		var ic: Control = tabs[key].get_node_or_null("TabIcon")
		if cap != null: cap.add_theme_color_override("font_color", RU.CARVED if on else RU.INK)
		if hk != null: hk.add_theme_color_override("font_color", RU.INK if on else RU.CARVED)
		if ic != null: ic.modulate = RU.CARVED if on else RU.INK
	if merchant_panel != null:
		merchant_panel.is_open = not value and current_tab == "shop"
	if value:
		hide_tip(tip_owner)
		if table != null and table.picker.visible:
			table.picker.cancel()
		if craft_expanded != null and craft_expanded.visible:
			craft_expanded.close()
	if persist and changed_state:
		game.apply_setting("panel_collapsed", value)


func _intro() -> void:
	for c in root.get_children():
		if c is Control and c.has_meta("slide"):
			Motion.open(c)


# ------------------------------------------------------------------ interactions

func on_drag_start(source_kind := "") -> void:
	if source_kind == "socket":
		select_tab("craft", false)
	drag_hint = ""
	drag_hint_owner = null


func set_drag_hint(owner, text: String, ok := true) -> void:
	drag_hint_owner = owner
	drag_hint = text
	drag_hint_ok = ok


func clear_drag_hint(owner) -> void:
	if drag_hint_owner == owner:
		drag_hint_owner = null
		drag_hint = ""


# ------------------------------------------------------------------ rune structure (Craft tab middle)

## Which rune the structure view shows. "base" also shows the pending donors (as pending nodes: their effect is
## only described after crafting — no preview). Optional `ability` pre-selects that ability node.
# ------------------------------------------------------------------ tooltip

func inspect(node, src := {}) -> void:
	if node == null or node.has("tower"):
		return
	tips.close_all()
	inspector.show_rune(node, src)


## Shared own-effect-first tooltips, decorated from the keyword glossary and clamped by hud_tooltip.gd.
# ------------------------------------------------------------------ UI sparks

## A landing flash + ring, then a short spray of sparks that slow down (grade-up, arrivals).
func burst_at(p: Vector2, c := S.RUNE) -> void:
	if RU.reduced_motion: return
	Fx.land(fx_layer, p, c, 72.0)
	for i in mini(14, maxi(0, 112 - ui_sparks.size())):
		var a := TAU * i / 14.0 + randf() * 0.35
		ui_sparks.append({"p": p + Vector2(cos(a), sin(a)) * 10.0, "v": Vector2(cos(a), sin(a)) * randf_range(90, 240), "t": 0.0,
			"life": randf_range(0.32, 0.62), "c": c.lightened(randf_range(0.0, 0.35)), "size": randf_range(8.0, 16.0), "rot": randf() * TAU})


func _draw_fx() -> void:
	var spark := UISkin.tex("vfx8_spark")
	var glow := UISkin.tex("vfx_glow")
	for s in ui_sparks:
		var u: float = s.t / s.life
		var a := (1.0 - u) * (1.0 - u)
		var sz: float = s.size * (1.0 - 0.6 * u)
		fx_layer.draw_texture_rect(glow, Rect2(s.p - Vector2(sz, sz) * 1.1, Vector2(sz, sz) * 2.2), false, Color(s.c, 0.3 * a))
		fx_layer.draw_set_transform(s.p, s.rot + u * 2.0)
		fx_layer.draw_texture_rect(spark, Rect2(-Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(s.c, a))
		fx_layer.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------------------ refresh

## Explicit callers may have edited fixtures in place; runtime notifications use revision gating.
func refresh(force := true) -> void:
	if game == null or shop_count == null:
		return
	_dirty = false
	refresh_ui.refresh(force)
	if merchant_panel != null:
		merchant_panel.refresh()
	if pack_stage != null:
		pack_stage.sync()
	if structure_decision != null:
		structure_decision.refresh()
	if craft_expanded != null and craft_expanded.visible:
		craft_expanded.refresh()
	if force:
		_update_live(0.0)


const C_SPEED_ON := Color("#8A6420")
const C_SPEED_OFF := Color("#1E1D24")
var _fx_dirty := false
var _shown_paused := false
var _shown_speed := -1.0


func _process(dt: float) -> void:
	# Runs after the camera rig, including paused zoom / Q-E turns.
	game.lanes.layout_bars()
	# root has an explicit scaled size now; follow a viewport that changed without signalling us (reparent, probes)
	if root != null and not root.size.is_equal_approx(ui_rect().size):
		_resize_ui()
	if _dirty or refresh_ui.needed():
		refresh(false)
	if not root.get_viewport().gui_is_dragging() and drag_hint_owner != null:
		drag_hint_owner = null
		drag_hint = ""
	_update_live(dt)
	damage_panel.visible = not tower_card.visible and not (run_end != null and run_end.visible)
	if damage_panel.visible and Engine.get_process_frames() % 10 == 0:
		damage_panel.refresh()
	if damage_report.visible and Engine.get_process_frames() % 10 == 0:
		damage_report.refresh()
	if tower_details.visible:
		if tower_details.tower == null or not is_instance_valid(tower_details.tower):
			tower_details.close()
		elif Engine.get_process_frames() % 15 == 0:
			tower_details.refresh()
	tips.update(dt, root.get_global_mouse_position())
	if not ui_sparks.is_empty():               # the fx layer redraws only while sparks live (+1 frame to clear)
		for i in range(ui_sparks.size() - 1, -1, -1):
			var sp: Dictionary = ui_sparks[i]
			sp.t += dt
			sp.p += sp.v * dt
			sp.v *= exp(-dt * 5.0)
			if sp.t >= sp.life:
				ui_sparks.remove_at(i)
		_fx_dirty = true
		fx_layer.queue_redraw()
	elif _fx_dirty:
		_fx_dirty = false
		fx_layer.queue_redraw()


func _update_live(dt: float) -> void:
	if game == null or bars.is_empty():
		return
	shown_mana = lerpf(shown_mana, game.mana, clampf(dt * 8.0, 0.0, 1.0)) if dt > 0 else game.mana
	shown_stones = lerpf(shown_stones, float(game.stones), clampf(dt * 8.0, 0.0, 1.0)) if dt > 0 else float(game.stones)
	status.update_counters(shown_mana, shown_stones)
	var shown_wave: int = game.wave + 1 if game.wave_state == "build" else maxi(game.wave, 1)
	var plaque_text: String = T.t("campaign_plaque", {"map": int(game.campaign.run.map_index), "wave": shown_wave}) + (" · " + T.t("campaign_boss") if game.campaign.boss_wave(shown_wave) else "") if game.wave_state != "lost" else T.t("lost")
	if wave_lbl.text != plaque_text:
		HW.set_text(wave_lbl, plaque_text)
		status.layout_top_bar(ui_rect().size.x)
	HW.set_text(left_lbl, str(game.remaining() if game.wave_state != "build" else game.wave_plan_count(game.wave + 1)))
	var building: bool = game.wave_state == "build"
	if building != next_row.visible:
		next_row.visible = building
		if building: Motion.open(next_row)
	HW.set_text(next_lbl, T.t("remaining", {"s": ceili(game.countdown)}) if building else "")
	next_mix.visible = building
	if building and _next_mix_wave != game.wave + 1:
		_next_mix_wave = game.wave + 1
		status.fill_next_mix(game.wave_plan(game.wave + 1))
	if building:
		var bonus := roundi(game.early_call_bonus())
		var next_txt := RU.upper_tr(T.t("wave_start_bonus", {"action": T.t("v8_start_wave"), "n": bonus}) if bonus > 0 else T.t("v8_start_wave"))
		var icon: Texture2D = UISkin.tex("rune/resource__icon__mana") if bonus > 0 else null
		if start_btn.text != next_txt or start_btn.icon != icon:
			HW.set_text(start_btn, next_txt)
			start_btn.icon = icon
			status.layout_top_bar(ui_rect().size.x)
	if game.wave_state != _last_wave_state:
		if game.wave_state == "spawning":
			status.show_banner(T.t("campaign_boss_banner", {"n": game.camps.owner(game.wave) + 1}) if game.campaign.boss_wave(game.wave) else T.t("wave_banner", {"n": game.wave}))
		elif game.wave_state == "build" and game.wave > 0:
			status.show_banner(T.t("wave_cleared"), S.GOOD)
		elif game.wave_state == "lost":
			status.show_banner(T.t("castle_fell"), S.BAD)
			if run_end != null: run_end.show_end()
		var mid: bool = game.wave_state in ["spawning", "fighting", "travel"]
		save_btn.disabled = mid
		save_btn.tooltip_text = T.t("save_between_waves") if mid else ""
		_last_wave_state = game.wave_state
	if game.paused != _shown_paused or not is_equal_approx(game.speed, _shown_speed):
		_shown_paused = game.paused
		_shown_speed = game.speed
		RU.skin_speed_button(ctrl_btns[0], "pause", game.paused)
		for i in range(1, 4):
			var on: bool = not game.paused and is_equal_approx(game.speed, float(i))
			RU.skin_speed_button(ctrl_btns[i], "speed%d" % i, on)
		if ctrl_btns.size() > 4 and is_instance_valid(ctrl_btns[4]):
			ctrl_btns[4].visible = game.speed5_open()          # ST3 Grace 5x Speed
			RU.skin_speed_button(ctrl_btns[4], "speed3", not game.paused and is_equal_approx(game.speed, 5.0))
	if game.selected_tower != null and is_instance_valid(game.selected_tower):
		var st = game.selected_tower
		var mr: float = game.economy.tower_mana_rate(st)
		HW.set_text(tower_dps, T.t("dps", {"n": "%.1f" % game.tower_dps(st)}) if st.rune != null else "")
		HW.set_text(tower_mana, T.t("mana_rate", {"n": "%.1f" % mr}) if st.rune != null and mr >= 0.05 else "")
		tower_mana.visible = tower_mana.text != ""
	camp_inspector.refresh()
	var card_key := str(game.selected_tower.get_instance_id()) if is_instance_valid(game.selected_tower) else ("enemy:%d" % game.selected_enemy.get_instance_id() if is_instance_valid(game.selected_enemy) else ("camp:%d" % game.selected_camp if game.selected_camp >= 0 else ""))
	if card_key != _card_motion_key:
		_card_motion_key = card_key
		if card_key != "" and tower_card.visible:
			Motion.open(tower_card)
		else:
			Motion.stop(tower_card)
			tower_card.scale = Motion.rest_scale(tower_card)
			tower_card.modulate.a = 1.0
	var message: String = game.message if game.message_t > 0.0 else ""
	if message != _toast_message or (message != "" and game.message_t > _toast_time + 0.001):
		_toast_message = message
		HW.set_text(toast, message)
		if message != "":
			Motion.open(toast, false)
			if not Motion.reduced_motion:
				toast.pivot_offset = toast.size * 0.5
				toast.scale = Motion.rest_scale(toast) * Motion.START_SCALE
				var toast_tw: Tween = toast.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				toast.set_meta("motion_tw", toast_tw)
				toast_tw.tween_property(toast, "scale", Motion.rest_scale(toast), Motion.OPEN)
	_toast_time = game.message_t
	# Outlined text stays fully opaque on entry; only the final 120ms fade.
	if game.message_t <= Motion.CLOSE:
		Motion.stop(toast)
		toast.modulate.a = 1.0 if Motion.reduced_motion and game.message_t > 0.0 else clampf(game.message_t / Motion.CLOSE, 0.0, 1.0)

# ------------------------------------------------------------------ forwarders (public API kept on hud)

func hide_tip(owner: Control) -> void:
	tips.hide_tip(owner)


func show_banner(t: String, c := S.TRIM_LIGHT) -> void:
	status.show_banner(t, c)


func show_structure_of(which: String, ability := "") -> void:
	if which == "tower" and is_instance_valid(game.selected_tower) and game.selected_tower.rune != null:
		inspect(game.selected_tower.rune, {"kind": "tower", "tower": game.selected_tower})
		return
	select_tab("craft", false)
	craft_ui.show_structure_of(which, ability)
	# the structure tree sits under the rune table in the craft scroll: bring it into view (AF7 layout)
	if craft_scroll != null and struct_tree != null:
		await get_tree().process_frame
		if is_instance_valid(struct_tree):
			craft_scroll.ensure_control_visible(struct_tree)


func show_tip(text: String, owner: Control) -> void:
	tips.show_tip(text, owner)


func tip_for(node) -> String:
	return tips.tip_for(node)


## Top tab / hotkey: the Merchant tab always shows the castle merchant; pressing it again on the castle closes.
func tab_pressed(key: String) -> void:
	if key == "shop" and merchant_panel != null and merchant_panel.merchant_id != "castle":
		game.merchants.leave(merchant_panel.merchant_id)
		merchant_panel.merchant_id = "castle"
		merchant_panel._stock_signature = ""
		select_tab("shop", false)
		return
	select_tab(key)


func open_merchant(id := "castle") -> void:
	if merchant_panel == null:
		return
	if merchant_panel.merchant_id != id: game.merchants.leave(merchant_panel.merchant_id)
	merchant_panel.merchant_id = id
	merchant_panel._stock_signature = ""
	select_tab("shop", false)

func close_merchant() -> void:
	if merchant_panel != null: game.merchants.leave(merchant_panel.merchant_id)
	if merchant_panel != null:
		merchant_panel.is_open = false
	if current_tab == "shop":
		set_panel_collapsed(true)

func _input(event: InputEvent) -> void:
	if structure_decision != null and structure_decision.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				game.structures.cancel()
				structure_decision.refresh()
			# Let GUI focus navigation and explicit buttons work; consume world shortcuts here.
			if event.keycode not in [KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_ALT:
		tips.set_alt(event.pressed)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	# Space is the pause key everywhere (AO8: a clicked button kept keyboard focus and swallowed Space, so the game
	# could not be paused). Taken here, before the GUI; the menu modal keeps owning pause while it is open.
	if event.keycode == KEY_SPACE and not menu_open:
		game.toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if menu_open:
		if event.keycode == KEY_ESCAPE:
			close_menu()
			get_viewport().set_input_as_handled()
		return
	if pack_stage != null and pack_stage.visible:
		if event.keycode == KEY_ESCAPE:
			pack_stage.request_close()
			get_viewport().set_input_as_handled()
		return
	if craft_expanded != null and craft_expanded.visible:
		if event.keycode == KEY_ESCAPE:
			craft_expanded.close()
			get_viewport().set_input_as_handled()
		return
	if inspector != null and inspector.visible or table.picker.visible:
		return
	if event.keycode in [KEY_C, KEY_B, KEY_TAB]:
		if event.keycode == KEY_TAB:
			set_panel_collapsed(not panel_collapsed)
		else:
			tab_pressed("craft" if event.keycode == KEY_C else "shop")
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE:
		if not panel_collapsed:
			set_panel_collapsed(true)
			get_viewport().set_input_as_handled()
		elif game.selected_tower == null and game.selected_body < 0 and game.selected_camp < 0 and not is_instance_valid(game.selected_enemy):
			open_menu()
			get_viewport().set_input_as_handled()


## Storage already owns the delivered item; this short texture effect has no gameplay state.
func animate_purchase(item: Dictionary, source: Control) -> void:
	var target: Control = tabs["craft"]
	var bag: Array = game.armory if item.has("tower") else game.inventory
	var slots: Array = armory_slots if item.has("tower") else inv_slots
	var index: int = bag.find(item)
	if not panel_collapsed and current_tab == "craft" and index >= 0 and index < slots.size():
		target = slots[index]
	else:
		flash_tab("craft")
	if not is_instance_valid(source): return
	var col: Color = Fx.grade_light(int(item.get("grade", 1))) if item.has("rune") else S.GOLD
	Motion.pop(source)
	var from: Vector2 = fx_layer.get_global_transform().affine_inverse() * source.get_global_rect().get_center()
	var to: Vector2 = fx_layer.get_global_transform().affine_inverse() * target.get_global_rect().get_center()
	Fx.land(fx_layer, from, col, 68.0)
	Fx.bolt(fx_layer, from, to, col, Motion.POP, 0.0, -minf(80.0, from.distance_to(to) * 0.25), "PurchaseFeedback")
	Fx.land(fx_layer, to, col, 56.0)
	Fx.pop(target, 0.10)


func flash_tab(key: String) -> void:
	Motion.pulse(tabs[key], Color(1.35, 1.2, 1.06))


## Independent modal: reusable when the right panel is replaced by drawers.
func _build_menu() -> void:
	# button__icon__*.png already carries the carved 3-bar menu glyph — no duplicate overlay icon.
	menu_button = RU.icon_button("icon", Vector2(44, 44), open_menu, T.t("menu_open"))
	menu_button.name = "MenuButton"
	menu_button.anchor_left = 1.0
	menu_button.anchor_right = 1.0
	menu_button.offset_left = -68
	menu_button.offset_right = -24
	menu_button.offset_top = V8.TOP_EDGE
	menu_button.offset_bottom = menu_button.offset_top + 44
	root.add_child(menu_button)
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 80
	add_child(menu_layer)
	# Reparent the existing world-blocking veil above all ordinary HUD surfaces.
	veil.reparent(menu_layer)
	menu_modal = PanelContainer.new()
	menu_modal.theme = root.theme
	menu_modal.name = "MenuModal"
	menu_modal.add_theme_stylebox_override("panel", V8.box("panel8"))
	menu_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # no visible bar (user 2026-11-19)
	menu_modal.add_child(scroll)
	var content: Control = pages_ui._menu_page(Rect2())
	content.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	pages["menu"] = content   # retained public reference for tools; never added to the tabs
	menu_layer.add_child(menu_modal)
	menu_modal.visible = false
	root.resized.connect(_layout_menu)
	_layout_menu()

## The menu hugs its content up to the free screen height; ten autosaves + expanded Settings scroll within it.
## The scroll minimum must be capped too, otherwise the PanelContainer overrides the clamped modal size.
## The help line is the only autowrap child: an autowrap Label re-wraps during the NEXT container pass, so an
## unpinned minimum is stale when the modal was hidden (structure_decision pins its labels for the same
## reason — an unpinned 1 px-wide minimum once measured the menu at 3754 px). Its height is measured here at
## the real wrap width and pinned, making the modal's size deterministic on the very first pass.
func _layout_menu() -> void:
	if menu_modal == null:
		return
	Motion.restore(menu_modal)
	var vp: Vector2 = ui_rect().size
	var width: float = minf(520.0, vp.x - 32.0)
	var content: Control = pages["menu"]
	var inner: float = width - 48.0                 # panel8 nine-slice margins: 24 each side (V8.box)
	var help: Label = content.get_child(content.get_child_count() - 1)
	if help is Label:
		help.custom_minimum_size = Vector2(inner, _text_height(help, inner) + 2.0)
	var scroll: ScrollContainer = menu_modal.get_child(0)
	var panel_height: float = menu_modal.get_theme_stylebox("panel").get_minimum_size().y
	scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, maxf(0.0, vp.y - 64.0 - panel_height))
	var h: float = clampf(menu_modal.get_combined_minimum_size().y, 320.0, vp.y - 64.0)
	menu_modal.size = Vector2(width, h)
	menu_modal.position = ((vp - menu_modal.size) * 0.5).round()


func _text_height(label: Label, width: float) -> float:
	return ceilf(label.get_theme_font("font").get_multiline_string_size(label.text,
		HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, width), label.get_theme_font_size("font_size")).y)

func open_menu() -> void:
	if structure_decision != null and structure_decision.visible:
		return
	if menu_modal == null or menu_open:
		return
	tips.close_all()
	set_panel_collapsed(true)
	menu_open = true
	_menu_focus = root.get_viewport().gui_get_focus_owner()
	veil.visible = true
	Motion.restore(menu_modal)
	menu_modal.visible = true
	pages_ui.refresh_autosaves()             # the list shows what really exists, newest first…
	_layout_menu()                           # …then the modal hugs exactly that content
	_layout_menu.call_deferred()             # once the fresh rows' minimum sizes have settled
	Motion.open(menu_modal)
	game.set_menu_pause(true)
	var resume: Button = pages["menu"].get_child(1)
	if resume.focus_mode != Control.FOCUS_NONE:
		resume.grab_focus()

func close_menu() -> void:
	if not menu_open:
		return
	menu_open = false
	veil.visible = false
	Motion.close(menu_modal)
	game.set_menu_pause(false)
	if is_instance_valid(_menu_focus) and _menu_focus.focus_mode != Control.FOCUS_NONE:
		_menu_focus.grab_focus()
	elif is_instance_valid(menu_button) and menu_button.focus_mode != Control.FOCUS_NONE:
		menu_button.grab_focus()


func _unhandled_input(_event: InputEvent) -> void:
	if menu_open or (structure_decision != null and structure_decision.visible):
		get_viewport().set_input_as_handled()


## Rün Dili kiti sekmeleri (Argon, 20 Kas): Zanaat = tab-craft, diğer her sekme = tab-merchant; doku yoksa eski tab12.
func _rune_tab(key: String, face: String) -> StyleBox:
	var rk := "rune/button__%s__%s" % ["tab-craft" if key == "craft" else "tab-merchant", face]
	if Assets.exists("res://assets/ui/%s.png" % rk):
		var sb = UISkin.box(rk, Vector4(52, 18, 52, 22), Vector4(14, 6, 14, 6))
		# 222x66 @1x = 8 pad + 44 face + 6 depth + 8 pad: hang the 6px depth lip cleanly below the 44px tab face.
		sb.expand = Vector4(8, 8, 8, 14)
		sb.tile_center_x = true
		return sb
	return V8.box("tab12_" + face, 14)
