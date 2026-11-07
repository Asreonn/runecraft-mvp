extends Control
## One presentation for structure, reveal and Seraph decisions. The controller owns pause and all transactions.
## Only existing Penpot panel/button/icon textures are used; the scrim follows the menu modal.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")

var game
var panel: PanelContainer
var options: Array[Button] = []
var confirm_button: Button
var cancel_button: Button
var title_label: Label
var line_label: Label
var option_grid: GridContainer
var option_scroll: ScrollContainer
var selected := -1
var _signature := ""
var _focus_before: Control


func setup(g) -> void:
	game = g
	name = "StructureDecision"
	theme = game.hud.root.theme
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.color = Color(0.03, 0.03, 0.05, 0.72)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	panel = PanelContainer.new()
	panel.name = "DecisionPanel"
	panel.add_theme_stylebox_override("panel", UISkin.box("panel8", Vector4(24, 24, 24, 24), Vector4(32, 28, 32, 28)))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	panel.add_child(stack)
	title_label = S.label("", 26, V8.GOLD, "head")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(title_label)
	line_label = S.label("", 16, V8.INK)
	line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(line_label)
	option_scroll = ScrollContainer.new()
	option_scroll.name = "OptionsScroll"
	option_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	option_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(option_scroll)
	option_grid = GridContainer.new()
	option_grid.name = "DecisionOptions"
	option_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option_grid.add_theme_constant_override("h_separation", 12)
	option_grid.add_theme_constant_override("v_separation", 12)
	option_scroll.add_child(option_grid)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	stack.add_child(actions)
	confirm_button = HW.btn(T.t("structure_confirm"), "btn_gold", Vector2(180, 48), "", _confirm)
	confirm_button.name = "DecisionConfirm"
	confirm_button.focus_mode = Control.FOCUS_ALL
	actions.add_child(confirm_button)
	cancel_button = HW.btn(T.t("structure_cancel"), "btn", Vector2(180, 48), "", _cancel)
	cancel_button.name = "DecisionCancel"
	cancel_button.focus_mode = Control.FOCUS_ALL
	actions.add_child(cancel_button)
	game.hud.root.resized.connect(_layout)
	visible = false
	_layout()
	refresh()


func _layout() -> void:
	if panel == null: return
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = game.hud.ui_rect().size
	var extent := Vector2(minf(820.0, maxf(280.0, size.x - 40.0)), minf(650.0, maxf(260.0, size.y - 48.0)))
	panel.size = extent
	panel.position = ((size - panel.size) * 0.5).round()
	option_grid.columns = mini(maxi(1, options.size()), 3 if extent.x >= 780 else (2 if extent.x >= 550 else 1))
	# Header/line/actions remain outside the scroll; even a long rune list stays inside the panel.
	# The VBox allocates the remaining height; a derived minimum can force the panel
	# larger than its centered extent after the container layout pass.
	option_scroll.custom_minimum_size.y = 100.0
	for button: Button in [confirm_button, cancel_button]:
		button.custom_minimum_size.x = minf(180.0, maxf(80.0, (extent.x - 80.0) * 0.5))
	for option: Button in options:
		option.custom_minimum_size.x = maxf(0.0, (extent.x - 64.0 - 12.0 * (option_grid.columns - 1)) / option_grid.columns - 12.0)


func refresh() -> void:
	if game == null or game.structures == null: return
	var view: Dictionary = game.structures.decision_view()
	if not game.structures.is_open() or view.is_empty():
		if visible and is_instance_valid(_focus_before): _focus_before.grab_focus()
		visible = false
		_signature = ""
		return
	var signature := var_to_str(view)
	if signature == _signature: return
	if not visible:
		_focus_before = get_viewport().gui_get_focus_owner()
		game.hud.tips.close_all()
	_signature = signature
	selected = -1
	for old: Node in option_grid.get_children():
		option_grid.remove_child(old)
		old.queue_free()
	options.clear()
	title_label.text = str(view.get("title", ""))
	line_label.text = str(view.get("line", ""))
	line_label.visible = not line_label.text.is_empty()
	confirm_button.text = str(view.get("confirm_text", T.t("structure_confirm")))
	cancel_button.text = str(view.get("cancel_text", T.t("structure_cancel")))
	cancel_button.visible = bool(view.get("cancel", false))
	for i: int in view.get("options", []).size():
		var row: Dictionary = view.options[i]
		var button := _option(row, i)
		option_grid.add_child(button)
		options.append(button)
	confirm_button.disabled = true
	if options.size() == 1 and not options[0].disabled: _select(0)
	visible = true
	move_to_front()
	_layout()
	for button: Button in options:
		if not button.disabled:
			button.grab_focus()
			return
	if cancel_button.visible: cancel_button.grab_focus()


func _option(row: Dictionary, index: int) -> Button:
	var button := Button.new()
	button.name = "DecisionOption%d" % index
	button.custom_minimum_size = Vector2(180, 112)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_ALL
	button.disabled = bool(row.get("disabled", false))
	button.tooltip_text = str(row.get("reason", ""))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var key := "panel8" if state in ["normal", "disabled"] else "btn13_gold_hover"
		var edge := 24.0 if key == "panel8" else 14.0
		button.add_theme_stylebox_override(state, UISkin.box(key, Vector4(edge, edge, edge, edge), Vector4(14, 14, 14, 14)))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(margin)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(stack)
	var label := S.label(str(row.get("label", "")), 17, V8.INK, "bold")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(label)
	var text_labels: Array[Label] = [label]
	if row.has("icon") or row.has("cost"):
		var reward := HBoxContainer.new()
		reward.alignment = BoxContainer.ALIGNMENT_CENTER
		reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(reward)
		if not str(row.get("icon", "")).is_empty():
			var key := str(row.icon)
			if not FileAccess.file_exists("res://assets/ui/%s.png" % key): key = "icon_" + key
			reward.add_child(HW.tex_rect(key, Vector2(24, 24)))
		if row.has("cost"):
			var cost_label := S.label(str(row.cost), 16, V8.DIM)
			reward.add_child(cost_label)
			text_labels.append(cost_label)
	button.set_meta("text_labels", text_labels)
	button.pressed.connect(func() -> void: _select(index))
	button.toggled.connect(func(_on: bool) -> void: _update_ink(button))
	button.mouse_entered.connect(func() -> void: _update_ink(button))
	button.mouse_exited.connect(func() -> void: _update_ink(button))
	button.focus_entered.connect(func() -> void: _update_ink(button))
	button.focus_exited.connect(func() -> void: _update_ink(button))
	return button


func _update_ink(button: Button) -> void:
	# Penpot gold button faces use dark ink, while the unselected panel face uses light ink.
	var highlighted: bool = button.button_pressed or button.is_hovered() or button.has_focus()
	var ink := Color("#3A2A0A") if highlighted else V8.INK
	for label: Label in button.get_meta("text_labels", []): label.add_theme_color_override("font_color", ink)


func _select(index: int) -> void:
	if index < 0 or index >= options.size() or options[index].disabled: return
	selected = index
	for i: int in options.size(): options[i].button_pressed = i == selected
	confirm_button.disabled = false


func _confirm() -> void:
	if selected >= 0:
		game.structures.choose(selected)
		refresh()


func _cancel() -> void:
	game.structures.cancel()
	refresh()
