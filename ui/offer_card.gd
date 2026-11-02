extends Button
## Shared single-item offer; all skin textures come through merchant_skin.
const S := preload("res://ui/style.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
var item: Dictionary = {}
var hud
var type_label: Label
var price_label: Label
var on_click: Callable
var tooltip_fn: Callable
var _contents: HBoxContainer
var dim := false:
	set(value):
		dim = value
		disabled = dim or locked
var locked := false:
	set(value):
		locked = value
		disabled = dim or locked

func setup(value: Dictionary, cost: int, base := false) -> void:
	item = value.duplicate(true)
	custom_minimum_size = Vector2(0, 164)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, M.offer_box())
	var row := HBoxContainer.new()
	_contents = row
	row.minimum_size_changed.connect(update_minimum_size)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14; row.offset_right = -14
	row.offset_top = 10; row.offset_bottom = -10
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var passive := item.has("passive")
	var quality: String = M.QUALITIES[clampi(int(item.get("tier", 1)) - 1, 0, 4)] if passive else str(item.get("rarity", "common"))
	var icon := HW.tex_rect("icon_pa_" + str(item.passive) if passive else "icon_cl_" + str(item.tower), Vector2(40, 40))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var kind := "passive" if passive else ("tower" if base else "body")
	type_label = S.label(T.t("offer_type_" + kind), 12, M.type_colour(kind), "bold")
	v.add_child(type_label)
	var title := S.label(T.t("passive_" + str(item.passive)) if passive else T.t("class_" + str(item.tower)), 16, S.TEXT, "head")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	v.add_child(S.label(T.t("rarity_" + quality), 12, M.colour(quality)))
	var detail := S.label(T.t("passive_tier", {"n": item.tier}) if passive else M.body_stats(item), 12, S.TEXT_DIM)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(detail)
	var price_row := HBoxContainer.new()
	price_row.add_child(HW.tex_rect("icon_stone", Vector2(18, 18)))
	price_label = S.label(str(cost), 15, M.STONE, "bold")
	price_row.add_child(price_label)
	var price_chip := HW.chip()
	price_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	price_chip.add_child(price_row)
	v.add_child(price_chip)
	_ignore_children(row)
	pressed.connect(func():
		if on_click.is_valid(): on_click.call(false))
	mouse_entered.connect(_show_tip)
	mouse_exited.connect(_hide_tip)
	visibility_changed.connect(func():
		if not visible: _hide_tip())
	tree_exiting.connect(_hide_tip)

func _show_tip() -> void:
	if not tooltip_fn.is_valid(): return
	var text := str(tooltip_fn.call())
	if hud != null:
		tooltip_text = ""
		hud.show_tip(text, self)
	else:
		tooltip_text = text.replace("[b]", "").replace("[/b]", "")

func _hide_tip() -> void:
	if hud != null: hud.hide_tip(self)

func _ignore_children(node: Node) -> void:
	if node is Control: node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children(): _ignore_children(child)

func _get_minimum_size() -> Vector2:
	return Vector2(0, _contents.get_combined_minimum_size().y + 20.0) if is_instance_valid(_contents) else Vector2.ZERO
