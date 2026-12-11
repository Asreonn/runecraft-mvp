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
	return _cell_size(_column_count())


func _column_count() -> int:
	return columns


func _cell_size(count: int) -> float:
	return maxf(1.0, (size.x - gap * float(count - 1)) / float(count))


func _layout_gap() -> float:
	return gap


func _snap_edge(edge: float) -> float:
	return edge


func _cell_rect(offset: Vector2, cell: float) -> Rect2:
	return Rect2(offset, Vector2(cell, cell))


func _visible_children() -> Array[Control]:
	var out: Array[Control] = []
	for c in get_children():
		if c is Control and (c as Control).visible:
			out.append(c)
	return out


func _get_minimum_size() -> Vector2:
	var n := _visible_children().size()
	var count: int = _column_count()
	var rows: int = ceili(float(n) / float(count))
	var cell: float = _cell_size(count) if size.x > 0.0 else 58.0
	return Vector2(0.0, _snap_edge(rows * cell + maxf(0.0, rows - 1) * _layout_gap()))


var _last_min := Vector2(-1.0, -1.0)
var _last_min_frame := -1


func _sync_min_size() -> void:
	var want := _get_minimum_size()
	if absf(want.y - _last_min.y) <= 0.5 and absf(want.x - _last_min.x) <= 0.5:
		return
	var f := Engine.get_process_frames()
	if f == _last_min_frame:
		# already updated this frame (guard against layout ping-pong): retry next frame instead of dropping it — a
		# dropped update left the 58 px fallback height (cell before the width was known) under every grid (8 Dec)
		if is_inside_tree() and not get_tree().process_frame.is_connected(_sync_min_size):
			get_tree().process_frame.connect(_sync_min_size, CONNECT_ONE_SHOT)
		return
	_last_min_frame = f
	_last_min = want
	update_minimum_size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var count: int = _column_count()
		var cell: float = _cell_size(count)
		var step: float = cell + _layout_gap()
		var i: int = 0
		for c in _visible_children():
			@warning_ignore("integer_division")
			var offset: Vector2 = Vector2(i % count, i / count) * step
			fit_child_in_rect(c, _cell_rect(offset, cell))
			i += 1
		_sync_min_size()
	elif what == NOTIFICATION_RESIZED:
		_sync_min_size()
