extends Label
## Frame-rate readout (Menu → Settings → Show FPS): frames per second and the average frame time, at the bottom
## centre of the screen (user 13 Dec 2026: under the resource bars the castle letters covered it). Updated four times
## a second; hidden unless the setting is on.

const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")

var game
var _t := 0.0


func setup(g) -> void:
	game = g
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 1.0; anchor_bottom = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -90.0; offset_right = 90.0; offset_top = -30.0; offset_bottom = -8.0
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_override("font", S.font("bold"))
	add_theme_font_size_override("font_size", 14)
	add_theme_color_override("font_color", Color("#ECE6D6"))
	add_theme_color_override("font_outline_color", Color("#100F14"))
	add_theme_constant_override("outline_size", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	visible = bool(game.settings.get("show_fps", false))
	if not visible:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.25
	var fps := Engine.get_frames_per_second()
	var ms := "%.1f" % (1000.0 / maxf(fps, 1.0))
	if T.lang == "tr": ms = ms.replace(".", ",")
	text = "%d FPS · %s ms" % [fps, ms]
	add_theme_color_override("font_color", Color("#ECE6D6") if fps >= 50 else (Color("#F2C14E") if fps >= 30 else Color("#F06A5A")))
