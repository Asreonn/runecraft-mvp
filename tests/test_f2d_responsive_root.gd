extends RefCounted

const Responsive = preload("res://ui/containers/responsive_root.gd")


func run(_game: Node, t: SceneTree) -> void:
	t.context = "f2d_responsive_root"
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1920, 1080)
	t.root.add_child(viewport)
	var responsive = Responsive.new()
	var changes: Array[StringName] = []
	responsive.breakpoint_changed.connect(func(value: StringName) -> void: changes.append(value))
	viewport.add_child(responsive)
	var table: Array = [
		[Vector2i(1280, 720), &"compact", 2.0 / 3.0],
		[Vector2i(1920, 1080), &"standard", 1.0],
		[Vector2i(2560, 1440), &"standard", 4.0 / 3.0],
		[Vector2i(3440, 1440), &"wide", 4.0 / 3.0],
		[Vector2i(1920, 1200), &"standard", 1.0],
		[Vector2i(3840, 2160), &"standard", 2.0],
	]
	for row: Array in table:
		viewport.size = row[0]
		await t.process_frame
		t.check(responsive.current_breakpoint == row[1] and responsive.is_compact() == (row[1] == &"compact"),
			"%s uses %s" % [row[0], row[1]])
		t.check(is_equal_approx(responsive.window_factor, row[2]), "%s window factor" % str(row[0]))
	t.check(changes == [&"compact", &"standard", &"wide", &"standard"], "signal fires only on breakpoint changes")
	viewport.size_2d_override = Vector2i(1399, 1080)
	await t.process_frame
	t.check(responsive.is_compact(), "logical width below 1400 forces compact")
	t.check(Responsive.bounded_scale(0.67) == 0.85, "bounded scale respects floor")
	viewport.queue_free()
	t.finish()
