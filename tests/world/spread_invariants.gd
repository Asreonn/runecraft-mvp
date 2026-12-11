extends RefCounted
## Independent v5 checks: distances are nearest occupied cell distances, never just pivot distances.
const HUMAN := ["caravan", "forge", "watchtower", "tribe", "merchant"]


static func _distance(a: Array, b: Array) -> int:
	var nearest := 999999
	for x: Vector2i in a:
		for y: Vector2i in b: nearest = mini(nearest, maxi(absi(x.x - y.x), absi(x.y - y.y)))
	return nearest


static func validate(world: Dictionary, check: Callable) -> void:
	var net: Dictionary = world.road_net
	var roads: Array = net.masks.keys()
	var tiles := {}
	var buildable := {}
	var props := {}
	for tile: Dictionary in world.tiles: tiles[tile.cell] = tile
	for cell: Vector2i in world.buildable: buildable[cell] = true
	for prop: Dictionary in world.props: props[prop.cell] = true
	check.call("v5_size", world.size.x >= 64 and world.size.x <= 128 and world.size.x % 2 == 0 and world.size.x == world.size.y)
	for i in world.pois.size():
		var poi: Dictionary = world.pois[i]
		var nearest := _distance(poi.cells, roads)
		check.call("v5_placement_class", nearest in [1, 2] if poi.kind in HUMAN else nearest >= 3)
		check.call("v5_road_front_quarter", poi.front in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT])
		check.call("v5_road_front", net.masks.has(poi.approach) and poi.cells.any(func(c: Vector2i):
			var d: Vector2i = poi.approach - c
			return d.x * poi.front.x + d.y * poi.front.y > 0 and (d.x == 0 if poi.front.x == 0 else d.y == 0)))
		for j in i:
			check.call("v5_structure_spacing", _distance(poi.cells, world.pois[j].cells) >= 2)
		for camp: Dictionary in net.camps:
			check.call("v5_structure_camp_spacing", _distance(poi.cells, [camp.cell] + camp.cells) >= 4)
	for i in net.camps.size():
		var a: Dictionary = net.camps[i]
		for j in i:
			var b: Dictionary = net.camps[j]
			check.call("v5_camp_across_roads", Vector2(a.cell - b.cell).length() >= 8.0)
			check.call("v5_camp_footprint_spacing", _distance([a.cell] + a.cells, [b.cell] + b.cells) >= 2)
			if a.road == b.road:
				var ar: Array = net.routes[a.route]
				var br: Array = net.routes[b.route]
				var shared := 0
				while shared < mini(ar.size(), br.size()) and ar[-shared - 1] == br[-shared - 1]: shared += 1
				check.call("v5_camp_along_road", ar.size() + br.size() - shared * 2 >= 8)
				if a.rank_on_road < b.rank_on_road: check.call("v5_camp_rank", ar.size() < br.size())
	for y in range(-9, 10):
		for x in range(-9, 10):
			if maxi(absi(x), absi(y)) <= 5: continue
			var c: Vector2i = world.castle + Vector2i(x, y)
			var tile: Dictionary = tiles[c]
			check.call("v5_castle_ring", tile.level == 0 and tile.water == 0 and not props.has(c)
				and (net.masks.has(c) or buildable.has(c)))
