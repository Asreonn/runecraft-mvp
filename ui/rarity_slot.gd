extends Control
## Clean Penpot rarity slot for non-rune/tower icons such as KRP medallions and pack art.

const RuneIcon := preload("res://ui/rune_icon.gd")

var rarity := "common"
var dim := false


func setup(value: String, is_dim := false) -> void:
	rarity = value
	dim = is_dim
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	RuneIcon.draw_rarity_frame(self, Rect2(Vector2.ZERO, size), rarity, dim)
