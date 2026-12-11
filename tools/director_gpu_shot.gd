extends SceneTree
## Captures live Stage C GPU screenshots:
## 1) prep_front.png — central castle with gate front banner, highlighted road, HUD 28px yaw-relative arrow chip (no prep enemy strip)
## 2) camp_inspect.png — discovered camp selected showing archetype, status, and remaining attack opportunities (attacks_left)
## Usage: gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/director_gpu_shot.gd -- --roads 1 --seed 1 --out tests/artifacts/director_gpu

var out := "tests/artifacts/director_gpu"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 < a.size() and a[i] == "--out":
			out = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	DirAccess.make_dir_recursive_absolute(out)
	for _i in 35:
		await process_frame
	# Shot 1: opening prep state (front banner + road highlight + HUD direction chip)
	g.cam_rig.focus(g.cell_world(g.map.castle), 38.0)
	g.cam_rig.snap_now()
	for _i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/prep_front.png" % out)

	# Shot 2: discover the first scheduled camp and select it to verify attacks_left in camp inspector
	var next_ids: Array = g.camps.plan(g.wave + 1)
	var cid: int = int(next_ids[0]) if not next_ids.is_empty() else 0
	var camp_cell: Vector2i = g.camps.camps[cid].cell
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(camp_cell), 4.0))
	g.camps.update_visibility()
	g.selected_camp = cid
	g.selected_tower = null
	g.selected_enemy = null
	g.hud.refresh()
	g.cam_rig.focus(g.cell_world(camp_cell), 30.0)
	g.cam_rig.snap_now()
	for _i in 110:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/camp_inspect.png" % out)
	var row: Dictionary = g.camps.inspect(cid)
	var camp: Dictionary = g.camps.camps[cid]
	print("DIRECTOR_GPU_SHOT camp=%d name=%s archetype=%s status=%s attacks_left=%s discovered=%s" % [cid, str(row.get("name", "")), str(camp.get("archetype", "")), str(row.get("status", "")), str(row.get("attacks_left", "?")), str(camp.get("discovered", false))])
	quit(0)
