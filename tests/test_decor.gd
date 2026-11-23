extends RefCounted
const MapGen := preload("res://scripts/map_gen.gd")
const WorldGen := preload("res://scripts/world/world_gen.gd")
const WB := preload("res://scripts/world_builder.gd")
const Terrain := preload("res://scripts/world/terrain_view.gd")
var reader: Node
var bounds_cache := {}

class HistoricalCatalog extends "res://scripts/unlocks.gd":
	var families: Array = []
	func rune_open(family: String) -> bool:
		return family in families

func run(g, t) -> void:
	# This historical scenery fixture includes merchant stock from the 13-family catalog.
	# Freeze that input for its unchanged hashes; live Wind pools have their own acceptance test.
	var live_unlocks = g.unlocks
	reader = Terrain.new()
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/decor_baseline.json"))
	for row in fixture.rows:
		var historical := HistoricalCatalog.new()
		historical.all_open = true
		historical.families = g.spec.runes.keys().filter(func(rid): return rid != "wind")
		g.unlocks = historical
		t.context = "decor/%s/%s" % [row.world, row.seed]
		var value := int(row.seed)
		var m: Dictionary = MapGen.generate(value) if row.world == "classic" else WorldGen.generate(value, 64, 64, 24)
		var repeat: Dictionary = MapGen.generate(value) if row.world == "classic" else WorldGen.generate(value, 64, 64, 24)
		t.check(m == repeat, "same seed produces byte-identical map and decor")
		for key in row.hashes:
			t.check(JSON.stringify(m[key]).sha256_text() == row.hashes[key], "structure/decor baseline: " + key)
		var large := []
		var heads := []
		for p in m.props + m.apron_props:
			if p.large: large.append(p)
			elif not p.get("companion", false): heads.append([p.cell, p.id, p.rot, p.level])
		t.check(JSON.stringify(large).sha256_text() == row.large_hash, "all original trees and large props identical")
		t.check(JSON.stringify(heads).sha256_text() == row.heads_hash, "original small identities retained except cleared POIs")
		geometry(m, t)
		g.seed_value = value
		g.campaign.run.seed = value
		g.world_kind = row.world
		g.rebuild_map(m)
		g.paused = true
		if g.world_rt != null:
			for tile in m.tiles: g.world_rt.vis.explore(tile.cell)
			g.wb.on_explored(m.buildable, func(_c): return false)
			g.merchants.discover()
			g.wb.terrain.process_terrain()
		var mh: String = JSON.stringify(g.merchants.serialize()).sha256_text()
		t.check(mh == row.merchants_hash, "repo_base merchant locations, offers and state identical", "measured " + mh)
		var camps := []
		var taken := []
		for camp in g.camps.camps:
			camps.append([camp.cell, camp.cells])
			taken.append_array(camp.cells)
		var ch: String = JSON.stringify(camps).sha256_text()
		t.check(ch == row.camp_cells_hash, "repo_base runtime camp dressing cells identical", "measured " + ch)
		for stall in g.merchants.stalls.values(): taken.append(stall.get_meta("cell"))
		var cleared := true
		for c in taken: cleared = cleared and active_small(g.wb, c) == 0 and drawn_small(g.wb, c) == 0
		t.check(not taken.is_empty() and cleared, "all camp and merchant cells clear every small prop")
		runtime_clearance(g, t)
		await build_and_sell(g, t)
		await save_roundtrip(g, t)
	reader.free()
	g.unlocks = live_unlocks
	t.finish()

func bounds(id: String) -> AABB:
	if bounds_cache.has(id): return bounds_cache[id]
	var first := true
	var box := AABB()
	for part in reader._meshes("props/%s.glb" % id):
		var local: AABB = (part[1] as Transform3D) * (part[0] as Mesh).get_aabb()
		box = local if first else box.merge(local)
		first = false
	bounds_cache[id] = box
	return box

func radius(id: String, scale: float) -> float:
	var box := bounds(id)
	var r := 0.0
	for x in [box.position.x, box.end.x]:
		for z in [box.position.z, box.end.z]: r = maxf(r, Vector2(x, z).length())
	return r * scale

func rect(box: AABB) -> Rect2:
	return Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))

func geometry(m: Dictionary, t) -> void:
	var cells := {}
	var tiles := {}
	var pois := {}
	for tile in m.tiles + m.apron_tiles: tiles[tile.cell] = tile
	for poi in m.get("pois", []): pois[poi.cell] = true
	var bad := []
	var clumps := 0
	var singles := 0
	for p in m.props + m.apron_props:
		if not cells.has(p.cell): cells[p.cell] = []
		cells[p.cell].append(p)
	for c in cells:
		var small_count := 0
		for p in cells[c]:
			if p.large or p.id == "deco_reeds": continue
			small_count += 1
			var tile: Dictionary = tiles[c]
			if tile.mask != 0 or tile.water != 0 or tile.id.begins_with("stairs") or c in m.blocked or pois.has(c): bad.append([c, "hazard"])
			if not p.has_all(["center", "yaw", "scale"]) or p.scale > 0.8 or p.scale < 0.3: bad.append([c, "transform"])
			var area := rect(WB.prop_xform(p) * bounds(p.id))
			var cell_rect := Rect2(Vector2(c.x * 2.0 - 1, -c.y * 2.0 - 1), Vector2(2, 2)).grow(-0.039)
			if not cell_rect.encloses(area): bad.append([c, "outside cell", area])
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					for q in cells.get(c + Vector2i(dx, dy), []):
						if is_same(p, q) or q.id == "deco_reeds": continue
						if area.intersects(rect(WB.prop_xform(q) * bounds(q.id))):
							# Rotated AABBs can intersect even when both enclosing disks are disjoint.
							var a := WB.prop_position(p)
							var b := WB.prop_position(q)
							var distance := Vector2(a.x - b.x, a.z - b.z).length()
							if distance < radius(p.id, p.scale) + radius(q.id, float(q.get("scale", 1.0))): bad.append([c, "overlap", p.id, q.id])
		if small_count > 1: clumps += 1
		if small_count == 1: singles += 1
		if small_count > MapGen.DECOR_MAX_PER_CELL: bad.append([c, "cell cap"])
	t.check(bad.is_empty(), "actual GLB bounds: no overlaps or protected-cell intrusion", str(bad.slice(0, 8)))
	t.check(clumps > 0 and singles > clumps, "single plants and occasional clumps coexist")
	for props in [m.props, m.apron_props]:
		var source_count := 0
		var extra_count := 0
		for p in props:
			if p.large or p.id == "deco_reeds": continue
			if p.get("companion", false): extra_count += 1
			else: source_count += 1
		t.check(extra_count <= floori(source_count * 0.5), "map/apron companion budget <= 50 percent")

func runtime_clearance(g, t) -> void:
	var structures := []
	for n in g.camps.nodes + g.merchants.stalls.values():
		for mesh: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			structures.append([str(n.name), mesh.global_transform * mesh.mesh.get_aabb()])
	var bad := []
	for p in g.map.props + g.map.apron_props:
		if p.large or p.id == "deco_reeds" or active_small(g.wb, p.cell) == 0: continue
		var box: AABB = WB.prop_xform(p) * bounds(p.id)
		for structure in structures:
			if box.intersects(structure[1]): bad.append([p.cell, p.id, structure[0]])
	t.check(not structures.is_empty() and bad.is_empty(), "actual camp and stall meshes never overlap surviving decor", str(bad.slice(0, 8)))

func drawn_small(wb, c: Vector2i) -> int:
	if wb.terrain == null: return active_small(wb, c)
	var count := 0
	for holder in wb.terrain.get_children():
		for batch in holder.get_children():
			if not batch.is_in_group("terrain_small") or not batch.visible: continue
			for i in batch.multimesh.instance_count:
				var xf: Transform3D = batch.multimesh.get_instance_transform(i)
				if WB.world_to_cell(xf.origin) == c: count += 1
	return count

func active_small(wb, c: Vector2i) -> int:
	if wb.terrain == null:
		var count := 0
		for n in wb.small_props.get(c, []):
			if is_instance_valid(n) and not n.is_queued_for_deletion(): count += 1
		return count
	var terrain = wb.terrain
	if terrain._removed_small.has(c): return 0
	var count := 0
	for e in terrain._cells.get(c, []):
		if e[2]: count += 1
	return count

func small_buffer(terrain: Node) -> Array:
	var out := []
	for holder in terrain.get_children():
		for b in holder.get_children():
			if b.is_in_group("terrain_small") and b.multimesh.instance_count > 0:
				out.append([str(b.get_path()), b.visible, b.multimesh.buffer])
	return out

func build_and_sell(g, t) -> void:
	var chosen = null
	for c in g.wb.buildable:
		if active_small(g.wb, c) > 1:
			chosen = c
			break
	if not t.check(chosen != null, "runtime clump on a buildable cell exists"): return
	var before: int = active_small(g.wb, chosen)
	var terrain = g.wb.terrain
	if terrain != null:
		var buffers := small_buffer(terrain)
		t.check(not buffers.is_empty(), "explored small MultiMeshes are drawn")
		for zoom in [8.0, 24.0, 26.001, 40.0, 1000.0]: terrain.set_zoom(zoom)
		t.check(small_buffer(terrain) == buffers, "zoom preserves all small buffers and visibility")
		terrain._rebuild(Vector2i(floori(chosen.x / 16.0), floori(chosen.y / 16.0)))
		t.check(small_buffer(terrain) == buffers, "rebuild at far zoom keeps all small props")
	t.check(g.try_build(chosen), "real tower builds on clump")
	var tw = g.towers.back()
	await t.process_frame
	t.check(before > 1 and active_small(g.wb, chosen) == 0 and drawn_small(g.wb, chosen) == 0, "take_cell removes every companion")
	t.check(g.sell_tower(tw), "real tower sells")
	await t.process_frame
	t.check(g.wb.buildable.has(chosen) and active_small(g.wb, chosen) == 0 and drawn_small(g.wb, chosen) == 0, "sale restores buildability without decor")
	if terrain != null:
		terrain.set_zoom(8)
		terrain._rebuild(Vector2i(floori(chosen.x / 16.0), floori(chosen.y / 16.0)))
		t.check(active_small(g.wb, chosen) == 0 and drawn_small(g.wb, chosen) == 0, "chunk/zoom refresh cannot resurrect companions")

func save_roundtrip(g, t) -> void:
	# Current structures schema round trip; no old-map rescue is required.
	var cell: Vector2i = g.wb.buildable.keys()[0]
	t.check(g.try_build(cell), "save fixture tower built")
	g.towers.back().set_rune(t.node("fire", 3, {"burn": [t.node("ice", 2)]}))
	g.inventory[2] = t.node("mana", 2)
	g.mana = 1234.5
	g.stones = 234
	var saved: Dictionary = g.serialize()
	var versions := [9] if g.world_kind == "large" else [9]
	for v in versions:
		var old: Dictionary = saved.duplicate(true)
		old.version = v
		if v < 8: old.erase("run")
		if v < 3: old.erase("world")
		g.rebuild_map()
		var ok: bool = g.restore(JSON.parse_string(JSON.stringify(old)))
		t.check(ok, "old save v%d accepted" % v)
		t.check(g.towers.size() == 1 and g.towers[0].cell == cell and g.towers[0].rune == saved.towers[0].rune, "v%d tower cell and nested rune retained" % v)
		t.check(g.inventory[2] == saved.inventory[2] and g.mana == 1234.5 and g.stones == 234, "v%d inventory and wallet identical" % v)
		if v >= 7:
			var restored: Dictionary = g.serialize()
			for key in ["towers", "inventory", "armory", "merchants", "world", "economy"]:
				t.check(restored[key] == saved[key], "v%d roundtrip unchanged: %s" % [v, key])
