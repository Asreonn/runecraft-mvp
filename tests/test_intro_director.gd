extends RefCounted

func run(_initial, s) -> void:
	var prior_roads: bool = s.fresh_roads
	s.fresh_roads = true
	var g = await s.fresh_game(true)
	s.fresh_roads = prior_roads
	var director = g.intros
	var original: Dictionary = g.account.data.duplicate(true)
	director.normal_enabled = true
	g.settings.introductions = false
	director._offer("enemies", "fast", g.wb.castle_pos)
	s.check(director.queue.is_empty(), "toggle suppresses introductions")
	g.settings.introductions = true
	var pos: Vector3 = g.wb.castle_pos
	var poi: Dictionary = {}
	for row: Dictionary in g.map.pois:
		if row.kind == "runestone":
			poi = row
			break
	if not s.check(not poi.is_empty(), "non-tutorial map has a structure fixture"):
		s.finish()
		return
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(poi.cell), 1.0))
	director.queue.clear()
	s.check(g.structures.interact(poi.id), "structure decision is open before cinematic")
	var pending: Dictionary = g.structures.meta().decision.duplicate(true)
	g.store.put({"rune": "fire", "grade": 1, "grafts": {}})
	var slot: int = g.inventory.find_custom(func(item): return item is Dictionary)
	var held = g.inventory[slot]
	var drag := Control.new()
	g.hud.root.add_child(drag)
	drag.force_drag({"src": "inv", "idx": slot, "node": held}, Control.new())
	g.selected_body = 0
	g.speed = 2.0
	g.paused = false          # the harness freezes fresh games; the hold scales a running simulation
	g.cam_rig.focus(pos + Vector3(2, 0, 1), 23.0)
	g.cam_rig.snap_now()
	var target: Vector3 = g.cam_rig._target
	var yaw: int = g.cam_rig.yaw_index
	director._offer("enemies", "fast", pos)
	director._offer("enemies", "fast", pos)
	s.check(director.queue.size() == 1, "a queued kind is deduplicated")
	director.advance(0.05)
	s.check(director.holding() and is_equal_approx(g.time_mult(), 0.0), "an intro pauses the live simulation (user 4 Dec)")
	s.check(g.selected_body == -1 and not g.get_viewport().gui_is_dragging() and g.inventory[slot] == held, "drag cancellation leaves the item in its origin")
	s.check(not g.structures.is_open() and g.structures.meta().intro_parked[poi.id] == pending, "panel closes and preserves the pending choice")
	s.check(not g.gate("merchant") and g.cam_rig.intro_lock, "gameplay and camera input held")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	director._input(escape)
	director.advance(0.31)
	s.check(not director.holding() and is_equal_approx(g.time_mult(), 2.0), "Escape ends the hold and restores speed")
	s.check(g.cam_rig._focus_target.is_equal_approx(target) and g.cam_rig._wanted_size == 23.0
		and g.cam_rig.yaw_index == yaw and not g.cam_rig.intro_lock, "camera target, size and yaw restored")
	s.check(g.structures.interact(poi.id) and g.structures.meta().decision == pending, "click reopens the same decision")
	g.structures.cancel()
	director._offer("enemies", "fast", pos)
	s.check(director.queue.is_empty() and g.account.data.seen_intros.enemies.has("fast"), "seen kind persists on the account and cannot requeue")
	g.structures._open({"mode": "receipt", "poi": poi.id, "lines": []})
	director._offer("enemies", "brute", pos)
	director.advance(0.61)
	# Review 2026-12-02: a reward / receipt modal is never closed by an intro; the intro waits for it.
	s.check(g.structures.is_open() and g.structures.meta().decision.mode == "receipt" and not director.holding(), "an open reward modal stays; the intro waits")
	g.structures._close()
	director.advance(0.61)
	s.check(director.holding(), "the queued intro plays once the reward is closed")
	director.advance(3.4)
	director.advance(0.31)
	s.check(director.holding(), "the intro waits for the player instead of timing out (user 4 Dec)")
	director.dismiss()
	director.advance(0.31)
	s.check(not director.holding(), "a key / click ends it")
	var reopened := preload("res://scripts/intro_director.gd").new()
	g.add_child(reopened)
	reopened.setup(g)
	reopened.normal_enabled = true
	reopened._offer("enemies", "fast", pos)
	s.check(reopened.queue.is_empty(), "an independent director reads the same account record of seen kinds")
	g.account.data = original
	s.finish()
