extends RefCounted
## Large-world rules that are pure data: where a wave enters the path, and world configuration.
## The full enemy route (map.path, far start → castle) is precomputed; a wave uses only its last part, from the
## active entry to the castle. The entry depends on the wave number only — exploring never moves it.

static func config() -> Dictionary:
	return preload("res://scripts/data_override.gd").load_json("res://data/world_v1.json")


## Path tiles from the castle where wave `n` enters (progress hook: later stages move the entry outward).
static func entry_distance(cfg: Dictionary, n: int) -> int:
	var d := 0
	for st in cfg.entry.stages:
		if n >= int(st[0]):
			d = int(st[1])
	return d


## Index into map.path of the entry cell for wave n (0 = the far start of the route).
static func entry_index(cfg: Dictionary, path_size: int, n: int) -> int:
	return clampi(path_size - 1 - entry_distance(cfg, n), 0, path_size - 1)
