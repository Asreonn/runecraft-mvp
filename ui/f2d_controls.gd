extends RefCounted
## Native Controls for live values layered over factory-published artwork.

const Kit := preload("res://ui/f2d.gd")
const Tokens := preload("res://ui/tokens.gd")


static func picture(texture: Texture2D, dimensions: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.custom_minimum_size = dimensions
	rect.size = dimensions
	return rect


static func label(text: String, role: String, color: String) -> Label:
	var result := Label.new()
	result.text = text
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tokens.apply_label(result, role, color)
	return result


static func skin_button(button: Button, id: String, state := "default", color := "button.primary_text") -> void:
	var style := Kit.box(id, state)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("hover_pressed", style)
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_font_override("font", Tokens.font("batch_d.type.button"))
	button.add_theme_font_size_override("font_size", Tokens.font_size("batch_d.type.button"))
	for name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		button.add_theme_color_override(name, Tokens.color(color))
