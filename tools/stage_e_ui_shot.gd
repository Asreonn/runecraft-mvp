extends SceneTree
## GPU captures of the Stage E UI on a fresh roads_v1 run (new-account unlocks):
## 1) runestone_curated.png — curated crafted-rune Runestone (three real rune cards)
## 2) castle_mint.png — castle shop with the N10 Mint Licence section
## Usage: gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/stage_e_ui_shot.gd -- --out tests/artifacts/stage_e_ui

var out := "tests/artifacts/stage_e_ui"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 < a.size() and a[i] == "--out":
			out = a[i + 1]
	_run.call_deferred()


func _shot(name: String, frames := 40) -> void:
	for _i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _run() -> void:
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	DirAccess.make_dir_recursive_absolute(out)
	for _i in 35:
		await process_frame
	var rs: Dictionary = {}
	for p in g.map.get("pois", []):
		if str(p.kind) == "runestone":
			rs = p
			break
	if not rs.is_empty():
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(rs.cell), 2.0))
		g.structures.refresh()
		g.cam_rig.focus(g.cell_world(rs.cell), 30.0)
		g.cam_rig.snap_now()
		print("STAGE_E_SHOT runestone interact=%s" % str(g.structures.interact(str(rs.id))))
		await _shot("runestone_curated", 60)
		g.structures.cancel()
	if not g.artifacts.add("N10"):
		g.artifacts._ids.append("N10")          # capture only: a new account has no relic slot yet
	g.mana = 400.0
	g.hud.open_merchant("castle")
	await _shot("castle_mint", 60)
	g.hud.merchant_panel.mint_button.pressed.emit()
	g.hud.merchant_panel.refresh()
	await _shot("castle_mint_after_one", 30)
	print("STAGE_E_SHOT done")
	quit(0)
