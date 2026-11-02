extends Button
## Pack tablet at 148 × 208 design pixels. UI text scales with the Penpot tablet.
const S := preload("res://ui/style.gd")
const UI := preload("res://ui/skin.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
var hud
var tooltip_fn: Callable
var pack: Dictionary = {}
var price := 0
var currency := "stones"
var shown := 2
var kept := 1
var caption: Label
var type_label: Label

func setup(value: Dictionary, cost: int, counts: Dictionary) -> void:
	pack = value
	price = cost
	shown = int(counts.get("shown", 2))
	kept = int(counts.get("kept", 1))
	custom_minimum_size = Vector2(148, 208)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	type_label = S.label(T.t("offer_type_pack"), 12, M.type_colour("pack"), "bold")
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(type_label)
	caption = S.label(M.pack_name(pack), 10, S.TEXT, "head")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.max_lines_visible = 2
	caption.add_theme_constant_override("line_spacing", -2)
	add_child(caption)
	mouse_entered.connect(func():
		var text := str(tooltip_fn.call()) if tooltip_fn.is_valid() else M.pack_name(pack)
		if hud != null:
			tooltip_text = ""
			hud.show_tip(text, self)
		else: tooltip_text = text)
	mouse_exited.connect(_hide_tip)
	visibility_changed.connect(func():
		if not visible: _hide_tip())
	tree_exiting.connect(_hide_tip)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if caption == null:
		return
	type_label.position = Vector2(size.x * 0.1, size.y * 0.16)
	type_label.size = Vector2(size.x * 0.8, 20)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.position = Vector2(size.x * 0.095, size.y * 0.755)
	caption.size = Vector2(size.x * 0.81, size.y * 0.12)
	caption.add_theme_font_size_override("font_size", maxi(9, int(size.x / 148.0 * 9.0)))
	queue_redraw()

func _draw() -> void:
	if pack.is_empty():
		return
	var tint := M.colour(str(pack.quality))
	var alpha := Color(0.65, 0.65, 0.65, 0.8) if disabled else Color.WHITE
	draw_texture_rect(UI.tex("pack_back_" + str(pack.quality)), Rect2(Vector2.ZERO, size), false, alpha)
	var side := size.x * 0.43
	draw_texture_rect(UI.tex("icon_pk_" + str(pack.kind)), Rect2(Vector2(size.x * 0.5 - side * 0.5, size.y * 0.42 - side * 0.5), Vector2.ONE * side), false, Color(tint, alpha.a))
	var pip := size.x * 0.075
	for i in shown:
		var at := Vector2(size.x * 0.5 + (i - (shown - 1) * 0.5) * pip * 1.35 - pip * 0.5, size.y * 0.635)
		draw_texture_rect(UI.tex("chip_rune" if i < kept else "chip"), Rect2(at, Vector2(pip, pip)), false, tint if i < kept else Color(0.5, 0.5, 0.5))
	var f := S.font("bold")
	var fs := maxi(11, int(size.x * 0.09))
	var text := str(price)
	var width := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var icon_side := size.x * 0.09
	var x := size.x * 0.5 - (width + icon_side + 3.0) * 0.5
	draw_texture_rect(UI.tex("icon_stone" if currency == "stones" else "icon_mana"), Rect2(Vector2(x, size.y * 0.9), Vector2.ONE * icon_side), false)
	draw_string(f, Vector2(x + icon_side + 3.0, size.y * 0.9 + icon_side * 0.85), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, M.STONE)

func _hide_tip() -> void:
	if hud != null: hud.hide_tip(self)
