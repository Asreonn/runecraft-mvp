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
var body: VBoxContainer
var actions: HBoxContainer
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
	stack.add_theme_constant_override("separation", 12)
	panel.add_child(stack)
	option_scroll = ScrollContainer.new()
	option_scroll.name = "OptionsScroll"
	option_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	option_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(option_scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	option_scroll.add_child(body)
	title_label = S.label("", 26, V8.GOLD, "head")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(title_label)
	line_label = S.label("", 16, V8.INK)
	line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(line_label)
	option_grid = GridContainer.new()
	option_grid.name = "DecisionOptions"
	option_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option_grid.add_theme_constant_override("h_separation", 12)
	option_grid.add_theme_constant_override("v_separation", 12)
	body.add_child(option_grid)
	actions = HBoxContainer.new()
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
	var count := options.size()
	var width := minf(440.0 if count <= 1 else (600.0 if count == 2 else 720.0), size.x - 40.0)
	var inner := width - 64.0
	# Reserve the scrollbar gutter before wrapping: opening it must not change a card's line count.
	var gutter := option_scroll.get_v_scroll_bar().get_combined_minimum_size().x + 4.0
	var content_width := inner - gutter
	option_grid.columns = mini(maxi(1, count), 3 if content_width >= 630.0 else (2 if content_width >= 430.0 else 1))
	var card_width := floorf((content_width - 12.0 * (option_grid.columns - 1)) / option_grid.columns)
	var rows: Array[float] = []
	for i: int in count:
		var option := options[i]
		var label: Label = option.get_meta("text_labels")[0]
		var height := _text_height(label, card_width - 32.0) + 32.0
		var reward: HBoxContainer = option.get_node_or_null("OptionContent/OptionStack/Reward")
		if reward != null:
			var reward_height := 24.0
			var labels: Array = option.get_meta("text_labels")
			if labels.size() > 1:
				reward_height = maxf(reward_height, _text_height(labels[1], card_width - 64.0))
			height += 4.0 + reward_height
		option.custom_minimum_size = Vector2(card_width, ceilf(maxf(64.0, height)))
		var row: int = i / option_grid.columns
		if row >= rows.size(): rows.append(0.0)
		rows[row] = maxf(rows[row], option.custom_minimum_size.y)
	var grid_height := 0.0
	for height: float in rows: grid_height += height
	grid_height += maxf(0.0, rows.size() - 1) * 12.0
	var body_height := _text_height(title_label, content_width)
	if line_label.visible: body_height += 10.0 + _text_height(line_label, content_width)
	if count > 0: body_height += 10.0 + grid_height
	option_grid.visible = count > 0
	for button: Button in [confirm_button, cancel_button]:
		button.custom_minimum_size.x = minf(150.0, (inner - 16.0) * 0.5)
	var action_height := maxf(confirm_button.get_combined_minimum_size().y, cancel_button.get_combined_minimum_size().y if cancel_button.visible else 0.0)
	# Natural body height for short decisions, bounded scroll for long receipts and option lists.
	var max_height := minf(600.0, size.y - 48.0)
	option_scroll.custom_minimum_size.y = minf(body_height, max_height - 56.0 - 12.0 - action_height)
	panel.size = Vector2(width, minf(max_height, body_height + 56.0 + 12.0 + action_height)).ceil()
	panel.position = ((size - panel.size) * 0.5).round()


func _text_height(label: Label, width: float) -> float:
	return ceilf(label.get_theme_font("font").get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, width), label.get_theme_font_size("font_size")).y)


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
	option_scroll.scroll_vertical = 0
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
	button.custom_minimum_size = Vector2(0, 64)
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
	margin.name = "OptionContent"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(margin)
	var stack := VBoxContainer.new()
	stack.name = "OptionStack"
	stack.add_theme_constant_override("separation", 4)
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
		reward.name = "Reward"
		reward.alignment = BoxContainer.ALIGNMENT_CENTER
		reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(reward)
		if not str(row.get("icon", "")).is_empty():
			var key := str(row.icon)
			if not FileAccess.file_exists("res://assets/ui/%s.png" % key): key = "icon_" + key
			reward.add_child(HW.tex_rect(key, Vector2(24, 24)))
		if row.has("cost"):
			var cost_label := S.label(str(row.cost), 16, V8.DIM)
			cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
