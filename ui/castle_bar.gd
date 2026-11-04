extends Control
## The castle's HP as a bar above the castle in the game world (user, 2026-11-02: HP is a real bar, so it belongs on
## the castle; mana and stones are counters in the top left). Follows the castle on screen every frame; hidden while the
## castle is off screen.

const Bar := preload("res://ui/bar.gd")

var game
var bar


func setup(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar = Bar.new("hp", Vector2(150, 20))
	add_child(bar)


func refresh() -> void:
	bar.value = float(game.castle_hp) / float(maxi(game.castle_max, 1))
	bar.text = "%d / %d" % [game.castle_hp, game.castle_max]
	bar.queue_redraw()


func _process(_dt: float) -> void:
	if game == null or game.cam == null or game.wb == null:
		return
	var top: Vector3 = game.wb.castle_pos + Vector3(0, 3.4, 0)
	var vp: Vector2 = game.hud.ui_rect().size
	if game.cam.is_position_behind(top):
		visible = false
		return
	var p: Vector2 = game.hud.viewport_to_ui(game.cam.unproject_position(top))
	visible = Rect2(Vector2.ZERO, vp).grow(-20).has_point(p)
	bar.position = p - bar.size * 0.5
