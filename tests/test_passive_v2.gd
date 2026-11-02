extends RefCounted
## Passive decisions (user, 2026-11-02) against the real compiler and combat runtime:
## 1. Echo T3 alternates 5 / 4 attacks, the other tiers are unchanged, and the rhythm survives save / load.
## 2. Echo on burn / poison / bleed / fire trail leaves ONE deferred right (next natural tick / tile / trail delivery,
##    alive until that application's own end, never stacked or extended); the status keeps the canonical program.
## 3. Breaking Point keeps the early poison threshold and no longer lowers the stack cap (G1 … G5 regression).
## The research A/B arms of passive v2 live in docs/research/passive_v2 (tools/passive_v2_*; arm B is now the game).
const Towers = preload("res://scripts/towers.gd")


func _item(id: String, tier: int = 5) -> Dictionary:
	return {"passive": id, "tier": tier}


func _enemy(g: Node) -> Node:
	g._spawn("normal")
	var e: Node = g.enemies.back()
	e.hp = 1000000.0
	e.armor = 0.0
	return e


func _clear(g: Node) -> void:
	for e: Node in g.enemies:
		e.free()
	g.enemies.clear()
	g.combat.fields.clear()
	g.combat.membership.clear()
	g.combat.minis.clear()
	g.combat.stats.clear()


func _op(c: Dictionary, family: String, status: String = "") -> Dictionary:
	for o: Dictionary in Towers.walk(c.ops):
		if o.family == family and (status == "" or o.params.get("status", "") == status):
			return o
	return {}


func _trig(g: Node) -> int:
	return int(g.combat.stats.get("graft_trigger", 0))


func _advance(g: Node, e: Node, seconds: float) -> void:
	for i: int in roundi(seconds * 100):
		g.now += 0.01
		if is_instance_valid(e) and e.alive:
			g.combat.tick_statuses(e, 0.01)


func run(g: Node, t: SceneTree) -> void:
	t.context = "passive-v2"
	var tower: Node = g.place_tower(g.wb.buildable.keys()[0], 0)
	tower.configure("sharpshooter", "epic", {"attack": 1.0, "power": 1.0, "range_add": 0.0})
	var start: float = g.now
	_echo_rhythm(g, tower, t)
	_echo_dot(g, tower, t)
	_echo_trail(g, tower, t)
	_fracture(g, tower, t)
	_clear(g)
	g.now = start
	_echo_save(g, tower, t)
	t.finish()


# ---------------------------------------------------------------- 1. Echo rhythm

func _echo_rhythm(g: Node, tower: Node, t: SceneTree) -> void:
	tower.set_rune(g.rl.parse("light1{light_beam:[fire1]}"))
	var expect := {1: [6, 12, 18, 24, 30, 36], 2: [5, 10, 15, 20, 25, 30, 35], 3: [5, 9, 14, 18, 23, 27, 32, 36],
		4: [4, 8, 12, 16, 20, 24, 28, 32, 36], 5: [3, 6, 9, 12, 15, 18, 21, 24, 27, 30, 33, 36]}
	for tier: int in range(1, 6):
		tower.passives = [_item("echo", tier), null]
		var got := []
		for n: int in range(1, 37):
			tower.attacks = n
			if tower.root_ctx().echo:
				got.append(n)
		t.check(got == expect[tier], "Echo T%d boundaries" % tier, str(got))
	tower.passives = [_item("echo", 3), null]
	var HT = preload("res://ui/hud_towers.gd")
	var tip: String = HT.passive_tip(_item("echo", 3))
	t.check(tip.contains("5") and tip.contains("4") and not tip.contains("{"), "Echo T3 tooltip names the 5 / 4 rhythm", tip)
	t.check(not HT.passive_tip(_item("echo", 2)).contains("4."), "Echo T2 tooltip keeps its single number")
	tower.attacks = 0
	t.check(not tower.root_ctx().echo, "no Echo before the first attack")


## A save keeps the attack count, so a load continues the rhythm (no reset, no early Echo).
func _echo_save(g: Node, tower: Node, t: SceneTree) -> void:
	tower.configure("sharpshooter", "epic", Towers.roll_stats(g.seed_value, tower.tid, "epic"))   # a valid save
	tower.set_rune(g.rl.parse("light1{light_beam:[fire1]}"))
	tower.passives = [_item("echo", 3), null]
	tower.attacks = 13
	var tid: int = tower.tid
	var d: Dictionary = g.serialize()
	var row: Dictionary = {}
	for x: Dictionary in d.towers:
		if int(x.serial) == tid:
			row = x
	t.check(int(row.get("attacks", -1)) == 13, "save stores the attack count")
	t.check(g.saves.restore(JSON.parse_string(JSON.stringify(d))), "save with an attack count restores")
	var back = null
	for x in g.towers:
		if x.tid == tid:
			back = x
	if not t.check(back != null, "tower restored"):
		return
	t.check(back.attacks == 13, "attack count restored", str(back.attacks))
	back.attacks += 1
	t.check(back.root_ctx().echo, "T3 rhythm continues after load (attack 14 echoes, as without the load)")
	row.erase("attacks")
	t.check(g.saves.restore(JSON.parse_string(JSON.stringify(d))), "older save without an attack count restores")
	for x in g.towers:
		if x.tid == tid:
			back = x
	t.check(back.attacks == 0, "older saves start the rhythm at 0 (the next Echo is never earlier)")
	for x in g.towers.duplicate():
		g.sell_tower(x)


# ---------------------------------------------------------------- 2. Echo on DoT

const DOT := [["fire3{burn:[light1]}", "burn"], ["poison3{poison_tick:[light1]}", "poison"], ["blood3{bleed:[light1]}", "bleed"]]


## One status carrier event (tick, or one tile for bleed); returns the graft triggers it ran.
func _carrier(g: Node, e: Node, status: String) -> int:
	var before := _trig(g)
	if status == "bleed":
		g.combat.move(e, 1.0, false)
		g.now += 1.0
		g.combat.tick_statuses(e, 1.0)
	else:
		_advance(g, e, 1.0)
	return _trig(g) - before


func _apply(g: Node, tower: Node, e: Node, echo: bool) -> void:
	tower.attacks = 3 if echo else 1                  # T5: every 3rd attack
	g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())


func _echo_dot(g: Node, tower: Node, t: SceneTree) -> void:
	tower.passives = [_item("echo", 5), null]
	for fx: Array in DOT:
		var status: String = fx[1]
		tower.set_rune(g.rl.parse(fx[0]))
		var native: Dictionary = _op(tower.compiled, "ApplyStatus", status)
		var life := int(round(float(native.params.dur)))
		# natural life of one application: normal N ticks / N grafts; Echo N + 1 (was 2N)
		var per := {}
		for echo: bool in [false, true]:
			_clear(g)
			var e: Node = _enemy(g)
			_apply(g, tower, e, echo)
			var key: String = e.st.keys()[0]
			t.check(e.st[key].op.slots.values()[0].size() == native.slots.values()[0].size(), "%s %s status stores the canonical program" % [status, "E" if echo else "N"])
			var n := 0
			for i: int in life + 1:
				n += _carrier(g, e, status)
			per[echo] = n
		t.check(per[false] == life and per[true] == life + 1, "%s: one Echo application adds exactly one graft run over its life (N %d, E %d, was %d)" % [status, per[false], per[true], 2 * life], str(per))
		# NE and EN: the next two carrier events run 3 grafts either way
		var two := []
		for order: Array in [[false, true], [true, false]]:
			_clear(g)
			var e: Node = _enemy(g)
			for echo: bool in order:
				_apply(g, tower, e, echo)
			two.append(_carrier(g, e, status) + _carrier(g, e, status))
		t.check(two == [3, 3], "%s: NE / EN give 3 / 3 grafts in the next two events" % status, str(two))
		# E, then only normal refreshes every 2 s for 10 s: 10 events, 11 grafts (was 20)
		_clear(g)
		var e2: Node = _enemy(g)
		_apply(g, tower, e2, true)
		var total := 0
		for i: int in 10:
			if i > 0 and i % 2 == 0:
				_apply(g, tower, e2, false)
			total += _carrier(g, e2, status)
		t.check(total == 11, "%s: Echo then normal refreshes for 10 s runs 11 grafts (was 20)" % status, str(total))
		# a second Echo while a right is pending does not stack
		_clear(g)
		var e3: Node = _enemy(g)
		_apply(g, tower, e3, true)
		_apply(g, tower, e3, true)
		t.check(_carrier(g, e3, status) + _carrier(g, e3, status) == 3, "%s: two Echo applications keep one pending right" % status)
	# bleed: a standing enemy gets no bonus; the right ends with the Echo application, not with refreshes
	tower.set_rune(g.rl.parse("blood3{bleed:[light1]}"))
	_clear(g)
	var b: Node = _enemy(g)
	_apply(g, tower, b, true)
	var bdur := float(_op(tower.compiled, "ApplyStatus", "bleed").params.dur)
	_advance(g, b, bdur - 1.0)
	_apply(g, tower, b, false)                         # normal refresh keeps the status alive
	_advance(g, b, 1.5)                                # the Echo application's own life is over
	var moved := _carrier(g, b, "bleed")
	t.check(moved == 1 and g.combat.stats.get("echo.deferred_expired", 0) == 1, "bleed: the right expires with its application (standing enemy, refresh does not extend it)", str([moved, g.combat.stats]))


func _echo_trail(g: Node, tower: Node, t: SceneTree) -> void:
	tower.passives = [_item("echo", 5), null]
	tower.set_rune(g.rl.parse("fire3{fire_trail:[light1]}"))
	var runs := []
	for echo: bool in [false, true]:
		_clear(g)
		var e: Node = _enemy(g)
		e.s = 20.0                                       # mid-route: room to walk
		e.sync_position()
		_apply(g, tower, e, echo)
		var per := []
		for drop: int in 2:                              # two trail drops; each field (1 s) delivers once to the enemy on it
			var n0: int = g.combat.fields.size()
			var steps := 0
			while g.combat.fields.size() == n0 and steps < 20:
				g.combat.move(e, 0.25, false)
				steps += 1
			var f: Dictionary = g.combat.fields.back() if g.combat.fields.size() > n0 else {}
			t.check(not f.is_empty() and f.subs.size() == 1, "trail %s drop %d keeps the canonical grafts" % ["E" if echo else "N", drop + 1])
			var before := _trig(g)
			for k: int in 12:
				g.now += 0.1
				g.combat.update_fields(0.1)
			per.append(_trig(g) - before)
		runs.append(per)
	t.check(runs[0] == [1, 1] and runs[1] == [2, 1], "fire trail: Echo runs the next trail's first delivery once more, later trails are normal", str(runs))


# ---------------------------------------------------------------- 3. Breaking Point on poison

func _fracture(g: Node, tower: Node, t: SceneTree) -> void:
	tower.passives = [_item("breaking_point", 5), null]
	var rows := []
	for grade: int in range(1, 6):
		var recipe := "poison%d" % grade + ("{toxic_stack:[light1]}" if grade >= 2 else "")
		var base: Dictionary = g.rl.compile_recipe(recipe)
		var c: Dictionary = Towers.apply(base, tower.passives)
		var nat: Dictionary = _op(base, "ApplyStatus", "poison")
		var op: Dictionary = _op(c, "ApplyStatus", "poison")
		var cap := int(nat.params.max_stacks)
		t.check(int(op.params.max_stacks) == cap, "G%d Fracture keeps the stack cap %d" % [grade, cap], str(op.params))
		t.check(int(op.params.stack_threshold) == maxi(1, cap - 1), "G%d Fracture threshold is %d" % [grade, maxi(1, cap - 1)], str(op.params))
		# stacks reach the native cap and the sustained DoT equals the passive-free one (was one stack lower)
		var dot := []
		for passive: bool in [false, true]:
			_clear(g)
			var e: Node = _enemy(g)
			for i: int in cap + 2:
				g.combat.apply_status(e, op if passive else nat, g.combat.ctx_new(tower.tid))
			var hp0: float = e.hp
			_advance(g, e, 2.0)
			dot.append([int(e.get_all("poison")[0].stacks), hp0 - e.hp])
		t.check(dot[1][0] == cap and is_equal_approx(float(dot[1][1]), float(dot[0][1])), "G%d poison at cap: same stacks and DoT as without the passive" % grade, str(dot))
		# the threshold fires one application earlier (G2+: threshold graft), once per crossing
		if grade >= 2:
			var fired := []
			for passive: bool in [false, true]:
				_clear(g)
				var e: Node = _enemy(g)
				var at := -1
				for i: int in cap + 2:
					g.combat.apply_status(e, op if passive else nat, g.combat.ctx_new(tower.tid))
					if at < 0 and g.combat.stats.get("threshold.poison", 0) > 0:
						at = i + 1
				fired.append([at, int(g.combat.stats.get("threshold.poison", 0))])
			t.check(fired[0] == [cap, 1] and fired[1] == [cap - 1, 1], "G%d threshold at application %d instead of %d, once" % [grade, cap - 1, cap], str(fired))
		rows.append({"grade": grade, "cap": cap, "threshold": int(op.params.stack_threshold), "dot_2s": dot})
	# G1 (cap 2): the early threshold is 1; before this decision the cap also fell to 1 (−1/3 of the top DoT)
	var g1: Dictionary = rows[0]
	t.check(g1.cap == 2 and g1.threshold == 1, "G1 regression: cap 2, threshold 1 (was cap 1)", str(g1))
	var g5: Dictionary = rows[4]
	t.check(g5.cap == 8 and g5.threshold == 7, "G5 regression: cap 8 (decision 17 scale), threshold 7", str(g5))
	var f := FileAccess.open("res://tests/artifacts/passive-v2-decisions.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  "))
