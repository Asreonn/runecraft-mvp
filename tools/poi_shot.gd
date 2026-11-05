extends SceneTree
## Preview of the exploration structures (BA5) inside the real game scene (its light, fog-free ground and fixed
## 45° diagonal camera): each POI is laid out on free buildable cells near the castle, HUD hidden, one frame each.
##   gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 --script res://tools/poi_shot.gd -- --out DIR

const GLB := preload("res://scripts/glb.gd")
## name -> footprint (tiles) and pieces [glb, x, z, yaw_deg] in tile units from the footprint's corner cell
const LAYOUTS := {
	"tribe": {"size": Vector2i(2, 2), "pieces": [["poi_tribe_yurt", 0.55, 0.6, 20.0], ["poi_tribe_yurt", 1.45, 1.35, -35.0],
		["poi_tribe_totem", 1.35, 0.5, 45.0], ["camp_fire", 0.6, 1.45, 0.0]]},
	"altar": {"size": Vector2i(2, 2), "pieces": [["poi_altar", 1.0, 1.0, 0.0], ["poi_altar_pillar_a", 0.25, 0.25, 0.0],
		["poi_altar_pillar_b", 1.75, 0.3, 90.0], ["poi_altar_pillar_a", 1.75, 1.75, 0.0], ["poi_altar_pillar_b", 0.3, 1.7, 180.0]]},
	"caravan": {"size": Vector2i(2, 1), "pieces": [["poi_caravan_wagon", 0.85, 0.5, 8.0], ["poi_caravan_cargo", 1.7, 0.55, -25.0]]},
	"cave": {"size": Vector2i(2, 2), "pieces": [["poi_cave", 1.0, 1.0, 0.0]]},
	"runestone": {"size": Vector2i(1, 1), "pieces": [["poi_runestone", 0.5, 0.5, 0.0]]},
	"seraph_cave": {"size": Vector2i(2, 2), "pieces": [["poi_cave", 1.0, 1.0, 0.0], ["poi_seraph_standard", 0.15, 1.85, 0.0]]},
}
## doors / the cave mouth face VOX X = 0; this yaw turns them toward the default diagonal camera
const FRONT_YAW := 135.0

var out := "tests/artifacts/poi_shot"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
	_run.call_deferred()


## A free square of buildable cells (no path, no merchant, no tower) of the footprint size, nearest the castle.
func _spot(g, size: Vector2i, taken: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for c in g.wb.buildable.keys():
		var ok := true
		for x in size.x:
			for y in size.y:
				var k: Vector2i = c + Vector2i(x, y)
				if not g.wb.buildable.has(k) or taken.has(k):
					ok = false
		var d: float = Vector2(c - g.map.castle).length()
		if ok and d > 2.0 and d < best_d:
			best = c
			best_d = d
	return best


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	DirAccess.make_dir_recursive_absolute(out)
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	var taken := {}
	for key in LAYOUTS:
		var lay: Dictionary = LAYOUTS[key]
		var c := _spot(g, lay.size, taken)
		if c.x < 0:
			print("POI_SHOT no room for ", key)
			continue
		for x in range(-1, lay.size.x + 1):
			for y in range(-1, lay.size.y + 1):
				taken[c + Vector2i(x, y)] = true
		for x in lay.size.x:
			for y in lay.size.y:
				g.wb.take_cell(c + Vector2i(x, y))           # clear the cell's decor like a placed structure
		var corner: Vector3 = g.cell_world(c) - Vector3(1.0, 0.0, 1.0)      # a cell is 2 units; cell_world is its centre
		var holder := Node3D.new()
		g.add_child(holder)
		for p in lay.pieces:
			var n := GLB.instance("props/%s.glb" % p[0])
			n.position = corner + Vector3(float(p[1]) * 2.0, 0.0, float(p[2]) * 2.0)
			n.rotation_degrees.y = float(p[3]) + FRONT_YAW
			holder.add_child(n)
		if g.world_rt != null:
			g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(c) + Vector2(lay.size) * 0.5, 4.0))
		var centre: Vector3 = corner + Vector3(lay.size.x, 0.0, lay.size.y)
		g.cam_rig.focus(centre, 4.0 + 1.5 * maxf(lay.size.x, lay.size.y))
		for _f in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/poi_%s.png" % [out, key])
		print("POI_SHOT %s at %s" % [key, c])
	quit(0)
