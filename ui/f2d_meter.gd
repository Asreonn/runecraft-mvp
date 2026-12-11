extends Control
## A factory sleeve with a clipped factory fill. Value changes affect only the fill and live text.

const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")

var ratio: float:
	set(amount):
		set_progress(amount)
	get:
		return _ratio
var caption: Label
var _ratio := -1.0
var _gain := -1.0
var _track: Rect2
var _fill: Control
var _ghost: Control
var _full_size: Vector2


func _init(id: String, track: Rect2, has_gain := false) -> void:
	_full_size = Kit.size(id)
	_track = track
	size = _full_size
	custom_minimum_size = _full_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Parts.picture(Kit.tex(id), _full_size))
	if has_gain:
		_ghost = _clip(Kit.tex(id, "gain"))
	_fill = _clip(Kit.tex(id, "fill"))
	set_progress(0.0)


func _clip(texture: Texture2D) -> Control:
	var window := Control.new()
	window.position = _track.position
	window.size = _track.size
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(Parts.picture(texture, _track.size))
	add_child(window)
	return window


func set_progress(amount: float, gain := 0.0) -> void:
	var progress := clampf(amount, 0.0, 1.0)
	var extra := clampf(gain, 0.0, 1.0 - progress)
	if is_equal_approx(_ratio, progress) and is_equal_approx(_gain, extra):
		return
	_ratio = progress
	_gain = extra
	_fill.size.x = _track.size.x * progress
	if _ghost:
		_ghost.position.x = _track.position.x + _fill.size.x
		_ghost.size.x = _track.size.x * extra
