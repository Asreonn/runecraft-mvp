extends SceneTree
## Craft ritual evidence: plays one real craft per case and records frames (GPU) plus lifecycle checks (any).
## godot --path . --script res://tools/craft_fx_probe.gd -- --out tests/artifacts/craft_fx [--frames 56]
var out := "tests/artifacts/craft_fx"
var frames := 56
var failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size(): out = args[i + 1]
		if args[i] == "--frames" and i + 1 < args.size(): frames = int(args[i + 1])
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failed = failed or not ok


func _frames(n: int) -> void:
	for i in n: await process_frame


func _case(g, label: String, base: String, pending: Dictionary) -> void:
	g.inventory.fill(null)
	g.mana = 100000.0
	var parsed := {}
	for ability in pending:
		parsed[ability] = []
		for text in pending[ability]:
			var parts: PackedStringArray = text.split(":")
			var grade := int(parts[0].right(1))
			parsed[ability].append({"rune": parts[0].left(-1), "grade": grade, "grafts": {}, "pick": parts[1]})
	g.craft = {"base": g.rl.parse(base), "pending": parsed, "output": null}
	g.store.invalidate()
	g.hud.refresh()
	g.hud.select_tab("craft", false)
	await _frames(8)
	var table = g.hud.table
	table.ring_grafted(pending.keys()[0], Vector2.ZERO)
	var gpu := DisplayServer.get_name() != "headless"
	var dir := out + "/" + label
	if gpu: DirAccess.make_dir_recursive_absolute(dir)
	table._craft()
	var ritual = table.feedback_layer.get_node_or_null("CraftRitual")
	_check(ritual != null, label + ": ritual plays in the table")
	_check(g.inventory.any(func(item): return item != null and item.get("rune", "") == g.rl.parse(base).rune), label + ": result is already in inventory when the ritual starts")
	_check(g.craft.base == null and g.craft.pending.is_empty(), label + ": table committed before animating")
	var dest = g.hud.inv_slots[g.inventory.find(g.inventory.filter(func(item): return item != null)[0])]
	_check(dest.conceal, label + ": destination slot stays empty while the result is in flight")
	var peak := 0.0
	for frame in frames:
		await _frames(3)
		peak = maxf(peak, table.charge)
		if gpu:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().get_region(Rect2i(_panel_rect(table))).save_png(dir + "/f%03d.png" % frame)
	var started := Time.get_ticks_msec()
	while is_instance_valid(ritual) and Time.get_ticks_msec() - started < 6000:
		peak = maxf(peak, table.charge)
		await process_frame
	await _frames(2)
	_check(peak > 0.9, label + ": the disc spins up (peak charge %.2f)" % peak)
	_check(table.feedback_layer.get_node_or_null("CraftRitual") == null, label + ": ritual frees itself")
	_check(is_zero_approx(table.charge) and is_equal_approx(table.base_slot.modulate.a, 1.0), label + ": table restored after the ritual")
	_check(not dest.conceal, label + ": the result shows in its slot after landing")


func _panel_rect(table) -> Rect2:
	var r: Rect2 = table.get_global_rect()
	var inv: Rect2 = table.hud.inv_slots[0].get_global_rect()
	r = r.merge(inv).grow(24)
	var vp := Rect2(Vector2.ZERO, Vector2(root.size))
	return r.intersection(vp)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await _frames(10)
	g.paused = true
	await _case(g, "fire_g3_one_donor", "fire3", {"fire_hit": ["ice2:chill"]})
	await _case(g, "ice_g4_three_donors", "ice4", {"ice_hit": ["poison2:toxic_stack"], "chill": ["fire1:fire_hit"], "freeze": ["electric3:chain"]})
	await _case(g, "electric_g5_two_donors", "electric5", {"electric_hit": ["mana2:mana_siphon"], "chain": ["ice3:freeze"]})
	print("CRAFT_FX_PROBE ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
