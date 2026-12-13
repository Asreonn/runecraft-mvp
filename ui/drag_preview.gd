extends Control
## Floating rune while dragging: tilts with the mouse velocity, casts a soft shadow and shows
## what will happen on release ("Socket", "Combine → G3", ...) in a small stone chip.

const S := preload("res://ui/style.gd")
const Icon := preload("res://ui/rune_icon.gd")
const UISkin := preload("res://ui/skin.gd")

var game
var node
var tilt := 0.0
var last := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5
	last = get_global_mouse_position()
	if game != null and game.hud != null and node is Dictionary and node.has("tower"):
		game.hud.show_tip(game.hud.tip_for(node), self)


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	var m := get_global_mouse_position()
	var vx := (m.x - last.x) / maxf(dt, 0.001)
	last = m
	tilt = lerpf(tilt, clampf(vx * 0.0006, -0.35, 0.35), clampf(dt * 14.0, 0.0, 1.0))
	rotation = tilt
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_circle(r.get_center() + Vector2(4, 10), size.x * 0.34, Color(0, 0, 0, 0.28))
	Icon.draw(self, r, node, game)

func _exit_tree() -> void:
	if is_instance_valid(game) and is_instance_valid(game.hud):
		game.hud.hide_tip(self)
