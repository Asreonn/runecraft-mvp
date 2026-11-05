extends Container
## Square cells across the FULL width with equal gaps (user, 2026-11-05: "use the area fully left to right, even
## gaps"). cell = (width - gap * (columns - 1)) / columns; rows follow. Children's own minimum sizes are ignored so
## the grid always spans its parent's width; hidden children take no cell.

@export var columns := 8:
	set(v):
		columns = maxi(1, v)
		queue_sort()
@export var gap := 8.0:
	set(v):
		gap = v
		queue_sort()


func cell_size() -> float:
	return maxf(1.0, (size.x - gap * float(columns - 1)) / float(columns))


func _visible_children() -> Array:
	var out := []
	for c in get_children():
		if c is Control and (c as Control).visible:
			out.append(c)
	return out


func _get_minimum_size() -> Vector2:
	var n := _visible_children().size()
	var rows := ceili(float(n) / float(columns))
	var cell := cell_size() if size.x > 0.0 else 58.0
	return Vector2(0.0, rows * cell + maxf(0.0, rows - 1) * gap)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var cell := cell_size()
		var i := 0
		for c in _visible_children():
			var col := i % columns
			var row := i / columns
			fit_child_in_rect(c, Rect2(Vector2(col * (cell + gap), row * (cell + gap)), Vector2(cell, cell)))
			i += 1
		update_minimum_size()
	elif what == NOTIFICATION_RESIZED:
		update_minimum_size()
