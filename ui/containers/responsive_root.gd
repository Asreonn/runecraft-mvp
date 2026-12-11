class_name ResponsiveRoot
extends Control
## Reallocate -> relayout -> reflow -> compact variant -> scroll -> bounded scale (>= 0.85).
## The screen owns those layout changes and may use bounded_scale() as its final fallback.

signal breakpoint_changed(value: StringName)

const DESIGN_SIZE: Vector2 = Vector2(1920, 1080)
const COMPACT: StringName = &"compact"
const STANDARD: StringName = &"standard"
const WIDE: StringName = &"wide"

var window_factor: float = 1.0
var current_breakpoint: StringName = STANDARD


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_update_breakpoint)
	_update_breakpoint()


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_update_breakpoint)


func is_compact() -> bool:
	return current_breakpoint == COMPACT


static func bounded_scale(requested: float) -> float:
	return maxf(0.85, requested)


func _update_breakpoint() -> void:
	var viewport: Viewport = get_viewport()
	var logical_size: Vector2 = viewport.get_visible_rect().size
	var pixels: Vector2 = logical_size
	if viewport is Window:
		pixels = Vector2(viewport.size)
	elif viewport is SubViewport:
		pixels = Vector2(viewport.size)
	if pixels.x <= 0.0 or pixels.y <= 0.0:
		return
	window_factor = minf(pixels.x / DESIGN_SIZE.x, pixels.y / DESIGN_SIZE.y)
	var next: StringName = STANDARD
	if window_factor < 0.8 or logical_size.x < 1400.0:
		next = COMPACT
	elif pixels.aspect() > 1.9:
		next = WIDE
	if next != current_breakpoint:
		current_breakpoint = next
		breakpoint_changed.emit(current_breakpoint)
