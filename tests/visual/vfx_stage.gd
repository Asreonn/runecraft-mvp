extends "res://tests/visual/vfx_showcase.gd"
## Clean VFX test stage (user 2026-11-22: "take VFX test renders in a much better scene"): the showcase's full effect
## catalogue, but on a cleared stretch of the real ground — houses, trees, props and structures within the frame are
## hidden; single-target captures show one actor at the real game zooms 8 and 24 (45° pitch, diagonal yaw).
##   gamescope … godot --path . --resolution 1920x1080 res://tests/visual/vfx_stage.tscn -- --shots DIR [--only area]

const CLEAR_R := 16.0
const STAGE_KINDS := ["normal", "brute", "fast", "shielded", "support"]


func _setup_world() -> void:
	capture_zoom = 8.0
	game.sandbox = true
	game.paused = false
	game.set_process(false)
	game.mana = 1e6
	game.stones = 99999
	game.vfx.set_quality(quality)
	game.vfx.set_cosmetics(true)
	if game.get("hud") != null: game.hud.visible = false
	# a stretch of road far from enemy camps and structures (the showcase centre sits next to a camp)
	var props := _prop_positions()
	var n_path: float = float(game.map.path.size())
	var s: float = n_path * 0.5
	var best := -1.0
	for i in 40:
		var cand: float = n_path * (0.25 + 0.5 * float(i) / 39.0)
		var p: Vector3 = game.path_point(cand)
		var dmin := 1e9
		for q in props:
			dmin = minf(dmin, Vector2(p.x - q.x, p.z - q.z).length())
		if dmin > best:
			best = dmin
			s = cand
	center = game.path_point(s)
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 16.0))
	for i in 5:
		game._spawn(STAGE_KINDS[i], s + 1.2 - float(i) * 0.6)
		var e = game.enemies.back()
		e.lateral_offset = (0.18 if i % 2 == 0 else -0.18)
		e.sync_position()
		e.refresh_visual(game.now, 0.0)
		game.world_rt.update_enemy(e)
		e.visible = true
		crowd.append(e)
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(x, y): return game.cell_world(x).distance_squared_to(center) < game.cell_world(y).distance_squared_to(center))
	for c in cells:
		if towers.size() >= 2: break
		if game.cell_world(c).distance_to(center) < 3.5: continue        # keep the towers at the frame's edge
		if game.try_build(c):
			var t = game.towers.back()
			t.configure_body(["current", "prism"][towers.size()], 1)
			t.set_rune(game.rl.parse(["fire5", "electric5"][towers.size()]))
			towers.append(t)
	game.select_tower(null)
	_clear_stage()
	game.cam_rig.focus(center, zoom)
	game.cam_rig.snap_now()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _prop_positions() -> Array:
	var out := []
	var stack: Array = [game]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and _is_prop_name(str(n.name)):
			out.append((n as Node3D).global_position)
			continue
		for ch in n.get_children(): stack.push_back(ch)
	return out


func _is_prop_name(nm: String) -> bool:
	var l := nm.to_lower()
	for k in ["camp", "tent", "barricade", "gate", "stall", "structure", "house", "ruin", "shrine", "altar", "caravan", "castle"]:
		if l.begins_with(k) or l.contains("_" + k):
			return true
	return false


## Hide camp / structure props near the stage centre (never ground, enemies, towers or VFX).
func _clear_stage() -> void:
	var keep: Array = crowd + towers + [game.vfx]
	var stack: Array = [game]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n in keep:
			continue
		if n is GeometryInstance3D and not str(n.name).begins_with("Terrain_") and not _under_terrain(n):
			var aabb: AABB = (n as GeometryInstance3D).get_aabb()
			var gx: Transform3D = (n as Node3D).global_transform
			var c: Vector3 = gx * aabb.get_center()
			if _prop_ancestor(n) and Vector2(c.x - center.x, c.z - center.z).length() < CLEAR_R:
				(n as Node3D).visible = false
				continue
		for ch in n.get_children():
			stack.push_back(ch)


func _prop_ancestor(n: Node) -> bool:
	var p: Node = n
	while p != null and p != game:
		if _is_prop_name(str(p.name)):
			return true
		p = p.get_parent()
	return false


func _under_terrain(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if str(p.name).begins_with("Terrain_"):
			return true
		p = p.get_parent()
	return false


