extends SceneTree
## Grade-light preview sheet (Claude, 9 Dec 2026): rune and tower slots G1–G5 at card and inventory size, drawn by the
## real ui/rune_icon.gd. gamescope … godot --path . --script res://tools/grade_preview.gd -- OUT.png

const Icon := preload("res://ui/rune_icon.gd")

class Sheet extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#14161E"))
		var rows := [{"rune": "fire"}, {"rune": "ice"}, {"rune": "poison"}, {"tower": "sentinel"}, {"tower": "executioner"}]
		for r in rows.size():
			for g in 5:
				var node: Dictionary = rows[r].duplicate()
				node["grade"] = g + 1
				Icon.draw(self, Rect2(), node, null, false, 0.0, Callable(), Rect2(Vector2(40 + g * 120, 30 + r * 120), Vector2(92, 92)))
				Icon.draw(self, Rect2(), node, null, false, 0.0, Callable(), Rect2(Vector2(680 + g * 64, 52 + r * 120), Vector2(52, 52)))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "tests/artifacts/grade_preview.png"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0
	root.size = Vector2i(1020, 640)
	var s := Sheet.new()
	s.size = Vector2(1020, 640)
	root.add_child(s)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + out) if not out.begins_with("/") else out)
	quit(0)
