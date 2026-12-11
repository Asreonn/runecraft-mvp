extends RefCounted
## Refactor L4 (30 Nov): tower bolts, tower/Legion meteors, volcano blobs and body projectiles deliver their hit from
## combat.schedule in simulation time. The VFX mover is display only: dropping every visual mid-flight changes
## nothing, and a hit never lands before its flight time.

const V := preload("res://scripts/dev/vnext_validation.gd")


func _near_s(g, tower) -> float:
	var best := 0.0
	var bd := 1e9
	var s := 0.0
	while s <= g.wb.curve.get_baked_length() * 0.5:
		var d: float = (g.path_point(s) - tower.global_position).length()
		if d < bd: bd = d; best = s
		s += 0.25
	return best


func run(_g, t) -> void:
	t.context = "delivery_scheduler"
	var g = await t.fresh_game()
	var tower = t.build(g)
	if tower == null:
		t.finish(); return
	tower.set_rune(g.rl.parse("fire1"))
	V.reset(g)
	g.paused = false
	var es: Array = V.enemies(g, 1, _near_s(g, tower), 0.5)
	var e = es[0]
	e.hp = 1000.0
	var hp0: float = e.hp
	var queued: int = g.combat.scheduled.size()
	tower._fire(e)
	t.check(g.combat.scheduled.size() == queued + 1, "a fired bolt queues one scheduled delivery")
	var flight: float = tower._flight_s(e)
	g.vfx.drop_movers()                                   # the visual is gone before it lands
	var start: float = g.now
	while g.now - start < flight - 0.06:
		g.now += 0.05
		g.combat.step_scheduled(0.05)
	t.check(e.hp == hp0, "no damage before the bolt's flight time (%.2f s)" % flight)
	for i in 4:
		g.now += 0.05
		g.combat.step_scheduled(0.05)
	t.check(e.hp < hp0, "the bolt lands after its flight time with no visual mover alive")
	# A sold tower's pending bolt delivers nothing and raises no error.
	hp0 = e.hp
	tower._fire(e)
	g.towers.erase(tower)
	tower.free()
	for i in 40:
		g.now += 0.05
		g.combat.step_scheduled(0.05)
	t.check(e.hp == hp0, "a freed tower's bolt is skipped")
	t.finish()
