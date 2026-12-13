extends RefCounted
## Large world at runtime: exploration (visibility.gd), its drawing (fog_view.gd + terrain_view.gd), the scout
## wisp (probe.gd), the stage-entry compatibility anchor, enemies hidden under fog, and the save blob.
## game.gd owns one instance when the world kind is "large"; the classic 22×14 map has none.
##
## Rules:
## - Exploration is permanent and only the wisp (and the start area) explores. Camera movement never does.
## - Enemies of wave n enter the precomputed route at Rules.entry_index(n): exploring never moves it.
## - Enemies on unexplored cells are simulated normally but not drawn; towers do not target them.
## - When the entry cell itself is explored, enemies depart an enemy camp (enemy_camps.gd).

const Visibility := preload("res://scripts/world/visibility.gd")
const FogView := preload("res://scripts/world/fog_view.gd")
const Probe := preload("res://scripts/world/probe.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const WorldGen := preload("res://scripts/world/world_gen.gd")
const KIND := "large"
const GLB := preload("res://scripts/glb.gd")
const PathHighlight := preload("res://scripts/world/path_highlight.gd")
const BANNER_TRAVEL := 3.04
const BANNER_SECONDS := 0.35
const VOXEL := 0.04

var game
var cfg: Dictionary
var size := 64
var apron := 6
var vis
var fog
var probe
var no_scout := false     # run v3 strip maps: map open from the start, no scout wisp (K15)
var rift: Node3D
var _rift_index := -1
var revealed_total := 0
var gate_banners: Array[Node3D] = []
var gate_tweens: Array = []
var front_glow: MeshInstance3D
var front_material: StandardMaterial3D
var front_paths: Array = []
var shown_fronts: Array = []
var content: Dictionary = {}          # content-point id -> state (reserved for merchants / chests / events)


func _init(g, world_size := 0) -> void:
	game = g
	cfg = Rules.config()
	var compact := bool(g.campaign.run.modifiers.get("compact_world_v1", false)) if g != null and g.get("campaign") != null else false
	var roads := g != null and g.get("campaign") != null and bool(g.campaign.run.modifiers.get("roads_v1", false))
	var default_size := int(cfg.get("compact_size", 52)) if compact else int(cfg.size)
	size = int(cfg.size) if roads else (world_size if world_size > 0 else default_size)
	apron = int(cfg.apron)


func generate(seed_value: int) -> Dictionary:
	return WorldGen.generate(seed_value, size, size, apron, true, game.campaign.run.modifiers, int(game.campaign.run.map_index))


func rect() -> Rect2i:
	return Rect2i(-apron, -apron, size + 2 * apron, size + 2 * apron)


## Before the world is built: exploration state with the castle surroundings open.
func make_visibility(map: Dictionary) -> void:
	size = int(map.size.x)
	vis = Visibility.new()
	vis.setup(rect())
	# Run v3 (K15): no exploring — the whole strip (+1 cell) is open from the start; fog only frames the edges.
	no_scout = map.get("v3", {}).has("strip_rect")
	# Strip generator 3 builds only strip + 2 cells, so the castle disk (which reaches past the strip) would open
	# cells without ground; the strip frame alone is the opening view there.
	if not (no_scout and int(game.campaign.run.modifiers.get("v3_map", {}).get("gen", 1)) >= 3):
		vis.reveal_disk(Vector2(map.castle), Rules.start_reveal_radius(cfg, map.has("road_net"), game.campaign.run.modifiers))
	if no_scout:
		var r: Rect2i = (map.v3.strip_rect as Rect2i).grow(1)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if vis.has_cell(Vector2i(x, y)): vis.explore(Vector2i(x, y))


## After the world is built: fog, wisp and rift nodes.
func attach() -> void:
	fog = FogView.new()
	fog.name = "Fog"
	game.add_child(fog)
	fog.setup(vis, func(c: Vector2i) -> int: return game.wb.level_of(c))
	probe = Probe.new()
	probe.name = "ScoutWisp"
	game.add_child(probe)
	var c: Vector2i = game.map.castle
	probe.setup(game, Vector2(c) + Vector2(0.0, 1.5), cfg.probe)
	probe.visible = not no_scout          # v3: the wisp stays as a save anchor only
	rift = _make_rift()
	game.add_child(rift)
	if game.map.has("road_net"):
		_attach_fronts()
	update_rift()


# ------------------------------------------------------------------ per frame

func process(real_dt: float, sim_dt: float) -> void:
	var fresh: Array[Vector2i] = probe.step(sim_dt)
	if not fresh.is_empty():
		_on_revealed(fresh)
	var PerfS := preload("res://scripts/perf_sections.gd")
	PerfS.begin("w.fog")
	fog.process_fog(real_dt)
	PerfS.end("w.fog")
	PerfS.begin("w.terrain")
	game.wb.terrain.sync_gates(game)
	game.wb.terrain.process_terrain()
	PerfS.end("w.terrain")
	PerfS.begin("w.cull")
	game.wb.terrain.set_zoom(game.cam.size)
	game.wb.terrain.update_culling(game.cam)
	fog.update_culling(game.cam)
	PerfS.end("w.cull")


func _on_revealed(cells: Array[Vector2i], count_roadside := true) -> void:
	revealed_total += cells.size()
	fog.reveal(cells)
	game.wb.on_explored(cells, func(c: Vector2i) -> bool: return game.tower_at_cell(c) != null)
	if count_roadside and game.camps != null and game.camps.roads_v1 and game.artifacts != null:
		for poi in game.map.get("pois", []):
			if poi.cell in cells:
				game.artifacts.note_roadside_discovery(str(poi.id))
	update_rift()
	if game.camps != null:
		game.camps.update_visibility()
	if game.structures != null: game.structures.refresh()
	if game.intros != null: game.intros.discover(cells)


func cell_visible(c: Vector2i) -> bool:
	return vis.is_explored(c)


func send_probe(c: Vector2i) -> void:
	if no_scout: return
	if game.has_method("gate") and not game.gate("scout", {"cell": c}):
		return
	probe.command(c)


# ------------------------------------------------------------------ entries

## Distance along the curve (tiles from the route start) where wave n's enemies enter.
func entry_s(n: int) -> float:
	return 0.0 if game.map.has("road_net") else float(Rules.entry_index(cfg, game.map.path.size(), n))


func entry_cell(n: int) -> Vector2i:
	if game.map.has("road_net"):
		var id: int = game.camps.owner(n) if game.camps != null else 0
		return game.map.road_net.camps[id].cell if id >= 0 else game.map.castle
	return game.map.path[Rules.entry_index(cfg, game.map.path.size(), n)]


## Legacy entry anchor for tools. The visible props and reserve belong to enemy_camps.gd.
func update_rift() -> void:
	if game.map.has("road_net"): _update_fronts()
	var n: int = maxi(1, game.wave if game.wave_state in ["spawning", "fighting"] else game.wave + 1)
	var idx: int
	if game.map.has("road_net"):
		idx = game.camps.owner(n) if game.camps != null else 0
	else:
		idx = Rules.entry_index(cfg, game.map.path.size(), n)
	var c := entry_cell(n)
	if idx != _rift_index:
		_rift_index = idx
		rift.position = game.cell_world(c)
	rift.visible = vis.is_explored(c)


func _attach_fronts() -> void:
	front_glow = MeshInstance3D.new()
	front_glow.mesh = ImmediateMesh.new()
	front_material = PathHighlight.material()
	front_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front_glow.hide()
	front_glow.name = "NextFrontRoads"
	game.add_child(front_glow)
	if game.map.road_net.get("strip_v3", false):
		return
	for road: Dictionary in game.map.road_net.roads:
		var banner := GLB.instance("props/v2/camp4_banner.glb")
		banner.name = "GateBanner%d" % road.id
		var heading: Vector2i = road.principal[1] - road.gate
		var side := Vector2i(-heading.y, heading.x)
		var base: Vector3 = game.cell_world(road.gate) + Vector3(side.x, 0, -side.y) * 1.6
		base = base.snapped(Vector3.ONE * VOXEL)
		banner.position = base - Vector3.UP * BANNER_TRAVEL
		banner.set_meta("raised_y", base.y)
		banner.rotation.y = atan2(float(heading.x), float(-heading.y))
		banner.hide()
		game.add_child(banner)
		gate_banners.append(banner)
		gate_tweens.append(null)


func _update_fronts() -> void:
	var fronts: Array = game.camps.front_roads(game.wave + 1) if game.camps != null and game.camps.roads_v1 and game.wave_state == "build" else []
	for road in gate_banners.size():
		if (road in fronts) != (road in shown_fronts):
			_animate_banner(road, road in fronts)
	shown_fronts = fronts
	var paths := []
	for road: int in fronts:
		var cells := []
		for cell: Vector2i in game.map.road_net.roads[road].principal:
			if not vis.is_explored(cell): break
			cells.append(cell)
		if cells.size() >= 2: paths.append(cells)
	if paths == front_paths: return
	front_paths = paths
	var mesh := front_glow.mesh as ImmediateMesh
	mesh.clear_surfaces()
	for cells: Array in paths:
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, front_material)
		for cell: Vector2i in cells:
			mesh.surface_add_vertex(game.cell_world(cell) + Vector3.UP * 0.15)
		mesh.surface_end()
	front_glow.visible = not paths.is_empty()


func _animate_banner(road: int, raised: bool) -> void:
	var banner := gate_banners[road]
	var previous: Tween = gate_tweens[road]
	if previous != null and previous.is_valid(): previous.kill()
	var y := float(banner.get_meta("raised_y"))
	var target := y if raised else y - BANNER_TRAVEL
	banner.show()
	var tween := banner.create_tween()
	gate_tweens[road] = tween
	tween.tween_method(func(value: float): banner.position.y = snappedf(value, VOXEL),
		banner.position.y, target, BANNER_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not raised: tween.tween_callback(banner.hide)


## Called for every new enemy: a brief arrival animation when its camp is explored.
func on_spawn(e) -> void:
	var c: Vector2i = e.cell()
	e.visible = vis.is_explored(c)
	if e.visible:
		e.scale = Vector3(0.2, 0.05, 0.2)
		var tw: Tween = e.create_tween()
		tw.tween_property(e, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		game.vfx.ring(e.world_pos(), Color("#B07CFF"), 0.20, 0.30)


func update_enemy(e) -> void:
	var v: bool = vis.is_explored(e.cell())
	if e.visible != v:
		e.visible = v
		if v and game.intros != null: game.intros.enemy(e)


func _make_rift() -> Node3D:
	# Kept as an invisible compatibility anchor for entry probes; camp props replace the old rift art.
	var n := Node3D.new()
	n.name = "CampEntryAnchor"
	n.add_child(Node3D.new())
	return n


# ------------------------------------------------------------------ save

func serialize() -> Dictionary:
	# "content": future merchant / chest / event state by content-point id (map.pois ids are stable per seed), so a
	# chest opened or an offer taken stays consumed across save / load. Empty until those systems exist.
	return {"kind": KIND, "size": size, "apron": apron, "explored": vis.serialize(), "probe": probe.serialize(),
		"content": content.duplicate(true)}


## Structural check of a save's world blob for this world (no state is changed).
static func check_blob(w: Variant) -> String:
	if not w is Dictionary:
		return "damaged world data"
	if str(w.get("kind", "")) not in ["classic", KIND]:
		return "unknown world kind"
	if str(w.kind) == KIND:
		var s := int(w.get("size", 0))
		var ap := int(w.get("apron", -1))
		if s < 24 or s > 256 or ap < 0 or ap > 64:
			return "bad world size"
		var probe_vis = Visibility.new()
		probe_vis.setup(Rect2i(-ap, -ap, s + 2 * ap, s + 2 * ap))
		if not probe_vis.deserialize(w.get("explored")):
			return "damaged exploration data"
	return ""


## Decode onto either the live visibility grid or a detached copy during restore preparation.
static func restore_visibility(w: Dictionary, vis) -> void:
	var apron: int = -vis.rect.position.x
	var size: int = vis.rect.size.x - 2 * apron
	var ap := int(w.get("apron", apron))
	if ap == apron:
		vis.deserialize(w.explored)
	else:
		# a save made with another apron width (6 before 2026-11-02): carry its explored cells over by coordinates
		var old_vis = Visibility.new()
		old_vis.setup(Rect2i(-ap, -ap, size + 2 * ap, size + 2 * ap))
		if old_vis.deserialize(w.explored):
			for y in range(old_vis.rect.position.y, old_vis.rect.end.y):
				for x in range(old_vis.rect.position.x, old_vis.rect.end.x):
					if old_vis.is_explored(Vector2i(x, y)):
						vis.explore(Vector2i(x, y))


## Applies the saved exploration (replacing the current one) and the wisp position.
func restore(w: Dictionary) -> void:
	restore_visibility(w, vis)
	game.wb.refresh_buildable(func(c: Vector2i) -> bool: return game.tower_at_cell(c) != null)
	if fog != null: fog.refresh_field()
	probe.restore(w.get("probe"))
	content = w.get("content", {}).duplicate(true) if w.get("content") is Dictionary else {}
	update_rift()
