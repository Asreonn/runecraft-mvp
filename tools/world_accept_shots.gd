extends SceneTree
## Multi-layout map overview shot runner for acceptance reports (v2 / v3 / v4).
## Uses the exact same 45-degree camera, --reveal all, HUD-hidden, far + mid zoom framing as
## tools/map_overview_shot.gd, while switching campaign.run.modifiers and calling rebuild_map()
## so all layouts and seeds are captured cleanly in one GPU session without touching game.gd.
##
## Usage:
##   gamescope --backend headless -w 1280 -h 720 -- godot --path . --resolution 1280x720 \
##     --script res://tools/world_accept_shots.gd -- --out work/world_v3_accept/shots \
##     --seeds 1,3,7,11,17,23,31,42,55,68,84,101 --layouts 2,3,4

var out := "work/world_v3_accept/shots"
var seeds: Array[int] = [1, 3, 7, 11, 17, 23, 31, 42, 55, 68, 84, 101]
var layouts: Array[int] = [2, 3, 4]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(0, a.size() - 1, 2):
		match a[i]:
			"--out": out = a[i + 1]
			"--seeds":
				seeds.clear()
				for tok in a[i + 1].split(","):
					if tok.strip_edges().is_valid_int():
						seeds.append(int(tok.strip_edges()))
			"--layouts":
				layouts.clear()
				for tok in a[i + 1].split(","):
					if tok.strip_edges().is_valid_int():
						layouts.append(int(tok.strip_edges()))
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	g.paused = true
	var abs_out := ProjectSettings.globalize_path("res://" + out) if not out.begins_with("/") else out
	DirAccess.make_dir_recursive_absolute(abs_out)
	for lv in layouts:
		DirAccess.make_dir_recursive_absolute("%s/v%d" % [abs_out, lv])
	for lv in layouts:
		for s in seeds:
			g.seed_value = s
			g.campaign.run.seed = s
			g.campaign.run.map_index = 1
			g.campaign.run.modifiers.erase("layout_v2")
			g.campaign.run.modifiers.erase("layout_v3")
			g.campaign.run.modifiers.erase("layout_v4")
			if lv >= 2: g.campaign.run.modifiers["layout_v2"] = true
			if lv >= 3: g.campaign.run.modifiers["layout_v3"] = true
			if lv >= 4: g.campaign.run.modifiers["layout_v4"] = true
			g.campaign.run.modifiers["structure_spread_v1"] = true
			g.campaign.run.modifiers["compact_world_v1"] = true
			g.rebuild_map()
			g.paused = true
			var size: Vector2i = g.map.size
			var centre := Vector2(size) * 0.5
			g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(centre, size.length()))
			for _i in 12:
				await process_frame
			g.hud.visible = false
			for n in g.hud.get_children():
				if n is CanvasItem:
					n.visible = false
			var route: Array = g.map.path
			var mid: Vector2i = route[route.size() / 2]
			# 45-deg diagonal orthographic framing: lift cam_rig.max_size so far truly frames the whole map.
			g.cam_rig.max_size = 120.0
			var far_zoom := 104.0 if size.x <= 52 else 128.0
			var shots := {
				"far": [Vector3(centre.x * 2.0, 0.0, -centre.y * 2.0), far_zoom],
				"mid": [g.cell_world(mid), 40.0],
			}
			for key in shots:
				g.cam_rig.focus(shots[key][0], shots[key][1])
				g.cam_rig.snap_now()
				for _i in 8:
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/v%d/%d_%s.png" % [abs_out, lv, s, key])
			print("SHOT v%d seed=%d size=%s" % [lv, s, size])
	print("WORLD_ACCEPT_SHOTS_DONE layouts=%s seeds=%d" % [str(layouts), seeds.size()])
	quit(0)
