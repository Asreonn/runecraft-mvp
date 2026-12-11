extends RefCounted
## Stage E curated Runestone on a NEW account (start unlocks: fire/water/electric/ice, G3 cap): three cards with three
## different host runes, localized names, a real rune item for the card face (C1 review finding 11, Claude fix 2026-12-02).

const T = preload("res://ui/i18n.gd")


func run(_g, t) -> void:
	var keep := [t.fresh_roads, t.fresh_layout_v4, t.fresh_loop_v2, t.fresh_all_unlocked]
	t.fresh_roads = true
	t.fresh_layout_v4 = true
	t.fresh_loop_v2 = true
	t.fresh_all_unlocked = false
	var g = await t.fresh_game(true)
	t.fresh_roads = keep[0]
	t.fresh_layout_v4 = keep[1]
	t.fresh_loop_v2 = keep[2]
	t.fresh_all_unlocked = keep[3]
	var rs: Dictionary = {}
	for p in g.map.get("pois", []):
		if str(p.kind) == "runestone":
			rs = p
			break
	t.check(not rs.is_empty(), "roads map has a Runestone")
	g.world_rt.vis.explore(rs.cell)
	g.structures.refresh()
	g.inventory.fill(null)
	t.check(g.structures.interact(str(rs.id)), "open the Runestone")
	var view: Dictionary = g.structures.decision_view()
	var opts: Array = view.options.filter(func(o): return str(o.get("pick_kind", "")) == "curated_rune")
	t.check(opts.size() == 3, "new account still gets 3 curated runes (got %d)" % opts.size())
	var hosts := {}
	for o in opts:
		var r: Dictionary = o.get("rune", {})
		t.check(not r.is_empty() and g.unlocks.rune_open(str(r.rune)), "card carries a real, unlocked rune item: %s" % str(o.recipe))
		hosts[str(r.get("rune", ""))] = true
		t.check(str(o.label) == T.t("curated_" + str(o.curated_id)), "card name is localized: %s" % str(o.label))
		t.check(str(o.get("cost", "x")) == "", "no 'G2' text on the card (grade is shown by beads)")
	t.check(hosts.size() == 3, "three different host runes")
	t.check(g.structures.choose(0), "claim the first card")
	t.check(g.inventory[0] != null and not (g.inventory[0].get("grafts", {}) as Dictionary).is_empty(), "crafted rune delivered")
	t.finish()
