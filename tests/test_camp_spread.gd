extends RefCounted
## Wider dressing: real meshes on square cells, legacy seed compatibility, save/load, no collision nodes.
const Camp := preload("res://scripts/camp_dressing.gd")
const Dressing := preload("res://scripts/structure_dressing.gd")
const Gen := preload("res://scripts/world/world_gen.gd")
const Snap := preload("res://scripts/voxel_snap.gd")
const SPREAD := {"layout_v2": true, "structure_spread_v1": true}

class Board extends RefCounted:
	var buildable_all: Dictionary = {}
	var path_set: Dictionary = {}
	func clear_decor(_cell: Vector2i) -> void: pass
	func take_cell(cell: Vector2i) -> void: buildable_all.erase(cell)
	func release_cell(_cell: Vector2i) -> void: pass

class FlatGame extends RefCounted:
	var wb: Board = Board.new()
	var map: Dictionary = {"path": []}
	var world_rt: Variant = null
	var campaign: Dictionary = {"run": {"modifiers": {"structure_spread_v1": true}}}
	var forward: Vector2i = Vector2i.RIGHT
	var blocked: Vector2i = Vector2i(-99, -99)
	func in_map(cell: Vector2i) -> bool: return absi(cell.x) <= 8 and absi(cell.y) <= 8
	func tower_at_cell(cell: Vector2i) -> Variant: return self if cell == blocked else null
	func cell_level(_cell: Vector2i) -> int: return 0
	func cell_world(cell: Vector2i) -> Vector3: return Vector3(cell.x * 2.0, 0.0, -cell.y * 2.0)
	func path_point(s: float) -> Vector3: return cell_world(forward) * s
	func fill() -> void:
		for x: int in range(-8, 9):
			for y: int in range(-8, 9): wb.buildable_all[Vector2i(x, y)] = true
		for i: int in range(-8, 9):
			wb.path_set[forward * i] = true
			wb.buildable_all.erase(forward * i)

func _static_bounds(node: Node3D) -> AABB:
	return Snap.world_bounds(node)

func run(g, t) -> void:
	t.context = "camp_spread"
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		var flat: FlatGame = FlatGame.new()
		flat.forward = direction
		flat.fill()
		var holder: Node3D = Node3D.new()
		g.add_child(holder)
		var taken: Array = Camp.build(flat, holder, 0.0, Vector2i.ZERO)
		t.check(taken.size() == 14 and holder.get_child_count() == 15, "open road %s: full 14-piece symmetric camp plus gate" % direction)
		var safe: bool = true
		var cells: Dictionary = {}
		for prop: Node3D in holder.get_children():
			var bounds: AABB = _static_bounds(prop)
			safe = safe and bounds.size != Vector3.ZERO and prop.scale.is_equal_approx(Vector3.ONE)
			safe = safe and is_equal_approx(prop.rotation.y, Snap.quarter(prop.rotation.y))
			safe = safe and is_equal_approx(bounds.position.x, Snap.snap_scalar(bounds.position.x)) and is_equal_approx(bounds.position.z, Snap.snap_scalar(bounds.position.z))
			if not prop.has_meta("cell"): continue # the gate alone straddles the road
			var cell: Vector2i = prop.get_meta("cell")
			var center: Vector3 = flat.cell_world(cell)
			safe = safe and not flat.wb.path_set.has(cell) and not cells.has(cell)
			safe = safe and bounds.position.x >= center.x - 1.001 and bounds.end.x <= center.x + 1.001
			safe = safe and bounds.position.z >= center.z - 1.001 and bounds.end.z <= center.z + 1.001
			cells[cell] = true
		t.check(safe, "native camp meshes fit individual dry road-side squares and the voxel lattice in direction %s" % direction)
		t.check(holder.find_children("*", "CollisionObject3D", true, false).is_empty(), "camp adds no gameplay collision")
		Camp.release(flat, taken)
		t.check(taken.all(func(cell: Vector2i) -> bool: return flat.wb.buildable_all.has(cell)), "destroyed camp returns all 14 cells")
		holder.free()
		# A nearby bend (path), unavailable terrain and a saved tower are always skipped.
		flat.fill()
		var side: Vector2i = Vector2i(-direction.y, direction.x)
		flat.wb.path_set[side] = true
		flat.wb.buildable_all.erase(side * 2)
		flat.blocked = -direction + side
		holder = Node3D.new()
		g.add_child(holder)
		taken = Camp.build(flat, holder, 0.0, Vector2i.ZERO)
		t.check(taken.size() == 11 and side not in taken and side * 2 not in taken and flat.blocked not in taken, "path bend, unavailable square and saved tower remain clear")
		holder.free()
	var kinds: Dictionary = {}
	for seed_value: int in [1, 3, 7, 13, 42, 47, 100]:
		var old: Dictionary = Gen.generate(seed_value, 64, 64, 6, true, {"layout_v2": true})
		var disabled: Dictionary = Gen.generate(seed_value, 64, 64, 6, true, {"layout_v2": true, "structure_spread_v1": false})
		var wide: Dictionary = Gen.generate(seed_value, 64, 64, 6, true, SPREAD)
		t.check(old == disabled, "seed %d: missing and disabled spread flags regenerate the same legacy map" % seed_value)
		var valid: bool = not wide.is_empty() and wide.get("pois", []).size() >= 6
		var tiles: Dictionary = {}
		var occupied: Dictionary = {}
		for tile: Dictionary in wide.get("tiles", []): tiles[tile.cell] = tile
		for poi: Dictionary in wide.get("pois", []):
			if poi.kind == "merchant": occupied[poi.cell] = true
		for poi: Dictionary in wide.get("pois", []):
			if poi.kind == "merchant": continue
			kinds[poi.kind] = true
			valid = valid and poi.footprint == [3, 3] and poi.cells.size() == 9 and poi.dressing_version == 2
			for cell: Vector2i in poi.cells:
				var tile: Dictionary = tiles.get(cell, {})
				valid = valid and not tile.is_empty() and int(tile.get("water", 1)) == 0 and int(tile.get("mask", 1)) == 0
				valid = valid and not occupied.has(cell) and cell not in wide.buildable and tile.level == tiles[poi.cell].level
				occupied[cell] = true
		t.check(valid, "seed %d: all wider footprints are unique flat dry 3x3 squares off the road" % seed_value)
		t.check(old.path == wide.path and old.tiles == wide.tiles and old.regions == wide.regions, "seed %d: spread preserves terrain, road and region generation" % seed_value)
	t.check(kinds.size() == 5, "all five wider structure kinds exercised across representative seeds")
	t.fresh_layout_v2 = true
	t.fresh_structure_spread = true
	g = await t.fresh_game()
	t.fresh_structure_spread = false
	t.fresh_layout_v2 = false
	t.check(bool(g.campaign.run.modifiers.get("structure_spread_v1", false)), "new run stores the spread flag")
	var fitting: bool = true
	var sd = g.structures.dressing
	for id: String in sd.holders:
		var poi: Dictionary = sd._pois[id]
		var node: Node3D = sd.holders[id]
		var bounds: AABB = _static_bounds(node)
		var center: Vector3 = node.position
		fitting = fitting and node.get_child_count() == 1 and bounds.size.x > 0.5 and bounds.size.z > 0.5   # 2026-11-26: no camp barricades around POIs
		fitting = fitting and bounds.position.x >= center.x - 3.001 and bounds.end.x <= center.x + 3.001
		fitting = fitting and bounds.position.z >= center.z - 3.001 and bounds.end.z <= center.z + 3.001
		for prop: Node3D in node.get_children():
			fitting = fitting and prop.scale.is_equal_approx(Vector3.ONE) and is_equal_approx(prop.rotation.y, Snap.quarter(prop.rotation.y))
		fitting = fitting and poi.footprint == [3, 3] and node.find_children("*", "CollisionObject3D", true, false).is_empty()
	t.check(not sd.holders.is_empty() and fitting, "live structures sit in 3x3 as one native-size model (no barricades), quarter turns and no collision")
	for kind: String in Dressing.SPREAD_LAYOUTS:
		var sample: Node3D = Node3D.new()
		g.add_child(sample)
		for row: Array in Dressing.layout({"kind": kind, "dressing_version": 2}):
			sd._piece(sample, row, Vector2(3.0, 3.0))
		var box: AABB = _static_bounds(sample)
		t.check(sample.get_child_count() == 1 and box.size.x > 0.5 and box.size.z > 0.5 and box.position.x >= -3.001 and box.end.x <= 3.001 and box.position.z >= -3.001 and box.end.z <= 3.001, kind + ": one native-size model inside the wider footprint, no barricades")
		sample.free()
	var saved: Dictionary = g.serialize()
	var original_pois: Array = g.map.pois.duplicate(true)
	t.check(g.restore(saved) and g.map.pois == original_pois and bool(g.campaign.run.modifiers.get("structure_spread_v1", false)), "save/load retains spread flag and exact POI placement")
	# A legacy save must originate from the legacy generator. Removing a flag from a wide save would
	# corrupt its seeded content identities, and the save validator correctly rejects that forged map.
	g = await t.fresh_game()
	var legacy: Dictionary = g.serialize()
	var expected: Dictionary = Gen.generate(int(g.seed_value), int(g.world_size), int(g.world_size), int(g.world_rt.apron), true, legacy.run.modifiers)
	g.campaign.run.modifiers["structure_spread_v1"] = true
	t.check(g.restore(legacy) and g.map.pois == expected.pois and not g.campaign.run.modifiers.has("structure_spread_v1"), "flagless save retains original footprints and POI identities")
	# Reuse the existing swept-idle/decor/water checks with the opt-in live layout as well.
	t.fresh_structure_spread = true
	await preload("res://tests/test_vn3_structure_clearance.gd").new().run(g, t)
	t.fresh_structure_spread = false
	t.finish()
