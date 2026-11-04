extends SceneTree
## HUD-free frames of the enemy camps (AQ10 camp dressing: gate on the road, tents beside it).
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/camp_shot.gd -- --out DIR [--next-map]
## --next-map: first plays the map-won transition (AQ4) and shoots the new map's camps.

var out := "tests/artifacts/camp_shot"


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
	if "--next-map" in OS.get_cmdline_user_args():
		var before: int = g.campaign.map_seed()
		await g._next_map()
		for _f in 120:
			await process_frame
		print("CAMP_SHOT next map seed %d -> %d, map %d, nodes %d" % [before, g.campaign.map_seed(), int(g.campaign.run.get("map_index", 0)), get_node_count()])
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	var shots := mini(3, g.camps.camps.size())
	for i in shots:
		var camp: Dictionary = g.camps.camps[i]
		if g.world_rt != null:
			g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(camp.cell), 3.5))
		g.cam_rig.focus(g.camps.nodes[i].global_position, 5.5)
		for _f in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/camp_%d.png" % [out, i + 1])
		print("CAMP_SHOT %d cell=%s pieces=%d cells=%s" % [i + 1, camp.cell, g.camps.nodes[i].get_child_count(), camp.get("cells", [])])
	quit(0)
