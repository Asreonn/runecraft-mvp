extends RefCounted
## AU6: the bottom toast stays left of the right panel (wrapping instead of running under it) and is fully opaque
## until its short final fade.
const Motion := preload("res://ui/ui_motion.gd")

func run(_game, t) -> void:
	var g = await t.fresh_game()
	t.context = "toast"
	g.notify("Wave 1 incoming — buy a tower from the merchant and socket a rune. Right-click to send the scout wisp; flying costs 2 mana per tile.")
	g.hud.refresh()
	await t.process_frame
	await t.process_frame
	var toast: Label = g.hud.toast
	var panel: Control = g.hud.right_panel
	var tr: Rect2 = toast.get_global_rect()
	var pr: Rect2 = panel.get_global_rect()
	t.check(tr.end.x <= pr.position.x, "toast ends left of the right panel", "%s vs %s" % [tr, pr])
	t.check(tr.position.x >= g.hud.tower_card.get_global_rect().end.x, "toast starts right of the tower card", "%s vs %s" % [tr, g.hud.tower_card.get_global_rect()])
	t.check(tr.position.x >= 0.0 and tr.end.y <= g.hud.ui_rect().size.y, "toast inside the HUD design rect", str(tr))
	t.check(toast.get_line_count() >= 1 and toast.get_visible_line_count() == toast.get_line_count(), "long hint wraps with every line visible", "%d/%d" % [toast.get_visible_line_count(), toast.get_line_count()])
	t.check(is_equal_approx(toast.modulate.a, 1.0), "toast fully opaque while shown", str(toast.modulate.a))
	# Check the final quarter of the shared fade, rather than the old 0.35s fade's absolute timestamp.
	g.message_t = Motion.CLOSE * 0.25
	g.hud.refresh()
	t.check(toast.modulate.a < 0.5, "toast fades only at the end", str(toast.modulate.a))
	t.finish()
