# Auto-repeat count adapted from Taffy, src/compute/grid/explicit_grid.rs:119-200 (MIT).
# Copyright (c) 2018 Visly Inc. and (c) 2026 Taffy Authors.
# See TAFFY-LICENSE.txt for the MIT notice.
class_name AutoFitGridContainer
extends "res://ui/even_grid.gd"
## The definite max cell width drives the repeat count when set. Zero means flexible max.
## Empty tracks collapse down to min_columns. Surplus beyond max_cell stays at the right.

@export var min_cell: float = 96.0:
	set(value):
		min_cell = maxf(1.0, value)
		queue_sort()
@export var max_cell: float = 0.0:
	set(value):
		max_cell = maxf(0.0, value)
		queue_sort()
@export var min_columns: int = 1:
	set(value):
		min_columns = maxi(1, value)
		queue_sort()
@export var max_columns: int = 24:
	set(value):
		max_columns = maxi(1, value)
		queue_sort()


func columns_for_width(width: float) -> int:
	var repeat_width: float = maxf(min_cell, max_cell)
	var repetitions: int = 1
	# The first track needs no preceding gap. Each further track needs one.
	if width >= repeat_width:
		repetitions += floori((width - repeat_width) / (repeat_width + _layout_gap()))
	return clampi(repetitions, min_columns, maxi(min_columns, max_columns))


func _column_count() -> int:
	return mini(columns_for_width(size.x), maxi(min_columns, _visible_children().size()))


func _cell_size(count: int) -> float:
	var cell: float = maxf(min_cell, (size.x - _layout_gap() * (count - 1)) / count)
	return minf(cell, maxf(min_cell, max_cell)) if max_cell > 0.0 else cell


func _layout_gap() -> float:
	return float(maxi(0, roundi(gap)))


func _snap_edge(edge: float) -> float:
	# Like Yoga PixelGrid, snap absolute track edges so rounding does not accumulate.
	return roundf(edge)


func _cell_rect(offset: Vector2, cell: float) -> Rect2:
	var start: Vector2 = offset.round()
	var end: Vector2 = (offset + Vector2(cell, cell)).round()
	return Rect2(start, end - start)
