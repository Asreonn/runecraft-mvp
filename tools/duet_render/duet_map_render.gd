extends SceneTree
## Duet model check in the real game map (Claude, 2026-12-18; asrin: "modellerini orda test edersin, direk map").
## Starts a fresh run v3 game for one biome and seed (the game's own strip generator, world builder, light, fog,
## water shader and post-process), hides the HUD, opens the fog and saves the same shots for every biome:
##   far / overview / castle / bridge / spawn / plateau / mountain / forest, then three towers by the road and
##   wave 1 on the road (battle, battle_close). With `--yaws` the overview is also taken from all four corners.
## `--no-duet` empties the Duet binding table before the game loads, so the same map shows the old models (before/after).
## Game code is untouched; everything here only reads the game or calls its public functions.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --audio-driver Dummy --path . --resolution 1920x1080 \
##     --script res://tools/duet_render/duet_map_render.gd -- --run_v3 --biome meadow --seed 7 --out DIR [--yaws] [--no-duet] [--no-battle]
## `--clip` also saves 48 frames (every 2nd frame at --fixed-fps 30, so 3.2 s at 15 fps) on the river/bridge into
## DIR/clip/<biome>_<seed>_NNN.png for the animated water/lava/weather effects; `--clip-only` skips everything else.
## `--run_v3 --biome B --seed N` are read by game.gd itself. Runner for all biomes: tools/duet_render/run.sh.

var out := "tests/artifacts/duet_render"
var biome := "meadow"
var seed_value := 7
var yaws := false
var no_duet := false
var battle := true
var g


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	yaws = a.has("--yaws")
	no_duet = a.has("--no-duet")
	battle = not a.has("--no-battle")
	for i in a.size():
		if i + 1 >= a.size(): break
		match a[i]:
			"--out": out = a[i + 1]
			"--biome": biome = a[i + 1]
			"--seed": seed_value = int(a[i + 1])
	if no_duet:
		var duet: Script = load("res://scripts/duet_models.gd")
		duet._catalog = {"__no_duet__": {}}    # non-empty, so binding() never loads the real table
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String, point: Vector3, size: float, settle := 20) -> void:
	g.cam_rig.focus(point, size)
	g.cam_rig.snap_now()
	await _frames(settle)
	await RenderingServer.frame_post_draw
	var path := "%s/%s_%d_%s.png" % [out, biome, seed_value, name]
	root.get_texture().get_image().save_png(path)
	print("DUET_RENDER shot ", path)


func _clip(point: Vector3, size: float) -> void:
	DirAccess.make_dir_recursive_absolute(out + "/clip")
	g.cam_rig.focus(point, size)
	g.cam_rig.snap_now()
	await _frames(40)
	for i in 48:
		await _frames(2)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/clip/%s_%d_%03d.png" % [out, biome, seed_value, i])
	print("DUET_RENDER clip ", out, "/clip")


func _hide_hud() -> void:
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	for cl in g.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false


## Cell with the most tree props within radius 3 (the thickest grove on the map).
func _forest_cell() -> Vector2i:
	var count := {}
	for p in g.map.props:
		if not ("tree" in str(p.id)):
			continue
		var c: Vector2i = p.cell
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				var k := c + Vector2i(dx, dz)
				count[k] = int(count.get(k, 0)) + 1
	var best := Vector2i(-1, -1)
	var best_n := 0
	for k in count:
		if int(count[k]) > best_n:
			best_n = int(count[k])
			best = k
	return best


func _cell_near_route(frac: float, used: Array) -> Vector2i:
	var route: Array = g.map.path
	var p: Vector2i = route[clampi(int(route.size() * frac), 0, route.size() - 1)]
	var best := Vector2i(-1, -1)
	var best_d := INF
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var c := p + Vector2i(dx, dz)
			if not g.wb.buildable.has(c) or c in used: continue
			if g.structures.at_cell(c) != "" or g.merchants.at_cell(c) != "": continue
			var d := Vector2(c - p).length()
			if d < best_d:
				best_d = d
				best = c
	return best


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	g = scene
	await _frames(3)
	if g.intros != null and g.intros.has_method("cancel_all"): g.intros.cancel_all()
	if g.tutorial != null and g.tutorial.has_method("skip"): g.tutorial.skip()
	var v3: Dictionary = g.map.get("v3", {})
	var size: Vector2i = g.map.size
	var centre := Vector2(size) * 0.5
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(centre, size.length()))
	await _frames(30)
	_hide_hud()
	var mid := Vector3(centre.x * 2.0, 0.0, -centre.y * 2.0)
	var route: Array = g.map.path
	var shots := [
		["far", mid, 68.0],
		["overview", mid, 36.0],
		["castle", g.cell_world(g.map.castle), 16.0],
		["spawn", g.cell_world(g.map.spawn), 14.0],
		["path", g.cell_world(route[route.size() / 3]), 11.0],
	]
	var br: Variant = g.map.get("bridge", Vector2i(-1, -1))
	if br is Vector2i and br.x >= 0:
		shots.append(["bridge", g.cell_world(br), 12.0])
	if (g.map.get("plateaus", []) as Array).size() > 0:
		var r: Rect2i = g.map.plateaus[0].rect
		shots.append(["plateau", g.cell_world(r.position + r.size / 2), 12.0])
	if (g.map.get("mountains", []) as Array).size() > 0:
		shots.append(["mountain", g.cell_world(g.map.mountains[g.map.mountains.size() / 2]), 14.0])
	var fc := _forest_cell()
	if fc.x >= 0:
		shots.append(["forest", g.cell_world(fc), 12.0])
	var args := OS.get_cmdline_user_args()
	if args.has("--seal-shots"):
		shots = _seal_shots()
	if args.has("--clip") or args.has("--clip-only"):
		var at: Vector3 = g.cell_world(br) if br is Vector2i and br.x >= 0 else g.cell_world(route[route.size() / 3])
		await _clip(at, 12.0)
		if args.has("--clip-only"):
			print("DUET_RENDER done biome=%s seed=%d clip" % [str(v3.get("biome", "legacy")), seed_value])
			quit(0)
			return
	if not args.has("--battle-only"):
		for s in shots:
			await _shot(s[0], s[1], s[2])
	if yaws:
		for i in 4:
			g.cam_rig.rotate_step(1)
			await _shot("overview_yaw%d" % ((i + 1) % 4), mid, 36.0, 30)
	if battle:
		await _battle()
	print("DUET_RENDER done biome=%s seed=%d map_seed=%d size=%s kind=%s template=%s duet=%s" % [
		str(v3.get("biome", "legacy")), seed_value, int(g.seed_value), size, str(v3.get("kind", "legacy")),
		str(v3.get("template", "")), str(not no_duet)])
	quit(0)


## Seal looks (scripts/seal_looks.gd, `--seals a,b --seal-shots`): castle court close and wide, every camp gate, the
## merge cell of a two-entry boss map and the castle stall, all at the game camera.
func _seal_shots() -> Array:
	var out_shots := [
		["seal_castle", g.cell_world(g.map.castle), 9.0],
		["seal_court", g.cell_world(g.map.castle), 15.0],
	]
	var gates: Array = []
	for n in root.find_children("*", "Node3D", true, false):
		if n.has_meta("rel") and str(n.get_meta("rel")).begins_with("props/v2/camp4_gate"):
			gates.append(n)
	for i in gates.size():
		out_shots.append(["seal_camp%d" % i, (gates[i] as Node3D).global_position, 8.0])
		out_shots.append(["seal_campw%d" % i, (gates[i] as Node3D).global_position, 13.0])
	var v3: Dictionary = g.map.get("v3", {})
	var merge: Vector2i = v3.get("merge_cell", Vector2i(-1, -1))
	if merge.x >= 0:
		out_shots.append(["seal_merge", g.cell_world(merge), 8.0])
	if g.merchants != null and g.merchants.get("stalls") is Dictionary:
		for id in g.merchants.stalls:
			var st = g.merchants.stalls[id]
			if is_instance_valid(st):
				out_shots.append(["seal_stall_" + str(id), (st as Node3D).global_position, 6.0])
	return out_shots


## Three towers next to the road (different bodies), wave 1 runs with the 3D view off (fast on a software renderer)
## until enemies are on the road, then two shots on the leading enemy.
func _battle() -> void:
	var bodies := ["hunter", "sentinel", "ricochet", "prism", "bell", "piercer", "executioner", "trapper"]
	var runes := ["fire1", "ice1", "electric1"]
	var off := ["meadow", "mountain", "glacier", "canyon", "volcanic"].find(biome)
	var used: Array = []
	var tower_cells: Array = []
	for i in 3:
		var c: Vector2i = _cell_near_route(0.30 + 0.18 * i, used)
		if c.x < 0: continue
		used.append(c)
		var t = g.place_tower(c, 0)
		t.configure_body(bodies[(maxi(off, 0) * 3 + i) % bodies.size()], 3)
		t.set_rune(g.rl.compile_recipe(runes[i]).root)
		tower_cells.append(c)
	_hide_hud()
	while g.structures != null and g.structures.is_open():    # run-start tier choice etc.: closed unanswered
		g.structures._close()
	print("DUET_RENDER pause owners before wave: ", g._pause_owners.keys())
	g._pause_owners.clear()      # opening modals (start panel etc.) are hidden with the HUD; the shot needs the wave
	g.paused = false
	g.start_wave()
	print("DUET_RENDER wave_state=%s wave=%d paused=%s" % [g.wave_state, int(g.wave), str(g.paused)])
	g.speed = 2.0
	root.disable_3d = true
	var guard := 0
	while guard < 900:
		await process_frame
		guard += 1
		var live: Array = g.enemies.filter(func(e): return is_instance_valid(e))
		if live.size() > 0 and guard >= 300:    # ~20 s of game time at speed 2 (run with --fixed-fps 30)
			break
	root.disable_3d = false
	g.speed = 0.0
	_hide_hud()
	var live: Array = g.enemies.filter(func(e): return is_instance_valid(e))
	var focus: Vector3 = g.cell_world(tower_cells[0]) if tower_cells.size() > 0 else g.cell_world(g.map.spawn)
	if live.size() > 0:
		var sum := Vector3.ZERO
		for e in live: sum += (e as Node3D).global_position
		focus = sum / live.size()
	print("DUET_RENDER battle enemies=%d towers=%d frames=%d" % [live.size(), tower_cells.size(), guard])
	await _shot("battle", focus, 14.0, 6)
	await _shot("battle_close", focus, 7.0, 6)
	if tower_cells.size() > 0:
		await _shot("towers", g.cell_world(tower_cells[1 if tower_cells.size() > 1 else 0]), 8.0, 6)
