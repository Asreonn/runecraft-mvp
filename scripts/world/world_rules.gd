extends RefCounted
## Large-world rules that are pure data: where a wave enters the path, and world configuration.
## The full enemy route (map.path, far start → castle) is precomputed; a wave uses only its last part, from the
## active entry to the castle. The entry depends on the wave number only — exploring never moves it.

static func config() -> Dictionary:
	return preload("res://scripts/data_override.gd").load_json("res://data/world_v1.json")


const ROADS_SMALL_COMPOUND := 1
const ROADS_STAGE_E := 2
const ROADS_APPROACH := 3


static func road_config(cfg: Dictionary, revision: int) -> Dictionary:
	if revision < ROADS_SMALL_COMPOUND:
		return cfg.roads.merged(cfg.roads_legacy, true)
	return cfg.roads


static func start_reveal_radius(cfg: Dictionary, roads: bool, modifiers: Dictionary) -> float:
	if roads:
		return float(road_config(cfg, int(modifiers.get("roads_rev", 0))).start_reveal_radius)
	return float(cfg.start_reveal_radius)


## Path tiles from the castle where wave `n` enters (progress hook: later stages move the entry outward).
static func entry_distance(cfg: Dictionary, n: int) -> int:
	var d := 0
	for st in cfg.entry.stages:
		if n >= int(st[0]):
			d = int(st[1])
	return d


## Index into map.path of the entry cell for wave n (0 = the far start of the route).
static func entry_index(cfg: Dictionary, path_size: int, n: int) -> int:
	return camp_indices(cfg, path_size)[stage_index(cfg, n)]

static func stage_index(cfg: Dictionary, n: int) -> int:
	if cfg.entry.get("placement", "") == "equal_route":
		return mini((maxi(1, n) - 1) / 5, cfg.entry.stages.size() - 1)
	var index := 0
	for i in cfg.entry.stages.size():
		if n >= int(cfg.entry.stages[i][0]): index = i
	return index

## Integer cell anchors round the equal route partition by at most half a tile.
## First camp stays 24 tiles from the castle; last camp is exactly map.path[0].
static func camp_indices(cfg: Dictionary, path_size: int) -> Array[int]:
	var out: Array[int] = []
	var length := maxi(0, path_size - 1)
	var count: int = cfg.entry.stages.size()
	var first := mini(length, maxi(0, int(cfg.entry.get("minimum_distance", 24))))
	for i in count:
		var distance: int = entry_distance(cfg, int(cfg.entry.stages[i][0]))
		if cfg.entry.get("placement", "") == "equal_route":
			distance = length if count == 1 else roundi(lerpf(float(first), float(length), float(i) / float(count - 1)))
		out.append(clampi(length - distance, 0, length))
	return out
