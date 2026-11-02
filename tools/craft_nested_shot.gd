extends SceneTree
## Screenshot of the craft table with a deep recipe on it (nested rune circles, TODO AD8).
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/craft_nested_shot.gd -- --out DIR

var out := "tests/artifacts/craft_nested"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	DirAccess.make_dir_recursive_absolute(out)
	# the user's example plus a second socket: Ice G4 host; Fire G3 picked Fire trail carrying Ice G2 chill;
	# Electric G3 picked Bounce on the hit socket; Stone G2 pending on Chill
	var base: Dictionary = g.rl.parse("ice4{freeze:[fire3:fire_trail{fire_trail:[ice2:chill]}],ice_hit:[electric3:chain{chain:[poison2:poison_tick]}]}")
	g.craft = {"base": base, "pending": {"chill": [{"rune": "stone", "grade": 2, "grafts": {}, "pick": "stone_hit"}]}, "output": null}
	g.hud.select_tab("craft", false)
	g.store.craft_version += 1 if "craft_version" in g.store else 0
	g.hud.table.rebuild()
	g.changed.emit()
	for _i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/full.png" % out)
	var r: Rect2 = g.hud.table.get_global_rect()
	img.get_region(Rect2i(r.grow(24))).save_png("%s/table.png" % out)
	print("CRAFT_NESTED_SHOT ", r)
	# the graft ring with ability icons: drop a Fire G5 on the Ice Shards socket
	g.inventory[0] = {"rune": "fire", "grade": 5, "grafts": {}}
	g.craft.base.grade = 5
	g.hud.table.rebuild()
	var sock = null
	for a in g.hud.table.ab_slots:
		if a.ability.id == "ice_shards":
			sock = a.slot
	g.hud.table.picker.open_for("ice_shards", 0, sock.position + sock.size * 0.5 if sock else null)
	for _i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	img = root.get_texture().get_image()
	img.get_region(Rect2i(g.hud.table.get_global_rect().grow(24))).save_png("%s/ring.png" % out)
	quit(0)
