extends SceneTree
## Map composition shots (TODO BE, G01–G16): the generated world without HUD, at three zooms, for before/after
## comparisons of decor layout, paths, ground tones and the fog border.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/map_overview_shot.gd -- --out DIR [--seed N] [--reveal all|start] [--castle-yaws] [--gen N]
## `--gen N` regenerates a run v3 map with strip generator revision N (v3_map.gen) for before/after shots.
## `--seed` is read by the game itself (game.gd command line). `--reveal all` opens the whole map (layout); `start` keeps the game's opening fog (fog border).
## Output: DIR/<seed>_far.png, _mid.png, _near.png, or four castle views with --castle-yaws.

var out := "tests/artifacts/map_overview"
var seed_value := 7
var reveal := "all"
var compound_radius := -1
var tag := ""
var castle_yaws := false
var v3_kind := ""
var gen := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	castle_yaws = a.has("--castle-yaws")
	for i in a.size():
		if i + 1 >= a.size(): break
		match a[i]:
			"--out": out = a[i + 1]
			"--seed": seed_value = int(a[i + 1])
			"--reveal": reveal = a[i + 1]
			"--compound-radius": compound_radius = int(a[i + 1])
			"--tag": tag = a[i + 1]
			"--v3-kind": v3_kind = a[i + 1]
			"--gen": gen = int(a[i + 1])
	_run.call_deferred()


func _run() -> void:
	if compound_radius > 0:
		var rules := preload("res://scripts/world/world_rules.gd")
		rules.config().roads["compound_radius"] = compound_radius
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	if v3_kind == "boss" and g.map.has("v3") and str(g.map.v3.kind) != "boss":
		g.campaign.run.map_index = 2
		g.seed_value = g.campaign.map_seed()
		g.campaign.run.modifiers["v3_map"] = g.v3_map_modifier(2)
		g.rebuild_map()
		await process_frame
	if gen > 0 and g.map.has("v3") and int(g.campaign.run.modifiers.get("v3_map", {}).get("gen", 1)) != gen:
		g.campaign.run.modifiers.v3_map["gen"] = gen
		g.rebuild_map()
		await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var size: Vector2i = g.map.size
	var centre := Vector2(size) * 0.5
	if reveal == "all":
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(centre, size.length()))
	for _i in 30:
		await process_frame
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	for cl in g.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var castle: Vector2i = g.map.castle
	var route: Array = g.map.path
	var mid: Vector2i = route[route.size() / 2]
	var shots := {
		"far": [Vector3(centre.x * 2.0, 0.0, -centre.y * 2.0), 150.0] if reveal == "all" else [g.cell_world(castle), 70.0],
		"mid": [g.cell_world(mid) if reveal == "all" else g.cell_world(castle), 56.0],
		"near": [g.cell_world(route[maxi(0, route.size() - 8)]), 26.0],
	}
	if v3_kind != "" and g.map.has("v3"):
		var br: Variant = g.map.get("bridge", Vector2i(-1, -1))
		var focus_mid: Vector3 = g.cell_world(br) if (br is Vector2i and br.x >= 0) else g.cell_world(mid)
		var strip_mid := Vector3(centre.x * 2.0, 0.0, -centre.y * 2.0)
		shots = {
			"far": [strip_mid, 68.0],
			"mid": [focus_mid, 24.0],
			"near": [g.cell_world(route[maxi(0, route.size() - 8)]), 16.0],
		}
	if castle_yaws:
		shots.clear()
		for i in 4:
			shots["castle_%d" % i] = [g.cell_world(castle), 26.0]
	for key in shots:
		if castle_yaws and key != "castle_0":
			g.cam_rig.rotate_step(1)
		g.cam_rig.focus(shots[key][0], shots[key][1])
		g.cam_rig.snap_now()
		for _i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		var prefix := "%d_%s" % [seed_value, tag] if tag != "" else "%d" % seed_value
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, prefix, key])
	print("MAP_OVERVIEW_SHOT seed=%d map_seed=%d size=%s roads_rev=%d biome=%s kind=%s" % [
		seed_value, int(g.seed_value), size, int(g.campaign.run.modifiers.get("roads_rev", 0)),
		str(g.map.get("v3", {}).get("biome", "legacy")), str(g.map.get("v3", {}).get("kind", "legacy"))])
	quit(0)
