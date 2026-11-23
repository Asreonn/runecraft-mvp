extends RefCounted
## VN3-1a / VN3-2a: tower bodies V2. Data matches the spec; user 2026-11-19: a tower has NO basic attack of its own —
## without a rune it does nothing, with a rune only the rune hits, multiplied by the body's rune power (rune_mult, grows
## with grade); grade only scales numbers; each of the 14 mechanics does what the codex says and never loops (no echo of
## an echo, no death wave from a death wave, no bounce revisit); support is credited apart from own damage.
const V := preload("res://scripts/dev/vnext_validation.gd")
const Bodies := preload("res://scripts/bodies.gd")

var g
var t


func _tower(body: String, grade: int, recipe = "fire1"):
	for o in g.towers.duplicate():
		if o.has_method("cleanup"): o.cleanup()
		g.towers.erase(o)
		o.queue_free()
	V.reset(g)
	var es: Array = V.enemies(g, 6, 6.0, 0.35, 1e6)
	var want: Vector3 = g.path_point(6.8)
	var best := Vector2i(-1, -1)
	var bd := INF
	for c in g.wb.buildable.keys():
		var d: float = g.cell_world(c).distance_to(want)
		if d < bd and d > 1.5:
			bd = d
			best = c
	var tw = g.place_tower(best, 0)
	tw.configure_body(body, grade)
	if recipe != null:
		tw.set_rune(g.rl.parse(recipe))
	tw.body_timer = 0.0
	return [tw, es]


func _attack(tw, n := 1) -> void:
	for i in n:
		tw.body_timer = 0.0
		Bodies.step(tw, 0.01)


func _src(tw, src: String) -> float:
	return float(g.combat.stats.get("src.%s.%d" % [src, tw.tid], 0.0))


func run(game, tt) -> void:
	g = game
	t = tt
	Bodies.instant = true
	var D: Dictionary = Bodies.data()
	# ---- data (spec §2, §3)
	t.check(Bodies.attacker_ids().size() == 14 and Bodies.supporter_ids().size() == 14, "14 attacker bodies (+14 supporter bodies, tests/test_support_system.gd)")
	var rar := {}
	var shape_ok := true
	for id in Bodies.attacker_ids():
		var b: Dictionary = D.bodies[id]
		rar[b.rarity] = int(rar.get(b.rarity, 0)) + 1
		shape_ok = shape_ok and b.dmg_mult.size() == 5 and b.aps_mult.size() == 5 and float(b.dmg_mult[0]) == 1.0 and float(b.aps_mult[0]) == 1.0
	t.check(shape_ok, "every body has 5 damage / APS multipliers starting at 1.0")
	t.check(rar == {"common": 4, "uncommon": 4, "rare": 3, "epic": 2, "legendary": 1}, "rarity counts 4/4/3/2/1", str(rar))
	t.check(is_equal_approx(Bodies.damage("ricochet", 5), 6 * 5.15) and is_equal_approx(Bodies.aps("ricochet", 5), 1.10 * 1.18), "spec example: G5 Ricochet 30.9 damage, 1.298 APS")
	t.check(Bodies.rarity("executioner") == "legendary" and Bodies.rarity("sentinel") == "common", "rarity is a fixed property of the body")

	# ---- no basic attack: a body tower without a rune does nothing
	var r: Array = _tower("sentinel", 1, null)
	var tw = r[0]
	_attack(tw)
	t.check(_src(tw, "body") == 0.0 and _src(tw, "rune") == 0.0 and tw.body_attacks == 0, "a body tower without a rune does not attack")

	# ---- with a rune only the rune deals damage, multiplied by the body's rune power
	r = _tower("sentinel", 1, "fire1")
	tw = r[0]
	var e0 = r[1][0]
	_attack(tw)
	var rune_dmg := _src(tw, "rune")
	var total := float(g.combat.stats.get("tower.%d" % tw.tid, 0.0))
	t.check(rune_dmg > 0.0 and _src(tw, "body") == 0.0 and is_equal_approx(total, rune_dmg), "only the rune deals the tower's damage (no body payload)", "%s / %s" % [rune_dmg, total])
	t.check(is_equal_approx(tw.power_mult(), Bodies.rune_mult("sentinel", 1)) and Bodies.rune_mult("sentinel", 1) > 1.0, "the body multiplies the rune's hit power", str(tw.power_mult()))
	var ctx: Dictionary = tw.root_ctx()
	var plain: Dictionary = tw.root_ctx()
	plain.power = float(plain.power) / Bodies.rune_mult("sentinel", 1)
	var before := float(g.combat.stats.get("src.rune.%d" % tw.tid, 0.0))
	g.combat.run_event(tw.hit_ops, r[1][1], r[1][1].tile_pos(), plain)
	var neutral_rune := float(g.combat.stats.get("src.rune.%d" % tw.tid, 0.0)) - before
	before = float(g.combat.stats.get("src.rune.%d" % tw.tid, 0.0))
	g.combat.run_event(tw.hit_ops, r[1][2], r[1][2].tile_pos(), ctx)
	var body_rune := float(g.combat.stats.get("src.rune.%d" % tw.tid, 0.0)) - before
	t.check(absf(body_rune - neutral_rune * Bodies.rune_mult("sentinel", 1)) < 0.01 * maxf(1.0, body_rune), "the rune hit is exactly ×rune power", "%s vs %s" % [body_rune, neutral_rune])
	t.check(is_equal_approx(Bodies.rune_mult("hunter", 1), 1.5) and is_equal_approx(Bodies.rune_mult("hunter", 5), 2.0), "Hunter rune power ×1.5 at G1, ×2.0 at G5 (data rune_power)")

	# ---- grade scales numbers only (same mechanic, bigger multiplier, faster)
	r = _tower("hunter", 1)
	var p1: float = Bodies.period(r[0])
	_attack(r[0])
	var d1 := _src(r[0], "rune")
	r = _tower("hunter", 5)
	var p5: float = Bodies.period(r[0])
	_attack(r[0])
	var d5 := _src(r[0], "rune")
	t.check(d5 > d1 * 1.2 and p5 < p1 and Bodies.mechanic("hunter") == "focus", "G5 hits harder and faster with the same mechanic", "%s→%s, %s→%s" % [d1, d5, p1, p5])

	# ---- mechanics
	r = _tower("hunter", 3)
	_attack(r[0], 4)
	t.check(r[0].body_focus_stacks == 4, "Hunter stacks focus on the same target (cap at G3: 4)", str(r[0].body_focus_stacks))

	r = _tower("ricochet", 3)
	_attack(r[0])
	var hit: int = r[1].filter(func(e): return e.hp < e.max_hp).size()
	t.check(hit == 4, "Ricochet G3: target + 3 bounces, each a different enemy", str(hit))

	r = _tower("prism", 3)
	_attack(r[0])
	hit = r[1].filter(func(e): return e.hp < e.max_hp).size()
	t.check(hit == 3, "Prism G3 shares the shot between 3 targets", str(hit))

	r = _tower("bell", 1)
	_attack(r[0], 6)
	t.check(int(g.combat.stats.get("body.echo", 0)) == 1, "Bell G1 echoes on the 6th attack")
	V.advance(g, 1.0, 0.1)
	t.check(int(g.combat.stats.get("body.echo", 0)) == 1 and r[0].body_attacks == 6, "an echo never echoes or counts as an attack")

	r = _tower("rhythm", 2)
	_attack(r[0], 4)
	t.check(int(g.combat.stats.get("body.rhythm", 0)) == 1, "Rhythm empowers every 4th attack")

	r = _tower("executioner", 1)
	for e in r[1]:
		e.hp = e.max_hp * 0.3
	_attack(r[0])
	t.check(int(g.combat.stats.get("body.execute", 0)) == 1, "Executioner empowers hits under 40% HP")

	r = _tower("piercer", 2)
	_attack(r[0])
	t.check(int(g.combat.stats.get("body.hit", 0)) >= 1 and int(g.combat.stats.get("body.hit", 0)) <= 3, "Piercer hits at most 3 enemies on its line at G2", str(g.combat.stats.get("body.hit", 0)))

	# Marker: damage-taken mark credited as support of the marker, never as its own damage
	r = _tower("marker", 5)
	var mk = r[0]
	_attack(mk)
	var mark_target = r[1].filter(func(e): return e.st.has("lit|body.marker"))
	t.check(mark_target.size() == 1, "Marker marks its target")
	var other = g.place_tower(mk.cell + Vector2i(1, 0) if g.wb.buildable.has(mk.cell + Vector2i(1, 0)) else mk.cell + Vector2i(-1, 0), 0)
	other.configure_body("sentinel", 1)
	other.set_rune(g.rl.parse("fire1"))                  # only a rune hits (no basic attack)
	other.target = mark_target[0]
	other.body_timer = 0.0
	Bodies.attack(other, mark_target[0], false)
	t.check(float(g.combat.stats.get("support.%d" % mk.tid, 0.0)) > 0.0, "another tower's hit on the mark credits Marker support")

	# Resonance aura: strongest only, support credit
	r = _tower("resonance", 5)
	var rs = r[0]
	var near = g.place_tower(rs.cell + Vector2i(1, 0) if g.wb.buildable.has(rs.cell + Vector2i(1, 0)) else rs.cell + Vector2i(-1, 0), 0)
	near.configure_body("sentinel", 1)
	near.set_rune(g.rl.parse("fire1"))
	t.check(is_equal_approx(Bodies.speed_mult(near), g.artifacts.attack_speed_mult(near) * 1.08), "Resonance G5 gives +8% attack speed nearby")
	Bodies.attack(near, r[1][0], false)
	t.check(float(g.combat.stats.get("support.%d" % rs.tid, 0.0)) > 0.0, "a buffed tower's damage credits Resonance support")

	# Harvest: one death wave per death, a wave kill never makes another wave
	r = _tower("harvest", 3)
	for e in r[1]:
		e.hp = 1.0
		e.max_hp = 100.0
	r[1][0].hp = 0.5
	_attack(r[0])
	t.check(int(g.combat.stats.get("body.death_wave", 0)) == 1, "Harvest: a kill makes exactly one death wave (waves do not chain)", str(g.combat.stats.get("body.death_wave", 0)))

	# Current: shared capped slow; Disruptor: armor break + heal cut
	r = _tower("current", 5)
	_attack(r[0], 3)
	var slows: Array = r[1].map(func(e): return e.st.get("slow|body.current", {}).get("pct", 0.0))
	t.check(slows.max() > 0.0 and slows.max() <= 0.35, "Current slows (one shared instance, capped)", str(slows))
	r = _tower("disruptor", 5)
	_attack(r[0])
	var dt = r[1].filter(func(e): return e.st.has("shred|body.disruptor"))
	t.check(dt.size() == 1 and is_equal_approx(Bodies.heal_cut(dt[0], g.now), 0.35), "Disruptor breaks armor and cuts healing")

	# Trapper: trap cap per grade
	r = _tower("trapper", 1)
	_attack(r[0], 3)
	t.check(r[0].traps.size() <= 1, "Trapper G1 keeps at most 1 trap", str(r[0].traps.size()))

	# Sentinel: hits harder nearer the castle
	t.check(Bodies.value("sentinel", "near_bonus", 5) == 0.30, "Sentinel G5 near bonus 30%")

	Bodies.instant = false
	t.finish()
