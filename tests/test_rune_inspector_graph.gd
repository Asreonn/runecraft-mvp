extends RefCounted
## Inspector graph contracts: model identity, full-depth fitting, read-only state and detail interaction.

const Graph := preload("res://ui/rune_inspector_graph.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const Motion := preload("res://ui/ui_motion.gd")


func _items(it: Dictionary) -> Array:
	var out := [it]
	for child in it.kids:
		out.append_array(_items(child))
	return out


func _recipe(g, branches: int, depth: int) -> Dictionary:
	var root := {"rune": "fire", "grade": 5, "grafts": {}}
	for i in branches:
		var donor := {"rune": "electric", "grade": 5, "grafts": {}}
		var tip: Dictionary = donor
		for d in range(1, depth):
			var child := {"rune": "ice" if d % 2 else "water", "grade": 5, "grafts": {}}
			var ability: String = g.spec.runes[tip.rune].abilities[1].id
			tip.grafts[ability] = [child]
			tip = child
		root.grafts[g.spec.runes.fire.abilities[i].id] = [donor]
	return root


func _show(g, inspector, node: Dictionary) -> void:
	g.inventory[0] = node
	g.store.invalidate()
	g.hud.refresh()
	inspector.show_rune(node, {"kind": "item"})


func _check_graph(g, t, graph, model: Dictionary, label: String) -> void:
	var expected := _items(model)
	var actual: Array = graph.all_items()
	t.check(actual.size() == expected.size(), label + ": every model node", "%d/%d" % [actual.size(), expected.size()])
	t.check(actual.filter(func(it): return it.kind == "rune").size() == g.rl.node_size(model.node), label + ": every recipe rune")
	t.check(graph.graph_layout.expanded and graph.graph_layout.hidden_total == 0, label + ": expanded layout hides nothing")
	t.check(graph.overlaps() == 0, label + ": stone footprints never overlap", str(graph.overlaps()))
	t.check(graph.out_of_bounds() == 0, label + ": every footprint inside panel", str(graph.out_of_bounds()))
	for it in expected:
		var local: Vector2 = graph.get_global_transform_with_canvas().affine_inverse() * graph.node_center(it)
		t.check(actual.any(func(a): return is_same(a, it)) and is_same(graph._hit(local), it), label + ": canonical path hit " + str(it.path) + (":" + str(it.ability) if it.kind == "ability" else ""))


func run(g, t) -> void:
	t.context = "inspector-graph"
	# This suite checks settled geometry/state; animated exit echoes have their own motion suite.
	var old_reduced_motion: bool = Motion.reduced_motion
	Motion.reduced_motion = true
	var ins = g.hud.inspector
	t.check(ins.tree.get_script() == Graph, "inspector uses Rune Language graph")
	var old_lang: String = g.rl.locale_id
	var original_item = g.inventory[0]
	var original_craft: Dictionary = g.craft
	g.craft = {"base": g.rl.parse("poison2"), "pending": {"poison_tick": [g.rl.parse("water1:water_hit")]}, "output": null, "root_replacement": null}
	var craft_before := var_to_str(g.craft)
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		T.load_lang(lang)
		for branches in [1, 3, 5]:
			for depth in [1, 3]:
				var recipe := _recipe(g, branches, depth)
				var before := var_to_str(recipe)
				_show(g, ins, recipe)
				for extent in [Vector2(572, 410), Vector2(426, 310), Vector2(300, 220)]:
					ins.tree.size = extent
					await t.process_frame
					_check_graph(g, t, ins.tree, ins.item, "%s/%d branches/depth %d/%s" % [lang, branches, depth, extent])
				t.check(var_to_str(recipe) == before, "layout preserves input recipe")
				# Dispatch real Control input handlers, then inspect the connected detail well.
				var items: Array = ins.tree.all_items()
				for it in items:
					var motion := InputEventMouseMotion.new()
					motion.position = ins.tree.get_global_transform_with_canvas().affine_inverse() * ins.tree.node_center(it)
					ins.tree._gui_input(motion)
					t.check(ins.detail.text == RV.describe(g, it, true), "hover updates detail for " + str(it.path))
				var donor: Dictionary = items.filter(func(it): return it.kind == "rune" and it.depth > 0).back()
				var click := InputEventMouseButton.new()
				click.position = ins.tree.get_global_transform_with_canvas().affine_inverse() * ins.tree.node_center(donor)
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				ins.tree._gui_input(click)
				t.check(is_same(ins.picked_item, donor) and is_same(ins.tree.selected, donor), "click emits exact donor model")
				ins.tree._notification(Control.NOTIFICATION_MOUSE_EXIT)
				t.check(ins.detail.text == RV.describe(g, donor, true), "leaving restores selected detail")
				# On the same model, moving from root to a different item changes content.
				var root_text := RV.describe(g, ins.item, true)
				t.check(ins.detail.text != root_text, "hover and selection change root detail text")
	# Asymmetric nested fan: siblings within a donor, selected donor abilities, and a depth-3 child.
	var fan: Dictionary = g.rl.parse("fire5{burn:[electric5:chain{chain:[ice3:freeze{freeze:[water2:wet]},poison3:toxic_stack]}],heat_wave:[water3:push]}")
	_show(g, ins, fan)
	_check_graph(g, t, ins.tree, ins.item, "picked nested/asymmetric fan")
	# Stored order differs from canonical sorted order; duplicate family/grade donors retain distinct paths.
	var stacked: Dictionary = g.rl.parse("fire5{burn:[water3,ice3,ice3]}")
	_show(g, ins, stacked)
	_check_graph(g, t, ins.tree, ins.item, "stacked/sorted/repeated")
	# A directly inspected picked rune has only the selected root ability.
	var picked_root: Dictionary = g.rl.parse("electric5:chain")
	_show(g, ins, picked_root)
	_check_graph(g, t, ins.tree, ins.item, "picked root")
	# Low-grade root keeps every locked ability selectable with its own glyph and explanation.
	_show(g, ins, g.rl.parse("fire1"))
	_check_graph(g, t, ins.tree, ins.item, "locked abilities")
	for ab in ins.item.kids:
		t.check(preload("res://ui/style_v8.gd").tex("icon_ab_" + str(ab.ability)) != null, "ability has Penpot glyph " + str(ab.ability))
		if ab.state == "locked":
			var motion := InputEventMouseMotion.new()
			motion.position = ins.tree.get_global_transform_with_canvas().affine_inverse() * ins.tree.node_center(ab)
			ins.tree._gui_input(motion)
			t.check(ins.detail.text == RV.describe(g, ab, true), "locked glyph shows locked detail")
	# N12: the analysis graph works like a map — wheel zoom around the cursor, drag to pan, double-click/refit resets
	var tree = ins.tree
	tree._layout()
	var z0: float = tree.view_zoom()
	var wheel := InputEventMouseButton.new()
	wheel.position = tree.size * 0.5
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	tree._gui_input(wheel)
	t.check(tree.view_zoom() > z0, "wheel up zooms the analysis graph in")
	var before_pan: Vector2 = tree._pan
	var press := InputEventMouseButton.new()
	press.position = Vector2(4, 4)
	press.button_index = MOUSE_BUTTON_MIDDLE
	press.pressed = true
	tree._gui_input(press)
	var mv := InputEventMouseMotion.new()
	mv.position = Vector2(24, 14)
	mv.relative = Vector2(20, 10)
	mv.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	tree._gui_input(mv)
	t.check(tree._pan != before_pan, "a middle-button drag pans the graph")
	press.pressed = false
	tree._gui_input(press)
	tree.reset_view()
	tree._layout()
	t.check(is_equal_approx(tree.view_zoom(), z0), "reset returns to the fitted view")
	ins.hide_inspector()
	t.check(not ins.visible and ins.node == null and ins.item == null and ins.picked_item == null, "close clears logical inspector state immediately")
	# ui_motion: the graph stays as the exit echo's picture until that echo leaves the tree (skip the animation here)
	if ins.has_meta("motion_exit") and is_instance_valid(ins.get_meta("motion_exit").echo):
		ins._clear_closed_view()          # what the echo's tree_exiting triggers
	t.check(ins.tree.all_items().is_empty() and ins.tree.hover_item == null and ins.tree.selected == null, "close clears graph and stale interaction")
	t.check(var_to_str(g.craft) == craft_before, "inspector never edits crafting state")
	g.inventory[0] = original_item
	g.store.invalidate()
	g.craft = original_craft
	g.rl.set_locale("res://scripts/locale/%s.json" % old_lang)
	T.load_lang(old_lang)
	Motion.reduced_motion = old_reduced_motion
	t.finish()
