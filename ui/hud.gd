extends CanvasLayer
## RuneCraft HUD v8 — Penpot floating plaques and one closed-by-default side panel.
## Craft owns the workbench and both inventories; Merchant shares the same shell.
## The camera always uses the full viewport. Menu and paid-pack ritual are independent modals.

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
const Fx := preload("res://ui/ui_fx.gd")
const PANEL_X := 1292
const PANEL_W := 604
const PAD := 26
const TAB_GAP := 6.0

var game
## The whole HUD is designed at 80 % of its authored 1920 × 1080 coordinates (user, 2026-11-04: "remove the UI scale
## setting from the game and the code; design the UI like this, default 80 %"). Not a setting: one fixed design size.
const DESIGN_SCALE := 0.8
var ui_scale_factor := DESIGN_SCALE   # read-only mirror of DESIGN_SCALE for code that maps screen <-> HUD points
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
var _tab_flashes := {}
var table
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
var veil: ColorRect
var menu_button: Button
var menu_modal: PanelContainer
var menu_layer: CanvasLayer
var menu_open := false
var _menu_focus: Control
# tower card
var camp_inspector
var tower_card: Control
var tower_ring: Control                 # the selected tower's options, around the tower in the world (tower_ring.gd)
var counters: Dictionary = {}           # top-left stock counters: key -> [number label, small label]
var castle_bar: Control                 # castle HP bar above the castle (castle_bar.gd)
var sock_slot
var tower_name: Label
var tower_info: Label
var tower_dps: Label
var tower_mana: Label
# misc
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
	tower_ring = preload("res://ui/tower_ring.gd").new(); root.add_child(tower_ring); tower_ring.setup(self)
	var fps := preload("res://ui/fps_label.gd").new(); root.add_child(fps); fps.setup(game)
	_veil()
	status._top_left()
	status._top_center()
	_right_panel()
	card_ui._tower_card()
	camp_inspector = preload("res://ui/camp_inspector.gd").new()
	card_ui.margin.add_child(camp_inspector)
	camp_inspector.setup(game)
	status._toast()
	status._banner()
	inspector = RuneInspector.new(game, self)
	root.add_child(inspector)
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
	_fit_panel()
	_layout_menu()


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
	preload("res://ui/stone_decor.gd").attach(panel, "moss", "right_panel")   # moss along the big panel's edges (AN1)
	var i := 0
	# Tabs always share the full width from the panel's left edge to the menu button, however many there are.
	var tab_keys := ["craft", "shop"]
	var tab_w: float = floorf((PANEL_W - 46.0 - TAB_GAP * tab_keys.size()) / tab_keys.size())
	for key in tab_keys:
		var button := HW.btn("", "btn", Vector2(tab_w, 46), "", func(): tab_pressed(key))
		button.name = "Tab_" + key
		button.toggle_mode = true
		button.anchor_left = 1.0
		button.anchor_right = 1.0
		button.offset_left = -PANEL_W - 24 + i * (tab_w + TAB_GAP)
		button.offset_right = button.offset_left + tab_w
		button.offset_top = V8.TOP_EDGE - V8.TOP_AIR.tab
		button.offset_bottom = button.offset_top + 46
		for state in ["normal", "hover"]:
			button.add_theme_stylebox_override(state, V8.box("tab12_off", 14))   # repeats across, never stretched
		for state in ["pressed", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(state, V8.box("tab12_on", 14))
		# Both Penpot tab faces are light stone; selection is the engraved underline.
		for state in ["font_color", "font_hover_color", "font_focus_color"]:
			button.add_theme_color_override(state, V8.DEEP)
		for state in ["font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, V8.INK)
		button.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.0))
		button.add_theme_font_override("font", S.font("head"))
		var glyph := HW.icon("craft" if key == "craft" else "shop", 20)
		glyph.name = "TabIcon"
		glyph.position = Vector2(10, 13)
		glyph.modulate = V8.DEEP
		button.add_child(glyph)
		var caption := S.label(T.t("v8_tab_" + key).get_slice(" (", 0), 13, V8.DEEP, "bold")
		caption.name = "TabCaption"
		caption.clip_text = true
		caption.position = Vector2(38, 14)
		caption.size = Vector2(tab_w - 38 - 36, 20)
		button.add_child(caption)
		var badge := HW.tex_rect("hud8_hotkey", Vector2(20, 18))
		badge.name = "HotkeyBadge"
		badge.position = Vector2(tab_w - 30, 13)
		var hotkey := S.label("C" if key == "craft" else "B", 9, S.GOLD, "bold")
		hotkey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hotkey.position = Vector2(0, 1)
		hotkey.size = Vector2(20, 16)
		badge.add_child(hotkey)
		button.add_child(badge)

		root.add_child(button)
		tabs[key] = button
		i += 1
	var content := Rect2(PAD, PAD, PANEL_W - 2 * PAD, 928)
	pages["craft"] = craft_ui._craft_page(content)
	pages["shop"] = _page(content)
	for key in ["craft", "shop"]:
		right_panel.add_child(pages[key])
		pages[key].minimum_size_changed.connect(_fit_panel.call_deferred)


func _page(content: Rect2) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = content.position.x
	page.offset_top = content.position.y
	page.offset_right = -PAD
	page.offset_bottom = -PAD
	page.add_theme_constant_override("separation", 8)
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
	_dirty = true


func _fit_panel() -> void:
	if right_panel != null and pages.has(current_tab):
		var page: Control = pages[current_tab]
		var art := right_panel.get_node("PanelArt")
		var texture_key := "hud8_craft_panel" if current_tab == "craft" else ("hud8_merchant_panel" if merchant_panel == null or merchant_panel.merchant_id == "castle" else "hud8_travel_panel")
		if art.get_meta("texture_key", "") != texture_key:
			art.add_theme_stylebox_override("panel", V8.box(texture_key))
			art.set_meta("texture_key", texture_key)
		# always down to the shared bottom line of the tower card (user, 2026-11-04: "the right panel's bottom aligned
		# with the inspect panel's bottom; gaps are fine — artifacts and more runes will come")
		right_panel.offset_bottom = ui_rect().size.y - 24.0


## Kept for bots/save tools: collapsed now means completely closed, with no handle.
func set_panel_collapsed(value: bool, _animate := true, persist := true) -> void:
	if value and merchant_panel != null and not game.structures.is_open(): game.merchants.leave(merchant_panel.merchant_id)
	var changed_state: bool = panel_collapsed != value
	panel_collapsed = value
	if right_panel == null:
		return
	right_panel.visible = not value
	if not value:
		_fit_panel()
	for key in tabs:
		tabs[key].button_pressed = not value and key == current_tab
	if merchant_panel != null:
		merchant_panel.is_open = not value and current_tab == "shop"
	if value:
		hide_tip(tip_owner)
		if table != null and table.picker.visible:
			table.picker.cancel()
	if persist and changed_state:
		game.apply_setting("panel_collapsed", value)


func _intro() -> void:
	var i := 0
	for c in root.get_children():
		if c.has_meta("slide") or c == tower_card:
			var off: Vector2 = c.get_meta("slide", Vector2(0, 24))
			c.modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			if c == tower_card: c.set_meta("intro_tween", tw)
			tw.tween_property(c, "modulate:a", 1.0, 0.45).set_delay(0.08 * i)
			# slide by the anchor-relative offsets, never by `position`: assigning position bakes the parent size of that
			# moment into the offsets, and a later window resize then left anchored panels (the tower card) off screen
			for side in ["offset_left", "offset_right", "offset_top", "offset_bottom"]:
				var d: float = off.x if side in ["offset_left", "offset_right"] else off.y
				if d == 0.0:
					continue
				var v: float = c.get(side)
				c.set(side, v + d)
				tw.tween_property(c, side, v, 0.5).set_delay(0.08 * i).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			i += 1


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
	if node == null or node.has("passive") or node.has("tower"):
		return
	tips.close_all()
	inspector.show_rune(node, src)


## Shared own-effect-first tooltips, decorated from the keyword glossary and clamped by hud_tooltip.gd.
# ------------------------------------------------------------------ UI sparks

## A landing flash + ring, then a short spray of sparks that slow down (grade-up, arrivals).
func burst_at(p: Vector2, c := S.RUNE) -> void:
	Fx.land(fx_layer, p, c, 72.0)
	for i in 14:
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
		wave_lbl.clip_text = true
		wave_lbl.custom_minimum_size.x = 170.0
		var plaque_font_size: int = 22
		while plaque_font_size > 10 and wave_lbl.get_theme_font("font").get_string_size(plaque_text, HORIZONTAL_ALIGNMENT_LEFT, -1, plaque_font_size).x > 170.0:
			plaque_font_size -= 1
		wave_lbl.add_theme_font_size_override("font_size", plaque_font_size)
		HW.set_text(wave_lbl, plaque_text)
	HW.set_text(left_lbl, str(game.remaining() if game.wave_state != "build" else game.wave_plan_count(game.wave + 1)))
	var building: bool = game.wave_state == "build"
	if building != next_row.visible:
		next_row.visible = building
		if building:
			next_row.modulate.a = 0.0
			create_tween().tween_property(next_row, "modulate:a", 1.0, 0.3)
	HW.set_text(next_lbl, T.t("remaining", {"s": ceili(game.countdown)}) if building else "")
	if game.wave_state != _last_wave_state:
		if game.wave_state == "spawning":
			status.show_banner(T.t("campaign_boss_banner", {"n": game.camps.owner(game.wave) + 1}) if game.campaign.boss_wave(game.wave) else T.t("wave_banner", {"n": game.wave}))
		elif game.wave_state == "build" and game.wave > 0:
			status.show_banner(T.t("wave_cleared"), S.GOOD)
		elif game.wave_state == "lost":
			status.show_banner(T.t("castle_fell"), S.BAD)
		var mid: bool = game.wave_state in ["spawning", "fighting", "travel"]
		save_btn.disabled = mid
		save_btn.tooltip_text = T.t("save_between_waves") if mid else ""
		_last_wave_state = game.wave_state
	if game.paused != _shown_paused or not is_equal_approx(game.speed, _shown_speed):
		_shown_paused = game.paused
		_shown_speed = game.speed
		ctrl_btns[0].icon = UISkin.tex("icon_play" if game.paused else "icon_pause")
		for i in range(1, 4):
			var on: bool = not game.paused and is_equal_approx(game.speed, float(i))
			var b: Button = ctrl_btns[i]
			for k in ["font_color", "font_hover_color"]:
				b.add_theme_color_override(k, C_SPEED_ON if on else C_SPEED_OFF)
	if game.selected_tower != null and is_instance_valid(game.selected_tower):
		var st = game.selected_tower
		var mr: float = game.economy.tower_mana_rate(st)
		HW.set_text(tower_dps, T.t("dps", {"n": "%.1f" % game.tower_dps(st)}) if st.rune != null else "")
		HW.set_text(tower_mana, T.t("mana_rate", {"n": "%.1f" % mr}) if st.rune != null and mr >= 0.05 else "")
		tower_mana.visible = tower_mana.text != ""
	camp_inspector.refresh()
	HW.set_text(toast, game.message if game.message_t > 0.0 else "")
	# fully opaque, then a short final fade (a long partial-alpha fade shows the outline through the glyphs)
	toast.modulate.a = clampf(game.message_t / 0.35, 0.0, 1.0)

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


func _shop_entry_page(content: Rect2) -> Control:
	var v := _page(content)
	preload("res://ui/hud_armory.gd").build(self, v)
	return v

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
	var bag: Array = game.armory if item.has("tower") or item.has("passive") else game.inventory
	var slots: Array = armory_slots if item.has("tower") or item.has("passive") else inv_slots
	var index: int = bag.find(item)
	if not panel_collapsed and current_tab == "craft" and index >= 0 and index < slots.size():
		target = slots[index]
	else:
		flash_tab("craft")
	# the bought item's light arcs to where it went and lands there (rune: its grade light; armory: gold)
	var col: Color = Fx.grade_light(int(item.get("grade", 1))) if item.has("rune") and not item.has("passive") else S.GOLD
	var from: Vector2 = source.get_global_rect().get_center()
	var to: Vector2 = target.get_global_rect().get_center()
	var feedback := Control.new()
	feedback.name = "PurchaseFeedback"
	feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(feedback)
	Fx.bolt(feedback, from, to, col, 0.5, 0.0, -minf(80.0, from.distance_to(to) * 0.25))
	var tween := create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(func():
		Fx.land(fx_layer, to, col, 56.0)
		if target is Slot:
			Fx.pop(target, 0.14))
	tween.tween_interval(0.4)
	tween.tween_callback(feedback.queue_free)


func flash_tab(key: String) -> void:
	if _tab_flashes.has(key) and _tab_flashes[key].is_valid():
		_tab_flashes[key].kill()
	var button: Control = tabs[key]
	var tw := create_tween()
	_tab_flashes[key] = tw
	for i in 2:
		tw.tween_property(button, "modulate", Color(1.55, 1.4, 1.1), 0.12)   # warm rune light, not violet
		tw.tween_property(button, "modulate", Color.WHITE, 0.2)


## Independent modal: reusable when the right panel is replaced by drawers.
func _build_menu() -> void:
	menu_button = HW.btn("", "btn", Vector2(46, 46), "menu", open_menu)
	menu_button.name = "MenuButton"
	menu_button.tooltip_text = T.t("menu_open")
	menu_button.anchor_left = 1.0
	menu_button.anchor_right = 1.0
	menu_button.offset_left = -70
	menu_button.offset_right = -24
	menu_button.offset_top = V8.TOP_EDGE - V8.TOP_AIR.button
	menu_button.offset_bottom = menu_button.offset_top + 46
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

func _layout_menu() -> void:
	if menu_modal == null:
		return
	var vp: Vector2 = ui_rect().size
	menu_modal.size = Vector2(minf(520, vp.x - 32), minf(850, vp.y - 64))
	menu_modal.position = ((vp - menu_modal.size) * 0.5).round()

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
	menu_modal.visible = true
	_layout_menu()
	game.set_menu_pause(true)
	var resume: Button = pages["menu"].get_child(1)
	resume.grab_focus()

func close_menu() -> void:
	if not menu_open:
		return
	menu_open = false
	veil.visible = false
	menu_modal.visible = false
	game.set_menu_pause(false)
	if is_instance_valid(_menu_focus):
		_menu_focus.grab_focus()
	else:
		menu_button.grab_focus()


func _unhandled_input(_event: InputEvent) -> void:
	if menu_open or (structure_decision != null and structure_decision.visible):
		get_viewport().set_input_as_handled()
