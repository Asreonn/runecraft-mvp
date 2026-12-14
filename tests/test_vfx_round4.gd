extends RefCounted
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
func run(g, t) -> void:
	g.vfx.set_process(false)
	var kit: Kit = g.vfx.kit
	kit.cosmetics = true
	var at: Vector3 = g.path_point(g.camps.camps[0].s)
	g.vfx.set_cosmetics(true)
	for action in ["tower_build","tower_sell"]:
		kit.clear_all()
		kit.play(action,at,"light")
		t.check(kit.anims.any(func(a): return a.shape=="frame"),action+" has a planted frame")
		for a in kit.anims:
			if a.shape=="swirl": t.check((a.height>0)==(action=="tower_build"),action+" sweep direction")
		kit.step(2.0)
		t.check(kit.anims.is_empty(),"placement releases")
	var BodyView := preload("res://scripts/body_view.gd")
	var tower = t.build(g)
	var placement: Kit = g.vfx._placement_kit
	for body_id in ["current", "prism"]:
		tower.configure_body(body_id, 1)
		var actual_y: float = tower.orbit.position.y
		var expected_y: float = BodyView.rune_y(body_id, 1) * tower.VIEW_SCALE
		t.check(is_equal_approx(actual_y, expected_y) and actual_y > 0.5, body_id + " fixture has its authored socket height")
		for action in ["rune_socket", "rune_unsocket"]:
			placement.clear_all()
			# Exercise the unchanged gameplay facade: origin identifies the actual tower.
			g.vfx.event(action, tower.position, "fire")
			var gems: Array = placement.anims.filter(func(a): return a.shape=="gem")
			t.check(gems.size()==1,action+" moves a single stone")
			if gems.size()==1:
				t.check(gems[0].origin.is_equal_approx(tower.position+Vector3.UP*actual_y), action+" uses the real socket")
				t.check(gems[0].motion==(Kit.DOWN if action=="rune_socket" else Kit.UP),"opposite socket directions")
	placement.clear_all()
	g.vfx.event("rune_socket", at, "fire", {"socket_y": 2.345, "tower": tower})
	var explicit: Array = placement.anims.filter(func(a): return a.shape=="gem")
	t.check(explicit.size() == 1 and is_equal_approx(float(explicit[0].origin.y-at.y), 2.345), "explicit socket_y context is preserved")
	placement.clear_all()
	g.vfx.event("rune_unsocket", at, "fire", {"tower": tower})
	var contextual: Array = placement.anims.filter(func(a): return a.shape=="gem")
	t.check(contextual.size() == 1 and is_equal_approx(float(contextual[0].origin.y-at.y), tower.orbit.position.y), "tool tower context supplies its actual socket")
	t.finish()
