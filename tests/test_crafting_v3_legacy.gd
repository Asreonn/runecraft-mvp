extends RefCounted
## Crafting v3 legacy rule (user, 2026-11-02: "old saves must not break, but the legacy all-ability export must not
## become a power advantage usable in new crafting"): every new graft carries a pick; inside the picked branch a
## pickless (legacy) node returns to the inventory with its subtree; the return is checked for capacity and atomic.

func _walk(n: Dictionary, out: Array) -> Array:
	for children in n.get("grafts", {}).values():
		for c in children:
			out.append(c)
			_walk(c, out)
	return out


func run(g, t) -> void:
	t.context = "crafting_v3/legacy"
	g.inventory.fill(null)
	g.mana = 1e6
	# an old (v4) donor tree: no picks anywhere, a legacy child on fire_trail with its own legacy child
	var legacy_child = t.node("ice", 2, {"chill": [t.node("water", 2)]})
	var legacy = t.node("fire", 3, {"fire_trail": [legacy_child], "burn": [t.node("stone", 1)]})
	g.craft = {"base": t.node("ice", 4), "pending": {}, "output": null}
	g.inventory[0] = legacy
	t.check(g.craft_add("freeze", 0, "fire_trail"), "legacy donor can be grafted with a pick")
	var moved: Dictionary = g.craft.pending.freeze[0]
	t.check(moved.pick == "fire_trail" and not moved.grafts.has("burn"), "only the picked ability's branch travels")
	t.check(not moved.grafts.has("fire_trail"), "a pickless (legacy) node inside the picked branch does not travel", str(moved))
	var names := []
	for it in g.inventory:
		if it != null:
			names.append("%s%d" % [it.rune, int(it.grade)])
	names.sort()
	t.check(names == ["ice2", "stone1"], "legacy child (with its subtree) and the unpicked branch return to the inventory", str(names))
	var back_ice = g.inventory.filter(func(x): return x != null and x.rune == "ice")[0]
	t.check(back_ice.grafts.has("chill") and not back_ice.has("pick"), "returned legacy rune keeps its own subtree, as a plain rune")
	# every node that a new graft puts into the craft carries a pick
	t.check(_walk({"grafts": g.craft.pending}, []).all(func(n): return str(n.get("pick", "")) != ""), "no pickless node enters a new graft")
	# re-grafting the returned legacy rune also asks for a pick and strips ITS legacy child
	var idx: int = g.inventory.find(back_ice)
	t.check(g.craft_add("freeze", idx, "chill"), "returned rune can be grafted again with a pick")
	var again: Dictionary = g.craft.pending.freeze[1]
	t.check(again.pick == "chill" and again.grafts.is_empty(), "its legacy child returns as well", str(again))
	# callers without a picker (bots / dev sessions) still create a picked node: the highest open ability
	g.craft = {"base": t.node("light", 3), "pending": {}, "output": null}
	g.inventory.fill(null)
	g.inventory[0] = t.node("ice", 4)
	t.check(g.craft_add("light_beam", 0), "pickless call is accepted")
	t.check(str(g.craft.pending.light_beam[0].get("pick", "")) == "ice_shards", "pickless call picks the donor's highest open ability (ice G4: ice_shards)", str(g.craft.pending.light_beam[0]))
	# power: a picked node never exports more than the same legacy node
	var legacy_ops: int = g.rl.walk(g.rl.compile_recipe("light3{light_beam:[ice4]}").ops).size()
	var picked_ops: int = g.rl.walk(g.rl.compile_recipe("light3{light_beam:[ice4:ice_shards]}").ops).size()
	t.check(picked_ops < legacy_ops, "a picked donor exports fewer ops than the legacy donor", "%d / %d" % [picked_ops, legacy_ops])
	# atomic capacity check also counts returned legacy children
	g.craft = {"base": t.node("ice", 4), "pending": {}, "output": null}
	g.inventory.fill(t.node("stone"))
	g.inventory[0] = t.node("fire", 3, {"fire_trail": [t.node("ice", 2), t.node("water", 2)]})
	var snapshot: Array = g.inventory.duplicate(true)
	t.check(not g.craft_add("freeze", 0, "fire_trail"), "no room for the returned legacy children: refused")
	t.check(g.inventory == snapshot and g.craft.pending.is_empty(), "refusal changes nothing (atomic)")
	# an old tower tree keeps working unchanged (legacy compile = today's export)
	var old_tree: String = "ice4{freeze:[fire3{fire_trail:[ice2]}]}"
	t.check(g.rl.compile_recipe(old_tree).ops.size() > 0 and g.rl.canonical(g.rl.parse(old_tree)) == old_tree, "legacy recipes still parse and compile")
	g.inventory.fill(null)
	g.craft = {"base": null, "pending": {}, "output": null}
	t.finish()
