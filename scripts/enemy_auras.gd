extends RefCounted
## Tile-bucket membership rebuild, called by the game every 0.2 simulation seconds.
## Strongest haste wins; death refresh uses the same synchronous API.
const SPATIAL_UPDATE_INTERVAL: float = 0.20

static func update_auras(enemies: Array) -> void:
	var buckets: Dictionary = {}
	var sources: Array = []
	for e in enemies:
		e.haste = 0.0
		if not e.alive or e.leaked: continue
		if not e.aura.is_empty(): sources.append(e)
		if e.kind in ["mage", "boss"]: continue
		var pos: Vector3 = e.world_pos()
		var key := Vector2i(floori(pos.x / 2.0), floori(pos.z / 2.0))
		if not buckets.has(key): buckets[key] = []
		buckets[key].append({"enemy": e, "pos": pos})
	for source in sources:
		var aura: Dictionary = source.aura
		if aura.get("type", "haste") != "haste": continue
		var radius: float = maxf(0.0, float(aura.get("radius", 3.0))) * 2.0
		var haste: float = maxf(0.0, float(aura.get("haste", 0.10)))
		var pos: Vector3 = source.world_pos()
		for x in range(floori((pos.x - radius) / 2.0), floori((pos.x + radius) / 2.0) + 1):
			for z in range(floori((pos.z - radius) / 2.0), floori((pos.z + radius) / 2.0) + 1):
				for record in buckets.get(Vector2i(x, z), []):
					var ally = record.enemy
					if ally != source and pos.distance_squared_to(record.pos) <= radius * radius + 1e-9:
						ally.haste = maxf(ally.haste, haste)

static func on_mage_death(_dead_mage, enemies: Array) -> void:
	update_auras(enemies)
