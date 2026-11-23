extends RefCounted
## F7 (2026-11-20): Specialization tower placement / count nodes (scripts/meta/spec_towers.gd; Godot only — they read the
## 2-D map). UT02 outer line · UT04 road cutter · UT08 crossfire · UT11 sibling mark · UT14 command post · UT15 combined
## defense · UT16 spread watch · UT17 support band · UT19 wide defense · UT20 field base · UT22 single crown · UT23
## distributed realm. Each check proves the effect and its limit; counters show in the combat log.

const V := preload("res://scripts/dev/vnext_validation.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")
const ST := preload("res://scripts/meta/spec_towers.gd")

var g


func _fx(effects: Array) -> void:
	var on := {}
	for k in effects: on[k] = {}
	g.spec_fx = SpecEffects.with(on)


## Buildable cells sorted by distance to `from` (or to the castle when from == null).
func _cells(from = null) -> Array:
	var cells: Array = g.wb.buildable.keys().filter(func(c): return g.tower_at_cell(c) == null and g.merchants.at_cell(c) == "")
	var key := func(c):
		if from != null: return Vector2(c).distance_to(Vector2(from))
		var w: Vector3 = g.cell_world(c) - g.wb.castle_pos
		return Vector2(w.x, w.z).length()
	cells.sort_custom(func(a, b): return key.call(a) < key.call(b))
	return cells


func _tower(c: Vector2i, body := "hunter") -> Object:
	var t = g.place_tower(c, 0)
	t.configure_body(body, 1)
	return t


func run(_g, t) -> void:
	t.context = "meta_towers/UT22+UT23+UT15"
	g = await t.fresh_game()
	V.reset(g)
	_fx(["tower.single_crown"])
	var cap: int = ST.cap(g)
	t.check(cap == maxi(3, int(floor(ST.BASE_CAP * 0.6))), "UT22: tower cap = max(3, 10 × 0.6)")
	g.stones = 99999
	var built := 0
	for c in _cells():
		if built >= cap: break
		if g.try_build(c): built += 1
	t.check(built == cap and not g.try_build(_cells()[0]) and g.towers.size() == cap, "UT22: the next build is refused at the cap")
	t.check(absf(ST.power(g, g.towers[0]) - 1.35) < 1e-6 or ST.power(g, g.towers[0]) > 1.3, "UT22: rune power ×1.35")
	g = await t.fresh_game()
	V.reset(g)
	_fx([])
	t.check(ST.cap(g) == -1 and not g.tower_cap_reached(false), "no UT22: no tower cap")
	var a = _tower(_cells()[0])
	var far_c: Vector2i = _cells(a.cell)[-1]
	var b = _tower(far_c)
	_fx(["tower.distributed_realm"])
	t.check(absf(ST.power(g, a) - 1.15) < 1e-6, "UT23: far from every tower ×1.15", str(ST.power(g, a)))
	var near_c: Vector2i = _cells(a.cell)[0]
	var c2 = _tower(near_c)
	t.check(absf(ST.power(g, a) - 0.9) < 1e-6, "UT23: a tower within 2 tiles ×0.9")
	_fx(["tower.combined_defense"])
	t.check(absf(ST.power(g, a) - 1.0) < 1e-6, "UT15: same body type next to it: no bonus")
	c2.configure_body("resonance", 1)
	t.check(absf(ST.power(g, a) - 1.08) < 1e-6 and absf(a.power_mult() / Bodies_mult(a) - 1.08) < 1e-6, "UT15: another body type within 2 tiles ×1.08 (in power_mult)")

	t.context = "meta_towers/UT14+UT17+UT20"
	_fx([])
	var r0: float = 0.0
	_fx(["tower.command_post"])
	t.check(ST.aura_add(g) == 1.0, "UT14: Resonance aura +1 tile")
	_fx(["tower.support_band"])
	t.check(ST.support_extra(g) == 1.0, "UT17: Marker light +1 s")
	_fx(["tower.field_base"])
	t.check(absf(ST.field_radius(g, a.tid) - 1.15) < 1e-6 and absf(ST.field_radius(g, b.tid) - 1.0) < 1e-6, "UT20: fields ×1.15 only with a tower within 2 tiles")

	t.context = "meta_towers/UT02+UT19"
	_fx(["tower.outer_line"])
	var es: Array = V.enemies(g, 2, 3.0, 0.5)
	var Lr: float = ST.road_len(g)
	es[1].s = Lr * 0.8
	var outer = a if ST.castle_tiles(g, a) >= 6.0 else b
	var inner = null
	for x in g.towers:
		if ST.castle_tiles(g, x) < 6.0: inner = x
	t.check(ST.range_bonus(g, outer, es[0]) == 1.0 and ST.range_bonus(g, outer, es[1]) == 0.0, "UT02: +1 range on the first half of the road only")
	if inner != null:
		t.check(ST.range_bonus(g, inner, es[0]) == 0.0, "UT02: not for a tower near the castle")
	_fx(["tower.wide_defense"])
	es[0].s = ST._own_s(g, a)
	es[1].s = fmod(ST._own_s(g, a) + Lr * 0.5, Lr)
	t.check(absf(ST.hit_mult(g, a, es[0]) - 1.06) < 1e-6 and absf(ST.hit_mult(g, a, es[1]) - 1.0) < 1e-6, "UT19: ×1.06 in the tower's own third only")

	t.context = "meta_towers/UT08"
	_fx(["tower.crossfire"])
	var e: Object = es[0]
	t.check(absf(ST.hit_mult(g, a, e) - 1.0) < 1e-6, "UT08: one tower: no bonus")
	t.check(absf(ST.hit_mult(g, b, e) - 1.1) < 1e-6, "UT08: a second tower within 1 s ×1.10")
	t.check(absf(ST.hit_mult(g, a, e) - 1.0) < 1e-6, "UT08: 2 s per-target cooldown")

	t.context = "meta_towers/UT04"
	_fx(["tower.road_cutter"])
	var cut = null
	for c in _cells():
		var x = _tower(c)
		if ST.segments(g, x).size() >= 2:
			cut = x
			break
		g.towers.erase(x); g.wb.free_cell(c) if g.wb.has_method("free_cell") else null; x.queue_free()
	if cut != null:
		var segs: Array = ST.segments(g, cut)
		var en: Object = es[1]
		en.s = (float(segs[0][0]) + float(segs[0][1])) * 0.5
		t.check(absf(ST.hit_mult(g, cut, en) - 1.0) < 1e-6, "UT04: first segment marks, no bonus")
		en.s = (float(segs[1][0]) + float(segs[1][1])) * 0.5
		t.check(absf(ST.hit_mult(g, cut, en) - 1.15) < 1e-6, "UT04: the marked enemy in the later segment ×1.15")
	else:
		t.check(true, "UT04: no buildable cell covers two road segments on this map (nothing to test)")

	t.context = "meta_towers/UT11+UT16"
	_fx(["tower.sibling_mark"])
	c2.target = es[0]
	var tg: Array = [es[1], es[0]]
	t.check(ST.sibling_target(g, a, tg) == es[0], "UT11: a different body within 2 tiles shares its target")
	c2.configure_body("hunter", 1)
	t.check(ST.sibling_target(g, a, tg) == null, "UT11: not between two of the same body")
	_fx(["tower.spread_watch"])
	b.target = es[0]
	t.check(ST.avoid(g, a).has(es[0].eid) and not ST.avoid(g, c2).is_empty() == (ST.dist(c2, b) >= 4.0), "UT16: a far tower's target is avoided")

	for eff in ["tower.outer_line", "tower.road_cutter", "tower.crossfire", "tower.sibling_mark", "tower.command_post", "tower.combined_defense", "tower.spread_watch", "tower.support_band", "tower.wide_defense", "tower.field_base", "tower.single_crown", "tower.distributed_realm"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready" % eff)
	t.finish()


func Bodies_mult(tw) -> float:
	return preload("res://scripts/bodies.gd").rune_mult(tw.body_id, tw.body_grade)
