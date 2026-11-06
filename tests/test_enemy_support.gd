extends RefCounted

const Support := preload("res://scripts/enemy_support.gd")

class Actor extends RefCounted:
	var eid := 1
	var hp := 50.0
	var max_hp := 100.0
	var alive := true
	var leaked := false
	var st: Dictionary = {}
	var frozen_until := -1.0
	var stun_until := -1.0
	var pos := Vector3.ZERO
	var support: Dictionary = {}
	var support_next_at := -1.0
	func world_pos() -> Vector3:
		return pos

func run(_g, t) -> void:
	t.context = "enemy_support"
	var source := Actor.new()
	source.support = {"period":2.0,"radius":2.0,"heal_flat":2.0,"heal_fraction":0.1,
		"status_shorten":0.25,"buff_duration":3.0,"armor_up":0.15,"control_resist_up":0.2}
	var ally := Actor.new()
	ally.eid = 2
	ally.pos = Vector3(4,0,0)
	var far := Actor.new()
	far.pos = Vector3(4.01,0,0)
	var dead := Actor.new()
	dead.alive = false
	dead.hp = 0
	var leaked := Actor.new()
	leaked.leaked = true
	t.check(Support.pulse(source,[source,ally,far,dead,leaked],0) == 1, "only living allies inside actual world radius")
	t.check(source.hp == 50 and ally.hp == 62 and far.hp == 50 and dead.hp == 0 and leaked.hp == 50, "no self heal or resurrection")
	ally.hp = 50
	ally.st["poison|a"] = {"left":8.0,"op":{"params":{"heal_supp":0.3}}}
	ally.st["poison|b"] = {"left":8.0,"op":{"params":{"heal_supp":0.4}}}
	ally.st["poison|expired"] = {"left":0.0,"op":{"params":{"heal_supp":1.0}}}
	ally.frozen_until = 14
	ally.stun_until = 12
	Support.pulse(source,[ally],10)
	t.check(is_equal_approx(ally.hp,57.2), "strongest active poison suppresses healing")
	t.check(ally.st["poison|a"].left == 6 and ally.frozen_until == 13 and ally.stun_until == 11.5, "remaining durations shortened once per pulse")
	t.check(ally.st["support_buff|1"].left == 3 and ally.st["support_buff|1"].armor_up == 0.15, "buff refresh never compounds")
	t.check(Support.step(source,[ally],0) == 0 and Support.step(source,[ally],1.9) == 0, "first cast waits full period")
	t.check(Support.step(source,[ally],2.05) == 1 and source.support_next_at == 4, "normal overshoot carried")
	t.check(Support.step(source,[ally],100) == 1 and source.support_next_at == 102 and Support.step(source,[ally],100) == 0, "one cast maximum after long backlog")
	ally.hp = 99
	Support.pulse(source,[ally],100)
	t.check(ally.hp <= ally.max_hp, "healing capped at max HP")
	var stats: Dictionary = {}
	ally.hp = 50
	ally.st.clear()
	ally.st["poison|stats"] = {"left":8.0,"op":{"params":{"heal_supp":0.5}}}
	Support.pulse(source,[ally],100,stats)
	t.check(stats["support.casts"] == 1 and stats["support.affected"] == 1 and stats["support.healed"] == 6 and stats["support.heal_suppressed"] == 6, "support counters record real healing and suppressed missing HP")
	ally.hp = 98
	Support.pulse(source,[ally],100,stats)
	t.check(stats["support.healed"] == 8 and stats["support.heal_suppressed"] == 6, "overheal does not inflate suppressed healing")
	source.frozen_until = 200
	source.stun_until = 210
	t.check(Support.step(source,[ally],150,0,stats) == 0 and Support.pulse(source,[ally],205,stats) == 0, "frozen or stunned support cannot cast")
	t.check(Support.step(source,[ally],210,0,stats) == 1 and source.support_next_at == 212 and Support.step(source,[ally],210,0,stats) == 0, "control postpones cast without backlog burst")
	t.finish()
