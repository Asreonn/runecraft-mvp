extends RefCounted
## Run-owned artifacts. Combat behaviour is supplied separately by task B.
## All tuning is provisional and comes from artifacts_v1.json.
signal offer_requested(ids: Array, source: String)
signal changed()
signal supply_requested(options: Array)

const T = preload("res://ui/i18n.gd")
const Towers = preload("res://scripts/towers.gd")
static var _data: Dictionary = {}
static var _ctx: WeakRef = null      # the live game, so static text() can pick the roads_v1 wording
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
		var v3rows: Dictionary = preload("res://scripts/v3_artifacts.gd").catalogue_rows()   # run v3 ids (v3_only)
		for id in v3rows:
			if not _data.artifacts.has(id): _data.artifacts[id] = v3rows[id]
	return _data

## Catalog helpers used by the reward flow (structures.gd, task C); same data as data().
static func catalog() -> Dictionary:
	return data()

static func known_ids() -> Array:
	return data().get("artifacts", {}).keys()

static func slot_count() -> int:
	return int(data().get("slots", 8))

func is_full() -> bool:
	return belt_size() >= slot_limit()

func belt_size() -> int:
	return _ids.size() + game.structure_run.curses.size()

func belt_ids() -> Array:
	return _ids + game.structure_run.curses

func belt_slots() -> Array:
	var curses: Array = game.structure_run.curses
	var slots := _ids.duplicate()
	var usable := maxi(slot_limit(), belt_size())
	while slots.size() < usable - curses.size():
		slots.append("")
	slots.append_array(curses)
	while slots.size() < slot_count():
		slots.append("")
	return slots

func lowest_rarity_slot() -> int:
	var slot := -1
	var rank: int = data().rarity_luck.order.size()
	for i in _ids.size():
		var current: int = data().rarity_luck.order.find(data().artifacts[_ids[i]].rarity)
		if current < rank:
			slot = i
			rank = current
	return slot

## F4: usable slots this run (Grace DA02–DA08); relics already carried above it are kept.
func slot_limit() -> int:
	if game != null and preload("res://scripts/run_v3.gd").active(game): return slot_count()   # run v3: all open (K37)
	return slot_count() if game == null or game.unlocks == null else mini(slot_count(), int(game.unlocks.artifact_slot_limit()))

func _init(g) -> void:
	game = g
	if g != null: _ctx = weakref(g)

static func _ctx_roads() -> bool:
	var g = _ctx.get_ref() if _ctx != null else null
	return g != null and g.get("camps") != null and bool(g.camps.roads_v1)

func ids() -> Array:
	return _ids.duplicate()

func has(id: String) -> bool:
	return id in _ids

func param(id: String, key: String, default = null):
	if not has(id):
		return default
	var v = data().artifacts[id].params.get(key, default)
	if preload("res://scripts/run_v3.gd").active(game):
		var o = preload("res://scripts/v3_artifacts.gd").param_override(id, key)
		if o != null: v = o                                              # run v3 numbers of a kept artifact
	return preload("res://scripts/meta/spec_artifacts.gd").scale(game, _ids, id, key, v)   # F7 UA05

func _changed(refresh_effects: bool = false) -> void:
	if game.get("runlog") != null: game.runlog.add("relics", {"ids": ids()})
	if refresh_effects:
		# Prices/craft/tower cards are cached by the existing item revisions.
		game.store.invalidate()
		for tower in game.towers: tower.ui_version += 1
	game.campaign.run.carry.artifacts = ids()
	if preload("res://scripts/run_v3.gd").active(game) and game.has_method("sync_build"): game.sync_build()   # v3 artifact mods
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
	if not data().artifacts.has(id) or has(id) or is_full() or not legendary_room(id): return false
	_ids.append(id)
	preload("res://scripts/meta/spec_artifacts.gd").note_acquired(game, id)      # F7 UA03
	_sync_castle(int(data().artifacts[id].params.get("castle_hp_add", 0)))
	game.audio.play("artifact.gain")
	_changed(true)
	preload("res://scripts/v3_artifacts.gd").on_artifact_added(game, id)
	return true

func replace(slot: int, id: String) -> bool:
	if not is_full() or slot < 0 or slot >= _ids.size() or not data().artifacts.has(id) or has(id) or not legendary_room(id, slot): return false
	var old_id := str(_ids[slot])
	_ids[slot] = id
	if old_id == "N18":
		map_state.erase("roadside_discoveries")
		map_state.erase("trade_favours")
	preload("res://scripts/meta/spec_artifacts.gd").note_acquired(game, id)      # F7 UA03
	_sync_castle(int(data().artifacts[id].params.get("castle_hp_add", 0)))
	game.audio.play("artifact.gain")
	_changed(true)
	preload("res://scripts/v3_artifacts.gd").on_artifact_added(game, id)
	return true

## Player discard from the relic belt (user 2026-11-27: "hover ile okuyup gerekirse çöpe at"): the relic is gone for
## this run, nothing is refunded. UI: ui/hud_armory.gd (click a relic → trash, second click confirms).
func discard(id: String) -> bool:
	if not has(id): return false
	if game.structures != null and game.structures.meta().decision.get("mode") == "curse_replace": return false
	return remove(id)

## Internal test/sacrifice hook. Never connected to player UI, sales or drags.
func remove(id: String) -> bool:
	if not has(id): return false
	_ids.erase(id)
	if id == "N18":
		map_state.erase("roadside_discoveries")
		map_state.erase("trade_favours")
	_sync_castle()
	_changed(true)
	return true

func on_curses_changed() -> void:
	_sync_castle()
	_changed(true)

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
	var bm = game.get("mods") if game != null else null
	var luck_v: float = rarity_luck + (bm.flat("artifact_luck") if bm != null else 0.0)      # ST3 Lucky Dig / Select Archive
	var out := shift_rarity_weights(base, luck_v)
	if bm != null and bm.any("artifact_common_weight") and out.has("common") and out.values().filter(func(v): return float(v) > 0.0).size() > 1:
		out.common = float(out.common) * bm.value("artifact_common_weight", 1.0)
	return out


static func shift_rarity_weights(base: Dictionary, luck_value: float) -> Dictionary:
	var out: Dictionary = base.duplicate()
	var luck: Dictionary = data().rarity_luck
	var tiers: Array = luck.order.filter(func(r): return float(base.get(r, 0)) > 0.0)
	var fraction: float = minf(luck_value * float(luck.transfer_per_luck), float(luck.max_transfer))
	# Move original mass once, simultaneously; disabled tiers never receive weight.
	for i in maxi(0, tiers.size() - 1):
		var amount: float = float(base[tiers[i]]) * fraction
		out[tiers[i]] = float(out[tiers[i]]) - amount
		out[tiers[i + 1]] = float(out[tiers[i + 1]]) + amount
	return out

## User 2026-11-27 ("artefaktları kazanmak zor, hiç test edemedim"): a rarity the account has not unlocked yet no
## longer silently empties an offer; its weight drops to the nearest unlocked tier below (else above). The final
## boss's rare+ pool was empty for a common-only account, so its offer never opened.
func _open_weights(w: Dictionary) -> Dictionary:
	if game == null or game.unlocks == null:
		return w
	var order: Array = data().rarity_luck.order
	var open: Array = order.filter(func(r): return game.unlocks.artifact_rarity_open(str(r)))
	if open.is_empty():
		return w
	var out := w.duplicate()
	for i in order.size():
		var r: String = str(order[i])
		if r in open or float(out.get(r, 0.0)) <= 0.0:
			continue
		var to := ""
		for j in range(i - 1, -1, -1):
			if str(order[j]) in open:
				to = str(order[j]); break
		if to == "":
			for j in range(i + 1, order.size()):
				if str(order[j]) in open:
					to = str(order[j]); break
		out[to] = float(out.get(to, 0.0)) + float(out[r])
		out[r] = 0.0
	return out


func _is_roads() -> bool:
	return game != null and game.get("camps") != null and bool(game.camps.roads_v1)

func roll(source: String, count: int = -1, depth: int = 0) -> Array:
	if count < 0: count = offer_count(source)
	if count <= 0 or source_config(source).is_empty(): return []
	if game.unlocks != null and not game.unlocks.artifacts_open(): return []     # VN3-1b: relics locked until unlocked
	var weights_by_rarity: Dictionary = _open_weights(rarity_weights(source, depth))
	var candidates: Array = data().artifacts.keys()
	candidates.sort()
	var roads := _is_roads()
	candidates = candidates.filter(func(id): return not bool(data().artifacts[id].get("v3_only", false)) and not has(str(id)) and (roads or not bool(data().artifacts[id].get("roads_only", false))) and source in data().artifacts[id].get("sources", []) and float(weights_by_rarity.get(data().artifacts[id].rarity, 0)) > 0.0 and (game.unlocks == null or game.unlocks.artifact_rarity_open(str(data().artifacts[id].rarity))) and (game.unlocks == null or game.unlocks.artifact_group_open(group_of(str(id)))) and (str(data().artifacts[id].rarity) != "legendary" or legendary_room(str(id))))     # F4 rarities; ST3 relic families + legendary limit
	# hash-mixed seed (2026-11-27): the linear seed + serial*104729 stream of Towers.rng_for gave consecutive offers
	# correlated first draws (a 7σ rarity skew once the sampling order shifted); still deterministic per run/serial
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(game.campaign.run.seed), roll_serial, source])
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
	# A source whose own pool cannot fill the offer (locked rarities / relic families) tops up from its fallback
	# source (data "fallback", e.g. boss_final -> boss), never repeating a relic.
	var fb := str(source_config(source).get("fallback", ""))
	if out.size() < count and count <= offer_count(source) and fb != "" and fb != source:
		for id in roll(fb, count + out.size(), depth):
			if out.size() >= count: break
			if not out.has(id): out.append(id)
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
	var base_hp: float = float(preload("res://scripts/v3_artifacts.gd").castle_max_hp(game)) if preload("res://scripts/run_v3.gd").active(game) else float(game.spec.economy.start.castle_hp)
	game.castle_max = maxi(1, roundi(base_hp * curse_mult) + castle_bonus())
	game.castle_hp = mini(game.castle_max, game.castle_hp + heal)

func mana_regen_mult() -> float:
	return float(param("S05", "mana_regen_mult", 1.0))

func wave_clear_mana_mult() -> float:
	if not has("S05") or game == null or game.passive_mana(): return 1.0
	return float(param("S05", "wave_clear_mult", 1.25))

func traveling_price(base: float) -> int:
	if not has("C02") or base <= 0: return roundi(base)
	var disc: float = float(param("C02", "traveling_discount", param("C02", "merchant_discount", 0.05))) if _is_roads() else float(param("C02", "merchant_discount", 0.05))
	return maxi(int(param("C02", "min_price", 1)), roundi(base * (1.0 - disc)))

func merchant_price(base: float, is_castle := false) -> int:
	if _is_roads() and is_castle:
		return roundi(base)
	return traveling_price(base)

func traveling_lifetime_bonus() -> int:
	return int(param("C02", "traveling_waves_add", 1)) if (_is_roads() and has("C02")) else 0

func mint_used_this_wave() -> int:
	if game == null: return 0
	return int(map_state.get("mint_used_wave", 0)) if int(map_state.get("mint_last_wave", -1)) == int(game.wave) else 0

func mint_remaining() -> int:
	if not has("N10"): return 0
	return maxi(0, int(param("N10", "max_per_wave", 4)) - mint_used_this_wave())

func mint_price() -> int:
	return int(param("N10", "base_mana", 14)) + mint_used_this_wave() * int(param("N10", "step_mana", 1))

func record_mint_use() -> void:
	var used := mint_used_this_wave() + 1
	map_state["mint_last_wave"] = int(game.wave) if game != null else 0
	map_state["mint_used_wave"] = used

## N18 Roadside Fortune (V2b): every road structure or traveling merchant discovered by exploration while N18 is held
## grants one Trade Favour (held max 3). Buying any merchant offer (never Mint) consumes one Favour for -30% (floor, min 1).
## Removing N18 clears its Favours.
func note_roadside_discovery(poi_id: String) -> void:
	if poi_id.is_empty() or not has("N18"): return
	if not map_state.has("roadside_discoveries") or not map_state.roadside_discoveries is Array:
		map_state["roadside_discoveries"] = []
	var arr: Array = map_state.roadside_discoveries
	if poi_id not in arr:
		arr.append(poi_id)
		var cap := maxi(0, int(param("N18", "max_favours", 3)))
		map_state["trade_favours"] = mini(cap, trade_favours() + 1)
		_changed(true)

func roadside_discovery_count() -> int:
	return (map_state.get("roadside_discoveries", []) as Array).size()

func trade_favours() -> int:
	if not has("N18"): return 0
	var cap := maxi(0, int(param("N18", "max_favours", 3)))
	return clampi(int(map_state.get("trade_favours", 0)), 0, cap)

func trade_favour_price(base_price: int) -> int:
	if base_price <= 0 or trade_favours() <= 0:
		return base_price
	var disc := clampf(float(param("N18", "discount", 0.30)), 0.0, 0.99)
	return maxi(1, floori(float(base_price) * (1.0 - disc) + 1e-9))

func consume_trade_favour() -> bool:
	var n := trade_favours()
	if n <= 0:
		return false
	map_state["trade_favours"] = n - 1
	_changed(true)
	return true

static func _collect_families(node, seen: Dictionary) -> void:
	if not node is Dictionary: return
	var r := str(node.get("rune", ""))
	if r != "": seen[r] = true
	if node.get("root_replacement") is Dictionary and not (node.root_replacement as Dictionary).is_empty():
		_collect_families(node.root_replacement, seen)
	var grafts = node.get("grafts", {})
	if grafts is Dictionary:
		for lst in grafts.values():
			if lst is Array:
				for child in lst:
					_collect_families(child, seen)

static func distinct_families(node) -> int:
	var seen := {}
	_collect_families(node, seen)
	return seen.size()

static func _collect_qualifying(node, root_family: String, min_grade: int, seen: Dictionary) -> void:
	if not node is Dictionary: return
	var r := str(node.get("rune", ""))
	var g := int(node.get("grade", 1))
	if r != "" and r != root_family and g >= min_grade:
		seen[r] = true
	if node.get("root_replacement") is Dictionary and not (node.root_replacement as Dictionary).is_empty():
		_collect_qualifying(node.root_replacement, root_family, min_grade, seen)
	var grafts = node.get("grafts", {})
	if grafts is Dictionary:
		for lst in grafts.values():
			if lst is Array:
				for child in lst:
					_collect_qualifying(child, root_family, min_grade, seen)

## N25 Elemental Covenant (V2b): an extra family beyond the root's counts only when a rune of that family in the
## tower's tree has grade >= max(2, root_grade - 1).
static func qualifying_extra_families(node) -> int:
	if not node is Dictionary: return 0
	var root_family := str(node.get("rune", ""))
	if root_family == "": return 0
	var root_grade := int(node.get("grade", 1))
	var min_grade := maxi(2, root_grade - 1)
	var seen := {}
	_collect_qualifying(node, root_family, min_grade, seen)
	return seen.size()

func covenant_damage_mult(tower) -> float:
	if not has("N25") or tower == null or tower.get("rune") == null: return 1.0
	var extra := qualifying_extra_families(tower.rune)
	if extra <= 0: return 1.0
	return 1.0 + minf(float(param("N25", "max_bonus", 0.40)), float(extra) * float(param("N25", "dmg_per_extra_family", 0.08)))

func _nearest_road_id(cell: Vector2i) -> int:
	if game == null or not game.map.has("road_net"): return -1
	var best_r := -1
	var best_d := 1e9
	for road in game.map.road_net.get("roads", []):
		var rid := int(road.id)
		for rc in road.get("principal", []):
			var d := Vector2(cell - Vector2i(rc)).length_squared()
			if d < best_d: best_d = d; best_r = rid
		for br in road.get("branches", []):
			for rc in br:
				var d := Vector2(cell - Vector2i(rc)).length_squared()
				if d < best_d: best_d = d; best_r = rid
	return best_r

func graft_price(base: float) -> int:
	if not has("R01") or base <= 0.0: return roundi(base)
	var discount: float = minf(float(param("R01", "max_discount")), graft_bosses * float(param("R01", "graft_discount_per_boss")))
	return maxi(int(param("R01", "min_fee")), roundi(base * (1.0 - discount)))

func refund_rate(base: float) -> float:
	return clampf(maxf(base, float(param("R05", "tower_sell_refund", base))), 0.0, 1.0)

func tower_placed(tower) -> void:
	if _is_roads():
		var rid := _nearest_road_id(tower.cell)
		if rid >= 0:
			if not map_state.has("road_bonus_tids") or not map_state.road_bonus_tids is Dictionary:
				map_state["road_bonus_tids"] = {}
			var rkey := str(rid)
			if not map_state.road_bonus_tids.has(rkey):
				map_state.road_bonus_tids[rkey] = tower.tid if has("C03") else -1
	if bool(map_state.first_placed): return
	map_state.first_placed = true
	if has("C03"): map_state.bonus_tid = tower.tid
	if has("V3S_EARLY_MASTER"):
		map_state["early_master_tid"] = tower.tid
		map_state["early_master_body_done"] = false
		map_state["early_master_rune_done"] = false

func attack_speed_mult(tower) -> float:
	if _is_roads():
		if not has("C03"): return 1.0
		var rm: Dictionary = map_state.get("road_bonus_tids", {})
		for v in rm.values():
			if int(v) == tower.tid:
				return float(param("C03", "roads_attack_speed_mult", 1.2))
		return 1.0
	return float(param("C03", "attack_speed_mult", 1.0)) if int(map_state.bonus_tid) == tower.tid else 1.0

func on_new_map() -> void:
	map_state = {"supply_used": false, "first_placed": false, "bonus_tid": -1, "pack_merchants": []}
	_changed()

func on_boss_defeated(boss_wave: int, camp_id := -1) -> bool:
	if camp_id < 0 and not game.campaign.boss_wave(boss_wave): return false
	var map_index: int = game.campaign.run.map_index
	var key := "%d:camp:%d" % [map_index, camp_id] if camp_id >= 0 else "%d:%d" % [map_index, boss_wave]
	if key in bosses: return false
	bosses.append(key)
	if has("S03") and (game.structures == null or game.structures.raw_locked_slots() == 0): game.stones += int(param("S03", "boss_stones_unlocked"))
	if has("C04"):
		if _is_roads() and camp_id >= 0 and camp_id < game.camps.camps.size():
			var att := int(game.camps.camps[camp_id].get("attacks_total", 1))
			game.stones += int(param("C04", "stones_per_attack", 2)) * maxi(1, att)
		else:
			game.stones += int(param("C04", "boss_stones"))
	if has("R01"): graft_bosses += 1
	if has("R06"): game.castle_hp = mini(game.castle_max, game.castle_hp + int(param("R06", "castle_heal")))
	if has("S02"): _charm_bag_rune(boss_wave if camp_id < 0 else 1000000 + camp_id)
	if has("E04"):
		reward_progress += 1
		if reward_progress >= int(param("E04", "bosses_per_reward")):
			reward_progress = 0
			reward_offers.append(roll("E04", int(param("E04", "offer_count"))))
	_changed(has("R01"))
	return true

## S02 Charm Bag (2026-11-27, was a duplicate of S01's armory slots): a camp boss drops one random rune from the
## open rune families (seeded per run + boss), capped to the account's grade cap; a full bag pays mana instead.
func _charm_bag_rune(boss_wave: int) -> void:
	var pool: Array = param("S02", "rune_pool", [])
	if game.unlocks != null:
		var open: Array = game.unlocks.filter("rune", pool)
		if not open.is_empty(): pool = open
	if pool.is_empty(): return
	var rng: RandomNumberGenerator = Towers.rng_for(int(game.campaign.run.seed), int(game.campaign.run.map_index) * 1000 + boss_wave, 202)
	var grade := int(param("S02", "boss_rune_grade", 1))
	if game.unlocks != null: grade = game.unlocks.cap_rune(grade)
	var rune := {"rune": str(pool[rng.randi_range(0, pool.size() - 1)]), "grade": grade, "grafts": {}}
	if game.store != null and game.store.put(rune):
		game.notify_key("artifact_charm_rune", T.t("artifact_charm_rune", {"rune": game.rl.rune_name(rune.rune) if game.rl != null else rune.rune, "g": grade}))
	else:
		game.mana += float(param("S02", "full_bag_mana", 0))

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
	if game.unlocks != null:                         # user 2026-11-24: never a locked rune family from a reward
		var open: Array = game.unlocks.filter("rune", pool)
		if not open.is_empty():
			pool = open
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

## Card text (reward cards): the short "artifact_<id>_short" line when it exists, else the full description.
static func card_text(id: String) -> String:
	return text(id, "short") if T.has("artifact_%s_short" % id) else text(id, "desc")

static func text(id: String, suffix: String) -> String:
	var key: String = "artifact_%s_%s" % [id, suffix]
	if not T.has(key): return id
	if suffix in ["desc", "short"] and T.has(key + "_roads") and _ctx_roads():
		key += "_roads"          # Stage E: relics whose effect is retargeted on roads_v1 maps describe that effect
	var values := {}
	if suffix in ["desc", "short"]:
		var params: Dictionary = data().artifacts.get(id, {}).get("params", {})
		var g = _ctx.get_ref() if _ctx != null else null
		var v3 := preload("res://scripts/run_v3.gd").active(g)
		for param_key in params:
			var value = params[param_key]
			if v3:
				var override = preload("res://scripts/v3_artifacts.gd").param_override(id, str(param_key))
				if override != null: value = override
			if g != null and g.get("artifacts") != null and g.artifacts.has(id) and not data().artifacts.get(id, {}).get("v3_only", false):
				value = preload("res://scripts/meta/spec_artifacts.gd").scale(g, g.artifacts.ids(), id, str(param_key), value)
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
		"N18": state = T.t("artifact_state_favours", {"n": trade_favours(), "max": int(param(id, "max_favours", 3))})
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

static func check_blob(blob: Variant, roads_v1 := false) -> bool:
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
		if parts.size() == 3 and roads_v1:
			if not parts[0].is_valid_int() or int(parts[0]) < 1 or parts[1] != "camp" or not parts[2].is_valid_int() or int(parts[2]) < 0: return false
		elif parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or int(parts[0]) < 1 or int(parts[1]) <= 0 or (not roads_v1 and int(parts[1]) % 5 != 0): return false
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
	if m.has("mint_used_wave") and not _integer(m.mint_used_wave, 0): return false
	if m.has("mint_last_wave") and not _integer(m.mint_last_wave, -1): return false
	if m.has("roadside_discoveries"):
		if not m.roadside_discoveries is Array: return false
		for pid in m.roadside_discoveries:
			if not pid is String or pid.is_empty(): return false
	if m.has("trade_favours"):
		if not _integer(m.trade_favours, 0) or int(m.trade_favours) > int(data().artifacts.N18.params.max_favours): return false
	if m.has("road_bonus_tids"):
		if not m.road_bonus_tids is Dictionary: return false
		for rk in m.road_bonus_tids:
			if not _integer(m.road_bonus_tids[rk], -1): return false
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
	if map_state.has("mint_used_wave"): map_state["mint_used_wave"] = int(map_state.mint_used_wave)
	if map_state.has("mint_last_wave"): map_state["mint_last_wave"] = int(map_state.mint_last_wave)
	if map_state.has("trade_favours"): map_state["trade_favours"] = int(map_state.trade_favours)
	if map_state.has("road_bonus_tids") and map_state.road_bonus_tids is Dictionary:
		for rk in map_state.road_bonus_tids.keys():
			map_state.road_bonus_tids[rk] = int(map_state.road_bonus_tids[rk])
	game.campaign.run.carry.artifacts = ids()
	sync_effects()
	_sync_castle()
