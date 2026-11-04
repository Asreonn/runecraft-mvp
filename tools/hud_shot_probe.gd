extends SceneTree
## Real-render HUD screenshots: top bars, craft tab and merchant tab (castle + a discovered traveling merchant).
## gamescope … godot --path . --resolution WxH --script res://tools/hud_shot_probe.gd -- --out DIR [--scale 0.9]
var out := "tests/artifacts/hud_shots"
var ui_scale := 1.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size(): out = args[i + 1]
		if args[i] == "--scale" and i + 1 < args.size(): ui_scale = float(args[i + 1])
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n: await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
	print("SHOT ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await _frames(20)
	g.paused = true
	g.mana = 802.0
	g.stones = 90
	if not is_equal_approx(ui_scale, 1.0) and g.hud.has_method("apply_ui_scale"):
		g.hud.apply_ui_scale(ui_scale)
	g.inventory[0] = {"rune": "fire", "grade": 1, "grafts": {}}
	g.inventory[1] = {"rune": "ice", "grade": 3, "grafts": {}}
	g.inventory[2] = {"rune": "electric", "grade": 5, "grafts": {}}
	g.inventory[3] = {"rune": "poison", "grade": 2, "grafts": {}}
	g.inventory[4] = {"rune": "mana", "grade": 4, "grafts": {}}
	g.store.invalidate()
	g.hud.refresh()
	await _frames(10)
	await _shot("hud")
	g.hud.select_tab("craft", false)
	await _frames(10)
	await _shot("craft")
	g.hud.open_merchant("castle")
	await _frames(10)
	await _shot("merchant_castle")
	# a traveling merchant, as if discovered: first merchant POI, made visible
	for poi in g.map.get("pois", []):
		if poi.kind == "merchant":
			g.world_rt.vis.reveal_disk(Vector2(poi.cell), 3.0)
			g.merchants.discover()
			if g.merchants.active(str(poi.id)):
				g.hud.open_merchant(str(poi.id))
				await _frames(10)
				await _shot("merchant_travel")
			break
	print("HUD_SHOT_PROBE DONE")
	quit(0)
