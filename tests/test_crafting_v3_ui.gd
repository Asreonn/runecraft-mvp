extends RefCounted

func run(g, t) -> void:
	t.context = "crafting_v3/store_save_picker"
	g.inventory.fill(null)
	g.craft = {"base": t.node("ice", 4), "pending": {}, "output": null}
	var original = t.node("fire", 3, {"fire_hit": [t.node("water", 3, {"push": [t.node("blood", 2)]})],
		"burn": [t.node("stone", 3, {"fragments": [t.node("light", 2)]})], "fire_trail": [t.node("ice", 2).merged({"pick": "chill"})]})   # a picked (v5) child travels; legacy ones return
	g.inventory[0] = original
	var picker = g.hud.table.picker                    # the choice ring on the craft circle (no popup window)
	t.check(not picker.open_for("frost_nova", 0), "locked host slot rejected")
	t.check(not picker.open_for("missing_slot", 0), "unknown host slot rejected")
	t.check(picker.open_for("freeze", 0), "drop opens the choice ring")
	t.check(g.inventory[0] == original and g.craft.pending.is_empty(), "opening keeps inventory intact")
	picker.select_pick("fire_trail")
	t.check(picker.selected_pick == "fire_trail", "open ability selectable")
	picker.cancel()
	t.check(g.inventory[0] == original, "cancel keeps donor")
	var locked = t.node("ice", 1)
	g.inventory[1] = locked
	picker.open_for("freeze", 1)
	picker.select_pick("freeze")
	t.check(picker.selected_pick == "", "locked pick rejected")
	picker.cancel()
	picker.open_for("freeze", 0)
	picker.select_pick("fire_trail")
	picker.confirmed.emit()
	t.check(g.craft.pending.freeze[0].pick == "fire_trail", "picker confirmation applies selected recipe")
	picker._confirm_pick()
	t.check(g.craft.pending.freeze.size() == 1, "stale confirm cannot consume replacement inventory item")
	picker.cancel()
	g.craft.pending = {}
	g.inventory.fill(t.node("stone"))
	g.inventory[0] = t.node("fire", 3, {"fire_hit": [t.node("water"), t.node("blood")]})
	var snapshot: Array = g.inventory.duplicate(true)
	t.check(not g.store.add_pending("freeze", 0, "fire_trail"), "capacity rejects atomically")
	t.check(g.inventory == snapshot and g.craft.pending.is_empty(), "capacity failure preserves every item")
	g.inventory.fill(null)
	g.inventory[0] = original
	var owned_before := census(g.store.all_items())
	t.check(g.craft_add("freeze", 0, "fire_trail"), "picked donor accepted")
	t.check(census(g.store.all_items()) == owned_before, "nested multiple branches preserve exact rune grade census")
	var picked = g.craft.pending.freeze[0]
	t.check(picked.pick == "fire_trail" and picked.grafts.has("fire_trail") and picked.grafts.size() == 1, "only chosen branch travels")
	t.check(g.inventory.any(func(x): return x != null and str(x.get("rune", "")) == "water"), "other-slot donor returned")
	var blob: Dictionary = g.serialize()
	t.check(int(blob.version) == preload("res://scripts/save_system.gd").VERSION and g.saves.check(blob) == "", "current save validates selected ability")
	var picked_blob: Dictionary = JSON.parse_string(JSON.stringify(blob))
	picked_blob.version = 5                        # explicit v5 migration fixture retains selected abilities
	var bad: Dictionary = blob.duplicate(true)
	bad.version = 4
	t.check(g.saves.check(bad) != "", "v4 cannot carry v5 picks")
	bad.version = 5
	bad.craft.pending.freeze[0].pick = "missing_ability"
	t.check(g.saves.check(bad) != "", "invalid pick rejected")
	_erase_picks(blob.craft.pending.freeze[0])            # a v4 save has no picks anywhere in the tree
	blob.version = 4
	t.check(g.saves.check(blob) == "", "v4 legacy remains loadable")
	var restored = await t.fresh_game()
	t.check(restored.restore(picked_blob), "v5 JSON restore succeeds")
	t.check(restored.craft.pending.freeze[0].pick == "fire_trail", "v5 JSON round trip preserves pick")
	t.check(restored.restore(blob), "v4 legacy restore succeeds")
	t.check(not restored.craft.pending.freeze[0].has("pick"), "v4 remains legacy after restore")
	t.finish()

## Count every owned rune recursively by identity and grade, including returned subtrees.
func census(items: Array) -> Dictionary:
	var out := {}
	for n in items:
		if not n is Dictionary or not n.has("rune"):
			continue                                   # armory items (tower bodies) carry no rune
		var key := "%s:%d" % [n.rune, int(n.grade)]
		out[key] = int(out.get(key, 0)) + 1
		for children in n.get("grafts", {}).values():
			var branch := census(children)
			for k in branch:
				out[k] = int(out.get(k, 0)) + int(branch[k])
	return out


func _erase_picks(n: Dictionary) -> void:
	n.erase("pick")
	for children in n.get("grafts", {}).values():
		for c in children:
			_erase_picks(c)
