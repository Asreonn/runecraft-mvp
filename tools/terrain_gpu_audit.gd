extends SceneTree
## Headless mesh-data census. Draws are main-pass batch/surface estimates, NOT GPU counters.
## Run under the shared Godot lock; --out must stay inside tests/artifacts.
## Optional historical comparison: --baseline res://tests/artifacts/PATH.gd.
var game: Node
var _tri_cache := {}
var _start_target := Vector3.ZERO
var _decor_reader: Node

func _initialize() -> void:
	_run.call_deferred()

func triangles(mesh: Mesh) -> int:
	var id := mesh.get_instance_id()
	if _tri_cache.has(id): return _tri_cache[id]
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		n += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	_tri_cache[id] = n
	return n

func census(terrain: Node) -> Dictionary:
	var r := {"batches": 0, "instances": 0, "triangles": 0, "tile_triangles": 0,
		"caster_batches": 0, "caster_instances": 0, "caster_triangles": 0,
		"map_tile_triangles": 0, "apron_tile_triangles": 0, "map_tiles": 0, "apron_tiles": 0,
		"small_instances": 0, "small_triangles": 0}
	for holder in terrain.get_children():
		for b: MultiMeshInstance3D in holder.get_children():
			var mm := b.multimesh
			if mm.instance_count == 0: continue
			var tris := triangles(mm.mesh) * mm.instance_count
			r.batches += mm.mesh.get_surface_count()
			r.instances += mm.instance_count
			r.triangles += tris
			if b.is_in_group("terrain_small"):
				r.small_instances += mm.instance_count
				r.small_triangles += tris
			if b.get_meta("tile", false):
				r.tile_triangles += tris
				var buffer := mm.buffer
				for i in mm.instance_count:
					var pos := Vector3(buffer[i * 12 + 3], buffer[i * 12 + 7], buffer[i * 12 + 11])
					var cell := Vector2i(roundi(pos.x / 2.0), roundi(-pos.z / 2.0))
					var inside: bool = Rect2i(Vector2i.ZERO, game.map.size).has_point(cell)
					var zone := "map" if inside else "apron"
					r[zone + "_tiles"] += 1
					r[zone + "_tile_triangles"] += triangles(mm.mesh)
			if b.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				r.caster_batches += 1
				r.caster_instances += mm.instance_count
				r.caster_triangles += tris
	return r

func scene_casters() -> Dictionary:
	var r := {"enabled_nodes": 0, "enabled_instances": 0, "enabled_triangles": 0, "visible_instances": 0, "visible_triangles": 0, "paths": []}
	for n in game.find_children("*", "GeometryInstance3D", true, false):
		if n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
		var mesh: Mesh
		var count := 1
		if n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			count = n.multimesh.instance_count
		elif n is MeshInstance3D: mesh = n.mesh
		if mesh == null or count == 0: continue
		if n.is_visible_in_tree():
			r.visible_instances += count
			r.visible_triangles += triangles(mesh) * count
		r.enabled_nodes += 1
		r.enabled_instances += count
		r.enabled_triangles += triangles(mesh) * count
		r.paths.append(str(game.get_path_to(n)))
	return r

func scene_geometry() -> Dictionary:
	var r := {"visible_instances": 0, "visible_triangles": 0, "scope": "terrain_props_structures_excludes_fog_vfx_scout"}
	for n in game.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		if game.world_rt.fog.is_ancestor_of(n) or game.vfx.is_ancestor_of(n) or game.world_rt.probe.is_ancestor_of(n): continue
		var mesh: Mesh
		var count := 1
		if n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			count = n.multimesh.instance_count
		elif n is MeshInstance3D: mesh = n.mesh
		if mesh == null or count == 0: continue
		r.visible_instances += count
		r.visible_triangles += triangles(mesh) * count
	return r

func intersects(box: AABB, cam: Camera3D, size: float, aspect: float) -> bool:
	var local_box := cam.global_transform.affine_inverse() * box
	return local_box.end.x >= -size * aspect * 0.5 and local_box.position.x <= size * aspect * 0.5 \
		and local_box.end.y >= -size * 0.5 and local_box.position.y <= size * 0.5 \
		and local_box.end.z >= -cam.far and local_box.position.z <= -cam.near

func chunk_matrix(terrain: Node, cam: Camera3D) -> Array:
	var rows := []
	# Historical --baseline scripts can retain their old LOD; the active view has no cutoff.
	var cutoff: float = terrain.get_script().get_script_constant_map().get("SMALL_HIDE_ZOOM", INF)
	# Repartition source instances by their AUTHORING cell, exactly like terrain._rebuild.
	for width in [8, 16, 32]:
		var groups := {}
		for c in terrain._cells:
			var explored: bool = terrain._vis.is_explored(c)
			if not explored and terrain._vis.explored_neighbours(c) == 0: continue
			for e in terrain._cells[c]:
				var tile: bool = (e[0] as String).begins_with("tiles/")
				if e[2] and terrain._removed_small.has(c): continue
				if not explored and not tile: continue
				for part in terrain._meshes(e[0]):
					var mesh: Mesh = part[0]
					var xf: Transform3D = e[1] * part[1]
					var k := Vector2i(floori(c.x / float(width)), floori(c.y / float(width)))
					var key := "%s|%s|%s|%s" % [k, mesh.get_instance_id(), tile, e[2]]
					var ab: AABB = xf * mesh.get_aabb()
					if not groups.has(key): groups[key] = {"aabb": ab, "boxes": [], "surfaces": mesh.get_surface_count(), "small": e[2]}
					groups[key].aabb = groups[key].aabb.merge(ab)
					groups[key].boxes.append(ab)
		for size in [24.0, game.cam_rig.max_size]:
			game.cam_rig.focus(_start_target, size)
			game.cam_rig.snap_now()
			var draws := 0
			var submitted := 0
			var in_view := 0
			for g in groups.values():
				if g.small and size > cutoff: continue
				if intersects(g.aabb, cam, size, 1920.0 / 1080.0):
					draws += g.surfaces
					submitted += g.boxes.size()
				for ab: AABB in g.boxes:
					if intersects(ab, cam, size, 1920.0 / 1080.0): in_view += 1
			rows.append({"chunk": width, "zoom": size, "estimated_main_draws": draws,
				"submitted_instances": submitted, "frustum_instances": in_view})
	return rows

func _run() -> void:
	var cli: PackedStringArray = OS.get_cmdline_user_args()
	if "--decor-counts" in cli:
		_decor_counts()
		return
	var baseline: Script
	var baseline_at: int = cli.find("--baseline")
	if baseline_at >= 0:
		var path: String = "res://tests/artifacts/perf_w/baseline_terrain.gd"
		if baseline_at + 1 < cli.size() and not cli[baseline_at + 1].begins_with("--"):
			path = cli[baseline_at + 1]
		if ResourceLoader.exists(path):
			baseline = load(path) as Script
		if baseline == null or not baseline.can_instantiate():
			printerr("Historical terrain script unavailable: %s. Supply --baseline PATH to an archived script." % path)
			quit(2)
			return
	create_timer(90.0).timeout.connect(func():
		push_error("terrain audit watchdog")
		quit(1))
	root.size = Vector2i(1920, 1080)
	seed(3)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.paused = true
	game.set_process(false) # freeze exploration/fog time; only explicit census steps run
	await process_frame
	var terrain: Node = game.wb.terrain
	if baseline != null:
		var removed: Dictionary = terrain._removed_small.duplicate()
		var original: Node = baseline.new()
		terrain.get_parent().add_child(original)
		original.setup(game.map, game.world_rt.vis)
		original._removed_small = removed
		for k in game.world_rt.vis.chunks(): original._rebuild(k)
		terrain.free()
		terrain = original
		game.wb.terrain = original
		game.wb.root.get_node("SoilSkirt").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		game.world_rt.probe._marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_start_target = game.cam_rig._target
	var vis = game.world_rt.vis
	var result := {"seed": game.seed_value, "map_size": str(game.map.size), "visibility_rect": str(vis.rect), "chunk_count": vis.chunks().size(), "initial": census(terrain)}
	result["chunks_initial"] = chunk_matrix(terrain, game.cam)
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x): vis.explore(Vector2i(x, y))
	terrain.process_terrain()
	game.world_rt.fog.process_fog(0.0)
	game.camps.update_visibility()
	terrain.set_zoom(24.0)
	result["scene_geometry"] = scene_geometry()
	result["explored"] = census(terrain)
	result["face_prepare_ms"] = terrain.get("face_prepare_ms")
	result["scene_casters"] = scene_casters()
	result["chunks_explored"] = chunk_matrix(terrain, game.cam)
	var times := []
	var per_chunk := []
	for _rep in 7:
		var start := Time.get_ticks_usec()
		for k in vis.chunks():
			var chunk_start := Time.get_ticks_usec()
			terrain._rebuild(k)
			per_chunk.append((Time.get_ticks_usec() - chunk_start) / 1000.0)
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	times.sort()
	result["all_chunks_rebuild_ms"] = {"median": times[3], "samples": times}
	per_chunk.sort()
	result["single_chunk_rebuild_ms"] = {"median": per_chunk[per_chunk.size() / 2], "p95": per_chunk[int((per_chunk.size() - 1) * 0.95)], "samples": per_chunk.size()}
	var sun: DirectionalLight3D
	for child in game.get_children():
		if child is DirectionalLight3D: sun = child
	result["sun"] = {"mode": sun.directional_shadow_mode, "distance": sun.directional_shadow_max_distance,
		"fade": sun.directional_shadow_fade_start, "blend_splits": sun.directional_shadow_blend_splits, "split1": sun.directional_shadow_split_1,
		"split2": sun.directional_shadow_split_2, "split3": sun.directional_shadow_split_3,
		"atlas": ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"),
		"camera_distance": game.cam_rig.distance, "camera_max_size": game.cam_rig.max_size,
		"ground_far_depth_start": game.cam_rig.distance + 12.0, "ground_far_depth_max": game.cam_rig.distance + game.cam_rig.max_size / 2.0}
	var lowest_y := INF
	for c in terrain._cells:
		for e in terrain._cells[c]:
			if not (e[0] as String).begins_with("tiles/"): continue
			for part in terrain._meshes(e[0]):
				var box: AABB = (e[1] as Transform3D) * (part[1] as Transform3D) * (part[0] as Mesh).get_aabb()
				lowest_y = minf(lowest_y, box.position.y)
	var bounds := []
	for size in [8.0, 24.0, game.cam_rig.max_size]:
		var depth: float = game.cam_rig.distance + size * 0.5 / tan(deg_to_rad(game.cam_rig.pitch_deg)) - lowest_y / sin(deg_to_rad(game.cam_rig.pitch_deg))
		bounds.append({"size": size, "max_visible_tile_depth": depth, "inside_shadow_distance": depth <= sun.directional_shadow_max_distance})
	result["shadow_geometry"] = {"lowest_tile_y": lowest_y, "four_yaws_same_depth_bound": true,
		"viewport_aspects": [1920.0/1080.0, 1280.0/720.0, 1440.0/1080.0, 2560.0/1080.0, 1080.0/1920.0],
		"zooms": bounds, "fade_begin_depth": sun.directional_shadow_fade_start * sun.directional_shadow_max_distance}

	var args := OS.get_cmdline_user_args()
	var ix := args.find("--out")
	if ix >= 0:
		var file := FileAccess.open(args[ix + 1], FileAccess.WRITE)
		file.store_string(JSON.stringify(result, "\t"))
	var summary := result.duplicate(true)
	summary.scene_casters.erase("paths")
	print("TERRAIN_AUDIT " + JSON.stringify(summary))
	quit()


## Generator census without a GPU or game scene. Reference scripts are read-only; temporary copies
## (needed to redirect the old world's MapGen preload) and all measurements stay in tests/artifacts.
func _decor_counts() -> void:
	var cli := OS.get_cmdline_user_args()
	var ri := cli.find("--reference-root")
	var oi := cli.find("--out")
	if ri < 0 or oi < 0:
		printerr("--decor-counts --reference-root ROOT --out tests/artifacts/FILE.json required")
		quit(2)
		return
	var folder := "res://tests/artifacts/deco_reference"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var sources := {}
	for pair in [["map_gen.gd", "scripts/map_gen.gd"], ["world_gen.gd", "scripts/world/world_gen.gd"]]:
		var source := FileAccess.get_file_as_string(cli[ri + 1].path_join(pair[1]))
		sources[pair[1]] = source.sha256_text()
		var f := FileAccess.open(folder.path_join(pair[0]), FileAccess.WRITE)
		f.store_string(source.replace("res://scripts/map_gen.gd", folder.path_join("map_gen.gd")))
		f.close()
	seed(3)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.paused = true
	game.set_process(false)
	var old_map = load(folder.path_join("map_gen.gd"))
	var old_world = load(folder.path_join("world_gen.gd"))
	var map_gen = load("res://scripts/map_gen.gd")
	var world_gen = load("res://scripts/world/world_gen.gd")
	var rows := []
	for kind in ["classic", "large"]:
		for seed_value in [3, 7, 54776]:
			var before: Dictionary = old_map.generate(seed_value) if kind == "classic" else old_world.generate(seed_value, 64, 64, 24)
			var after: Dictionary = map_gen.generate(seed_value) if kind == "classic" else world_gen.generate(seed_value, 64, 64, 24)
			var hashes := {}
			for key in before:
				if key not in ["props", "apron_props"]: hashes[key] = JSON.stringify(before[key]).sha256_text()
			var large := []
			var original_small := []
			var blocked := {}
			for poi in before.get("pois", []): blocked[poi.cell] = true
			for p in before.props + before.apron_props:
				if p.large: large.append(p)
				elif not p.get("companion", false) and not blocked.has(p.cell): original_small.append([p.cell, p.id, p.rot, p.level])
			var row := {"world": kind, "seed": seed_value, "hashes": hashes,
				"large_hash": JSON.stringify(large).sha256_text(), "heads_hash": JSON.stringify(original_small).sha256_text(),
				"before": _decor_map_census(before), "after": _decor_map_census(after)}
			game.seed_value = seed_value
			game.world_kind = kind
			game.campaign.run.seed = seed_value
			game.rebuild_map(before)
			if game.world_rt != null:
				for t in before.tiles: game.world_rt.vis.explore(t.cell)
				game.wb.on_explored(before.buildable, func(_c): return false)
				game.merchants.discover()
			row["merchants_hash"] = JSON.stringify(game.merchants.serialize()).sha256_text()
			var camps := []
			for camp in game.camps.camps: camps.append([camp.cell, camp.cells])
			row["camp_cells_hash"] = JSON.stringify(camps).sha256_text()
			rows.append(row)
	var result := {"source_sha256": sources, "scope": "generated map and apron; original mesh triangles, before face culling; no GPU counters", "rows": rows}
	var f := FileAccess.open(cli[oi + 1], FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "\t"))
	f.close()
	print("DECOR_COUNTS " + JSON.stringify(result))
	_decor_reader.free()
	game.free()
	for proto in load("res://scripts/glb.gd")._cache.values(): proto.free()
	load("res://scripts/glb.gd")._cache.clear()
	quit()


func _decor_map_census(m: Dictionary) -> Dictionary:
	var result := {}
	if _decor_reader == null: _decor_reader = load("res://scripts/world/terrain_view.gd").new()
	for pair in [["map", "tiles", "props"], ["apron", "apron_tiles", "apron_props"]]:
		var row := {"small_instances": 0, "small_triangles": 0, "instances": 0, "triangles": 0, "small_cells": 0, "clump_cells": 0, "max_per_cell": 0}
		var cells := {}
		for p in m[pair[2]]:
			var tri := 0
			var parts: Array = _decor_reader._meshes("props/%s.glb" % p.id)
			for part in parts: tri += triangles(part[0])
			row.instances += parts.size()
			row.triangles += tri
			if not p.large:
				row.small_instances += parts.size()
				row.small_triangles += tri
				cells[p.cell] = int(cells.get(p.cell, 0)) + 1
		for t in m[pair[1]]:
			for part in _decor_reader._meshes("tiles/%s.glb" % t.id):
				row.instances += 1
				row.triangles += triangles(part[0])
		row.small_cells = cells.size()
		for n in cells.values():
			if n > 1: row.clump_cells += 1
			row.max_per_cell = maxi(row.max_per_cell, n)
		result[pair[0]] = row
	return result
