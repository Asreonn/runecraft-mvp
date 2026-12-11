extends RefCounted
## Effect audit fixes (user, 10–11 Dec 2026: "do the artifacts and the skill tree really work — VFX and hitbox too?";
## Muse Ember traced all 215 items, Claude verified and fixed the wiring bugs). One check per fixed item.

const Bazaar := preload("res://scripts/bazaar_v3.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")


func run(_g, t) -> void:
	t.fresh_run_v3 = true
	t.fresh_roads = true
	t.fresh_layout_v2 = true
	t.fresh_layout_v3 = true
	t.fresh_layout_v4 = true
	t.fresh_layout_v5 = true
	t.fresh_structure_spread = true
	var g = await t.fresh_game(true)
	if g == null:
		t.finish()
		return
	if g.structures.is_open(): g.structures.choose(0)
	_merchant_gates(g, t)
	_preview_range(g, t)
	_field_visual_base(g, t)
	t.finish()


## MERCH_M1..M6: the faith tree's merchant list decides who visits (merchant_open() is true for every type in v3).
func _merchant_gates(g, t) -> void:
	var bz = g.merchants._bazaar_v3()
	var st: Dictionary = bz._state()
	var had: bool = st.has("open_merchants")
	var old = st.get("open_merchants")
	var all_open: bool = g.unlocks.all_open
	g.unlocks.all_open = false                       # test games open everything; a real faith run does not
	st["open_merchants"] = []
	var closed: Array = bz._open_types()
	t.check(closed == ["tower_merchant"], "MERCH: with no merchant node only the tower merchant visits", str(closed))
	st["open_merchants"] = ["rune_merchant", "keeper"]
	var some: Array = bz._open_types()
	t.check("rune_merchant" in some and "packer" in some and "gambler" not in some,
		"MERCH_M1/M2: bought merchants (and legacy names) visit, others do not", str(some))
	g.unlocks.all_open = all_open
	if had: st["open_merchants"] = old
	else: st.erase("open_merchants")


## TW_SPEC_K1 / EV_N2 / V3S_HEIGHTS: the build preview ring includes build-mod range like the placed tower.
func _preview_range(g, t) -> void:
	var c: Vector2i = g.map.buildable[0]
	var item := {"tower": "hunter", "grade": 1}
	var before: float = g.body_range(item, c)
	var saved = g.mods
	var m = BuildMods.new()
	m.add_entries([{"stat": "range", "kind": "flat", "value": 0.5}])
	g.mods = m
	var after: float = g.body_range(item, c)
	g.mods = saved
	t.check(is_equal_approx(after - before, 0.5), "TW_SPEC_K1: preview ring shows the +0.5 range", "%.2f -> %.2f" % [before, after])


## AXIS_AREA_E1: a field made under a radius bonus keeps its unmodified radius for the visual scale.
func _field_visual_base(g, t) -> void:
	var saved = g.mods
	var m = BuildMods.new()
	m.add_entries([{"stat": "field_radius", "kind": "inc", "value": 0.2}])
	g.mods = m
	var n0: int = g.combat.fields.size()
	var Fields := preload("res://scripts/combat_fields.gd")
	var o := {"uid": "t.field", "rune": "fire", "family": "Field", "params": {"r": 0.5, "dur": 2.0, "kind": "fire_field"}, "slots": {}}
	Fields.make_field(g.combat, Vector2(g.map.buildable[0]), o, g.combat.ctx_new(-1, 0, null, 1.0, "fire"))
	g.mods = saved
	var ok: bool = g.combat.fields.size() > n0
	var f: Dictionary = g.combat.fields[-1] if ok else {}
	t.check(ok and is_equal_approx(float(f.get("vis_base_r", -1.0)), 0.5) and float(f.r) > 0.55,
		"AXIS_AREA_E1: field keeps vis_base_r so the disc grows with the radius bonus", str(f.get("r", "?")))
