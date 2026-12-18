extends Node3D
## Large-world terrain: tiles and props of the map AND the apron, drawn as MultiMeshes per 16×16 chunk.
## Only EXPLORED cells are drawn, plus the GROUND TILES (no props) of the fog border cells, so the gaps between
## the moving border blocks show ground instead of a void (user request). Deeper unexplored ground, path, rivers
## and every prop of an unexplored cell are not in the scene at all. Explored chunks rebuild when the
## visibility layer reports them dirty (consumer "terrain"). Small props of a cell can be removed (building).

const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const WB := preload("res://scripts/world/grid_coords.gd")
const MapGen := preload("res://scripts/map_gen.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const CHUNK := 16
const DrawCache := preload("res://scripts/world/terrain_draw_cache.gd")
var _draw_cache := DrawCache.new()
## Diagnostics only: the original rebuild remains available to the equality test/probe.
static var test_legacy_rebuild := false
var test_capture_uploads := false
var _test_uploads: Dictionary = {}
var test_measure_rebuilds := false
var test_rebuild_us := PackedInt64Array()
const Faces := preload("res://scripts/world/terrain_faces.gd")
## Tiles draw with one ground shader (natural tone drift instead of the light/dark checker); see the shader header.
static var GROUND_MAT: ShaderMaterial
## Decor (trees, rocks, flowers) shares the vertex-colour look but muted, so the gameplay pieces (enemies, towers,
## runes, effects) stay the most saturated things on screen.
static var PROP_MAT: ShaderMaterial
static var TREE_MAT: ShaderMaterial      # props that bend in the wind (user 2026-11-08: "ağaçlara sallanma")
static var PLANT_MAT: ShaderMaterial
static var SHADOW_MAT: ShaderMaterial
static var SHADOW_MESH: PlaneMesh
static var _footprints: Dictionary = {} # rel -> AABB of the prop meshes (model space): footprint and base height
var _chunk_decals: Dictionary = {}      # chunk -> MultiMeshInstance3D of contact shadows (not counted as geometry)
static var _faces := Faces.new()       # same lifetime as GLB prototypes, across map views
var _tile_geometry := {}              # cell -> [mesh, world transform, shared oriented profile]
var _face_masks := {}                 # static mesh/adjacency certificates
var _draw_masks := {}                 # visibility-revision cache
var _mask_revision := -1
var _geometry_dirty := true
var face_prepare_ms := 0.0
var max_face_slice_ms := 0.0
const SETUP_BUDGET_US := 3000
var setup_slice_max_ms := {}

var ready_for_play: bool = false
var rebuild_count := 0                    # chunk rebuilds so far (probe / tests)
var rebuild_requests := 0                 # decor removals that asked for a rebuild (one rebuild each before batching)
var _pending_rebuild: Dictionary = {}     # chunks whose decor changed this frame, rebuilt once at frame end
var max_setup_slice_ms: float = 0.0
var _vis: RefCounted
var _cells: Dictionary = {}            # cell -> Array of [rel, Transform3D, small: bool]
static var _mesh_cache: Dictionary = {} # rel -> [Mesh, local Transform3D, batch key, small batch key]
static var _catalog_prepared := false
var _chunk_nodes: Dictionary = {}      # chunk -> Node3D
var _chunk_batches: Dictionary = {}    # chunk -> mesh key -> persistent batch
var _removed_small: Dictionary = {}    # cell -> true
var _removed_large: Dictionary = {}    # cell -> true (VN3: structures clear the big decor around them)
var draw_calls := 0                    # MultiMeshInstances alive (perf reports)
var instances := 0
const SHADOW_CULL_MARGIN := 18.0       # world units (~9 tiles; covers max -49 deg sun shadow reach ~5.2u + safety)
var _cull_cam_pos := Vector3(INF, INF, INF)
var _cull_cam_basis := Basis.IDENTITY
var _cull_cam_size := -1.0
var _cull_dirty := true
static var _tree_base_ok: Dictionary = {}
static var _prop_rel_cache: Dictionary = {}
static var _warmed_biomes: Dictionary = {}
var biome_id: String = "meadow"
var _biome_def: Dictionary = {}
var _biome_tree_ids: Dictionary = {}
var _camp_tiles := {}


static func _tile_y(t: Dictionary) -> float:
	var id := str(t.id)
	var lvl := int(t.get("level", 0))
	if id.begins_with("plateau_grass"):
		return maxf(0.0, float(lvl - 2)) * WB.LEVEL_H
	if id.begins_with("stairs_stone"):
		return maxf(0.0, float(lvl)) * WB.LEVEL_H
	return 0.0


static func _canonical_prop(rel: String) -> Array:
	if rel.begins_with("props/deco_tree_") and GLB.Duet.binding(rel).is_empty():
		var tint := 0.0
		var base := rel
		if rel.ends_with("_cool.glb"):
			tint = -1.0
			base = rel.trim_suffix("_cool.glb") + ".glb"
		elif rel.ends_with("_warm.glb"):
			tint = 1.0
			base = rel.trim_suffix("_warm.glb") + ".glb"
		if tint != 0.0:
			if not _tree_base_ok.has(base):
				_tree_base_ok[base] = FileAccess.file_exists("res://assets/" + base)
			if bool(_tree_base_ok[base]):
				return [base, tint]
	return [rel, 0.0]


## Signed UV rate per river cell, in cycles/metre. Endpoints of each
## straight or quarter-circle are one cycle apart, including reversed bends.
## Keep this separate from the save and the packed terrain instance buffers.
## G holds the cell's index along the route, so the shader can tell river cells
## apart (lava plates, ice floes) without breaking the flow phase at tile edges.
static func _flow_image(m: Dictionary) -> Image:
	var size: Vector2i = m.get("size", Vector2i.ONE)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGF)
	var route: Array = m.get("river", [])
	var next := {}
	var order := {}
	for i in route.size():
		var c: Vector2i = route[i]
		var d: Vector2i = route[i + 1] - c if i + 1 < route.size() else MapGen.DIRECTIONS[2]
		# Two rivers are concatenated in large worlds. Each runs north to south.
		next[c] = d if d.length_squared() == 1 else MapGen.DIRECTIONS[2]
		order[c] = i
	for tile: Dictionary in m.tiles:
		var c: Vector2i = tile.cell
		if not next.has(c): continue
		var id := str(tile.id).trim_suffix("_b")
		# roadgen.shape uses (pi/2 - atan2(N-y, N-x)) on the elbow:
		# measured U grows from the east edge towards north. A bridge uses E-W.
		var north := id in ["river_corner", "river_cross"]
		var forward: Vector2i = MapGen.DIRECTIONS[posmod((0 if north else 1) - int(tile.rot), 4)]
		var rate := 2.0 / PI if id == "river_corner" else 0.5
		img.set_pixelv(c, Color(rate if next[c] == forward else -rate, float(order[c]), 0))
	return img


## Join both wings through their courtyard. Each occupied row fills
## towards the gate axis, leaving the outer silhouette of the blueprint.
## S on the GLB is -cell.y. A positive quarter turn maps S to E and W to S.
static func camp_tiles(gate: Vector2i, pieces: Array) -> Dictionary:
	var area := {gate: true}
	for cell: Vector2i in pieces:
		var delta := cell - gate
		for dx in range(0, absi(delta.x) + 1):
			for dy in range(0, absi(delta.y) + 1):
				area[gate + Vector2i(dx * signi(delta.x), dy * signi(delta.y))] = true
	var result := {}
	for c: Vector2i in area:
		var tile := ["camp_ground_inner", 0]
		for k in 4:
			var south: Vector2i = MapGen.DIRECTIONS[posmod(2 - k, 4)]
			var west: Vector2i = MapGen.DIRECTIONS[posmod(3 - k, 4)]
			if not area.has(c + south):
				tile = ["camp_ground_edge", k]
				if not area.has(c + west):
					tile = ["camp_ground_corner", k]
					break
			elif tile[0] == "camp_ground_inner" and area.has(c + west) and not area.has(c + south + west):
				tile = ["camp_ground_inner_corner", k]
		result[c] = tile
	return result


## Old single-route maps decide dressing after terrain setup. Replace the
## ground entry in the same chunk instead of stacking coplanar slabs.
func dress_legacy_camp(gate: Vector2i, pieces: Array) -> void:
	var patch := camp_tiles(gate, pieces)
	# Every view of this world shares the same visibility object. Keep
	# late placements there for staged rebuilds, outside the map and saves.
	var dressing: Dictionary = _vis.get_meta("legacy_camp_ground", {})
	for c: Vector2i in patch:
		for row: Array in _cells.get(c, []):
			if str(row[0]).get_file() not in ["grass.glb", "grass_b.glb"]: continue
			dressing[c] = patch[c]
			row[0] = _tile_rel(patch[c][0])
			row[1] = Transform3D(Basis(Vector3.UP, patch[c][1] * PI * 0.5), WB.cell_to_world(c))
			_geometry_dirty = true
			_queue_rebuild(c)
			for d in MapGen.DIRECTIONS: _queue_rebuild(c + d)
	_vis.set_meta("legacy_camp_ground", dressing)


## View-only. Never consume the map RNG or rotate directional road/stair tiles.
func _add_tile(t: Dictionary, salt: int) -> void:
	var id := str(t.id)
	var turn := int(t.rot)
	if id in ["grass", "grass_b"] or id.begins_with("plateau_grass"):
		var h := hash([salt, t.cell, 731])
		turn = h & 3
		if id in ["grass", "grass_b", "plateau_grass_l1", "plateau_grass_l1_b"]:
			id = id.trim_suffix("_b") + ("_b" if h & 4 else "")
	if _camp_tiles.has(t.cell) and (id in ["grass", "grass_b"] or id.trim_suffix("_b") == "path_end"):
		var tile: Array = _camp_tiles[t.cell]
		id = tile[0]
		turn = tile[1]
	var pos := WB.cell_to_world(t.cell) + Vector3.UP * _tile_y(t)
	_add(t.cell, _tile_rel(id, int(t.get("level", 0))), Transform3D(Basis(Vector3.UP, turn * PI * 0.5), pos), false)


func setup(m: Dictionary, vis: RefCounted) -> void:
	_vis = vis
	var v3: Variant = m.get("v3")
	biome_id = RunV3.normalize_biome(str(v3.biome)) if (v3 is Dictionary and v3.has("biome")) else RunV3.default_biome()
	_biome_def = RunV3.biome_def(biome_id)
	_biome_tree_ids.clear()
	var bdecor: Dictionary = _biome_def.get("decor", {})
	for key in ["trees_small", "trees_medium", "trees_big"]:
		for tid in bdecor.get(key, []):
			_biome_tree_ids[str(tid)] = true
	if GROUND_MAT == null:
		GROUND_MAT = ShaderMaterial.new()
		GROUND_MAT.shader = load("res://shaders/ground_tiles.gdshader")
	_apply_biome_shader(GROUND_MAT, _biome_def)
	GROUND_MAT.set_shader_parameter("flow_map", ImageTexture.create_from_image(_flow_image(m)))
	var piers := PackedVector4Array()
	for b in m.get("bridges", [m.get("bridge")]):
		if b is Vector2i and piers.size() < 8: piers.append(Vector4(b.x * 2.0, -b.y * 2.0, 0.0, 0.0))
	piers.resize(8)
	GROUND_MAT.set_shader_parameter("bridges", piers)
	var wm := int(_biome_def.get("shader", {}).get("water_mode", 0))
	GROUND_MAT.set_shader_parameter("bridge_count", 0 if wm == 2 else mini(8, m.get("bridges", [m.get("bridge")]).filter(func(b): return b is Vector2i).size()))
	_gate_rows.clear()
	_gate_roads = m.get("road_net", {}).get("masks", {})
	_camp_tiles.clear()
	if not m.has("road_net"):
		_camp_tiles.merge(_vis.get_meta("legacy_camp_ground", {}))
	for camp: Dictionary in m.get("road_net", {}).get("camps", []):
		_camp_tiles.merge(camp_tiles(camp.cell, camp.cells))
	_cells.clear()
	_draw_cache.clear()
	_test_uploads.clear()
	_pending_rebuild.clear()
	_later.clear()
	_removed_small.clear()
	_removed_large.clear()
	_tile_geometry.clear()
	_face_masks.clear()
	_draw_masks.clear()
	_mask_revision = -1
	_geometry_dirty = true
	# Retire old map chunks synchronously from the tree before names/groups are reused.
	for node in _chunk_nodes.values():
		remove_child(node)
		node.free()
	_chunk_nodes.clear()
	_chunk_batches.clear()
	_chunk_decals.clear()
	draw_calls = 0
	instances = 0
	_cull_dirty = true
	_cull_cam_pos = Vector3(INF, INF, INF)
	_cull_cam_size = -1.0
	ready_for_play = false
	max_setup_slice_ms = 0.0
	setup_slice_max_ms.clear()
	max_face_slice_ms = 0.0
	face_prepare_ms = 0.0
	if bool(m.get("_staged_terrain", false)):
		_populate_staged.call_deferred(m)
		return
	var tree_cells := _collect_tree_cells(m)
	var path_cells := _collect_path_cells(m)
	var castle = m.get("castle", null)
	var salt := hash(castle) if castle is Vector2i else 0
	_castle_cell = castle
	for t in m.tiles + m.get("apron_tiles", []):
		_add_tile(t, salt)
	for p in m.props + m.get("apron_props", []):
		_add_prop(p, tree_cells, path_cells, salt)
	_detail(m, tree_cells)
	_vis.take_dirty_chunks("terrain")      # register
	if _geometry_dirty: _prepare_faces()
	if not test_legacy_rebuild:
		for k in _vis.chunks(): _draw_cache.prepare(self, k)
	for k in _vis.chunks():
		_rebuild(k)
	ready_for_play = true


## Map transitions populate batches over frames; normal boot/restore keeps the synchronous API.
func _populate_staged(m: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var count: int = 0
	var tree_cells := _collect_tree_cells(m)
	var path_cells := _collect_path_cells(m)
	var castle = m.get("castle", null)
	var salt := hash(castle) if castle is Vector2i else 0
	_castle_cell = castle
	for t in m.tiles + m.get("apron_tiles", []):
		_add_tile(t, salt)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_setup_slice(started, "tiles")
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	for p in m.props + m.get("apron_props", []):
		_add_prop(p, tree_cells, path_cells, salt)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_setup_slice(started, "props")
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	_detail(m, tree_cells)
	_record_setup_slice(started, "populate_tail")
	await get_tree().process_frame
	# Prepare BEFORE the first chunk, sharing the transition's frame budget.
	await _prepare_faces_staged()
	if not test_legacy_rebuild:
		started = Time.get_ticks_usec()
		for k in _vis.chunks():
			var prepared: RefCounted = _draw_cache.begin(self, k)
			for row in CHUNK:
				_draw_cache.prepare_row(self, k, prepared, row)
				if Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
					_record_setup_slice(started, "draw_cache")
					await get_tree().process_frame
					started = Time.get_ticks_usec()
			_draw_cache.finish(k, prepared)
		_record_setup_slice(started, "draw_cache")
		await get_tree().process_frame
	started = Time.get_ticks_usec()
	_vis.take_dirty_chunks("terrain")
	for k in _vis.chunks():
		_rebuild(k)
		_record_setup_slice(started, "chunks")
		await get_tree().process_frame
		started = Time.get_ticks_usec()
	ready_for_play = true


## View-only ground detail (user 2026-11-08: "map çok boş, yollar çok düz"): grass tufts, tiny flowers and
## clover on open grass, tufts and pebbles along path edges, reeds on river banks. Deterministic per cell,
## never in map data/saves; registered as small decor so building a tower clears its cell like any clump.
const DETAIL_GRASS := [["deco_grass_tiny", 0.8, 1.25, 10], ["deco_flower_tiny_yellow", 1.0, 1.4, 3], ["deco_flower_tiny_white", 1.0, 1.4, 3],
	["deco_flower_clover_white", 0.38, 0.5, 1], ["deco_flower_clover_red", 0.38, 0.5, 1], ["deco_flower_clover_blue", 0.38, 0.5, 1]]
const N4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## View-only ground detail (no map data, no save). v2 composition (TODO BE, user 2026-11-09): small things gather in
## patches of one shared field (MapGen.patch_value) and the lawn between them stays open on purpose (G06/G12); a patch
## is one kind of flower among tufts; stones, bushes and logs come in their own sparser groups; reeds and bank stones
## only at some stretches of the river (G03); the road verge gets sparse grass and the odd pebble, never covering the
## dirt (G07); each discovery structure gets two or three objects of its own around it (G09).
const POI_DRESSING := {
	"altar": ["deco_stone_pair", "deco_stone_cube", "deco_flower_clover_white"],
	"runestone": ["deco_stone_pair", "deco_flower_clover_blue", "deco_stone_cube"],
	"cave": ["deco_rock_block_c", "deco_bush_single", "deco_stone_pair"],
	"caravan": ["deco_crate", "deco_log_short", "deco_crate"],
	"tribe": ["deco_log_short", "deco_crate", "deco_bush_single"],
}
const FLORA := ["deco_flower_tiny_yellow", "deco_flower_tiny_white", "deco_flower_clover_white",
	"deco_flower_clover_red", "deco_flower_clover_blue", "deco_flower_tiny_yellow"]

func _detail(m: Dictionary, tree_cells: Dictionary = {}) -> void:
	if OS.get_environment("RC_NO_DETAIL") != "": return     # perf probes: measure the bare terrain
	var kind := {}
	var level := {}
	for t in m.tiles + m.get("apron_tiles", []):
		var id := str(t.id)
		kind[t.cell] = "grass" if id.begins_with("grass") or id.begins_with("plateau_grass") else ("path" if id.begins_with("path") else ("river" if id.begins_with("river") else "other"))
		level[t.cell] = int(t.get("level", 0))
	var keep_out := {}
	var castle = m.get("castle", null)
	var salt := hash(castle) if castle is Vector2i else 0
	var anchors: Array = [castle] if castle is Vector2i else []
	for poi in m.get("pois", []): anchors.append(poi.cell)
	for a: Vector2i in anchors:
		for dy in range(-2, 3):
			for dx in range(-2, 3): keep_out[a + Vector2i(dx, dy)] = true
	for road: Dictionary in m.get("road_net", {}).get("roads", []):
		keep_out.merge(MapGen._cell_set(road.get("approach", [])))
	var decor: Dictionary = _biome_def.get("decor", {})
	var flora_list: Array = decor.get("flora", FLORA) if biome_id != "meadow" else FLORA
	var tuft_id: String = str(decor.get("tuft", "deco_grass_tiny")) if biome_id != "meadow" else "deco_grass_tiny"
	var reeds_id: String = str(decor.get("reeds", "deco_reeds")) if biome_id != "meadow" else "deco_reeds"
	var bank_stone_id: String = str(decor.get("bank_stone", "deco_stone_cube")) if biome_id != "meadow" else "deco_stone_cube"
	var forest_accents: Array = decor.get("forest_accents", ["deco_log_short", "deco_bush_single", "deco_stone_pair"]) if biome_id != "meadow" else ["deco_log_short", "deco_bush_single", "deco_stone_pair"]
	var scale_of := {}
	for d: Array in DETAIL_GRASS: scale_of[d[0]] = [float(d[1]), float(d[2])]
	for c: Vector2i in kind:
		if keep_out.has(c) or kind[c] in ["other", "river"]: continue
		var crowded := false
		for e in _cells.get(c, []):
			if (e[0] as String).begins_with("props/") and not e[2]: crowded = true   # a tree / rock already fills it
		if crowded: continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([c.x, c.y, 5113])
		var pv := MapGen.patch_value(salt, c)
		var av := MapGen.patch_value(salt + 1, c, 7.0)
		var near_forest := _tree_neighbors(c, tree_cells) > 0
		var near_path := false
		for nb: Vector2i in N4:
			if kind.get(c + nb, "") == "path":
				near_path = true
				break
		var items: Array = []
		var spot := func(lo: float, hi: float) -> Vector2: return Vector2(rng.randf_range(lo, hi), rng.randf_range(lo, hi))
		if kind[c] == "grass":
			# 2026-11-26 visual simplicity pass: >75% of open lawn stays calm, clean meadow so towers & roads pop.
			# Small foliage gathers ONLY in compact intentional wildflower/tuft patches (pv >= 0.72) or hugging forest edges.
			var n := 0
			if pv >= 0.74:
				n = 2 + mini(2, int((pv - 0.74) * 10.0))
			elif near_forest and pv >= 0.56:
				n = rng.randi_range(1, 2)
			var flower: String = str(flora_list[posmod(hash([salt, floori(c.x / 7.0), floori(c.y / 7.0)]), flora_list.size())])
			var heart: Vector2 = spot.call(15.0, 35.0)
			for i in n:
				var id := flower if (not near_path and pv >= 0.79 and rng.randf() < 0.28) else tuft_id
				var at: Vector2 = (heart + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9))).clamp(Vector2(6, 6), Vector2(44, 44))
				var sr: Array = scale_of.get(id, [0.8, 1.15])
				items.append([id, at, rng.randf_range(float(sr[0]), float(sr[1]))])
			# Natural composition: logs & bushes hug forest borders (never random debris dropped in mid-lawn);
			# stones appear only near hills/forests, never confetti across open tower land.
			if near_forest and av > 0.76 and not near_path and rng.randf() < 0.65:
				var accent: String = str(forest_accents[0]) if rng.randf() < 0.16 else (str(forest_accents[mini(1, forest_accents.size() - 1)]) if rng.randf() < 0.65 else str(forest_accents[forest_accents.size() - 1]))
				items.append([accent, spot.call(14.0, 36.0), rng.randf_range(0.82, 1.0)])
			# plateau rim (10 Dec 2026): a grass lip along every edge that drops to lower land, so a plateau reads as
			# raised ground and not as a lawn behind two grey walls; an odd bank stone gives the crest some weight
			if int(level[c]) >= 1:
				for nb: Vector2i in N4:
					if int(level.get(c + nb, level[c])) >= int(level[c]): continue
					for k in rng.randi_range(1, 2):
						items.append([tuft_id, _edge_point(nb, rng, 4.0), rng.randf_range(0.8, 1.1)])
					if av > 0.7 and rng.randf() < 0.3:
						items.append([bank_stone_id, _edge_point(nb, rng, 6.0), rng.randf_range(0.75, 0.95)])
			for nb: Vector2i in N4:
				if kind.get(c + nb, "") != "river": continue
				if pv > 0.56 and rng.randf() < 0.58:
					items.append([reeds_id, _edge_point(nb, rng, 6.0), rng.randf_range(0.7, 1.05)])
				elif av > 0.82 and rng.randf() < 0.25:
					items.append([bank_stone_id, _edge_point(nb, rng, 8.0), rng.randf_range(0.8, 1.0)])
		else:
			# path: subtle grass blades tucked cleanly along the verges; dirt center stays 100% readable
			for nb: Vector2i in N4:
				if kind.get(c + nb, "") == "grass" and rng.randf() < (0.35 if pv > 0.55 else 0.08):
					items.append([tuft_id, _edge_point(nb, rng, 3.0), rng.randf_range(0.65, 0.92)])
		for it: Array in items:
			var p := {"cell": c, "anchor": Vector2i.ZERO, "foot": Vector2i.ONE, "center": it[1], "yaw": rng.randi_range(0, 3) * PI * 0.5, "scale": it[2], "level": level[c]}
			_add(c, _prop_rel(str(it[0])), WB.prop_xform(p), true)
	_poi_dressing(m, kind, level, salt)


## G09: two or three objects of the structure's own kind on free grass cells touching it, near the shared edge.
func _poi_dressing(m: Dictionary, kind: Dictionary, level: Dictionary, salt: int) -> void:
	for poi in m.get("pois", []):
		var ids: Array = POI_DRESSING.get(str(poi.kind), [])
		if ids.is_empty(): continue
		var cells: Array = poi.get("cells", [poi.cell])
		var own := {}
		for c in cells: own[c] = true
		var ring: Array = []
		for c: Vector2i in cells:
			for nb: Vector2i in N4:
				var o: Vector2i = c + nb
				if own.has(o) or kind.get(o, "") != "grass" or ring.any(func(r): return r[0] == o): continue
				var busy := false
				for e in _cells.get(o, []):
					if (e[0] as String).begins_with("props/") and not e[2]: busy = true
				if not busy: ring.append([o, -nb])
		ring.sort_custom(func(a, b): return a[0] < b[0])
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([salt, str(poi.id), 9001])
		for i in mini(ids.size(), maxi(2, ring.size() / 3)):
			if ring.is_empty(): break
			var r: Array = ring.pop_at(rng.randi_range(0, ring.size() - 1))
			var p := {"cell": r[0], "anchor": Vector2i.ZERO, "foot": Vector2i.ONE, "center": _edge_point(r[1], rng, 12.0),
				"yaw": rng.randi_range(0, 3) * PI * 0.5, "scale": rng.randf_range(0.6, 0.85), "level": level.get(r[0], 0)}
			_add(r[0], "props/%s.glb" % ids[i], WB.prop_xform(p), true)


## A tile-local point (voxels, 0..50) a few voxels inside the edge that faces neighbour `n`.
func _edge_point(n: Vector2i, rng: RandomNumberGenerator, inset: float) -> Vector2:
	var along := rng.randf_range(8, 42)
	# tile-local +x faces cell.x + 1 and tile-local +y faces cell.y + 1 (see WB.prop_position)
	if n.x != 0: return Vector2(50.0 - inset if n.x > 0 else inset, along)
	return Vector2(along, 50.0 - inset if n.y > 0 else inset)


func _collect_tree_cells(m: Dictionary) -> Dictionary:
	var out := {}
	for p in m.props + m.get("apron_props", []):
		var pid := str(p.id)
		if pid.begins_with("deco_tree_") or _biome_tree_ids.has(pid):
			out[p.cell] = true
	return out


static func _collect_path_cells(m: Dictionary) -> Dictionary:
	var out := {}
	for c in m.get("path", []):
		out[c] = true
	return out


static func _near_set(c: Vector2i, cells: Dictionary) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dy != 0) and cells.has(c + Vector2i(dx, dy)):
				return true
	return false


static func _tree_neighbors(c: Vector2i, tree_cells: Dictionary) -> int:
	var n := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if (dx != 0 or dy != 0) and tree_cells.has(c + Vector2i(dx, dy)):
				n += 1
	return n


## User 2026-11-26: "the trees could be denser; decorations need not sit on the grid; natural look fitting new models."
## View only (map data and saves unchanged): forest interiors get richer overlapping companion trees and organic
## off-grid jitter; forest edges get stepping-down understory bushes; lone trees get a rooted bush vignette.
const COMPANION_TREES := ["deco_tree_box_small", "deco_tree_cubes_b", "deco_tree_box_side"]
const UNDERSTORY_BUSHES := ["deco_bush_single", "deco_bush_block_a", "deco_bush_block_c"]

## The castle model (with its outer modules, scaled up) covers more than its own cells: no decor is drawn in the
## ring it stands on (view only; map data unchanged), so trees never grow through its walls (2026-11-26).
const CASTLE_CLEAR := 3
var _castle_cell = null

# Keep map IDs and fog ownership at the interaction cell. Duet's arch
# straddles the adjacent road, unlike the old offset pivot of a single arm.
const GATE_OPEN := "props/v3_gate_open.glb"
const GATE_CLOSED := "props/v3_gate_closed.glb"
var _gate_rows := {}
var _gate_roads: Dictionary = {}


func sync_gates(game) -> void:
	if _gate_rows.is_empty():
		return
	var closed: bool = game.wave_state in ["spawning", "fighting"] and not preload("res://scripts/v3_terrain.gd").gate_cells.is_empty()
	if game.wave_state == "build":
		closed = int(game.campaign.run.get("v3", {}).get("gate_wave", -1)) == game.wave + 1
	set_gates_closed(closed)


func set_gates_closed(closed: bool) -> void:
	var desired := GATE_CLOSED if closed else GATE_OPEN
	for cell: Vector2i in _gate_rows:
		var row: Array = _gate_rows[cell]
		if row[0] == desired:
			continue
		row[0] = desired
		_draw_cache.invalidate(Vector2i(floori(cell.x / float(CHUNK)), floori(cell.y / float(CHUNK))))
		_queue_rebuild(cell)


func _add_prop(p: Dictionary, tree_cells: Dictionary = {}, path_cells: Dictionary = {}, salt: int = 0) -> void:
	if _castle_cell is Vector2i:
		var dc: Vector2i = (p.cell as Vector2i) - (_castle_cell as Vector2i)
		if maxi(absi(dc.x), absi(dc.y)) <= CASTLE_CLEAR:
			return
	var id := str(p.id)
	var rel := "props/biomes/volcanic/%s.glb" % id if p.get("ash_ground", false) else _prop_rel(id)
	var xf := WB.prop_xform(p)
	if rel == GATE_CLOSED or rel == GATE_OPEN:
		var adjacent := Vector2i(roundi(xf.basis.x.x), -roundi(xf.basis.x.z))
		var anchor: Vector2i = p.cell + adjacent
		var roads := path_cells if _gate_roads.is_empty() else _gate_roads
		if not roads.has(anchor):
			anchor = p.cell
		xf.origin = WB.cell_to_world(anchor)
		xf.origin.y -= 0.04 if roads.has(anchor) else 0.0
		_add(p.cell, GATE_OPEN, xf, false)
		_gate_rows[p.cell] = _cells[p.cell].back()
		return
	if id == "v3_current_stone":
		xf.origin.y -= 0.08
	var decor: Dictionary = _biome_def.get("decor", {})
	var reeds_id: String = str(decor.get("reeds", "deco_reeds")) if biome_id != "meadow" else "deco_reeds"
	var is_tree_prop := id.begins_with("deco_tree_") or _biome_tree_ids.has(id)
	if not is_tree_prop:
		# View-only lawn simplicity pass (map data & saves unchanged): keep the prime road build corridor and open
		# lawn calm and free of stray small specks; retain organic clumps in meadow patches (pv >= 0.68) and forest edges.
		if not p.large and id != reeds_id and not p.get("ash_ground", false):
			if _near_set(p.cell, path_cells):
				return
			var deg_f := _tree_neighbors(p.cell, tree_cells)
			var pv := MapGen.patch_value(salt, p.cell)
			if deg_f == 0 and pv < 0.68:
				return
			if id.begins_with("deco_stone_") and deg_f == 0:
				return
		_add(p.cell, rel, xf, not p.large)
		return
	var h := absi(hash(p.cell) ^ 0x5bd1e995)
	var deg := _tree_neighbors(p.cell, tree_cells)
	var span := 15 if deg >= 2 else 11
	var off := Vector3(float(h % (2 * span + 1) - span) * 0.04, 0.0, float((h / 31) % (2 * span + 1) - span) * 0.04)
	var sc := (0.92 + float((h / 841) % 7) * 0.045) if deg >= 2 else (0.86 + float((h / 841) % 6) * 0.045)
	_add(p.cell, rel, Transform3D(xf.basis.scaled(Vector3.ONE * sc), xf.origin + off), not p.large)
	var tint := ("_cool" if id.ends_with("_cool") else ("_warm" if id.ends_with("_warm") else "")) if biome_id == "meadow" else ""
	var comp_list: Array = decor.get("companion_trees", COMPANION_TREES) if biome_id != "meadow" else COMPANION_TREES
	var bush_list: Array = decor.get("understory_bushes", UNDERSTORY_BUSHES) if biome_id != "meadow" else UNDERSTORY_BUSHES
	var sx := -signf(off.x if off.x != 0.0 else 1.0)
	var sz := -signf(off.z if off.z != 0.0 else 1.0)
	if deg >= 2 and (h / 6727) % 3 != 0 and not comp_list.is_empty():
		# Dense woodland: 67% of interior forest cells receive a companion tree in varied silhouettes
		var comp_id: String = str(comp_list[(h / 113) % comp_list.size()]) + tint
		var comp_sc := 0.72 + float((h / 37) % 5) * 0.05
		var off2 := Vector3(sx * (0.44 + float((h / 19) % 4) * 0.04), 0.0, sz * (0.44 + float((h / 23) % 4) * 0.04))
		var b2 := Basis(Vector3.UP, float((h / 7) % 4) * PI * 0.5).scaled(Vector3.ONE * comp_sc)
		_add(p.cell, _prop_rel(comp_id), Transform3D(b2, WB.cell_to_world(p.cell) + Vector3(0.0, xf.origin.y, 0.0) + off2), not p.large)
	elif deg == 1 and (h / 6727) % 2 == 0 and not comp_list.is_empty():
		# Forest fringe: add a smaller sapling on half the edge trees
		var off2 := Vector3(sx * 0.48, 0.0, sz * 0.44)
		var b2 := Basis(Vector3.UP, float((h / 7) % 4) * PI * 0.5).scaled(Vector3.ONE * 0.80)
		var sap_id: String = str(comp_list[0]) + tint if biome_id != "meadow" else ("deco_tree_box_small" + tint)
		_add(p.cell, _prop_rel(sap_id), Transform3D(b2, WB.cell_to_world(p.cell) + Vector3(0.0, xf.origin.y, 0.0) + off2), not p.large)
	# Forest-edge understory bush or lone-tree root-foot vignette (smooths scale ladder: lawn -> bush -> sapling -> tree)
	if not bush_list.is_empty() and ((deg >= 1 and deg <= 4 and (h / 1777) % 5 < 2) or (deg == 0 and (h / 1777) % 2 == 0)):
		var bush_id: String = str(bush_list[(h / 53) % bush_list.size()])
		var boff := Vector3(sx * 0.36, 0.0, -sz * 0.32)
		var bb := Basis(Vector3.UP, float((h / 11) % 4) * PI * 0.5).scaled(Vector3.ONE * (0.85 if deg > 0 else 0.72))
		_add(p.cell, _prop_rel(bush_id), Transform3D(bb, WB.cell_to_world(p.cell) + Vector3(0.0, xf.origin.y, 0.0) + boff), true)


func _add(c: Vector2i, rel: String, xf: Transform3D, small: bool) -> void:
	var tint := 0.0
	if not rel.begins_with("tiles/"):
		var canon := _canonical_prop(rel)
		rel = canon[0]
		tint = float(canon[1])
		xf = VoxelSnap.xform(_footprint(rel), xf)   # quarter turns, voxel lattice
	if not _cells.has(c):
		_cells[c] = []
	_cells[c].append([rel, xf, small, tint])
	_draw_cache.invalidate(Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK))))
	if rel.begins_with("tiles/"): _geometry_dirty = true


## Hide terrain chunks strictly outside the orthographic camera frustum + generous sun-shadow margin.
## Keeps batch.visible and cast_shadow untouched (preserves all decor/caster invariants) while dropping
## off-frustum directional shadow cascade draws/triangles across the mostly static world.
func update_culling(cam: Camera3D) -> void:
	if _chunk_nodes.is_empty() or _vis == null:
		return
	if cam == null or not cam.is_inside_tree() or cam.get_viewport() == null:
		if _cull_dirty:
			for n: Node3D in _chunk_nodes.values(): n.visible = true
			_cull_dirty = false
		return
	var vp_sz := cam.get_viewport().get_visible_rect().size
	if vp_sz.x < 16.0 or vp_sz.y < 16.0:
		if _cull_dirty:
			for n: Node3D in _chunk_nodes.values(): n.visible = true
			_cull_dirty = false
		return
	var pos := cam.global_position
	var bas := cam.global_basis
	var sz := cam.size
	if not _cull_dirty and pos.distance_squared_to(_cull_cam_pos) < 0.0625 and absf(sz - _cull_cam_size) < 0.08 \
			and bas.z.dot(_cull_cam_basis.z) > 0.9999 and bas.x.dot(_cull_cam_basis.x) > 0.9999:
		return
	_cull_cam_pos = pos
	_cull_cam_basis = bas
	_cull_cam_size = sz
	_cull_dirty = false
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	var corners := [Vector2(0.0, 0.0), Vector2(vp_sz.x, 0.0), Vector2(0.0, vp_sz.y), Vector2(vp_sz.x, vp_sz.y)]
	for pt: Vector2 in corners:
		var ro := cam.project_ray_origin(pt)
		var rd := cam.project_ray_normal(pt)
		if absf(rd.y) < 1e-4:
			for n: Node3D in _chunk_nodes.values(): n.visible = true
			return
		for plane_y: float in [0.0, 6.0]:
			var t: float = (plane_y - ro.y) / rd.y
			var hit: Vector3 = ro + rd * t
			min_x = minf(min_x, hit.x); max_x = maxf(max_x, hit.x)
			min_z = minf(min_z, hit.z); max_z = maxf(max_z, hit.z)
	min_x -= SHADOW_CULL_MARGIN
	max_x += SHADOW_CULL_MARGIN
	min_z -= SHADOW_CULL_MARGIN
	max_z += SHADOW_CULL_MARGIN
	for k: Vector2i in _chunk_nodes:
		var r: Rect2i = _vis.chunk_rect(k)
		var cx0 := float(r.position.x) * 2.0 - 1.0
		var cx1 := float(r.end.x - 1) * 2.0 + 1.0
		var cz0 := -float(r.end.y - 1) * 2.0 - 1.0
		var cz1 := -float(r.position.y) * 2.0 + 1.0
		var node: Node3D = _chunk_nodes[k]
		var vis_now := (cx1 >= min_x and cx0 <= max_x and cz1 >= min_z and cz0 <= max_z)
		if node.visible != vis_now:
			node.visible = vis_now


var _later: Dictionary = {}           # neighbour chunks waiting for their (border-only) rebuild
const LATER_BUDGET_US := 2500

func process_terrain() -> void:
	if not ready_for_play: return
	# 4 Dec playtest telemetry: one reveal rebuilt the dirty chunk AND its 8 neighbours in one frame (11–13 ms).
	# The dirty chunks still rebuild at once (the revealed ground shows the same frame); the neighbours — only their
	# fog-border rows change — go through a small per-frame time budget.
	if _vis.has_dirty_chunks("terrain"):
		var now_set := {}
		for k in _vis.take_dirty_chunks("terrain"):
			now_set[k] = true
			for dy in range(-1, 2):            # the fog border (tiles drawn under it) can cross chunk edges
				for dx in range(-1, 2):
					var n: Vector2i = k + Vector2i(dx, dy)
					if n != k and not _later.has(n):
						_later[n] = true
		for k in now_set:
			_later.erase(k)
			if _vis.chunk_rect(k).has_area():
				_rebuild(k)
	if _later.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	for k in _later.keys():
		_later.erase(k)
		if _vis.chunk_rect(k).has_area():
			_rebuild(k)
		if Time.get_ticks_usec() - t0 > LATER_BUDGET_US:
			break


## Camera compatibility hook. Decor visibility belongs only to fog and cell occupation.
func set_zoom(_ortho_size: float) -> void:
	pass


## VN3 (user 2026-11-19: structures must never touch decoration): remove every decor model (large too, never the
## ground tile) on cell `c`. Used for the cells around a structure / camp piece / merchant stall.
func clear_decor(c: Vector2i) -> void:
	if _removed_large.has(c) and _removed_small.has(c):
		return
	_removed_large[c] = true
	_removed_small[c] = true
	_queue_rebuild(c)


func remove_small(c: Vector2i) -> void:
	if _removed_small.has(c):
		return
	_removed_small[c] = true
	_queue_rebuild(c)


## Decor removals come in bursts (a camp clears a 3×3 ring around each of its ~14 pieces, a structure one around
## every footprint cell): each touched chunk is rebuilt ONCE at the end of the frame instead of once per cell
## (audit 2026-11-26: hundreds of identical 256-cell rebuilds on map entry). Same frame on screen.
func _queue_rebuild(c: Vector2i) -> void:
	if not ready_for_play:
		return
	rebuild_requests += 1
	if _pending_rebuild.is_empty():
		flush_rebuilds.call_deferred()
	_pending_rebuild[Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK)))] = true


## Rebuild the chunks queued by clear_decor / remove_small now (also runs by itself at the end of the frame).
func flush_rebuilds() -> void:
	if _pending_rebuild.is_empty():
		return
	var todo := _pending_rebuild
	_pending_rebuild = {}
	for k in todo:
		_rebuild(k)


func _meshes(rel: String) -> Array:
	if _mesh_cache.has(rel):
		return _mesh_cache[rel]
	var out := []
	# Only legacy unbound "_b" aliases share their base mesh. Keep the authored Duet variants.
	var src := rel
	if rel.begins_with("tiles/") and rel.ends_with("_b.glb") and GLB.Duet.binding(rel).is_empty():
		src = rel.trim_suffix("_b.glb") + ".glb"
	# The authored 50-voxel elbows already include the fillet and verge.
	var proto := GLB.instance(src)
	for mi in proto.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != proto:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var mesh := (mi as MeshInstance3D).mesh
		var key := "%d|%d|" % [mesh.get_instance_id(), int(rel.begins_with("tiles/"))]
		out.append([mesh, xf, key + "0", key + "1"])
	proto.free()
	_mesh_cache[rel] = out
	return out


func _rebuild(k: Vector2i) -> void:
	var started: int = Time.get_ticks_usec() if test_measure_rebuilds else 0
	if test_legacy_rebuild:
		_rebuild_legacy(k)
	else:
		rebuild_count += 1
		_pending_rebuild.erase(k)
		if _geometry_dirty: _prepare_faces()
		if _mask_revision != _vis.revision:
			_draw_masks.clear()
			_mask_revision = _vis.revision
		_draw_cache.rebuild(self, k)
	if test_measure_rebuilds: test_rebuild_us.append(Time.get_ticks_usec() - started)


func _rebuild_legacy(k: Vector2i) -> void:
	if test_capture_uploads: _test_uploads[k] = {}
	rebuild_count += 1
	_pending_rebuild.erase(k)
	if _geometry_dirty: _prepare_faces()
	if _mask_revision != _vis.revision:
		_draw_masks.clear()
		_mask_revision = _vis.revision
	var node: Node3D = _chunk_nodes.get(k)
	var batches: Dictionary = _chunk_batches.get(k, {})
	for batch: MultiMeshInstance3D in batches.values():
		if batch.multimesh.instance_count > 0:
			draw_calls -= 1
			instances -= batch.multimesh.instance_count
		batch.visible = false
	var area: Rect2i = _vis.chunk_rect(k)
	var shadows: Array[Transform3D] = []
	var groups := {}                     # "mesh id|tile|small" -> [mesh, Array[Transform3D], is_tile, is_small]
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			if not _cells.has(c):
				continue
			var explored: bool = _vis.is_explored(c)
			if not explored and _vis.explored_neighbours(c) == 0:
				continue                         # deep fog: nothing at all
			for e in _cells[c]:
				if e[2] and _removed_small.has(c):
					continue
				if not e[2] and _removed_large.has(c) and not (e[0] as String).begins_with("tiles/"):
					continue
				var is_tile: bool = (e[0] as String).begins_with("tiles/")
				if not explored and not is_tile:
					continue                     # fog border: ground tile only, never props
				var rel_s: String = e[0]
				# Tiny grass blades & wildflowers sit flush in the lawn without dark contact-shadow rings
				if e[2] and not rel_s.contains("deco_grass_tiny") and not rel_s.contains("deco_flower_"):
					shadows.append(_shadow_xform(e[0], e[1]))
				for mx in _meshes(e[0]):
					# Diagnostic fixtures may inject the original [mesh, transform] pair.
					if mx.size() == 2:
						var prefix := "%d|%d|" % [(mx[0] as Mesh).get_instance_id(), int(is_tile)]
						mx.append(prefix + "0")
						mx.append(prefix + "1")
					var key: String = mx[3] if e[2] else mx[2]
					# warm / cool tree tints get their own batch + material (no per-instance custom data: the GL
					# Compatibility renderer read it as garbage → black / neon trees on Intel iGPUs, 3 Dec)
					var tint_sign := 0
					if not is_tile and rel_s.contains("deco_tree") and e.size() > 3:
						tint_sign = int(signf(float(e[3])))
						key += "|t%d" % tint_sign
					if not groups.has(key):
						groups[key] = [mx[0], [], is_tile, e[2], 31 if is_tile else 0, e[0], [], tint_sign]
					# One shared mask for the existing batch: no extra variants/batches per tile.
					if is_tile: groups[key][4] &= _tile_mask(c)
					groups[key][1].append((e[1] as Transform3D) * (mx[1] as Transform3D))
					groups[key][6].append(float(e[3]) if e.size() > 3 else 0.0)
	if groups.is_empty():
		for batch: MultiMeshInstance3D in batches.values():
			batch.multimesh.instance_count = 0
		_draw_shadows(k, node, shadows)
		return
	if node == null:
		node = Node3D.new()
		node.name = "Terrain_%d_%d" % [k.x, k.y]
		add_child(node)
		_chunk_nodes[k] = node
		_chunk_batches[k] = batches
		_cull_dirty = true
	for key in groups:
		var g: Array = groups[key]
		var mmi: MultiMeshInstance3D = batches.get(key)
		var tint_sign: int = int(g[7]) if g.size() > 7 else 0
		if mmi == null:
			mmi = MultiMeshInstance3D.new()
			mmi.multimesh = MultiMesh.new()
			mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mmi.multimesh.mesh = g[0]
			mmi.set_meta("tile", g[2])
			if g[2]:
				mmi.set_meta("source_mesh", g[0])
				if GROUND_MAT == null:
					GROUND_MAT = ShaderMaterial.new()
					GROUND_MAT.shader = load("res://shaders/ground_tiles.gdshader")
				mmi.material_override = GROUND_MAT
			else:
				mmi.material_override = _prop_material(str(g[5]), tint_sign)
			if g[2] or g[3]:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if g[3]:
				mmi.add_to_group("terrain_small")
			node.add_child(mmi)
			batches[key] = mmi
		var mm := mmi.multimesh
		var draw_mesh: Mesh = _faces.variant(g[0], g[4]) if g[2] else g[0]
		if mm.mesh != draw_mesh: mm.mesh = draw_mesh
		if g[2]: mmi.set_meta("face_mask", g[4])
		var count: int = g[1].size()
		mm.instance_count = count
		var stride := 12
		var buf := PackedFloat32Array()         # one upload (row-major 3×4)
		buf.resize(count * stride)
		var j := 0
		var xfs: Array = g[1]
		for idx in count:
			var xf: Transform3D = xfs[idx]
			var bs := xf.basis
			buf[j] = bs.x.x; buf[j + 1] = bs.y.x; buf[j + 2] = bs.z.x; buf[j + 3] = xf.origin.x
			buf[j + 4] = bs.x.y; buf[j + 5] = bs.y.y; buf[j + 6] = bs.z.y; buf[j + 7] = xf.origin.y
			buf[j + 8] = bs.x.z; buf[j + 9] = bs.y.z; buf[j + 10] = bs.z.z; buf[j + 11] = xf.origin.z
			j += stride
		if test_capture_uploads:
			if not _test_uploads.has(k): _test_uploads[k] = {}
			_test_uploads[k][key] = buf
		mm.buffer = buf
		mmi.visible = true
		draw_calls += 1
		instances += g[1].size()
	for key in batches:
		if not groups.has(key):
			(batches[key] as MultiMeshInstance3D).multimesh.instance_count = 0
	_draw_shadows(k, node, shadows)


## Static props, trees (slow, small bend) and soft plants (grass, flowers, reeds, bushes: more bend) share one shader.
static var TREE_TINT_MATS: Dictionary = {}

static func _prop_material(rel: String, tint_sign := 0) -> ShaderMaterial:
	var kind := "static"
	if rel.contains("deco_tree"): kind = "tree"
	elif (rel.contains("grass") or rel.contains("flower") or rel.contains("reeds") or rel.contains("bush")) \
			and not rel.contains("/glacier/") and not rel.contains("/volcanic/"):
		kind = "plant"
	if PROP_MAT == null:
		for k: String in ["static", "tree", "plant"]:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/ground_tiles.gdshader")
			m.set_shader_parameter("all_faces", true)
			m.set_shader_parameter("saturation", 0.95)
			m.set_shader_parameter("value", 0.98)
			var sway: float = {"static": 0.0, "tree": 0.022, "plant": 0.09}[k]
			m.set_shader_parameter("sway", sway)
			if sway > 0.0:
				m.next_pass = preload("res://scripts/planar_shadow_node.gd").wind_material(sway)
				m.set_meta("wind_shadow", true)
			match k:
				"static": PROP_MAT = m
				"tree": TREE_MAT = m
				"plant": PLANT_MAT = m
	if kind == "tree" and tint_sign != 0:
		if not TREE_TINT_MATS.has(tint_sign):
			var tm: ShaderMaterial = TREE_MAT.duplicate()
			tm.set_shader_parameter("tint", float(tint_sign))
			TREE_TINT_MATS[tint_sign] = tm
		return TREE_TINT_MATS[tint_sign]
	return {"static": PROP_MAT, "tree": TREE_MAT, "plant": PLANT_MAT}[kind]


## Ground footprint of a prop: its meshes' bounds in model space (x/z extent, base height), cached per GLB.
func _footprint(rel: String) -> AABB:
	if _footprints.has(rel): return _footprints[rel]
	var box := AABB()
	var first := true
	for mx in _meshes(rel):
		var b: AABB = (mx[1] as Transform3D) * (mx[0] as Mesh).get_aabb()
		box = b if first else box.merge(b)
		first = false
	_footprints[rel] = box
	return box


func _shadow_xform(rel: String, xf: Transform3D) -> Transform3D:
	var box := _footprint(rel)
	var c := box.get_center()
	# the decal sits a hair above the prop's own base (props stand on the tile surface, not at y = 0)
	var at := xf * Vector3(c.x, box.position.y, c.z)
	var size := Vector2(maxf(box.size.x, 0.08), maxf(box.size.z, 0.08)) * 2.1
	var b := xf.basis * Basis.from_scale(Vector3(size.x, 1.0, size.y))
	return Transform3D(b, at + Vector3(0.0, 0.01, 0.0))


## Contact shadows live in their own batch per chunk and are not counted in draw_calls/instances (geometry stats).
func _draw_shadows(k: Vector2i, node: Node3D, shadows: Array[Transform3D]) -> void:
	var mmi: MultiMeshInstance3D = _chunk_decals.get(k)
	if test_capture_uploads: _test_uploads[k]["shadows"] = PackedFloat32Array()
	if shadows.is_empty():
		if mmi != null: mmi.multimesh.instance_count = 0
		return
	if node == null: return
	mmi = _shadow_batch(k, node)
	if test_capture_uploads:
		var submitted := PackedFloat32Array()
		for xf in shadows:
			submitted.append_array(PackedFloat32Array([
				xf.basis.x.x, xf.basis.y.x, xf.basis.z.x, xf.origin.x,
				xf.basis.x.y, xf.basis.y.y, xf.basis.z.y, xf.origin.y,
				xf.basis.x.z, xf.basis.y.z, xf.basis.z.z, xf.origin.z]))
		_test_uploads[k]["shadows"] = submitted
	mmi.multimesh.instance_count = shadows.size()
	for i in shadows.size():
		mmi.multimesh.set_instance_transform(i, shadows[i])


func _shadow_batch(k: Vector2i, node: Node3D) -> MultiMeshInstance3D:
	var mmi: MultiMeshInstance3D = _chunk_decals.get(k)
	if mmi == null:
		if SHADOW_MAT == null:
			SHADOW_MAT = ShaderMaterial.new()
			SHADOW_MAT.shader = load("res://shaders/contact_shadow.gdshader")
			SHADOW_MESH = PlaneMesh.new()
			SHADOW_MESH.size = Vector2.ONE
		mmi = MultiMeshInstance3D.new()
		mmi.name = "ContactShadows"
		mmi.set_meta("decal", true)
		mmi.set_meta("tile", false)
		mmi.multimesh = MultiMesh.new()
		mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mmi.multimesh.mesh = SHADOW_MESH
		mmi.material_override = SHADOW_MAT
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mmi)
		_chunk_decals[k] = mmi
	return mmi


## Certify touching full-width boundary quads once, from mesh data. AABB overlap alone
## is insufficient (stairs, bridge posts and river banks can have visible holes).
func _begin_faces() -> void:
	_draw_cache.clear()
	_tile_geometry.clear()
	_face_masks.clear()
	_draw_masks.clear()


func _prepare_cell(c: Vector2i) -> void:
	var tiles := []
	for e in _cells[c]:
		if (e[0] as String).begins_with("tiles/"): tiles.append(e)
	if tiles.size() != 1: return
	var parts := _meshes(tiles[0][0])
	if parts.size() != 1: return
	var xf: Transform3D = tiles[0][1] * parts[0][1]
	if not xf.basis.y.is_equal_approx(Vector3.UP): return
	if absf(xf.basis.determinant() - 1.0) > Faces.EPS or not xf.basis.is_equal_approx(xf.basis.orthonormalized()): return
	if Vector2(xf.origin.x, xf.origin.z).distance_to(Vector2(c.x * 2.0, -c.y * 2.0)) > Faces.EPS: return
	var local_xf := Transform3D(xf.basis, Vector3(0.0, xf.origin.y, 0.0))
	_tile_geometry[c] = [parts[0][0], xf, _faces.profile(parts[0][0], local_xf)]


func _prepare_mask(c: Vector2i) -> void:
	var p: Dictionary = _tile_geometry[c][2]
	var mask: int = p.bottom
	for d in 4:
		var wd: int = p.world_sides[d]
		if wd < 0: continue
		var neighbour: Array = _tile_geometry.get(c + Faces.DIRS[wd], [])
		if not neighbour.is_empty(): mask |= _faces.coverage(p, neighbour[2]) & (1 << d)
	_face_masks[c] = mask


func _prepare_faces() -> void:
	var start := Time.get_ticks_usec()
	_warm_catalog()
	_begin_faces()
	for c in _cells: _prepare_cell(c)
	for c in _tile_geometry: _prepare_mask(c)
	_geometry_dirty = false
	face_prepare_ms = (Time.get_ticks_usec() - start) / 1000.0
	max_face_slice_ms = face_prepare_ms


## A later map can introduce a tile/prop absent from the boot seed. Resolve the
## finite shipped catalog during synchronous boot, so a first GLB decode or face
## scan cannot become an indivisible transition slice. No scene instances survive
## here beyond the existing GLB prototypes and shared mesh resources.
func _tile_rel(tile_id: String, level := 0) -> String:
	# The save still names a level-one slab raised by one level. Use the
	# complete high plateau so that its side reaches the lower neighbour.
	if level >= 2 and tile_id.begins_with("plateau_grass"):
		tile_id = "plateau_grass_l2"
	if biome_id == "meadow":
		return "tiles/%s.glb" % tile_id
	var prefix := str(_biome_def.get("tiles_prefix", "tiles/"))
	return "%s%s.glb" % [prefix, tile_id]


func _prop_rel(prop_id: String) -> String:
	if biome_id == "meadow" or prop_id.begins_with("v3_"):
		return "props/%s.glb" % prop_id
	var key := "%s|%s" % [biome_id, prop_id]
	if _prop_rel_cache.has(key):
		return str(_prop_rel_cache[key])
	var prefix := str(_biome_def.get("props_prefix", "props/"))
	var cand := "%s%s.glb" % [prefix, prop_id]
	var out := cand if not GLB.Duet.binding(cand).is_empty() or FileAccess.file_exists("res://assets/" + cand) else ("props/%s.glb" % prop_id)
	_prop_rel_cache[key] = out
	return out


static func _vec3(a: Variant, fallback: Vector3) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


static func _apply_biome_shader(mat: ShaderMaterial, bdef: Dictionary) -> void:
	var sh: Dictionary = bdef.get("shader", {})
	mat.set_shader_parameter("water_mode", int(sh.get("water_mode", 0)))
	mat.set_shader_parameter("water_deep", _vec3(sh.get("water_deep"), Vector3(0.09, 0.34, 0.52)))
	mat.set_shader_parameter("water_light", _vec3(sh.get("water_light"), Vector3(0.24, 0.56, 0.66)))
	mat.set_shader_parameter("water_glint", _vec3(sh.get("water_glint"), Vector3(0.82, 0.94, 0.97)))
	mat.set_shader_parameter("water_roughness", float(sh.get("water_roughness", 0.32)))
	mat.set_shader_parameter("water_emissive", float(sh.get("water_emissive", 0.0)))
	mat.set_shader_parameter("side_tint", _vec3(sh.get("side_tint"), Vector3(1.04, 1.01, 0.96)))
	mat.set_shader_parameter("highland_tint", _vec3(sh.get("highland_tint"), Vector3(1.07, 1.05, 0.94)))
	mat.set_shader_parameter("saturation", float(sh.get("saturation", 0.92)))
	mat.set_shader_parameter("value", float(sh.get("value", 0.98)))
	# biome atmosphere (2026-12-18): lava crust / ice floes, lava light on nearby ground, cloud-shadow colour
	mat.set_shader_parameter("crust_color", _vec3(sh.get("crust_color"), Vector3(0.20, 0.10, 0.09)))
	mat.set_shader_parameter("crust_amount", float(sh.get("crust_amount", 0.0)))
	mat.set_shader_parameter("lava_light", float(sh.get("lava_light", 0.0)))
	mat.set_shader_parameter("lava_light_color", _vec3(sh.get("lava_light_color"), Vector3(1.0, 0.45, 0.12)))
	mat.set_shader_parameter("cloud_tint", _vec3(sh.get("cloud_tint"), Vector3(0.80, 0.84, 0.95)))


func _warm_catalog() -> void:
	if not _catalog_prepared:
		for folder in ["tiles", "props"]:
			for file in DirAccess.get_files_at("res://assets/" + folder):
				if not file.ends_with(".glb"): continue
				var parts := _meshes(folder + "/" + file)
				if folder != "tiles" or parts.size() != 1: continue
				for turn in 4:
					var xf: Transform3D = Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO) * parts[0][1]
					xf.origin.x = 0.0
					xf.origin.z = 0.0
					_faces.profile(parts[0][0], xf)
		_catalog_prepared = true
	if biome_id != "meadow" and not _warmed_biomes.has(biome_id):
		var prefix := str(_biome_def.get("tiles_prefix", ""))
		if prefix != "":
			var dir_path := ("res://assets/" + prefix).trim_suffix("/")
			for file in DirAccess.get_files_at(dir_path):
				if not file.ends_with(".glb"): continue
				var parts := _meshes(prefix + file)
				if parts.size() != 1: continue
				for turn in 4:
					var xf: Transform3D = Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO) * parts[0][1]
					xf.origin.x = 0.0
					xf.origin.z = 0.0
					_faces.profile(parts[0][0], xf)
		_warmed_biomes[biome_id] = true


func _prepare_faces_staged() -> void:
	var started := Time.get_ticks_usec()
	_begin_faces()
	var count := 0
	for c in _cells:
		_prepare_cell(c)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_face_slice(started)
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	for c in _tile_geometry:
		_prepare_mask(c)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_face_slice(started)
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	_geometry_dirty = false
	_record_face_slice(started)
	await get_tree().process_frame


func _record_face_slice(started: int) -> void:
	var ms := (Time.get_ticks_usec() - started) / 1000.0
	face_prepare_ms += ms
	max_face_slice_ms = maxf(max_face_slice_ms, ms)
	_record_setup_slice(started, "faces")


func _record_setup_slice(started: int, phase: String) -> void:
	var ms := (Time.get_ticks_usec() - started) / 1000.0
	max_setup_slice_ms = maxf(max_setup_slice_ms, ms)
	setup_slice_max_ms[phase] = maxf(float(setup_slice_max_ms.get(phase, 0.0)), ms)


func _world_side(xf: Transform3D, local_side: int) -> int:
	var normal: Vector3 = xf.basis * Faces.NORMALS[local_side]
	for d in 4:
		if normal.distance_to(Faces.NORMALS[d]) <= Faces.EPS: return d
	return -1


func _tile_mask(c: Vector2i) -> int:
	if _draw_masks.has(c): return _draw_masks[c]
	var mask: int = _face_masks.get(c, 0)
	if _vis.explored_count != _vis.rect.get_area():
		for d in 4:
			if not mask & (1 << d): continue
			var nc: Vector2i = c + Faces.DIRS[_tile_geometry[c][2].world_sides[d]]
			if not _vis.is_explored(nc) and _vis.explored_neighbours(nc) == 0:
				mask &= ~(1 << d)
	_draw_masks[c] = mask
	return mask
