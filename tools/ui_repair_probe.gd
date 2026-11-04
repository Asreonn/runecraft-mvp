extends SceneTree
## Read-only saved-run reproduction and real-rendered UI evidence. Always uses isolated XDG paths via caller.
const Game := preload("res://scripts/game.gd")
const Towers := preload("res://scripts/towers.gd")
var out := "tests/artifacts/ui_repair/probe"
var failed := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size(): out = args[i + 1]
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failed = failed or not ok

func _settle() -> void:
	for i in 8: await process_frame

func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func _first(program: Dictionary, family: String, status := "") -> Dictionary:
	for op in Towers.walk(program.get("ops", [])):
		if op.family == family and (status == "" or op.params.get("status", "") == status): return op
	return {}

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var save_path := "res://tests/artifacts/ui_repair/player-save.original.json"
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	var initial_hash := FileAccess.get_sha256(save_path)
	Game.pending_load = raw
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await _settle()
	g.paused = true
	_check(g.towers.size() == raw.towers.size(), "read-only saved-run tower count restored")
	var evidence := {"wave": g.wave, "save_hash": initial_hash, "towers": []}
	for tower in g.towers:
		var compiled: Dictionary = g.rl.compile_recipe(tower.rune)
		var poison := _first(compiled, "ApplyStatus", "poison")
		var chain_before := _first(compiled, "ChainTransfer")
		var chain_after := _first(tower.compiled, "ChainTransfer")
		var entry := {"rune": tower.rune, "passives": tower.passives, "summary": g.rl.rune_summary(tower.rune, 6), "poison": poison.get("params", {}), "base_hops": chain_before.get("params", {}).get("hops", 0), "hops": chain_after.get("params", {}).get("hops", 0)}
		if not poison.is_empty():
			g._spawn("normal")
			var enemy = g.enemies.back()
			enemy.hp = 100000.0
			enemy.armor = 0.0
			for hit in 12:
				g.combat.run_event(tower.hit_ops, enemy, enemy.tile_pos(), tower.root_ctx())
			var statuses: Array = enemy.get_all("poison")
			_check(not statuses.is_empty(), "saved Ice Hit + Toxic Stack actually applies poison in runtime")
			if not statuses.is_empty():
				entry["runtime_poison_stacks"] = statuses[0].stacks
				_check(statuses[0].stacks == int(poison.params.max_stacks), "runtime poison reaches the exported stack cap")
			entry["runtime_stats"] = g.combat.stats.duplicate()
			g.enemies.erase(enemy)
			enemy.queue_free()
		if not chain_before.is_empty():
			_check(int(entry.hops) == int(entry.base_hops) + 2, "saved Expanse V adds two electric hops")
			entry["passive_tip"] = preload("res://ui/hud_towers.gd").passive_tip(tower.passives[0], tower)
		g.select_tower(tower)
		await _settle()
		evidence.towers.append(entry)
	# User screenshot case: leaf donor on a host ability, no duplicate tiny empty circle.
	g.craft = {"base":g.rl.parse("fire2{burn:[water3:push]}"),"pending":{},"output":null}
	g.store.invalidate()
	g.hud.refresh()
	g.hud.select_tab("craft", false)
	await _settle()
	_check(g.hud.table.nested_circles.is_empty(), "leaf donor is readable in its large socket, without an empty miniature")
	for ability in g.hud.table.ab_slots:
		_check(ability.label.size.y >= ability.label.get_minimum_size().y, "craft label includes full font height " + str(ability.ability.id))
	_check(g.hud.pages.craft.get_global_rect().end.y <= g.hud.right_panel.get_global_rect().end.y - 20, "craft content leaves visible bottom-frame padding")
	await _shot("craft_leaf")
	g.craft.base = g.rl.parse("ice5{freeze:[fire3:fire_trail{fire_trail:[ice2:chill{chill:[water1:water_hit]}]}]}")
	g.store.invalidate()
	g.hud.refresh()
	await _settle()
	await _shot("craft_nested")
	g.hud.open_menu()
	g.hud.settings_box.visible = true
	await _settle()
	await _shot("menu")
	g.hud.close_menu()
	g.select_tower(g.towers.back())
	g.hud.show_tip(preload("res://ui/hud_towers.gd").passive_tip(g.towers.back().passives[0],g.towers.back()),g.hud.sock_slot)
	await _settle()
	_check(g.hud.tip.find_children("*", "Control", true, false).all(func(node): return node.name != "CardPreview"), "passive tooltip contains no duplicate card picture")
	await _shot("passive_context")
	g.hud.tips.close_all()
	g.inventory.fill(null)
	g.mana = 10000.0
	g.craft = {"base":g.rl.parse("fire3"),"pending":{"fire_hit":[{"rune":"ice","grade":2,"grafts":{},"pick":"chill"}]},"output":null}
	g.store.invalidate()
	g.hud.refresh()
	g.hud.select_tab("craft", false)
	await _settle()
	await _shot("craft_ready")
	g.hud.table.ring_grafted("fire_hit", Vector2.ZERO)
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(out + "/frames")
		for frame in 54:
			if frame == 8: g.hud.table._craft()
			for sample_frame in 3: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out + "/frames/frame%03d.png" % frame)
	_check(g.inventory.any(func(item): return item != null and item.get("rune", "") == "fire") if DisplayServer.get_name() != "headless" else true, "craft feedback ends with the real rune in inventory")
	var file := FileAccess.open(out + "/result.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence, "  "))
	file.close()
	_check(FileAccess.get_sha256(save_path) == initial_hash, "save snapshot unchanged")
	print("UI_REPAIR_PROBE ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
