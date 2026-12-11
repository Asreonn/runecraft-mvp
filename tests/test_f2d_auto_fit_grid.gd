extends RefCounted

const Grid = preload("res://ui/containers/auto_fit_grid.gd")


func run(_game: Node, t: SceneTree) -> void:
	t.context = "f2d_auto_fit_grid"
	var grid = Grid.new()
	grid.min_cell = 144.0
	grid.min_columns = 2
	grid.max_columns = 10
	grid.gap = 12.0
	var table: Dictionary = {300: 2, 455: 2, 456: 3, 768: 5, 1024: 6, 1280: 8, 1440: 9, 1920: 10, 2580: 10}
	for width: int in table:
		t.check(grid.columns_for_width(width) == table[width], "%d px fits %d columns" % [width, table[width]])
	grid.max_cell = 220.0
	t.check(grid.columns_for_width(768) == 3, "definite maximum drives the repetition count")
	grid.max_cell = 0.0
	t.root.add_child(grid)
	grid.size.x = 461.0
	var children: Array[Control] = []
	for i in range(4):
		var child: Control = Control.new()
		children.append(child)
		grid.add_child(child)
	await t.process_frame
	t.check(children[0].get_rect() == Rect2(0, 0, 146, 146), "snap first cell")
	t.check(children[1].position.x == 158 and children[1].size.x == 145, "round shared width without growing the gap")
	t.check(children[2].get_rect().end.x == 461, "full row ends at grid edge")
	t.check(children[3].position == Vector2(0, 158), "next row wraps and snaps")
	children[1].hide()
	children[2].hide()
	grid.size.x = 800.0
	grid.max_cell = 220.0
	await t.process_frame
	t.check(children[3].get_rect() == Rect2(232, 0, 220, 220), "hidden children and empty tracks collapse, cell width stays capped")
	grid.queue_free()
	t.finish()
