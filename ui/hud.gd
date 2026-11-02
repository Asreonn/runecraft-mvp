extends CanvasLayer
## RuneCraft HUD v4 — every texture is a Penpot export (page "HUD v3 · Stone", boards "rcui / *").
##  top-left   : naked bars (castle HP, mana, mana stone) — no panel behind them
##  top-centre : big wave counter "W3" + enemies-left chip + naked pause / 1× 2× 3× stones;
##               between waves a small row underneath: "Remaining 12s" + "Start now"
##  right      : tabbed stone panel — CRAFT (rune table + inventory) · TOWERS (armory + merchant) ·
##  menu       : independent centered pause modal (resume, settings, save, load, quit)
##  bottom-left: selected tower card
## All UI motion runs in real time (game speed only scales the simulation).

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

const PANEL_X := 1464
const PANEL_W := 440
const PAD := 26

var game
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
var panel_collapsed := false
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
var inv_grid: GridContainer
var inv_title: Label
var inv_count: Label
var inv_bar
var inv_slots: Array = []
var sel_inv := -1
var armory_slots: Array = []
var armory_grid: GridContainer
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
	fx_layer.draw.connect(_draw_fx)
	fx_canvas = CanvasLayer.new()
	fx_canvas.layer = 90
	add_child(fx_canvas)
	fx_canvas.add_child(fx_layer)
	shown_mana = game.mana
	shown_stones = game.stones
	game.changed.connect(func(): _dirty = true)     # coalesced: at most one refresh per frame
	select_tab("craft", false)
	merchant_panel = preload("res://ui/merchant_panel.gd").new()
	root.add_child(merchant_panel)
	merchant_panel.setup(self)
	pack_stage = preload("res://ui/pack_stage.gd").new()
	root.add_child(pack_stage)
	pack_stage.setup(self)
	refresh()
	_intro()
	set_panel_collapsed(bool(game.settings.get("panel_collapsed", false)), false, false)


# ------------------------------------------------------------------ helpers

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
	var holder := Control.new()
	right_panel = holder
	holder.name = "RightPanel"
	# anchored to the right edge so wider / narrower screens keep the panel flush (1920×1080 is the reference)
	holder.anchor_left = 1.0; holder.anchor_right = 1.0; holder.anchor_top = 0.0; holder.anchor_bottom = 1.0
	holder.offset_left = -PANEL_W - 16; holder.offset_right = -16; holder.offset_top = 16; holder.offset_bottom = -16
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	panel_handle = HW.btn("", "btn", Vector2(32, 64), "", func(): set_panel_collapsed(not panel_collapsed))
	panel_handle.name = "PanelHandle"
	panel_handle.position = Vector2(-32, 84)
	panel_handle.focus_mode = Control.FOCUS_NONE
	holder.add_child(panel_handle)
	var panel := Panel.new()                  # Penpot panel art as a 9-slice, so the panel follows the screen height
	panel.add_theme_stylebox_override("panel", UISkin.box("panel_right", Vector4(40, 40, 40, 40)))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_top = 40
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	holder.add_child(panel)
	var group := ButtonGroup.new()
	var i := 0
	for k in [["craft", T.t("tab_craft"), "craft"], ["shop", T.t("tab_towers"), "shop"]]:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.text = k[1]
		b.icon = UISkin.tex("icon_" + k[2])
		b.expand_icon = true
		b.custom_minimum_size = Vector2(140, 44)
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_constant_override("h_separation", 8)
		b.add_theme_stylebox_override("normal", UISkin.box("tab_idle", Vector4(-1, -1, -1, -1), Vector4(14, 8, 14, 4)))
		b.add_theme_stylebox_override("hover", UISkin.box("tab_hover", Vector4(-1, -1, -1, -1), Vector4(14, 6, 14, 4)))
		b.add_theme_stylebox_override("pressed", UISkin.box("tab_active", Vector4(-1, -1, -1, -1), Vector4(14, 2, 14, 6)))
		b.add_theme_stylebox_override("hover_pressed", UISkin.box("tab_active", Vector4(-1, -1, -1, -1), Vector4(14, 2, 14, 6)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_font_override("font", S.font("head"))
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", S.TRIM_LIGHT)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_pressed_color", Color("#24232A"))
		b.add_theme_color_override("font_hover_pressed_color", Color("#24232A"))
		b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		b.add_theme_constant_override("outline_size", 3)
		b.position = Vector2(i * 148, 0)
		b.size = Vector2(140, 44)
		var key: String = k[0]
		b.pressed.connect(func(): select_tab(key))
		holder.add_child(b)
		tabs[key] = b
		i += 1
	var content := Rect2(PAD, 40 + PAD, PANEL_W - 2 * PAD, 1008 - 2 * PAD)
	pages["craft"] = craft_ui._craft_page(content)
	pages["shop"] = _shop_entry_page(content)
	for k in pages:
		holder.add_child(pages[k])


func _page(content: Rect2) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = content.position.x
	v.offset_top = content.position.y
	v.offset_right = -PAD
	v.offset_bottom = -PAD
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func select_tab(key: String, animate := true) -> void:
	if key == "menu":   # public bot/dev API retained; menu is no longer a tab
		open_menu()
		return
	close_menu()
	set_panel_collapsed(false, animate)
	if merchant_panel != null and merchant_panel.is_open:
		close_merchant()
	current_tab = key
	tabs[key].button_pressed = true
	for k in tabs:
		var p: Control = pages[k]
		var on: bool = k == key
		if on and not p.visible and animate:
			p.modulate.a = 0.0
			p.offset_left = PAD + 18
			p.offset_right = -PAD + 18
			var tw := create_tween().set_parallel(true)
			tw.tween_property(p, "modulate:a", 1.0, 0.16)
			tw.tween_property(p, "offset_left", float(PAD), 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(p, "offset_right", float(-PAD), 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		p.visible = on
	_dirty = true


## Only the right panel moves; world/camera/centre anchors always use the whole viewport.
func set_panel_collapsed(value: bool, animate := true, persist := true) -> void:
	var changed_state := panel_collapsed != value
	panel_collapsed = value
	if right_panel == null:
		return
	if _panel_slide != null and _panel_slide.is_running():
		_panel_slide.kill()
	var left := 0.0 if value else -float(PANEL_W) - 16.0
	var right := float(PANEL_W) if value else -16.0
	if animate and changed_state:
		_panel_slide = create_tween().set_parallel(true)
		_panel_slide.tween_property(right_panel, "offset_left", left, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_panel_slide.tween_property(right_panel, "offset_right", right, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		right_panel.offset_left = left
		right_panel.offset_right = right
	panel_handle.text = "‹" if value else "›"
	panel_handle.tooltip_text = T.t("panel_expand" if value else "panel_collapse")
	if value:
		close_merchant()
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
		select_tab("craft")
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

func burst_at(p: Vector2, c := S.RUNE) -> void:
	for i in 18:
		var a := TAU * i / 18.0 + randf() * 0.3
		ui_sparks.append({"p": p, "v": Vector2(cos(a), sin(a)) * randf_range(80, 220), "t": 0.0, "life": randf_range(0.35, 0.6), "c": c})


func _draw_fx() -> void:
	var spark := UISkin.tex("vfx_spark")
	for s in ui_sparks:
		var u: float = s.t / s.life
		var sz := 14.0 * (1.0 - u) + 4.0
		fx_layer.draw_texture_rect(spark, Rect2(s.p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(s.c, 1.0 - u))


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
	if force:
		_update_live(0.0)


const C_SPEED_ON := Color("#8A6420")
const C_SPEED_OFF := Color("#1E1D24")
var _fx_dirty := false
var _shown_paused := false
var _shown_speed := -1.0


func _process(dt: float) -> void:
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
			sp.v *= 0.92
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
	HW.set_text(wave_lbl, ("W%d" % maxi(game.wave, 1)) if game.wave_state != "lost" else T.t("lost"))
	HW.set_text(left_lbl, str(game.remaining() if game.wave_state != "build" else game.wave_plan_count(game.wave + 1)))
	var building: bool = game.wave_state == "build"
	if building != next_row.visible:
		next_row.visible = building
		if building:
			next_row.modulate.a = 0.0
			create_tween().tween_property(next_row, "modulate:a", 1.0, 0.3)
	if building:
		HW.set_text(next_lbl, T.t("remaining", {"s": ceili(game.countdown)}))
	if game.wave_state != _last_wave_state:
		if game.wave_state == "spawning":
			status.show_banner(T.t("wave_banner", {"n": game.wave}))
		elif game.wave_state == "build" and game.wave > 0:
			status.show_banner(T.t("wave_cleared"), S.GOOD)
		elif game.wave_state == "lost":
			status.show_banner(T.t("castle_fell"), S.BAD)
		var mid: bool = game.wave_state in ["spawning", "fighting"]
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
	HW.set_text(toast, game.message if game.message_t > 0.0 else "")
	toast.modulate.a = clampf(game.message_t, 0.0, 1.0)

# ------------------------------------------------------------------ forwarders (public API kept on hud)

func hide_tip(owner: Control) -> void:
	tips.hide_tip(owner)


func show_banner(t: String, c := S.TRIM_LIGHT) -> void:
	status.show_banner(t, c)


func show_structure_of(which: String, ability := "") -> void:
	set_panel_collapsed(false)
	select_tab("craft")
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

func open_merchant(id := "castle") -> void:
	set_panel_collapsed(false)
	if merchant_panel == null:
		return
	close_menu()
	merchant_panel.open_panel(id)

func close_merchant() -> void:
	if merchant_panel != null:
		merchant_panel.close_panel()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_ALT:
		tips.set_alt(event.pressed)
	if menu_open:
		if event is InputEventKey:
			if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
				close_menu()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		if inspector != null and inspector.visible:
			return
		if pack_stage != null and pack_stage.visible:
			return
		set_panel_collapsed(not panel_collapsed)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if pack_stage != null and pack_stage.visible:
			pack_stage.request_close()
			get_viewport().set_input_as_handled()
		elif merchant_panel != null and merchant_panel.is_open:
			close_merchant()
			get_viewport().set_input_as_handled()
		elif inspector.visible or table.picker.visible:
			return
		elif game.selected_tower != null or game.selected_body >= 0:
			return   # existing game Esc cancels selection first
		else:
			open_menu()
			get_viewport().set_input_as_handled()


## Animate an already delivered item. Storage changes happen synchronously before this cosmetic feedback.
func animate_purchase(item: Dictionary, source: Control) -> void:
	var armory: bool = item.has("tower") or item.has("passive")
	var key := "shop" if armory else "craft"
	var bag: Array = game.armory if armory else game.inventory
	var slots: Array = armory_slots if armory else inv_slots
	var index := -1
	for i in bag.size():
		if is_same(bag[i], item):
			index = i
			break
	if index < 0:
		index = bag.find(item)
	var start: Vector2 = source.get_global_rect().get_center()
	var target: Control = panel_handle if panel_collapsed else tabs[key]
	var shown: bool = not panel_collapsed and current_tab == key and (merchant_panel == null or not merchant_panel.is_open) and (pack_stage == null or not pack_stage.visible)
	if shown and index >= 0 and index < slots.size():
		target = slots[index]
		if key == "shop":
			var parent := target.get_parent()
			while parent != null and not parent is ScrollContainer:
				parent = parent.get_parent()
			if parent is ScrollContainer:
				parent.ensure_control_visible(target)
	else:
		flash_tab(key)
	var ghost = Slot.new(game, "flight", -1, Vector2(52, 52))
	ghost.set_node(item.duplicate(true))
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.position = start - Vector2(26, 26)
	ghost.size = Vector2(52, 52)
	fx_layer.add_child(ghost)
	var dest: Vector2 = target.get_global_rect().get_center() - Vector2(26, 26)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ghost, "position", dest, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "scale", Vector2(0.65, 0.65), 0.34)
	tw.chain().tween_callback(ghost.queue_free)


func flash_tab(key: String) -> void:
	if _tab_flashes.has(key) and _tab_flashes[key].is_valid():
		_tab_flashes[key].kill()
	var button: Control = tabs[key]
	var tw := create_tween()
	_tab_flashes[key] = tw
	for i in 2:
		tw.tween_property(button, "modulate", Color(1.7, 1.45, 1.9), 0.12)
		tw.tween_property(button, "modulate", Color.WHITE, 0.2)


## Independent modal: reusable when the right panel is replaced by drawers.
func _build_menu() -> void:
	menu_button = HW.btn("", "btn", Vector2(44, 40), "menu", open_menu)
	menu_button.name = "MenuButton"
	menu_button.tooltip_text = T.t("menu_open")
	menu_button.anchor_left = 1.0
	menu_button.anchor_right = 1.0
	menu_button.offset_left = -PANEL_W - 72
	menu_button.offset_right = -PANEL_W - 28
	menu_button.offset_top = 16
	menu_button.offset_bottom = 56
	root.add_child(menu_button)
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 80
	add_child(menu_layer)
	# Reparent the existing world-blocking veil above all ordinary HUD surfaces.
	veil.reparent(menu_layer)
	menu_modal = PanelContainer.new()
	menu_modal.theme = root.theme
	menu_modal.name = "MenuModal"
	menu_modal.add_theme_stylebox_override("panel", UISkin.box("panel_float", Vector4(34, 34, 34, 34), Vector4(32, 28, 32, 28)))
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
	var vp: Vector2 = root.get_viewport_rect().size
	menu_modal.size = Vector2(minf(520, vp.x - 32), minf(850, vp.y - 64))
	menu_modal.position = ((vp - menu_modal.size) * 0.5).round()

func open_menu() -> void:
	if menu_modal == null or menu_open:
		return
	tips.close_all()
	close_merchant()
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
	if menu_open:
		get_viewport().set_input_as_handled()
