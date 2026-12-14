extends RefCounted
## Campaign modifiers compose with the base wave schedule/HP. No combat or rune rules live here.
const Rules = preload("res://scripts/world/world_rules.gd")
const WAVES_PER_CAMP: int = 5
var game
var cfg: Dictionary
var run: Dictionary = {"seed": 0, "map_index": 1, "modifiers": {}, "carry": {"mana": 0.0, "stones": 0, "artifacts": []}}
var rebuild_ms: float = 0.0
var generation_ms: float = 0.0
var build_ms: float = 0.0          # first load: world_builder.build (game._build_world)
var terrain_ms: float = 0.0
var max_terrain_slice_ms: float = 0.0

func _init(g) -> void:
	game = g
	cfg = Rules.config().campaign

func map_seed(index: int = -1) -> int:
	var m: int = int(run.map_index) if index < 0 else index
	return posmod(int(run.seed) + (m - 1) * 104729, 2147483647)

func boss_wave(n: int) -> bool:
	if "camps" in game and game.camps != null and game.camps.roads_v1:
		return game.camps.is_final_attack(n)
	return n > 0 and n % WAVES_PER_CAMP == 0

func multiplier(n: int, axis: String, boss: bool = false) -> float:
	# V2 type curves replace the shared HP ramp. Base wave grade growth stays in wave_hp.
	if axis == "hp" and (game.spec.waves.get("per_type_scaling", false) or game.spec.waves.get("scaling_mode", "") == "per_type"):
		return 1.0
	var r: Dictionary = cfg.ramp
	var w: int = maxi(0, n - 1) % WAVES_PER_CAMP
	var c: int = maxi(0, n - 1) / WAVES_PER_CAMP
	var value: float = pow(float(r.per_wave[axis]), w) * pow(float(r.per_camp[axis]), c) * pow(float(r.per_map[axis]), int(run.map_index) - 1)
	if boss and axis == "hp": value *= float(r.boss.hp)
	if boss_wave(n) and axis == "count": value *= float(r.boss.escort)
	return value

func schedule(n: int, kinds: Array, gaps: Array) -> Array:
	var out: Array = []
	var cadence: Array = []
	var seen: int = 0
	var troops: int = 0
	var mult: float = multiplier(n, "count")
	const UNMULT_KINDS := ["boss", "mage", "shielded", "support"]
	for i in kinds.size():
		if kinds[i] in UNMULT_KINDS:
			out.append(kinds[i]); cadence.append(gaps[i])
			continue
		seen += 1
		var goal: int = roundi(seen * mult)
		while troops < goal:
			out.append(kinds[i]); cadence.append(gaps[i])
			troops += 1
	return [out, cadence]

func serialize() -> Dictionary:
	return run.duplicate(true)

static func check_blob(blob: Variant) -> bool:
	if not blob is Dictionary: return false
	for k in ["seed", "map_index"]:
		if not (blob.get(k) is int or blob.get(k) is float) or not is_finite(float(blob[k])) or float(blob[k]) != floorf(float(blob[k])): return false
	if int(blob.map_index) < 1 or int(blob.map_index) > 1000000 or int(blob.seed) < 0 or int(blob.seed) >= 2147483647: return false
	if not blob.get("modifiers", {}) is Dictionary: return false
	for feature in blob.get("modifiers", {}):
		# Dictionary dot access creates StringName keys; in-memory snapshots must be as
		# loadable as their JSON form (which turns those same keys into Strings).
		if not (feature is String or feature is StringName): return false
		var value = blob.modifiers[feature]
		if feature == "roads_rev":
			if blob.modifiers.get("roads_v1", false) != true or not (value is int or value is float): return false
			if float(value) not in [float(Rules.ROADS_SMALL_COMPOUND), float(Rules.ROADS_STAGE_E), float(Rules.ROADS_APPROACH)]: return false
		elif feature == "v3_map":
			# run v3: {kind, index} of the current strip map (scripts/world/strip_gen.gd)
			if blob.modifiers.get("run_v3", false) != true or not value is Dictionary: return false
		elif not value is bool:
			return false
	var carry: Variant = blob.get("carry")
	if not carry is Dictionary or not carry.get("artifacts") is Array or not preload("res://scripts/artifacts.gd").valid_ids(carry.artifacts): return false
	for k in ["mana", "stones"]:
		if not (carry.get(k) is int or carry.get(k) is float) or not is_finite(float(carry[k])) or float(carry[k]) < 0: return false
	return float(carry.stones) == floorf(float(carry.stones))

func restore(blob: Dictionary) -> void:
	# v1-v7 saves retain every item/currency on their existing map; only a future victory clears it.
	run = blob.duplicate(true) if not blob.is_empty() else {"seed": game.seed_value, "map_index": 1, "modifiers": {}, "carry": {"mana": game.mana, "stones": game.stones, "artifacts": []}}
	# JSON loads every number as a float; keep the integer fields integers (the plaque showed "Map 1.0" after a load)
	run["modifiers"] = run.get("modifiers", {})
	run.seed = int(run.get("seed", game.seed_value))
	run.map_index = int(run.get("map_index", 1))
