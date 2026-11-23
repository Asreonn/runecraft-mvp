extends RefCounted
## Run-owned artifacts. Combat behaviour is supplied separately by task B.
## All tuning is provisional and comes from artifacts_v1.json.
signal offer_requested(ids: Array, source: String)
signal changed()
signal supply_requested(options: Array)

const T = preload("res://ui/i18n.gd")
const Towers = preload("res://scripts/towers.gd")
static var _data: Dictionary = {}
var game
var _ids: Array = []
var roll_serial: int = 0
var rarity_luck: float = 0.0
var bosses: Array = []
var graft_bosses: int = 0
var reward_progress: int = 0
var reward_offers: Array = []
var map_state: Dictionary = {"supply_used": false, "first_placed": false, "bonus_tid": -1, "pack_merchants": []}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = preload("res://scripts/data_override.gd").load_json("res://data/artifacts_v1.json")
	return _data

## Catalog helpers used by the reward flow (structures.gd, task C); same data as data().
static func catalog() -> Dictionary:
	return data()

static func reset_catalog() -> void:
	_data = {}

static func known_ids() -> Array:
	return data().get("artifacts", {}).keys()

static func slot_count() -> int:
	return int(data().get("slots", 8))

func is_full() -> bool:
	return _ids.size() >= slot_limit()

## F4: usable slots this run (Grace DA02–DA08); relics already carried above it are kept.
func slot_limit() -> int:
	return slot_count() if game == null or game.unlocks == null else mini(slot_count(), int(game.unlocks.artifact_slot_limit()))

func _init(g) -> void:
	game = g

func ids() -> Array:
	return _ids.duplicate()

func has(id: String) -> bool:
	return id in _ids

func param(id: String, key: String, default = null):
	if not has(id):
		return default
	return preload("res://scripts/meta/spec_artifacts.gd").scale(game, _ids, id, key, data().artifacts[id].params.get(key, default))   # F7 UA05

func _changed(refresh_effects: bool = false) -> void:
	if refresh_effects:
		# Prices/craft/tower cards are cached by the existing item revisions.
		game.store.invalidate()
		for tower in game.towers: tower.ui_version += 1
	game.campaign.run.carry.artifacts = ids()
	sync_effects()
	changed.emit()
	game.changed.emit()

## Effects granted by owned artifacts join the run's Specialization effect set (tree v2: combat tweaks are artifacts).
func sync_effects() -> void:
	if game != null and game.get("spec_fx") != null:
		game.spec_fx.sync_artifacts(_ids, data().artifacts)

## ST3: relic family package of an artifact (Grace GA_*): basic (simple + economy), combat, and the five mastery
## families of the moved Specialization effects (by their effect prefix).
static func group_of(id: String) -> String:
	var a: Dictionary = data().artifacts.get(id, {})
	match str(a.get("kind", "")):
		"combat": return "combat"
		"spec":
			var pre := str(a.get("grants_effect", "")).get_slice(".", 0)
			return {"burn": "fire", "chain": "chain", "poison": "poison", "graft": "graft", "tower": "tower"}.get(pre, "combat")
	return "basic"


## ST3: legendary relics carried now / allowed (older runs: no limit).
func legendary_count(except_slot := -1) -> int:
	var n := 0
	for i in _ids.size():
		if i != except_slot and str(data().artifacts.get(_ids[i], {}).get("rarity", "")) == "legendary": n += 1
	return n


func legendary_room(id: String, replace_slot := -1) -> bool:
	if str(data().artifacts.get(id, {}).get("rarity", "")) != "legendary" or game == null or game.unlocks == null:
		return true
	return legendary_count(replace_slot) < int(game.unlocks.legendary_limit())


func add(id: String) -> bool:
	if not data().artifacts.has(id) or has(id) or _ids.size() >= slot_limit() or not legendary_room(id): return false
	_ids.append(id)
	preload("res://scripts/meta/spec_artifacts.gd").note_acquired(game, id)      # F7 UA03
	_sync_castle(int(data().artifacts[id].params.get("castle_hp_add", 0)))
	_changed(true)
	return true

func replace(slot: int, id: String) -> bool:
	if not is_full() or slot < 0 or slot >= _ids.size() or not data().artifacts.has(id) or has(id) or not legendary_room(id, slot): return false
	_ids[slot] = id
	preload("res://scripts/meta/spec_artifacts.gd").note_acquired(game, id)      # F7 UA03
	_sync_castle(int(data().artifacts[id].params.get("castle_hp_add", 0)))
	_changed(true)
	return true

## Internal test/sacrifice hook. Never connected to player UI, sales or drags.
func remove(id: String) -> bool:
	if not has(id): return false
	_ids.erase(id)
	_sync_castle()
	_changed(true)
	return true

func offer(offered: Array, source: String) -> void:
	# Contract: a signal only. Task C owns the player-facing choice flow.
	offer_requested.emit(offered.duplicate(), source)

func resolve_offer(offered: Array) -> bool:
	# Explicit default for headless tests/bots: first ID, or decline when full.
	return not offered.is_empty() and add(str(offered[0]))

static func source_config(source: String) -> Dictionary:
	return data().get("sources", {}).get(source, {})

static func offer_count(source: String) -> int:
	return int(source_config(source).get("offers", 0))

func set_rarity_luck(value: float) -> bool:
	if not is_finite(value) or value < 0.0: return false
	rarity_luck = value
	_changed()
	return true

func rarity_weights(source: String, depth: int = 0) -> Dictionary:
	var cfg: Dictionary = source_config(source)
	var by_depth: Array = cfg.get("by_depth", [])
	var base: Dictionary = cfg.get("weights", {}) if by_depth.is_empty() else by_depth[clampi(depth, 0, by_depth.size() - 1)]
	var out: Dictionary = base.duplicate()
	var luck: Dictionary = data().rarity_luck
	var tiers: Array = luck.order.filter(func(r): return float(base.get(r, 0)) > 0.0)
	var bm = game.get("mods") if game != null else null
	var luck_v: float = rarity_luck + (bm.flat("artifact_luck") if bm != null else 0.0)      # ST3 Lucky Dig / Select Archive
	var fraction: float = minf(luck_v * float(luck.transfer_per_luck), float(luck.max_transfer))
	# Move original mass once, simultaneously; disabled tiers never receive weight.
	for i in maxi(0, tiers.size() - 1):
		var amount: float = float(base[tiers[i]]) * fraction
		out[tiers[i]] = float(out[tiers[i]]) - amount
		out[tiers[i + 1]] = float(out[tiers[i + 1]]) + amount
	if bm != null and bm.any("artifact_common_weight") and out.has("common") and tiers.size() > 1:
		out.common = float(out.common) * bm.value("artifact_common_weight", 1.0)      # ST3 Select Archive
	return out

func roll(source: String, count: int = -1, depth: int = 0) -> Array:
	if count < 0: count = offer_count(source)
	if count <= 0 or source_config(source).is_empty(): return []
	if game.unlocks != null and not game.unlocks.artifacts_open(): return []     # VN3-1b: relics locked until unlocked
	var weights_by_rarity: Dictionary = rarity_weights(source, depth)
	var candidates: Array = data().artifacts.keys()
	candidates.sort()
	candidates = candidates.filter(func(id): return not has(str(id)) and source in data().artifacts[id].get("sources", []) and float(weights_by_rarity.get(data().artifacts[id].rarity, 0)) > 0.0 and (game.unlocks == null or game.unlocks.artifact_rarity_open(str(data().artifacts[id].rarity))) and (game.unlocks == null or game.unlocks.artifact_group_open(group_of(str(id)))) and (str(data().artifacts[id].rarity) != "legendary" or legendary_room(str(id))))     # F4 rarities; ST3 relic families + legendary limit
	var rng: RandomNumberGenerator = Towers.rng_for(int(game.campaign.run.seed), roll_serial, int(source.hash()))
	roll_serial += 1
	var out: Array = []
	while out.size() < count and not candidates.is_empty():
		var rarities: Array = []
		var weights: Array = []
		for rarity in data().rarity_luck.order:
			if candidates.any(func(id): return data().artifacts[id].rarity == rarity):
				rarities.append(rarity)
				weights.append(float(weights_by_rarity.get(rarity, 0)))
		var rarity: String = str(rarities[Towers.weighted(rng, weights)])
		var pool: Array = candidates.filter(func(id): return data().artifacts[id].rarity == rarity)
		var chosen: String = str(pool[rng.randi_range(0, pool.size() - 1)])
		out.append(chosen)
		candidates.erase(chosen)
	return out

func armory_bonus(kind: String) -> int:
	var n: int = 0
	for id in _ids:
		var params: Dictionary = data().artifacts[id].params
		if params.get("armory_kind", "") == kind: n += int(params.get("unlock_slots", 0))
	return n

func castle_bonus() -> int:
	return int(param("S04", "castle_hp_add", 0))

func _sync_castle(heal: int = 0) -> void:
	var curse_mult: float = game.structures.modifier("castle") if game.structures != null else 1.0
	game.castle_max = maxi(1, roundi(float(game.spec.economy.start.castle_hp) * curse_mult) + castle_bonus())
	game.castle_hp = mini(game.castle_max, game.castle_hp + heal)

func mana_regen_mult() -> float:
	return float(param("S05", "mana_regen_mult", 1.0))

func merchant_price(base: float) -> int:
	if not has("C02") or base <= 0: return roundi(base)
	return maxi(int(param("C02", "min_price")), roundi(base * (1.0 - float(param("C02", "merchant_discount")))))

func graft_price(base: float) -> int:
	if not has("R01") or base <= 0.0: return roundi(base)
	var discount: float = minf(float(param("R01", "max_discount")), graft_bosses * float(param("R01", "graft_discount_per_boss")))
	return maxi(int(param("R01", "min_fee")), roundi(base * (1.0 - discount)))

func refund_rate(base: float) -> float:
	return clampf(maxf(base, float(param("R05", "tower_sell_refund", base))), 0.0, 1.0)

func tower_placed(tower) -> void:
	if bool(map_state.first_placed): return
	map_state.first_placed = true
	if has("C03"): map_state.bonus_tid = tower.tid

func attack_speed_mult(tower) -> float:
	return float(param("C03", "attack_speed_mult", 1.0)) if int(map_state.bonus_tid) == tower.tid else 1.0

func on_new_map() -> void:
	map_state = {"supply_used": false, "first_placed": false, "bonus_tid": -1, "pack_merchants": []}
	_changed()

func on_boss_defeated(boss_wave: int) -> bool:
	if not game.campaign.boss_wave(boss_wave): return false
	var key: String = "%d:%d" % [int(game.campaign.run.map_index), boss_wave]
	if key in bosses: return false
	bosses.append(key)
	if has("S03") and (game.structures == null or game.structures.raw_locked_slots() == 0): game.stones += int(param("S03", "boss_stones_unlocked"))
	if has("C04"): game.stones += int(param("C04", "boss_stones"))
	if has("R01"): graft_bosses += 1
	if has("R06"): game.castle_hp = mini(game.castle_max, game.castle_hp + int(param("R06", "castle_heal")))
	if has("E04"):
		reward_progress += 1
		if reward_progress >= int(param("E04", "bosses_per_reward")):
			reward_progress = 0
			reward_offers.append(roll("E04", int(param("E04", "offer_count"))))
	_changed(has("R01"))
	return true

func request_extra_reward() -> bool:
	if reward_offers.is_empty(): return false
	offer(reward_offers[0], "artifact:E04")
	return true

func claim_extra_reward(id: String, slot: int = -1, decline: bool = false) -> bool:
	if reward_offers.is_empty(): return false
	if not decline:
		if id not in reward_offers[0]: return false
		if not (replace(slot, id) if slot >= 0 else add(id)): return false
	reward_offers.pop_front()
	_changed()
	return true

func pack_extra_options(merchant: String) -> int:
	return int(param("R08", "extra_options", 0)) if merchant not in map_state.pack_merchants else 0

func pack_bought(merchant: String) -> void:
	# Track even without R08: acquiring/removing it cannot create another first offer.
	if merchant not in map_state.pack_merchants: map_state.pack_merchants.append(merchant)

func supply_options() -> Array:
	if not has("C01") or bool(map_state.supply_used): return []
	var pool: Array = param("C01", "rune_pool")
	var rng: RandomNumberGenerator = Towers.rng_for(int(game.campaign.run.seed), int(game.campaign.run.map_index), 101)
	var rune: String = str(pool[rng.randi_range(0, pool.size() - 1)])
	return [{"kind": "mana", "amount": param("C01", "mana")}, {"kind": "stones", "amount": param("C01", "stones")}, {"kind": "rune", "item": {"rune": rune, "grade": int(param("C01", "rune_grade")) if game.unlocks == null else game.unlocks.cap_rune(int(param("C01", "rune_grade"))), "grafts": {}}}]

func request_supply() -> bool:
	var options: Array = supply_options()
	if options.is_empty(): return false
	supply_requested.emit(options)
	return true

func choose_supply(index: int) -> bool:
	var options: Array = supply_options()
	if index < 0 or index >= options.size(): return false
	var option: Dictionary = options[index]
	if option.kind == "rune" and not game.store.put(option.item): return false
	if option.kind == "mana": game.mana += float(option.amount)
	if option.kind == "stones": game.stones += int(option.amount)
	map_state.supply_used = true
	_changed()
	return true

static func text(id: String, suffix: String) -> String:
	var key: String = "artifact_%s_%s" % [id, suffix]
	if not T.has(key): return id
	var values := {}
	if suffix == "desc":
		for param_key in data().artifacts.get(id, {}).get("params", {}):
			var value = data().artifacts[id].params[param_key]
			if value is int or value is float:
				values[param_key] = _number(float(value))
				values[str(param_key) + "_pct"] = _number(float(value) * 100.0)
	return T.t(key, values)

static func _number(value: float) -> String:
	var out := ("%.3f" % value).rstrip("0").rstrip(".")
	return out.replace(".", ",") if T.lang == "tr" else out

func tooltip(id: String) -> String:
	var out := text(id, "name") + "\n" + text(id, "desc")
	if not has(id): return out
	var state := ""
	match id:
		"C01": state = T.t("artifact_state_supply_used" if map_state.supply_used else "artifact_state_supply_ready")
		"C03":
			var tid := int(map_state.bonus_tid)
			var live: bool = game.towers.any(func(t): return is_instance_valid(t) and t.tid == tid)
			state = T.t("artifact_state_first_tower", {"n": tid}) if live else T.t("artifact_state_first_spent" if map_state.first_placed else "artifact_state_first_waiting")
		"R01": state = T.t("artifact_state_discount", {"n": _number(minf(float(param(id, "max_discount")), graft_bosses * float(param(id, "graft_discount_per_boss"))) * 100.0)})
		"R08": state = T.t("artifact_state_packs", {"n": map_state.pack_merchants.size()})
		"E04": state = T.t("artifact_state_reward", {"n": reward_progress, "total": int(param(id, "bosses_per_reward")), "pending": reward_offers.size()})
	var lex: String = preload("res://scripts/meta/spec_artifacts.gd").lexicon_line(game, id, data())      # F7 UA01
	return out + ("\n" + state if state != "" else "") + ("\n" + lex if lex != "" else "")

func serialize() -> Dictionary:
	return {"ids": ids(), "roll_serial": roll_serial, "rarity_luck": rarity_luck, "bosses": bosses.duplicate(), "graft_bosses": graft_bosses, "reward_progress": reward_progress, "reward_offers": reward_offers.duplicate(true), "map": map_state.duplicate(true)}

static func valid_ids(value: Variant) -> bool:
	if not value is Array or value.size() > int(data().slots): return false
	var seen: Array = []
	for id in value:
		if not id is String or not data().artifacts.has(id) or id in seen: return false
		seen.append(id)
	return true

static func _integer(value: Variant, minimum: int = 0) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= minimum

static func check_blob(blob: Variant) -> bool:
	if not blob is Dictionary or not valid_ids(blob.get("ids")): return false
	for key in ["roll_serial", "graft_bosses", "reward_progress"]:
		if not _integer(blob.get(key)): return false
	var luck: Variant = blob.get("rarity_luck", 0.0)
	if not (luck is float or luck is int) or not is_finite(float(luck)) or float(luck) < 0.0: return false
	if int(blob.reward_progress) >= int(data().artifacts.E04.params.bosses_per_reward): return false
	if not blob.get("bosses") is Array or not blob.get("reward_offers") is Array: return false
	var seen: Array = []
	for boss in blob.bosses:
		if not boss is String or boss in seen: return false
		var parts: PackedStringArray = boss.split(":")
		if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or int(parts[0]) < 1 or int(parts[1]) <= 0 or int(parts[1]) % 5 != 0: return false
		seen.append(boss)
	if int(blob.graft_bosses) > seen.size(): return false
	for offered in blob.reward_offers:
		if not valid_ids(offered) or offered.size() > int(data().artifacts.E04.params.offer_count): return false
	var m: Variant = blob.get("map")
	if not m is Dictionary or not m.get("supply_used") is bool or not m.get("first_placed") is bool or not _integer(m.get("bonus_tid"), -1) or not m.get("pack_merchants") is Array: return false
	if not m.first_placed and int(m.bonus_tid) != -1: return false
	seen = []
	for merchant in m.pack_merchants:
		if not merchant is String or merchant.is_empty() or merchant in seen: return false
		seen.append(merchant)
	return true

func restore(blob: Dictionary = {}) -> void:
	_ids = blob.get("ids", []).duplicate()
	roll_serial = int(blob.get("roll_serial", 0))
	rarity_luck = float(blob.get("rarity_luck", 0.0))
	bosses = blob.get("bosses", []).duplicate()
	graft_bosses = int(blob.get("graft_bosses", 0))
	reward_progress = int(blob.get("reward_progress", 0))
	reward_offers = blob.get("reward_offers", []).duplicate(true)
	map_state = blob.get("map", {"supply_used": false, "first_placed": false, "bonus_tid": -1, "pack_merchants": []}).duplicate(true)
	map_state.bonus_tid = int(map_state.bonus_tid)
	game.campaign.run.carry.artifacts = ids()
	sync_effects()
	_sync_castle()
