extends CanvasLayer
const PerfS := preload("res://scripts/perf_sections.gd")

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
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
const Kit := preload("res://ui/f2d.gd")
const Tokens := preload("res://ui/tokens.gd")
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
var wave_plaque_text := ""        # HUD v3: map · wave · boss text (the medallion's tooltip; tests read it)
var banner: Label
var _last_wave_state := ""
# right panel
var tabs := {}
var pages := {}
var current_tab := "craft"
var right_panel: Control
var panel_collapsed := true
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
var shop_grade := 1                    # D21: grade the castle shop's rune cards show and sell
var shop_prices := {}                   # rune id -> Label (live price)
var save_btn: Button
var inspector
var autosave_box: VBoxContainer             # menu's rolling-autosave load list (hud_pages.refresh_autosaves)
var veil: ColorRect
var menu_button: Button
var menu_modal: PanelContainer
var settings_modal: Control                # ui/settings_view.gd (shared with the main menu)
var settings_open := false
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
var toast: RichTextLabel
var tip: PanelContainer
var tip_text: RichTextLabel
var tip_owner = null
var ui_sparks: Array = []
var drag_hint := ""
var drag_hint_ok := true
var drag_hint_owner = null
var drag_hint_cost := 0
var drag_hint_currency := ""
var _drag_hint_from_drag := false
var drag_hint_panel: PanelContainer
var _drag_hint_lbl: Label
var _drag_hint_pill: PanelContainer
var _dirty := false
var merchant_panel
var pack_stage
var structure_decision
var reward_fly
var refresh_ui = preload("res://ui/hud_refresh.gd").new(self)

# parts of the HUD (code split out of this file; the members above stay here)
var status = preload("res://ui/hud_status.gd").new(self)
var run_meta = preload("res://ui/hud_run_meta.gd").new(self)   # run XP / HRP strip + centre gain beat (2026-11-24)
var pages_ui = preload("res://ui/hud_pages.gd").new(self)
var card_ui = preload("res://ui/hud_tower_card.gd").new(self)
var tips = preload("res://ui/hud_tooltip.gd").new(self)
var craft_ui = preload("res://ui/hud_craft_page.gd").new(self)


func setup(g) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS   # N4: the HUD keeps animating while the game is paused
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
	run_meta.build()
	_right_panel()
	card_ui._tower_card()
	damage_panel = preload("res://ui/damage_panel.gd").new()
	root.add_child(damage_panel)
	damage_panel.setup(self)
	_build_damage_key()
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
	_build_drag_hint()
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
	reward_fly = preload("res://ui/reward_fly.gd").new()
	fx_canvas.add_child(reward_fly)
	reward_fly.setup(game)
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
	select_tab("craft", false, true)
	game.settings["panel_collapsed"] = true
	set_panel_collapsed(true, false, false)
	get_viewport().size_changed.connect(_resize_ui)
	var win := get_window()
	if win != null and not win.size_changed.is_connected(_one_to_one):
		win.size_changed.connect(_one_to_one)
	_one_to_one()
	_apply_design_scale()


# ------------------------------------------------------------------ helpers

## Canvas scale only: the world/camera keep the full viewport and their original projection.
func ui_rect() -> Rect2:
	return Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size / ui_scale_factor)

func viewport_to_ui(point: Vector2) -> Vector2:
	return point / ui_scale_factor

## UI 1:1 (user 30 Nov: "scale always 1:1" + "the HUD is too big" on a 2560×1440 screen): the project's
## canvas_items stretch scaled the 1920×1080 layout UP with the window (×1.33 at 1440p). The logical canvas now
## follows the window: 1 UI px = 1 screen px at 1080p and above (more room on big screens); only a window shorter
## than 1080 shrinks the canvas so the layout still fits.
func anchor_rect(id: String) -> Rect2:
	return preload("res://ui/tutorial/hud_anchors.gd").rect(self, id)

func close_intro_panels() -> void:
	set_panel_collapsed(true, false, false)
	if table.picker.visible: table.picker.cancel()
	inspector.hide_inspector()
	craft_expanded.close()
	tower_details.close()
	damage_report.close()
	tips.close_all()
	if structure_decision != null:
		Motion.restore(structure_decision)

func set_intro_opacity(value: float) -> void:
	root.modulate.a = value
	fx_layer.modulate.a = value
	reward_fly.modulate.a = value

func _one_to_one() -> void:
	var win := get_window()
	if win == null or win.size.y <= 0:
		return
	var f := minf(1.0, float(win.size.y) / 1080.0)
	var logical := Vector2i(roundi(win.size.x / f), roundi(win.size.y / f))
	if win.content_scale_size != logical:
		win.content_scale_size = logical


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
	if status != null and status.has_method("center_top"):
		status.center_top(root.size.x)
	if fx_layer != null:
		fx_layer.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		fx_layer.size = root.size
	if reward_fly != null:
		reward_fly.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		reward_fly.size = root.size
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


var _top_keys_band: Control
var damage_key: Control
var damage_open := false


## HUD v3: the bottom-left damage key (granite collar + carved key with the bars glyph) opens the compact damage panel;
## the choice is remembered in the settings.
func _build_damage_key() -> void:
	var V3 := preload("res://ui/hudv3_parts.gd")
	damage_key = V3.band("DamageKey", Rect2(0, 0, 60, 60))
	damage_key.anchor_top = 1.0
	damage_key.anchor_bottom = 1.0
	damage_key.offset_left = RU.EDGE
	damage_key.offset_right = RU.EDGE + 60
	damage_key.offset_top = -RU.EDGE - 60
	damage_key.offset_bottom = -RU.EDGE
	root.add_child(damage_key)
	var key := V3.key(Rect2(8, 8, 44, 44), "", "bars")
	key.name = "DamageKeyButton"
	key.tooltip_text = T.t("dmg_panel_title_wave")
	key.pressed.connect(func(): set_damage_open(true))
	damage_key.add_child(key)
	damage_open = bool(game.settings.get("damage_panel_open", false)) if game != null and game.get("settings") is Dictionary else false


func set_damage_open(on: bool) -> void:
	if not game.guide_gate("damage_panel"): return
	damage_open = on
	if game != null and game.get("settings") is Dictionary:
		game.settings["damage_panel_open"] = on
	if on and damage_panel != null:
		damage_panel.refresh(true)




## HUD v3 top-right granite band (472 = the right panel's width), anchored to the top-right corner.
func _top_keys() -> Control:
	if _top_keys_band == null:
		var V3 := preload("res://ui/hudv3_parts.gd")
		_top_keys_band = V3.band("TopKeys", Rect2(0, V3.BAND_Y, PANEL_W, V3.BAND_H))
		_top_keys_band.anchor_left = 1.0
		_top_keys_band.anchor_right = 1.0
		_top_keys_band.offset_left = -PANEL_W - 24
		_top_keys_band.offset_right = -24
		_top_keys_band.offset_top = V3.BAND_Y
		_top_keys_band.offset_bottom = V3.BAND_Y + V3.BAND_H
		root.add_child(_top_keys_band)
	return _top_keys_band


func _right_panel() -> void:
	right_panel = Control.new()
	right_panel.name = "RightPanel"
	right_panel.set_meta("tip_anchor", true)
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
	panel.add_theme_stylebox_override("panel", Kit.box("hudv3.band"))   # HUD v3 granite body (30 Nov: softer, less dense speckle)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.add_child(panel)
	# HUD v3: the tabs are two carved keys in a granite band exactly the panel's width (472), on the top row's centre
	# line; the active tab is gold. D2: 8 px inside the band's inner frame groove (x = 16), 8 px between tabs and
	# before the menu key (x = 404), equal width (186 px); icon 14 px from inner left, hotkey 12 px from inner right.
	var band := _top_keys()
	const BAND_INNER := 16.0
	const MENU_W := 52.0
	const MENU_X := PANEL_W - BAND_INNER - MENU_W     # 404.0
	const TAB_W := (MENU_X - TAB_GAP - BAND_INNER - TAB_GAP) * 0.5  # 186.0
	var i := 0
	for key in ["craft", "shop"]:
		var button := Button.new()
		button.name = "Tab_" + key
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.position = Vector2(BAND_INNER + i * (TAB_W + TAB_GAP), 16)
		button.size = Vector2(TAB_W, 44)
		button.pressed.connect(func(): tab_pressed(key))
		for state in ["normal", "hover", "disabled"]:
			button.add_theme_stylebox_override(state, Kit.box("hudv3.key", "hover" if state == "hover" else "default"))
		for state in ["pressed", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(state, Kit.box("hudv3.key", "active"))
		var glyph := preload("res://ui/f2d_controls.gd").picture(Kit.icon_tight("ui", "hammer" if key == "craft" else "scales", Tokens.color("color.bone.50")), Vector2(22, 22))
		glyph.name = "TabIcon"
		glyph.position = Vector2(17, 11)               # 14 px from the key's 3 px inner bevel
		button.add_child(glyph)
		var caption := Label.new()
		caption.name = "TabCaption"
		caption.text = T.t("v8_tab_" + key).get_slice(" (", 0)
		caption.add_theme_font_override("font", Tokens.font("panel_title"))
		caption.add_theme_font_size_override("font_size", 21)
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.position = Vector2(45, 0)
		caption.size = Vector2(TAB_W - 45.0 - 42.0, 44)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(caption)
		var hotkey := Label.new()
		hotkey.name = "HotkeyBadge"
		hotkey.text = preload("res://scripts/keybinds.gd").label(preload("res://scripts/keybinds.gd").code("craft" if key == "craft" else "shop"))
		hotkey.set_meta("action", "craft" if key == "craft" else "shop")
		hotkey.add_theme_font_override("font", Tokens.font("batch_d.type.number"))
		hotkey.add_theme_font_size_override("font_size", 15)
		hotkey.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hotkey.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hotkey.position = Vector2(TAB_W - 15.0 - 24.0, 0)  # 12 px from the key's 3 px inner bevel
		hotkey.size = Vector2(24, 44)
		hotkey.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(hotkey)
		var paint := func(on: bool):
			var ink := Tokens.color("color.ink.800")
			caption.add_theme_color_override("font_color", ink if on else Tokens.color("color.bone.50"))
			hotkey.add_theme_color_override("font_color", ink if on else Tokens.color("color.stone.300"))
			glyph.modulate = ink if on else Color.WHITE
		paint.call(false)
		button.toggled.connect(paint)
		band.add_child(button)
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
func select_tab(key: String, animate := true, guided := false) -> void:
	if not guided and key in ["craft", "shop", "merchant", "towers", "armory"]:
		if not game.guide_gate("craft_tab" if key == "craft" else "shop"): return
	if animate:
		AudioDirector.emit_at(self, "ui.tab")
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
	if key == "shop" and animate:
		AudioDirector.emit_at(self, "world.merchant_hello")
		AudioDirector.emit_at(self, "ui.open")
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
		# HUD v3: craft and merchant share the granite band body (no per-tab panel art)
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
		if toast != null and toast.visible:
			status._fit_toast_width()


## Kept for bots/save tools: collapsed now means completely closed, with no handle.
func set_panel_collapsed(value: bool, _animate := true, persist := true) -> void:
	if value and merchant_panel != null and not game.structures.is_open() and (game.intros == null or not game.intros.holding()):
		game.merchants.leave(merchant_panel.merchant_id)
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
		if cap != null: cap.add_theme_color_override("font_color", Tokens.color("color.ink.800") if on else Tokens.color("color.bone.50"))
		if hk != null: hk.add_theme_color_override("font_color", Tokens.color("color.ink.800") if on else Tokens.color("color.stone.300"))
		if ic != null: ic.modulate = Tokens.color("color.ink.800") if on else Color.WHITE
	if toast != null and toast.visible:
		status._fit_toast_width()
	if merchant_panel != null:
		merchant_panel.is_open = not value and current_tab == "shop"
	if value:
		hide_tip(tip_owner)
		if table != null and table.picker.visible:
			table.picker.cancel()
		if craft_expanded != null and craft_expanded.visible:
			craft_expanded.close()
	if persist and changed_state and not game.is_tutorial():
		game.apply_setting("panel_collapsed", value)


func _intro() -> void:
	for c in root.get_children():
		if c is Control and c.has_meta("slide"):
			Motion.open(c)


# ------------------------------------------------------------------ interactions

func _build_drag_hint() -> void:
	drag_hint_panel = PanelContainer.new()
	drag_hint_panel.name = "DragHintChip"
	drag_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_hint_panel.visible = false
	drag_hint_panel.z_index = 20
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_hint_panel.add_child(hb)
	_drag_hint_lbl = S.label("", 13, S.RUNE.lightened(0.4), "bold")
	_drag_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(_drag_hint_lbl)
	_drag_hint_pill = RU.make_cost_pill("0", "rune/resource__icon__mana", "mana")
	_drag_hint_pill.visible = false
	hb.add_child(_drag_hint_pill)
	tip_layer.add_child(drag_hint_panel)


func _refresh_drag_hint() -> void:
	if drag_hint_panel == null or not is_instance_valid(drag_hint_panel):
		return
	if drag_hint == "":
		drag_hint_panel.visible = false
		return
	var sb: StyleBox = UISkin.box("chip_rune" if drag_hint_ok else "chip_bad").duplicate()
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	drag_hint_panel.add_theme_stylebox_override("panel", sb)
	_drag_hint_lbl.text = drag_hint
	_drag_hint_lbl.add_theme_color_override("font_color", S.RUNE.lightened(0.4) if drag_hint_ok else S.BAD)
	if _drag_hint_pill != null:
		var show_cost := drag_hint_cost > 0 and drag_hint_currency != ""
		_drag_hint_pill.visible = show_cost
		if show_cost:
			var ic: TextureRect = _drag_hint_pill.find_child("CostIcon", true, false)
			if ic != null:
				ic.texture = UISkin.tex("rune/resource__icon__mana-stone" if drag_hint_currency == "stones" else "rune/resource__icon__mana")
			var cl: Label = _drag_hint_pill.find_child("CostLabel", true, false)
			if cl != null:
				cl.text = RU.fmt_int(drag_hint_cost)
			var unaffordable: bool = (int(game.stones) < drag_hint_cost) if drag_hint_currency == "stones" else (float(game.mana) < float(drag_hint_cost))
			RU.style_cost_pill(_drag_hint_pill, "unaffordable" if unaffordable else "mana")
	drag_hint_panel.visible = true
	drag_hint_panel.reset_size()
	var sz: Vector2 = drag_hint_panel.get_combined_minimum_size()
	drag_hint_panel.size = sz
	var vp: Vector2 = ui_rect().size
	var bounds := Rect2(Vector2(8.0, 8.0), vp - Vector2(16.0, 16.0))
	var anchor_rect := Rect2(root.get_global_mouse_position() - Vector2(24.0, 24.0), Vector2(48.0, 48.0))
	if drag_hint_owner is Control and is_instance_valid(drag_hint_owner):
		var own: Control = drag_hint_owner
		if own != world_input:
			anchor_rect = tips._owner_rect(own)
		if is_instance_valid(right_panel) and right_panel.is_visible_in_tree() and right_panel.is_ancestor_of(own):
			bounds = tips._owner_rect(right_panel).grow(-10.0)
	var px := clampf(anchor_rect.get_center().x - sz.x * 0.5, bounds.position.x, maxf(bounds.position.x, bounds.end.x - sz.x))
	var py := anchor_rect.end.y + 8.0
	if py + sz.y > bounds.end.y:
		py = anchor_rect.position.y - sz.y - 8.0
	py = clampf(py, bounds.position.y, maxf(bounds.position.y, bounds.end.y - sz.y))
	var pos := Vector2(px, py).round()
	# Never sit underneath or collide with an open tooltip.
	if tip != null and tip.visible:
		var tr := tip.get_global_rect()
		var cr := Rect2(pos, sz)
		if cr.intersects(tr):
			var alt_y := anchor_rect.position.y - sz.y - 8.0
			if alt_y >= bounds.position.y and not Rect2(Vector2(pos.x, alt_y), sz).intersects(tr):
				pos.y = roundf(alt_y)
			elif tr.end.x + 8.0 + sz.x <= bounds.end.x:
				pos.x = roundf(tr.end.x + 8.0)
	drag_hint_panel.position = pos


func on_drag_start(source_kind := "") -> void:
	if source_kind == "socket":
		select_tab("craft", false)
	_drag_hint_from_drag = true
	drag_hint = ""
	drag_hint_owner = null
	drag_hint_cost = 0
	drag_hint_currency = ""
	_refresh_drag_hint()


func set_drag_hint(owner, text: String, ok := true, cost_amount := 0, cost_currency := "") -> void:
	drag_hint_owner = owner
	drag_hint = text
	drag_hint_ok = ok
	drag_hint_cost = cost_amount
	drag_hint_currency = cost_currency
	_refresh_drag_hint()


func clear_drag_hint(owner) -> void:
	if drag_hint_owner == owner:
		drag_hint_owner = null
		drag_hint = ""
		drag_hint_cost = 0
		drag_hint_currency = ""
		_drag_hint_from_drag = false
		_refresh_drag_hint()


# ------------------------------------------------------------------ rune structure (Craft tab middle)

## Which rune the structure view shows. "base" also shows the pending donors (as pending nodes: their effect is
## only described after crafting — no preview). Optional `ability` pre-selects that ability node.
# ------------------------------------------------------------------ tooltip

func inspect(node, src := {}) -> void:
	if not game.guide_gate("inspect_rune"): return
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


var _fx_dirty := false
var _shown_paused := false
var _shown_speed := -1.0


func _process(_dt: float) -> void:
	PerfS.begin("hud")
	_process_inner(_dt)
	PerfS.end("hud")


func _process_inner(_dt: float) -> void:
	var dt := Motion.real_delta(self)          # N4: real time, independent of pause and game speed
	# Runs after the camera rig, including paused zoom / Q-E turns.
	game.lanes.layout_bars()
	run_meta.step(dt)
	# root has an explicit scaled size now; follow a viewport that changed without signalling us (reparent, probes)
	if root != null and not root.size.is_equal_approx(ui_rect().size):
		_resize_ui()
	if _dirty or refresh_ui.needed():
		refresh(false)
	if _drag_hint_from_drag and not root.get_viewport().gui_is_dragging() and drag_hint_owner != null:
		drag_hint_owner = null
		drag_hint = ""
		drag_hint_cost = 0
		drag_hint_currency = ""
		_drag_hint_from_drag = false
		_refresh_drag_hint()
	elif drag_hint != "" and drag_hint_owner == world_input:
		_refresh_drag_hint()
	_update_live(dt)
	var free_slot: bool = not tower_card.visible and not (run_end != null and run_end.visible)
	damage_panel.visible = free_slot and damage_open
	if damage_key != null:
		damage_key.visible = free_slot and not damage_open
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
	# Loot feel v1 §6: a payout (gain >= 20 mana / >= 3 stones) counts up over ~0.6 s; spending and small gains stay quick
	var mana_rate := 4.5 if game.mana - shown_mana >= 20.0 else 8.0
	var stone_rate := 4.5 if float(game.stones) - shown_stones >= 3.0 else 8.0
	shown_mana = lerpf(shown_mana, game.mana, clampf(dt * mana_rate, 0.0, 1.0)) if dt > 0 else game.mana
	shown_stones = lerpf(shown_stones, float(game.stones), clampf(dt * stone_rate, 0.0, 1.0)) if dt > 0 else float(game.stones)
	status.update_counters(shown_mana, shown_stones)
	var shown_wave: int = game.wave + 1 if game.wave_state == "build" else maxi(game.wave, 1)
	var plaque_text: String = T.t("campaign_plaque", {"map": int(game.campaign.run.map_index), "wave": shown_wave}) + (" · " + T.t("campaign_boss") if not game.camps.roads_v1 and game.campaign.boss_wave(shown_wave) else "") if game.wave_state != "lost" else T.t("lost")
	# HUD v3: the medallion shows the number; the full map/wave/boss text stays as its tooltip
	wave_plaque_text = plaque_text
	status.wave_medal.tooltip_text = plaque_text
	status.update_wave(shown_wave, game.wave_state == "lost")
	status.update_boss(dt)
	HW.set_text(left_lbl, str(game.remaining() if game.wave_state != "build" else (0 if game.camps.roads_v1 else game.wave_plan_count(game.wave + 1))))
	var building: bool = game.wave_state == "build"
	if building != next_row.visible:
		next_row.visible = building
		if building: Motion.open(next_row)
	HW.set_text(next_lbl, T.t("remaining", {"s": ceili(game.countdown)}) if building and not game.manual_start() else "")
	status.update_director_fronts(building)
	if game.camps.roads_v1:
		_next_mix_wave = -1
	else:
		next_mix.visible = true
		var mix_wave: int = game.wave + 1 if building else maxi(game.wave, 1)
		if _next_mix_wave != mix_wave:
			_next_mix_wave = mix_wave
			status.fill_next_mix(game.wave_plan(mix_wave))
	if building:
		var bonus := roundi(game.early_call_bonus())
		var next_txt: String = T.t("wave_start_bonus", {"action": T.t("v8_start_wave"), "n": bonus}) if bonus > 0 else T.t("v8_start_wave")
		var icon: Texture2D = preload("res://ui/f2d.gd").icon_tight("ui", "mana", Color("#1E6FB8")) if bonus > 0 else null
		if start_btn.text != next_txt or start_btn.icon != icon:
			HW.set_text(start_btn, next_txt)
			start_btn.icon = icon
			status.layout_top_bar(ui_rect().size.x)
	if game.wave_state != _last_wave_state:
		if game.wave_state == "spawning":
			status.show_banner(T.t("campaign_boss_banner", {"n": game.camps.owner(game.wave) + 1}) if not game.camps.roads_v1 and game.campaign.boss_wave(game.wave) else T.t("wave_banner", {"n": game.wave}))
		elif game.wave_state == "build" and game.wave > 0:
			status.show_banner(T.t("wave_cleared"), S.GOOD)
		elif game.wave_state == "lost":
			status.show_banner(T.t("castle_fell"), S.BAD)
			if run_end != null: run_end.show_end()
		var mid: bool = game.wave_state in ["spawning", "fighting", "resolve", "travel"]
		save_btn.disabled = mid or game.is_tutorial()
		save_btn.tooltip_text = T.t("save_between_waves") if mid else ""
		_last_wave_state = game.wave_state
	if game.paused != _shown_paused or not is_equal_approx(game.speed, _shown_speed):
		_shown_paused = game.paused
		_shown_speed = game.speed
		status.update_speed()
	if game.selected_tower != null and is_instance_valid(game.selected_tower):
		var st = game.selected_tower
		var mr: float = game.economy.tower_mana_rate(st)
		HW.set_text(tower_dps, T.t("dps", {"n": RU.fmt_dec(game.tower_dps(st), 1)}) if st.rune != null else "")
		HW.set_text(tower_mana, T.t("mana_rate", {"n": RU.fmt_dec(mr, 1)}) if st.rune != null and mr >= 0.05 else "")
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
		status.update_toast(message)
		if message != "":
			Motion.open(toast, false)
			if not Motion.reduced_motion:
				toast.pivot_offset = toast.size * 0.5
				toast.scale = Motion.rest_scale(toast) * Motion.START_SCALE
				var toast_tw: Tween = toast.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				toast.set_meta("motion_tw", toast_tw)
				toast_tw.tween_property(toast, "scale", Motion.rest_scale(toast), Motion.OPEN)
	_toast_time = game.message_t
	if toast.visible:
		status._fit_toast_width()      # AU6: re-fit to the current gap (panels lay out after the message arrives)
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


func hud_tip_visible() -> bool:
	return tip != null and tip.visible


## Alt over a tower in the world (user 6 Dec notes: "Alt ile bakınca kuledeki rünün tüm özelliklerini inceleyebilelim"):
## the tower's rune opens its full tooltip at the cursor and Alt locks it, so its keywords can be followed as in the UI.
var _world_tip_anchor: Control

func _world_rune_tip() -> void:
	if game == null or menu_open or root.get_viewport().gui_get_hovered_control() != null:
		return
	var cell = game.mouse_cell()
	if cell == null:
		return
	var t = game.tower_at_cell(cell)
	if t == null or t.rune == null:
		return
	if _world_tip_anchor == null or not is_instance_valid(_world_tip_anchor):
		_world_tip_anchor = Control.new()
		_world_tip_anchor.name = "WorldTipAnchor"
		_world_tip_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_world_tip_anchor)
	_world_tip_anchor.size = Vector2(24, 24)
	_world_tip_anchor.global_position = root.get_global_mouse_position() - Vector2(12, 12)
	show_tip(tip_for(t.rune), _world_tip_anchor)


func show_tip(text: String, owner: Control) -> void:
	tips.show_tip(text, owner)


func tip_for(node) -> String:
	return tips.tip_for(node)


## Top tab / hotkey: the Merchant tab always shows the castle merchant; pressing it again on the castle closes.
func tab_pressed(key: String) -> void:
	if not game.guide_gate("craft_tab" if key == "craft" else "shop"): return
	if key == "shop" and merchant_panel != null and merchant_panel.merchant_id != "castle":
		game.merchants.leave(merchant_panel.merchant_id)
		merchant_panel.merchant_id = "castle"
		merchant_panel._stock_signature = ""
		select_tab("shop", false)
		return
	select_tab(key)


func open_merchant(id := "castle", guided := false) -> void:
	if not guided and not game.guide_gate("shop", {"id": id}): return
	if merchant_panel == null:
		return
	AudioDirector.emit_at(self, "world.merchant_hello")
	AudioDirector.emit_at(self, "ui.open")
	if merchant_panel.merchant_id != id: game.merchants.leave(merchant_panel.merchant_id)
	merchant_panel.merchant_id = id
	merchant_panel._stock_signature = ""
	select_tab("shop", false, guided)

func close_merchant() -> void:
	if current_tab == "shop" and not panel_collapsed:
		AudioDirector.emit_at(self, "ui.close")
	if merchant_panel != null: game.merchants.leave(merchant_panel.merchant_id)
	if merchant_panel != null:
		merchant_panel.is_open = false
	if current_tab == "shop":
		set_panel_collapsed(true)

func _input(event: InputEvent) -> void:
	if game.intros != null and game.intros.holding(): return
	if event is InputEventKey and event.keycode == KEY_ALT:
		if event.pressed and not event.echo and not hud_tip_visible():
			_world_rune_tip()
		tips.set_alt(event.pressed)
	if structure_decision != null and structure_decision.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				AudioDirector.emit_at(self, "ui.cancel")
				game.structures.cancel()
				structure_decision.refresh()
			# Let GUI focus navigation and explicit buttons work; consume world shortcuts here.
			if event.keycode not in [KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ALT]:
				get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if menu_open:
		if event.keycode == KEY_ESCAPE:
			AudioDirector.emit_at(self, "ui.cancel")
			if settings_open:
				show_settings(false)
			else:
				close_menu()
			get_viewport().set_input_as_handled()
		return
	if pack_stage != null and pack_stage.visible:
		# Center-screen exclusivity (user, 10 Dec): an open chest/pack panel cannot be
		# closed from outside (Esc included) — only its own Tut/Vazgeç flow resolves it,
		# and no other center panel opens over it (structures defer, see structures._open).
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
		return
	if craft_expanded != null and craft_expanded.visible:
		if event.keycode == KEY_ESCAPE:
			craft_expanded.close()
			get_viewport().set_input_as_handled()
		return
	if inspector != null and inspector.visible or table.picker.visible:
		return
	var K := preload("res://scripts/keybinds.gd")
	var act := K.action_of(event)
	if act in ["craft", "shop", "panel"]:
		if act == "panel":
			if not game.guide_gate("craft_tab" if current_tab == "craft" else "shop"): return
			set_panel_collapsed(not panel_collapsed)
		else:
			tab_pressed(act)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE:
		if not panel_collapsed and current_tab == "shop" and merchant_panel != null and merchant_panel.has_method("v3_in_replace_mode") and merchant_panel.v3_in_replace_mode():
			merchant_panel.v3_cancel_replace()
			get_viewport().set_input_as_handled()
		elif not panel_collapsed:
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
	menu_button = Button.new()
	menu_button.tooltip_text = T.t("menu_open")
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	RU.attach_button_fx(menu_button)
	menu_button.pressed.connect(open_menu)
	# HUD v3: a carved key closing the top-right band
	preload("res://ui/hudv3_parts.gd").set_active(menu_button, false)
	menu_button.icon = Kit.icon_tight("ui", "menu", Tokens.color("color.bone.50"))
	menu_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_button.expand_icon = true
	menu_button.add_theme_constant_override("icon_max_width", 24)
	menu_button.name = "MenuButton"
	menu_button.position = Vector2(404, 16)
	menu_button.size = Vector2(52, 44)
	_top_keys().add_child(menu_button)
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 80
	add_child(menu_layer)
	# Reparent the existing world-blocking veil above all ordinary HUD surfaces.
	veil.reparent(menu_layer)
	menu_modal = PanelContainer.new()
	menu_modal.theme = root.theme
	menu_modal.name = "MenuModal"
	menu_modal.add_theme_stylebox_override("panel", preload("res://ui/hudv3_parts.gd").body_like(V8.box("panel8")))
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
	var V3 := preload("res://ui/hudv3_parts.gd")
	V3.dress(menu_modal)   # HUD v3 modal: rune channel, corner keystones, side pips
	V3.place_close(menu_modal, close_menu, T.t("close"))
	menu_modal.visible = false
	_build_settings_modal()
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
	var scroll: ScrollContainer = menu_modal.get_child(0)
	var panel_height: float = menu_modal.get_theme_stylebox("panel").get_minimum_size().y
	scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, maxf(0.0, vp.y - 64.0 - panel_height))
	var h: float = minf(menu_modal.get_combined_minimum_size().y, vp.y - 64.0)   # hug the rows (round-1 critique)
	menu_modal.size = Vector2(width, h)
	menu_modal.position = ((vp - menu_modal.size) * 0.5).round()


## Settings (6 Dec overhaul): the shared tabbed Settings screen (ui/settings_view.gd), the same view the main menu
## opens. The pause menu's Settings key swaps the menu for it; Close / Esc returns to the pause menu.
func _build_settings_modal() -> void:
	var view = preload("res://ui/settings_view.gd").new()
	view.persistent = true
	menu_layer.add_child(view)
	view.setup("game", func(key): return game.settings.get(key), func(key, value): game.apply_setting(key, value),
		{"tutorial": game.is_tutorial(), "dev_btn": func(): game.exit_dev_map() if game.dev_map else game.enter_dev_map(),
			"dev_label": T.t("dev_exit") if game.dev_map else T.t("dev_enter"), "dev_active": game.dev_map})
	view.closed.connect(func():
		if settings_open: show_settings(false))
	view.visible = false
	settings_modal = view


func show_settings(on: bool) -> void:
	if settings_modal == null:
		return
	if settings_open != on:
		AudioDirector.emit_at(self, "ui.open" if on else "ui.close")
	settings_open = on
	if on and menu_open:
		settings_modal.select_tab(settings_modal.tab)       # every control re-reads its value
	settings_modal.visible = on and menu_open
	if menu_open:
		menu_modal.visible = not on
	if not on:
		_layout_menu()


func _text_height(label: Label, width: float) -> float:
	return ceilf(label.get_theme_font("font").get_multiline_string_size(label.text,
		HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, width), label.get_theme_font_size("font_size")).y)

## Settings › Controls rebinding: the tab key badges follow the player's keys.
func sync_hotkeys() -> void:
	var K := preload("res://scripts/keybinds.gd")
	for n in root.find_children("HotkeyBadge", "Label", true, false):
		if n.has_meta("action"):
			n.text = K.label(K.code(str(n.get_meta("action"))))


func open_menu() -> void:
	if not game.guide_gate("menu"): return
	if structure_decision != null and structure_decision.visible:
		return
	if menu_modal == null or menu_open:
		return
	tips.close_all()
	set_panel_collapsed(true)
	AudioDirector.emit_at(self, "ui.open")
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
	AudioDirector.emit_at(self, "ui.close")
	menu_open = false
	veil.visible = false
	if settings_open:
		show_settings(false)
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
