extends RefCounted
## Pause claims (Gameplay V2 Model A, user 2026-12-01: no tactical pause). Only modals stop the simulation: the Esc
## pause menu and a structure decision hold separate claims, so one closing never resumes the game behind the other,
## and speed keys never resume behind a modal.


func run(g, t) -> void:
	g = await t.fresh_game()
	g.set_speed(3.0)
	t.check(not g.paused and g.time_mult() == 3.0, "3× runs")
	t.check(not g.has_method("toggle_pause"), "there is no player pause toggle")
	# a structure decision opens at the end of a camp's last wave, then the menu is opened and closed over it
	g.set_menu_pause(true, "structure")
	t.check(g.paused, "an open decision pauses")
	g.set_menu_pause(true)
	g.set_menu_pause(false)
	t.check(g.paused and g.time_mult() == 0.0, "closing the menu over an open decision keeps the game paused")
	g.set_speed(1.0)
	t.check(g.paused, "speed keys never unpause behind a decision")
	g.set_menu_pause(false, "structure")
	t.check(not g.paused and g.time_mult() == 1.0, "closing the decision resumes at the chosen speed")
	g.set_menu_pause(true)
	t.check(g.paused and g.genuinely_paused(), "the pause menu is the player's pause")
	g.set_menu_pause(false)
	t.check(not g.paused and not g.genuinely_paused(), "closing the menu resumes")
	g.paused = true
	t.check(g.paused and not g.genuinely_paused(), "a tool freeze is not a player pause")
	g.paused = false
	t.finish()
