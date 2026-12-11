extends RefCounted
## Several living bosses (user 4 Dec): the big war-banner gives way to one compact row per boss (max 3), all visible.

func run(g, t) -> void:
	var st = g.hud.status
	g._spawn("boss")
	st.update_boss(0.1)
	t.check(st.boss_banner.visible and st._boss_rows.all(func(r): return not r.meter.visible), "one boss: the big banner")
	g._spawn("boss")
	g._spawn("boss")
	g._spawn("boss")
	st.update_boss(0.1)
	var shown: Array = st._boss_rows.filter(func(r): return r.meter.visible)
	t.check(not st.boss_banner.visible and shown.size() == 3, "four bosses: big banner hidden, three compact rows (%d)" % shown.size())
	var ys: Array = shown.map(func(r): return r.meter.position.y)
	t.check(ys[1] - ys[0] >= 64.0 and ys[2] - ys[1] >= 64.0, "rows never overlap (%s)" % str(ys))
	for e in g.enemies.duplicate():
		e.alive = false
		e.hp = 0.0
	g._cleanup_dead()
	st.update_boss(0.1)
	t.check(not st.boss_banner.visible and st._boss_rows.all(func(r): return not r.meter.visible), "no boss: nothing shown")
	t.finish()
