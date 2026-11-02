extends RefCounted
## Large world at runtime: exploration (visibility.gd), its drawing (fog_view.gd + terrain_view.gd), the scout
## wisp (probe.gd), the active enemy entry and its rift, enemies hidden under fog, and the save blob.
## game.gd owns one instance when the world kind is "large"; the classic 22×14 map has none.
##
## Rules:
## - Exploration is permanent and only the wisp (and the start area) explores. Camera movement never does.
## - Enemies of wave n enter the precomputed route at Rules.entry_index(n): exploring never moves it.
## - Enemies on unexplored cells are simulated normally but not drawn; towers do not target them.
## - When the entry cell itself is explored, enemies rise out of a visible rift (never pop out of nothing).

const Visibility := preload("res://scripts/world/visibility.gd")
const FogView := preload("res://scripts/world/fog_view.gd")
const Probe := preload("res://scripts/world/probe.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const WorldGen := preload("res://scripts/world/world_gen.gd")
const KIND := "large"

var game
var cfg: Dictionary
var size := 64
var apron := 6
var vis
var fog
var probe
var rift: Node3D
var _rift_index := -1
var revealed_total := 0
var content: Dictionary = {}          # content-point id -> state (reserved for merchants / chests / events)


func _init(g, world_size := 0) -> void:
	game = g
	cfg = Rules.config()
	size = world_size if world_size > 0 else int(cfg.size)
	apron = int(cfg.apron)


func generate(seed_value: int) -> Dictionary:
	return WorldGen.generate(seed_value, size, size, apron)


func rect() -> Rect2i:
	return Rect2i(-apron, -apron, size + 2 * apron, size + 2 * apron)


## Before the world is built: exploration state with the castle surroundings open.
func make_visibility(map: Dictionary) -> void:
	vis = Visibility.new()
	vis.setup(rect())
	vis.reveal_disk(Vector2(map.castle), float(cfg.start_reveal_radius))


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
	rift = _make_rift()
	game.add_child(rift)
	update_rift()


# ------------------------------------------------------------------ per frame

func process(real_dt: float, sim_dt: float) -> void:
	var fresh: Array[Vector2i] = probe.step(sim_dt)
	if not fresh.is_empty():
		_on_revealed(fresh)
	fog.process_fog(real_dt)
	game.wb.terrain.process_terrain()
	game.wb.terrain.set_zoom(game.cam.size)
	if rift.visible:
		rift.get_child(rift.get_child_count() - 1).rotation.y += real_dt * 1.2


func _on_revealed(cells: Array[Vector2i]) -> void:
	revealed_total += cells.size()
	fog.reveal(cells)
	game.wb.on_explored(cells, func(c: Vector2i) -> bool: return game.tower_at_cell(c) != null)
	update_rift()


func cell_visible(c: Vector2i) -> bool:
	return vis.is_explored(c)


func send_probe(c: Vector2i) -> void:
	probe.command(c)


# ------------------------------------------------------------------ entries

## Distance along the curve (tiles from the route start) where wave n's enemies enter.
func entry_s(n: int) -> float:
	return float(Rules.entry_index(cfg, game.map.path.size(), n))


func entry_cell(n: int) -> Vector2i:
	return game.map.path[Rules.entry_index(cfg, game.map.path.size(), n)]


## The rift marks the entry of the coming (or current) wave; it is world content, so only shown when explored.
func update_rift() -> void:
	var n: int = maxi(1, game.wave if game.wave_state in ["spawning", "fighting"] else game.wave + 1)
	var idx := Rules.entry_index(cfg, game.map.path.size(), n)
	var c: Vector2i = game.map.path[idx]
	if idx != _rift_index:
		_rift_index = idx
		rift.position = game.cell_world(c)
	rift.visible = vis.is_explored(c)


## Called for every new enemy: rises out of the rift when the entry is explored.
func on_spawn(e) -> void:
	var c: Vector2i = e.cell()
	e.visible = vis.is_explored(c)
	if e.visible:
		e.scale = Vector3(0.2, 0.05, 0.2)
		var tw: Tween = e.create_tween()
		tw.tween_property(e, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		game.vfx.ring(game.cell_world(c), Color("#B07CFF"), 1.6, 0.45)


func update_enemy(e) -> void:
	var v: bool = vis.is_explored(e.cell())
	if e.visible != v:
		e.visible = v


func _make_rift() -> Node3D:
	var n := Node3D.new()
	n.name = "EntryRift"
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#4A4650")
	stone.roughness = 1.0
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.36, 0.5 + (i % 2) * 0.24, 0.36)
		b.mesh = bm
		b.material_override = stone
		b.position = Vector3(cos(a) * 0.62, bm.size.y * 0.5, sin(a) * 0.62)
		n.add_child(b)
	var core := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.7, 0.06, 0.7)
	core.mesh = cm
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#2A1840")
	glow.emission_enabled = true
	glow.emission = Color("#B07CFF")
	glow.emission_energy_multiplier = 2.2
	core.material_override = glow
	core.position.y = 0.04
	n.add_child(core)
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


## Applies the saved exploration (replacing the current one) and the wisp position.
func restore(w: Dictionary) -> void:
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
	game.wb.refresh_buildable(func(c: Vector2i) -> bool: return game.tower_at_cell(c) != null)
	probe.restore(w.get("probe"))
	content = w.get("content", {}).duplicate(true) if w.get("content") is Dictionary else {}
	update_rift()
