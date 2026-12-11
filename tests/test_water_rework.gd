extends RefCounted
## Candidate E through native Water, crafting, and the shared combat event path.
const V := preload("res://scripts/dev/vnext_validation.gd")


func _hit(g, recipe: String, target, filters := []) -> void:
	var program: Dictionary = g.rl.compile_recipe(recipe)
	var ctx: Dictionary = g.combat.ctx_new(-100)
	ctx["direct_hit"] = true
	var ops: Array = program.ops
	if not filters.is_empty():
		ops = ops.filter(func(o): return o.family in filters)
	g.combat.run_event(ops, target, target.tile_pos(), ctx)


func _spawn_dummy(g, s_pos: float, hp := 5000.0):
	g._spawn("normal", s_pos)
	var e = g.enemies.back()
	e.hp = hp
	e.max_hp = hp
	e.armor = 0.0
	e.shield = 0.0
	e.base_speed = 0.0
	e.control_resist = 1.0
	return e

func run(_g, t) -> void:
	t.context = "water_rework"
	var g = await t.fresh_game()
	g.paused = false

	# All Wet sources accrue one shared target head.
	var e2 = _spawn_dummy(g, 5.0)
	_hit(g, "water2", e2)
	t.check(e2.has("wet") and e2.wet_head == 1, "water2 starts Hydrostatic Head without reading it")
	for _i in 20:
		g.combat.tick_statuses(e2, 0.1)
	t.check(e2.wet_head == 5, "water2 wet ramps to the cap")
	_hit(g, "water3", e2)
	g.combat.tick_statuses(e2, 1.01)
	t.check(e2.has("wet") and e2.wet_head == 5 and e2.get_all("wet").size() == 1,
		"overlapping Wet sources retain shared head after the first expires")
	e2.alive = false

	# 2. G3 water3 initializes head=1 on soak and ramps +1 per 0.5s to cap 5
	var e3 = _spawn_dummy(g, 6.0)
	_hit(g, "water3", e3)
	t.check(e3.has("wet") and e3.wet_head == 1, "water3 initializes Hydrostatic Head to 1 on soak", str(e3.wet_head))
	for _i in 10:
		g.combat.tick_statuses(e3, 0.1) # +1.0s -> +2 head -> head=3
	t.check(e3.wet_head == 3, "water3 ramps head to 3 after 1.0s continuously wet", str(e3.wet_head))
	for _i in 20:
		g.combat.tick_statuses(e3, 0.1) # +2.0s -> cap 5
	t.check(e3.wet_head == 5, "water3 caps Hydrostatic Head at 5", str(e3.wet_head))

	# 3. Direct damage is amplified by Hydrostatic Head
	var amp0: float = V.stat(g, "water.head_amp")
	var hp_before: float = e3.hp
	_hit(g, "water3", e3)
	var dealt: float = hp_before - e3.hp
	t.check(V.stat(g, "water.head_amp") == amp0 + 1.0 and is_equal_approx(dealt, 28.0 * 1.25),
		"water3 direct hit amplified by exactly +25% at head=5", str(dealt))

	# 4. wet_douses_burn immediately clears wet & resets head to 0
	var resets0: float = V.stat(g, "water.head_douse_reset")
	_hit(g, "fire2", e3)
	t.check(not e3.has("wet") and e3.wet_head == 0 and V.stat(g, "water.head_douse_reset") == resets0 + 1.0,
		"wet_douses_burn immediately resets Hydrostatic Head to 0")

	# 5. Wet expiry clears head to 0
	_hit(g, "water3", e3)
	t.check(e3.wet_head == 1, "re-soak restarts head at 1")
	for _i in 40:
		g.combat.tick_statuses(e3, 0.1) # 4.0s > 3.5s wet_dur -> expires
	t.check(not e3.has("wet") and e3.wet_head == 0, "wet expiry resets Hydrostatic Head to 0")
	e3.alive = false

	_check_decompression(g, t, 4)
	_check_decompression(g, t, 5)
	_check_grafts(g, t)
	_check_interactions(g, t)
	await _check_support(t)
	t.finish()


func _check_decompression(g, t, grade: int) -> void:
	var recipe := "water%d" % grade
	var base: float = g.rl.grade_stats("water", grade).hit
	var per_head := 0.06 if grade == 4 else 0.07
	var source = _spawn_dummy(g, 8.0)
	var wet_neighbor = _spawn_dummy(g, 9.0)
	var capped_neighbor = _spawn_dummy(g, 10.0)
	var plain_wet = _spawn_dummy(g, 11.0)
	var expired = _spawn_dummy(g, 16.0)
	for enemy in [source, wet_neighbor, capped_neighbor, expired]:
		_hit(g, recipe, enemy)
	_hit(g, "water2", plain_wet)
	var dry = _spawn_dummy(g, 12.0)
	var edge = _spawn_dummy(g, 12.5)
	var outer = _spawn_dummy(g, 13.0)
	var leaked = _spawn_dummy(g, 14.0)
	var dead = _spawn_dummy(g, 15.0)
	# Set tile offsets directly to isolate Decompression from lane placement and native AreaImpact/Replay.
	var enemies := [source, wet_neighbor, capped_neighbor, plain_wet, expired, dry, edge, outer, leaked, dead]
	var offsets := [0.0, 0.69, 0.60, 0.50, 0.55, 0.75, 1.19, 1.21, 0.30, 0.40]
	for i in enemies.size():
		enemies[i].position = Vector3(2.0 * offsets[i], 0.0, 0.0)
		enemies[i].hp = 5000.0
	leaked.leaked = true
	dead.alive = false
	var neighbor_wet: Dictionary = wet_neighbor.get_all("wet")[0]
	source.wet_head = 4
	wet_neighbor.wet_head = 2
	capped_neighbor.wet_head = 5
	var expired_wet: Dictionary = expired.get_all("wet")[0]
	expired_wet.left = 0.0
	var neighbor_left: float = neighbor_wet.left
	var dec0: float = V.stat(g, "water.decompression")
	var spr0: float = V.stat(g, "water.pressure_wave_spread")
	_hit(g, recipe, source, ["Damage", "HeadReader", "Decompression"])
	t.check(V.stat(g, "water.decompression") == dec0 and wet_neighbor.hp == 5000.0
		and is_equal_approx(5000.0 - source.hp, base * (1.0 + 4.0 * per_head)), "G%d head 4 has no Decompression" % grade)
	source.hp = 5000.0
	source.wet_head = 5
	_hit(g, recipe, source, ["Damage", "HeadReader", "Decompression"])
	var direct := base * (1.0 + 5.0 * per_head) * 1.35
	var splash := direct * 0.35
	t.check(is_equal_approx(5000.0 - source.hp, direct) and source.wet_head == 5, "G%d gets +35%% at cap and keeps head" % grade)
	t.check(V.stat(g, "water.decompression") == dec0 + 1.0 and is_equal_approx(5000.0 - capped_neighbor.hp, splash),
		"G%d hits the capped neighbour once without a cascade" % grade)
	t.check(is_equal_approx(5000.0 - wet_neighbor.hp, splash), "G%d splashes 35%% of the hit within 0.7 tiles" % grade)
	t.check(is_equal_approx(5000.0 - plain_wet.hp, splash) and plain_wet.wet_head == (2 if grade == 5 else 1), "G%d recognises wet sourced by G2" % grade)
	t.check(is_equal_approx(5000.0 - expired.hp, splash) and expired.wet_head == 1 and expired_wet.left == 0.0,
		"G%d splashes a neighbour with expired wet without reviving it" % grade)
	t.check(is_equal_approx(5000.0 - dry.hp, splash if grade == 5 else 0.0) and not dry.has("wet"),
		"G%d dry neighbour at 0.75 tiles gets only in-range damage" % grade)
	t.check(is_equal_approx(5000.0 - edge.hp, splash if grade == 5 else 0.0) and not edge.has("wet"),
		"G%d dry neighbour at 1.19 tiles gets only in-range damage" % grade)
	t.check(outer.hp == 5000.0 and dead.hp == 5000.0 and leaked.hp == 5000.0, "G%d skips targets beyond 1.2, dead or leaked" % grade)
	t.check(wet_neighbor.wet_head == (3 if grade == 5 else 2) and capped_neighbor.wet_head == 5
		and neighbor_wet.left == neighbor_left and V.stat(g, "water.pressure_wave_spread") == spr0 + (2.0 if grade == 5 else 0.0),
		"G%d spread raises eligible wet head once, capped, with no refresh" % grade)
	for enemy in enemies:
		enemy.alive = false

func _check_grafts(g, t) -> void:
	V.reset(g)
	var source = _spawn_dummy(g, 6.0)
	var near = _spawn_dummy(g, 6.0)
	var far = _spawn_dummy(g, 6.0)
	source.position = Vector3.ZERO
	near.position = Vector3(1.0, 0.0, 0.0)
	far.position = Vector3(2.0, 0.0, 0.0)
	for e in [source, near, far]:
		_hit(g, "water2", e)
		g.combat.tick_statuses(e, 2.0)
		e.hp = e.max_hp

	_hit(g, "wind1{wind_hit:[water3:hydrostatic_head,water5:hydrostatic_head]}", source)
	var base: float = g.rl.grade_stats("wind", 1).hit
	t.check(is_equal_approx(source.max_hp - source.hp, base * 1.35), "two reader sources use the higher G5 rate")
	source.hp = source.max_hp
	var recipe := "wind1{wind_hit:[water4:decompression{decompression:[water5:pressure_wave{pressure_wave:[ice2:chill]},ice2:chill]},water5:pressure_wave]}"
	var burst0 := V.stat(g, "water.decompression")
	var damage0 := V.stat(g, "dmg.wind")
	_hit(g, recipe, source)
	var direct := base * 1.35
	t.check(V.stat(g, "water.decompression") == burst0 + 1.0, "competing bursts and a nested reader cannot cascade")
	t.check(is_equal_approx(source.max_hp - source.hp, direct)
		and is_equal_approx(near.max_hp - near.hp, direct * 0.35)
		and is_equal_approx(far.max_hp - far.hp, direct * 0.35), "G5 radius wins and only one splash is delivered")
	t.check(near.has("slow") and not far.has("slow"), "decompression graft acts within its own radius")
	t.check(is_equal_approx(V.stat(g, "dmg.wind") - damage0, direct * 1.7), "splash inherits the actual hit element")

	var p: Dictionary = g.rl.compile_recipe(recipe)
	var ctx: Dictionary = g.combat.ctx_new(-100)
	ctx["direct_hit"] = true
	ctx["non_decompressive"] = true
	var child: Dictionary = g.combat.child_ctx(ctx, 1, 1.0)
	t.check(child.get("non_decompressive", false), "descendants retain splash lineage")
	g.combat.run_event(p.ops, source, source.tile_pos(), ctx)
	t.check(V.stat(g, "water.decompression") == burst0 + 1.0, "flagged direct delivery cannot burst")

	var old := "water5{wave:[ice2:chill],backflow:[wind2:confluence],push:[blood1:bleed]}"
	var compiled: Dictionary = g.rl.compile_recipe(old)
	t.check(compiled.canonical == "water5{hydrostatic_head:[blood1:bleed],decompression:[wind2:confluence],pressure_wave:[ice2:chill]}", "old recipe slot IDs canonicalise")
	var active: Array = g.rl.spec.runes.water.abilities.map(func(a): return a.id)
	t.check(active == ["water_hit", "wet", "hydrostatic_head", "decompression", "pressure_wave"], "active Water catalogue")
	t.check(g.rl.compile_recipe("water5").ops.all(func(o): return not o.family in ["ForceMove", "Replay", "TravelingWave", "AreaImpact"]), "native Water contains only Candidate E families")


func _check_interactions(g, t) -> void:
	V.reset(g)
	var wet = _spawn_dummy(g, 6.0)
	var dry = _spawn_dummy(g, 6.0)
	_hit(g, "water2", wet)
	var before: float = wet.hp
	_hit(g, "electric1", wet)
	var electric_hit: float = g.rl.grade_stats("electric", 1).hit
	t.check(is_equal_approx(before - wet.hp, electric_hit * float(g.combat.INTER.wet_conducts.effect.damage_mult)), "wet electric conduct damage survives")
	wet.control_resist = 0.2
	dry.control_resist = 0.2
	_hit(g, "ice3", wet)
	_hit(g, "ice3", dry)
	t.check(wet.frozen_until > g.now and dry.frozen_until <= g.now and dry.has("slow"), "wet lowers the existing Ice freeze threshold")
	_hit(g, "blood1", wet)
	t.check(wet.has("bleed") and wet.wet_head > 0, "bleed coexists with wet")
	var push0 := V.stat(g, "push")
	_hit(g, "water3{push:[blood3:bleed]}", wet)
	t.check(V.stat(g, "push") == push0, "Water's old push slot cannot deliver displacement")
	V.reset(g)
	var chain_from = _spawn_dummy(g, 7.0)
	var chain_to = _spawn_dummy(g, 8.0)
	var chain_range: float = g.combat.BUD.chain_range_tiles
	var reach_mult: float = g.combat.INTER.wet_conducts.effect.chain_range_mult
	chain_from.position = Vector3.ZERO
	chain_to.position = Vector3(chain_range * (1.0 + reach_mult), 0.0, 0.0)
	var hops := V.stat(g, "prop.ChainTransfer.hit")
	_hit(g, "electric2", chain_from)
	t.check(V.stat(g, "prop.ChainTransfer.hit") == hops, "dry chain cannot reach beyond normal range")
	_hit(g, "water2", chain_from)
	_hit(g, "electric2", chain_from)
	t.check(V.stat(g, "prop.ChainTransfer.hit") == hops + 1, "wet chain reaches the existing extended range")

	V.reset(g)
	var anchor = _spawn_dummy(g, 7.0)
	var pushed = _spawn_dummy(g, 7.5)
	pushed.control_resist = 0.0
	pushed.spawn_s = 0.0
	pushed.navigation = null
	V.reveal(g, pushed.cell(), 3.0)      # route control acts only on visible enemies (combat_routes.eligible)
	_hit(g, "blood1", pushed)
	var bleed_hp: float = pushed.hp
	_hit(g, "wind2", anchor)
	t.check(pushed.s < 7.5 and pushed.hp < bleed_hp, "Wind still displaces and pays forced-movement Bleed")


func _check_support(t) -> void:
	t.fresh_supporters = true
	var g = await t.fresh_game(true)
	t.fresh_supporters = false
	var cells: Array = g.wb.buildable.keys().filter(func(c): return g.cell_visible(c))
	var first: Vector2i = cells[0]
	cells.sort_custom(func(a, b): return a.distance_squared_to(first) < b.distance_squared_to(first))
	var attacker = g.place_tower(first, 0)
	attacker.configure_body("hunter", 1)
	attacker.set_rune(g.rl.parse("wind1"))
	var supporter = g.place_tower(cells[1], 0)
	supporter.configure_body("support_pulse", 1)
	supporter.set_rune(g.rl.parse("water5"))
	var e = _spawn_dummy(g, 6.0)
	_hit(g, "water2", e)
	g.combat.tick_statuses(e, 2.0)
	g.combat.support.refresh(1.0)
	var head0 := V.stat(g, "water.head_amp")
	g.combat.run_event(attacker.hit_ops, e, e.tile_pos(), attacker.root_ctx())
	t.check(V.stat(g, "water.head_amp") == head0 + 1.0 and V.stat(g, "support.grant.Decompression") > 0,
		"native Water supporter carries both modifiers on attacker direct hits")
	attacker.set_rune(g.rl.parse("wind1{wind_hit:[water3:hydrostatic_head]}"))
	supporter.set_rune(g.rl.parse("wind1{wind_hit:[water5:hydrostatic_head]}"))
	g.combat.support.refresh(1.0)
	var ops: Array = g.combat.support.with_grants(attacker.hit_ops, attacker.root_ctx())
	t.check(ops.any(func(o): return o.family == "HeadReader" and float(o.params.head_rate) > 0.06 \
		and bool(o.get("supporter_generated", false))), "grafted supporter supplies a stronger reader through existing grants")
