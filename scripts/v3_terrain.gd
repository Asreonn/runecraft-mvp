extends RefCounted
## Run v3 terrain and map elements in combat (İP 4; docs/design/run_v3/MAPS.md §2-3). Pure bonuses, never locks.
## Reads game.map.v3 (scripts/world/strip_gen.gd): terrain {high, water, forest_edge, crystal} and elements [{type, cells}].
## Plateau range (+1) stays the existing cell-level rule (game.tower_range). Runtime-only (spatial) like plateaus: the
## 1D Python reference does not model them (docs/DECISIONS.md, run v3).

const RUNE_SPRING_R := 2.0
const RUNE_SPRING_MULT := 1.2
const MANA_CRYSTAL_R := 2.5
const MANA_CRYSTAL_MULT := 1.5
const CURRENT_STONE_R := 2.0
const CURRENT_STONE_MULT := 1.3
const FOREST_EDGE_SPEED := 1.1
const OLD_FOUNDATION_STONES := 0.5
const WATER_WET_S := 1.5
const WATER_RUNE_WET_MULT := 1.5

static var _wet_op: Dictionary = {}
## Road cells slowed by a closed gate during the current wave (set by game.start_wave; empty otherwise).
static var gate_cells: Dictionary = {}
const GATE_STONES := 6
const GATE_SLOW := 0.6
const GATE_RADIUS := 2.0


static func data(game) -> Dictionary:
	if game == null or game.get("map") == null: return {}
	var v = game.map.get("v3")
	return v if v is Dictionary else {}


static func _cells(game, type: String) -> Array:
	var out: Array = []
	for el in data(game).get("elements", []):
		if str(el.get("type", "")) == type: out.append_array(el.get("cells", []))
	return out


static func _near(cells: Array, c: Vector2, r: float) -> bool:
	for cell in cells:
		if Vector2(cell).distance_to(c) <= r + 0.01: return true
	return false


static func _terrain(game, key: String) -> Array:
	var t: Dictionary = data(game).get("terrain", {})
	var v = t.get(key, [])
	return v if v is Array else []


## Ash ground affects fields centered on the road section or on a neighboring tile.
static func field_duration_mult(game, center: Vector2) -> float:
	var ash: Array = _cells(game, "ash_ground")
	if ash.is_empty():
		return 1.0
	var spec: Dictionary = preload("res://scripts/world/strip_gen.gd").config().elements.types.ash_ground
	return float(spec.field_duration_mult) if _near(ash, Vector2(center.x, -center.y), float(spec.adjacent_tiles)) else 1.0


## Rune power of a tower (rune spring).
static func power_mult(game, t) -> float:
	if data(game).is_empty() or t == null: return 1.0
	return RUNE_SPRING_MULT if _near(_cells(game, "rune_spring"), Vector2(t.cell), RUNE_SPRING_R) else 1.0


static func on_high(game, cell: Vector2i) -> bool:
	if data(game).is_empty(): return false
	if cell in _cells(game, "rock_ridge"): return true
	for group in _terrain(game, "high"):
		if group is Array and cell in group: return true
		elif group is Vector2i and group == cell: return true
	return false


## Extra range (rock ridge, high-ground faith node v3_high_ground_range, V3S_HEIGHTS, night seal).
static func range_add(game, t) -> float:
	if game == null or t == null: return 0.0
	var bonus := 0.0
	var is_high := int(game.cell_level(t.cell)) > 0 or on_high(game, t.cell)
	if is_high:
		var bm = game.get("mods")
		if bm != null and bm.any("v3_high_ground_range"):
			bonus += bm.flat("v3_high_ground_range")
		if preload("res://scripts/v3_artifacts.gd").has(game, "V3S_HEIGHTS"):
			bonus += preload("res://scripts/v3_artifacts.gd").param("V3S_HEIGHTS", "range_add", 2.0)
	if data(game).is_empty():
		return bonus
	var night := 0.0
	if game.has_method("v3_state") and game.campaign != null and game.campaign.run.get("v3") is Dictionary:
		night = preload("res://scripts/run_v3.gd").seal_value(game.campaign.run.v3.get("seal_mods", []), "range_add", 0.0)   # "Gece" seal
	return bonus + (1.0 if t.cell in _cells(game, "rock_ridge") else 0.0) + night


static func speed_mult(game, t) -> float:
	if data(game).is_empty() or t == null: return 1.0
	return FOREST_EDGE_SPEED if t.cell in _terrain(game, "forest_edge") else 1.0


## Kill mana where the enemy died (mana crystal).
static func kill_mana_mult(game, world_pos: Vector3) -> float:
	if data(game).is_empty(): return 1.0
	var c := Vector2(world_pos.x * 0.5, -world_pos.z * 0.5)
	return MANA_CRYSTAL_MULT if _near(_cells(game, "mana_crystal"), c, MANA_CRYSTAL_R) else 1.0


## Stone price of a body placed on this cell (old foundation).
static func stone_mult(game, cell: Vector2i) -> float:
	if data(game).is_empty(): return 1.0
	return OLD_FOUNDATION_STONES if cell in _cells(game, "old_foundation") else 1.0


## Road cells within GATE_RADIUS of the map's gate element (empty when the map has no gate).
static func gate_road(game) -> Dictionary:
	var out := {}
	var gates := _cells(game, "gate")
	if gates.is_empty(): return out
	var net: Dictionary = game.map.get("road_net", {})
	for c in net.get("masks", {}).keys():
		if _near(gates, Vector2(c), GATE_RADIUS): out[c] = true
	return out


static func on_water(game, cell: Vector2i) -> bool:
	return cell in _terrain(game, "water")


## Direct-hit multiplier: electric hit on a wet enemy near a current stone.
static func hit_mult(game, tower_id: int, e, element: String) -> float:
	if data(game).is_empty() or element != "electric" or not e.has("wet"): return 1.0
	var t = game.combat.tower_owner(tower_id) if game.get("combat") != null else null
	return CURRENT_STONE_MULT if t != null and _near(_cells(game, "current_stone"), Vector2(t.cell), CURRENT_STONE_R) else 1.0


## Water towers (raft base): every direct hit wets the target (longer with a water rune on the tower).
static func on_hit(cb, e, ctx: Dictionary) -> void:
	var game = cb.game
	if data(game).is_empty(): return
	var t = cb.tower_owner(int(ctx.get("tower", -1)))
	if t == null or not on_water(game, t.cell): return
	var dur := WATER_WET_S * (WATER_RUNE_WET_MULT if t.rune is Dictionary and str(t.rune.get("rune", "")) == "water" else 1.0)
	if _wet_op.is_empty():
		_wet_op = {"uid": "v3_water_tile", "op": "ApplyStatus", "params": {"status": "wet", "dur": WATER_WET_S, "pct": 0.0},
			"slots": {}, "abilities": [], "grade": 1, "rune": "water", "element": "water"}
	var o: Dictionary = _wet_op.duplicate(true)
	o.params.dur = dur
	cb.apply_status(e, o, ctx)
