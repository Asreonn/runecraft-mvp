extends SceneTree
## Run v3 castle court captures (Claude, 9 Dec 2026): a v3 map whose account owns the temple / architect / rune stall /
## obelisk unlocks, with the map's merchant wagons parked — castle close-up and the default view, plus a capture mid
## arrival. Prints COURT lines (annexes, wagons, cells).
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --audio-driver Dummy --resolution 1920x1080 --script res://tools/court_shot.gd -- DIR
const FT = preload("res://scripts/meta/faith_tree.gd")
const RunV3 = preload("res://scripts/run_v3.gd")

var dir := "tests/artifacts/court"


func _initialize() -> void:
	create_timer(150.0).timeout.connect(func():
		print("COURT_TIMEOUT")
		quit(1))
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [dir, name]))
	print("SHOT ", name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: dir = args[0]
	# model loop (tools/model_loop.py): candidate GLBs from a res:// folder, a fixed map seed, the close shot only
	var gi := args.find("--glb")
	if gi >= 0 and gi + 1 < args.size(): preload("res://scripts/glb.gd").override_dir = args[gi + 1]
	var si := args.find("--seed")
	if si >= 0 and si + 1 < args.size(): preload("res://scripts/game.gd").replay_seed = int(args[si + 1])
	var only_close := args.has("--only-close")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + dir))
	preload("res://ui/i18n.gd").load_lang("tr")
	var Account = preload("res://scripts/meta/account.gd")
	var acc = Account.memory()
	RunV3.earn_faith(acc, 20000.0)
	var f: Dictionary = RunV3.faith_store(acc)
	f.total = 200000.0                       # plenty of mechanic rights for the capture account
	for id in ["EV_M2", "EV_M4", "MERCH_M1"]:
		var path := _path_to(acc, id)
		for step in path:
			for k in 6:
				if not FT.owned(acc, step): FT.buy(acc, step)
			FT.state(acc)["new_mechanics"] = 0
	var owned: Array = []
	for a in preload("res://scripts/castle_court.gd").ANNEXES:
		if preload("res://scripts/castle_court.gd").annex_owned(acc, a): owned.append(a.id)
	print("COURT owned annexes ", owned)
	Account._shared = acc
	var GameScript := load("res://scripts/game.gd")
	GameScript.new_runs_v3 = true
	GameScript.new_runs_all_unlocked = false
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await create_timer(0.8).timeout
	var g = scene
	if g.structures != null and g.structures.is_open(): g.structures._close()
	if g.court == null:
		print("COURT none (map has v3: %s)" % str(g.map.has("v3")))
		quit(1)
		return
	print("COURT seed ", g.seed_value, " annexes ", g.court.annexes.keys(), " wagons ", g.court.caravans.keys(), " lot ", g.court.lot)
	var c: Vector3 = g.cell_world(Vector2i(g.map.castle))
	if only_close and g.hud != null and g.hud.get("root") != null: g.hud.root.visible = false   # judges see the world only
	g.cam_rig.focus(c, 15.0 if only_close else 9.0)
	await create_timer(0.4).timeout
	await _shot("01_arrival_mid")
	await create_timer(3.5).timeout
	await _shot("02_court_close")
	if only_close:
		quit(0)
		return
	g.cam_rig.focus(c, 16.0)
	await create_timer(0.5).timeout
	await _shot("03_court_wide")
	quit(0)


## The ancestor chain from an owned node to `id` (breadth-first over the tree edges).
func _path_to(acc, id: String) -> Array:
	var adj: Dictionary = {}
	for n: Dictionary in FT.nodes():
		for e in n.get("edges", []):
			adj.get_or_add(str(n.id), []).append(str(e))
			adj.get_or_add(str(e), []).append(str(n.id))
	var prev := {"ROOT": ""}
	var q: Array = ["ROOT"]
	while not q.is_empty():
		var cur: String = q.pop_front()
		if cur == id: break
		for m in adj.get(cur, []):
			if not prev.has(m):
				prev[m] = cur
				q.append(m)
	var out: Array = []
	var at := id
	while at != "" and at != "ROOT":
		out.push_front(at)
		at = str(prev.get(at, ""))
	return out
