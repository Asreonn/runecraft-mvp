extends Label
## Frame-rate readout (Menu → Settings → Show FPS): frames per second and the average frame time, top left under
## the resource bars. Updated four times a second; hidden unless the setting is on.

const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")

var game
var _t := 0.0


func setup(g) -> void:
	game = g
	position = Vector2(24, 160)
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
