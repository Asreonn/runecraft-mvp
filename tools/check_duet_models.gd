extends SceneTree
## Headless asset audit. Exercise the runtime mesh adapters with the actual data.
const GLB := preload("res://scripts/glb.gd")
const Body := preload("res://scripts/body_view.gd")
const Snap := preload("res://scripts/voxel_snap.gd")
const MAP := preload("res://scripts/map_gen.gd")
const Chest := preload("res://ui/chest3d.gd")
var errors := 0
var checks := 0
var counts := {}
var seen := {}
var profiles := {}
var clips := 0


func _init() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		print("FAIL ", label)


func run() -> void:
	if not OS.get_cmdline_user_args().has("--tiles"):
		check_world()
		check(checks == 14, "all world checks executed")
		if OS.get_cmdline_user_args().has("--world"):
			for path in ["ui/pack_stage", "scripts/merchants", "ui/merchant_panel", "scripts/game", "scripts/castle_court"]:
				var script := load("res://" + path + ".gd") as Script
				check(script != null and script.can_instantiate(), "compiled " + path)
			GLB.clear_cache()
			print("DUET_WORLD checks=", checks, " errors=", errors)
			quit(1 if errors else 0)
			return
	var bindings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/duet_models.json"))
	for key: String in bindings:
		if OS.get_cmdline_user_args().has("--tiles") and bindings[key].mode != "tile": continue
		var entry: Dictionary = bindings[key]
		if seen.has(entry.file): continue
		seen[entry.file] = true
		var mode: String = entry.mode
		counts[mode] = int(counts.get(mode, 0)) + 1
		var stem := key.get_file().get_basename()
		var node: Node3D
		if mode == "body":
			node = Body.make(stem.left(-3), int(stem.right(1)))
		else:
			node = GLB.instance(key)
		root.add_child(node)
		var model := node.get_node("Base") if mode == "body" else node
		check(model.get_meta("duet_file", "") == entry.file, key + " source")
		var box := Snap.world_bounds(node)
		check(box.has_volume() and box.is_finite(), key + " finite geometry " + str(box))
		if mode == "body":
			var idle := node.find_child("idle", true, false) as Node3D
			check(idle != null and is_equal_approx(idle.position.y, 1.12), key + " idle")
			check(absf(box.position.y) < 0.001 and box.size.x <= 2.01 and box.size.z <= 2.01, key + " tower " + str(box))
			Body.step(node, 0.57, 0.03)
			check(not node.get_meta("_bv_anims", []).is_empty(), key + " motion")
			for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				check(part.material_override is ShaderMaterial and part.mesh.get_surface_count() == 1, key + " " + str(part.name))
		elif mode == "chest":
			var player := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
			check(player != null, key + " animation player")
			if player != null:
				player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				for clip in ["closed", "open", "opened", "close", "idle"]:
					check(player.has_animation(clip), key + " " + clip)
					if player.has_animation(clip):
						player.play(clip)
						player.seek(player.current_animation_length * 0.5, true)
						check(Snap.world_bounds(node).has_volume(), key + " " + clip + " geometry")
						clips += 1
		elif mode == "tile":
			check(box.size.is_equal_approx(Vector3(2.0, box.size.y, 2.0)) and is_equal_approx(box.position.y, -0.16), key + " footprint")
			check_tile(key, node, stem, box)
		node.free()
		if seen.size() % 32 == 0:
			print("DUET_PROGRESS ", seen.size(), " errors=", errors)
			GLB.clear_cache()
	if OS.get_cmdline_user_args().has("--tiles"):
		check(seen.size() == 80, "all 80 tiles")
	else:
		check(seen.size() == 424 and clips == 50, "all unique GLBs and chest clips")
	GLB.clear_cache()
	print("DUET_MODELS files=", seen.size(), " modes=", counts, " clips=", clips, " checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func check_tile(key: String, node: Node3D, stem: String, box: AABB) -> void:
	var part := node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var data := part.mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var ns: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var sides := []
	for i in 4:
		var heights := PackedInt32Array()
		heights.resize(50)
		heights.fill(-99)
		sides.append(heights)
	for i in range(0, idx.size(), 3):
		if ns[idx[i]].y < 0.99: continue
		var a := pts[idx[i]]
		var b := pts[idx[i+1]]
		var c := pts[idx[i+2]]
		var lo := (a.min(b).min(c) * 25.0).round()
		var hi := (a.max(b).max(c) * 25.0).round()
		for side in 4:
			if not [lo.z == -25, hi.x == 25, hi.z == 25, lo.x == -25][side]: continue
			var axis := 0 if side % 2 == 0 else 2
			for j in range(roundi(lo[axis])+25, roundi(hi[axis])+25):
				sides[side][j] = maxi(sides[side][j], roundi(lo.y))
	var road := int(MAP.CANONICAL.get(stem, 0))
	var river := int(MAP.WATER.get(stem, 0))
	if stem == "bridge_crossing":
		road = 5
		river = 10
	for side in 4:
		var band := "land"
		if road & (1 << side): band = "road"
		if river & (1 << side): band = "river"
		if stem.begins_with("plateau"): band = "height%d" % roundi(box.end.y * 25.0)
		var h: PackedInt32Array = sides[side]
		check(not h.has(-99), key + " complete side " + str(side) + " " + str(h))
		if not profiles.has(band): profiles[band] = h
		check(h == profiles[band], "%s side %d %s centre %d" % [key, side, band, h[25]])


func check_world() -> void:
	var view := preload("res://scripts/world/terrain_view.gd").new()
	root.add_child(view)
	var cell := Vector2i(5, 5)
	var game := {"wave": 2, "wave_state": "build", "campaign": {"run": {"v3": {}}}}
	view._gate_roads = {cell + Vector2i.RIGHT: 10}
	view._add_prop({"id": "v3_gate_closed", "cell": cell, "large": true, "rot": 0,
		"foot": Vector2i(48, 32), "anchor": Vector2i(1, 9), "center": Vector2(51, 25)}, {}, {})
	var gate: Array = view._cells[cell][0]
	var pos: Vector3 = gate[1].origin
	check(gate[0] == view.GATE_OPEN and pos.distance_to(Vector3(12, -0.04, -10)) < 0.03, "open gate spans adjacent path")
	game.campaign.run.v3["gate_wave"] = 3
	view.sync_gates(game)
	check(gate[0] == view.GATE_CLOSED and gate[1].origin == pos, "closing the gate preserves the arch")
	var terrain := preload("res://scripts/v3_terrain.gd")
	var saved: Dictionary = terrain.gate_cells
	game.wave = 3
	game.wave_state = "fighting"
	terrain.gate_cells = {cell + Vector2i.RIGHT: true}
	view.sync_gates(game)
	check(gate[0] == view.GATE_CLOSED, "gate stays closed while slow is active")
	game.wave_state = "resolve"
	view.sync_gates(game)
	check(gate[0] == view.GATE_OPEN, "stale wave effect cannot keep gate closed")
	terrain.gate_cells = saved
	game.wave_state = "build"
	view.sync_gates(game)
	check(gate[0] == view.GATE_OPEN and view._cells[cell].size() == 1, "reopen after the wave")
	view.free()
	for id in ["raft_base", "frost_pedestal", "basalt_pedestal", "sandstone_pier", "rock_ridge"]:
		var base := GLB.instance("props/v3_%s.glb" % id)
		var top := Snap.world_bounds(base).end.y
		var expected := 0.88 if id == "rock_ridge" else (0.40 if id == "sandstone_pier" else 0.24)
		check(is_equal_approx(top, expected), "tower support %s height %f" % [id, top])
		base.free()
	var castle := GLB.instance("props/v2/castle5.glb")
	preload("res://scripts/structure_dressing.gd").attach_idle(castle, "v2/castle5")
	var crystal := false
	for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if mat != null and mat.resource_name == "crystal_cyan" and mat.emission_enabled:
				crystal = true
	check(crystal and castle.get_node_or_null("Idle") == null, "single emissive castle crystal")
	castle.free()
	for stall in ["priest", "blacksmith", "money_changer"]:
		var booth := GLB.instance("props/v2/stall_%s.glb" % stall, true)
		check(booth.has_meta("duet_file") and Snap.world_bounds(booth).has_volume(), "new merchant stall " + stall)
		booth.free()
