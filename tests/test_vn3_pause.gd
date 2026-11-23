extends RefCounted
## VN3 (user 2026-11-19: "at 3× I could not pause a wave, ~15"): the player's pause and the pauses held by modals (menu,
## structure decision) are separate claims, so one modal closing never resumes the game behind another, and speed keys
## never unpause while a modal is open.


func run(g, t) -> void:
	g = await t.fresh_game()
	g.set_speed(3.0)
	t.check(not g.paused and g.time_mult() == 3.0, "3× runs")
	g.toggle_pause()
	t.check(g.paused and g.time_mult() == 0.0, "Space pauses at 3×")
	g.toggle_pause()
	t.check(not g.paused, "Space resumes")
	# a structure decision opens at the end of a camp's last wave, then the menu is opened and closed over it
	g.set_menu_pause(true, "structure")
	t.check(g.paused, "an open decision pauses")
	g.set_menu_pause(true)
	g.set_menu_pause(false)
	t.check(g.paused and g.time_mult() == 0.0, "closing the menu over an open decision keeps the game paused")
	g.toggle_pause()
	g.set_speed(1.0)
	t.check(g.paused, "Space and speed keys never unpause behind a decision")
	g.set_menu_pause(false, "structure")
	t.check(not g.paused and g.time_mult() == 1.0, "closing the decision resumes at the chosen speed")
	# the player's own pause survives a modal
	g.toggle_pause()
	g.set_menu_pause(true)
	g.set_menu_pause(false)
	t.check(g.paused, "a player pause survives opening and closing the menu")
	g.paused = false
	t.check(not g.paused and g.time_mult() == 1.0, "writing paused sets only the player's pause")
	t.finish()
