extends RefCounted
## One data registry, one persistent transaction/decision protocol for optional map content.
const T = preload("res://ui/i18n.gd")
const Towers = preload("res://scripts/towers.gd")
const Packs = preload("res://scripts/packs.gd")
const Dressing = preload("res://scripts/structure_dressing.gd")
const Artifacts = preload("res://scripts/artifacts.gd")
const HRP_ICON := "rune_light_g5"     # temporary: an existing Penpot export until the hrp icon is designed
static var _data: Dictionary = {}
var game
var dressing
var local_meta: Dictionary = {"bosses": {}, "shown": [], "decision": {}}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = preload("res://scripts/data_override.gd").load_json("res://data/structures_v1.json")
	return _data

static func reset_data() -> void:
	_data = {}

## Optional progression rules are additive fractional growth of the base value.
## Map/camp are one-based, cave depth is zero-based. Missing rules are identity.
static func scaled_value(base: float, rule: Dictionary, map_index: int, camp: int, depth: int) -> int:
	var growth: float = 1.0 + float(rule.get("per_map", 0.0)) * maxi(0, map_index - 1) + float(rule.get("per_camp", 0.0)) * maxi(0, camp - 1) + float(rule.get("per_depth", 0.0)) * maxi(0, depth)
	var value: int = roundi(base * maxf(0.0, growth))
	return clampi(value, int(rule.get("min", 0)), int(rule.get("max", 2147483647)))

func progress() -> Dictionary:
	var wave: int = maxi(1, int(game.wave) + (1 if game.wave_state == "build" else 0))
	return {"map": int(game.campaign.run.map_index), "camp": int(game.camps.owner(wave)) + 1}

func _scaled(base: float, rule: Dictionary, depth: int) -> int:
	var p: Dictionary = progress()
	return scaled_value(base, rule, int(p.map), int(p.camp), depth)

## Both wallets are quoted separately, and the transaction and decision view use this quote.
func costs(kind: String, depth: int = 0) -> Dictionary:
	var rules: Dictionary = data().get("progression", {})
	var out: Dictionary = {"mana": 0.0, "stones": 0}
	if kind == "tribe": out.stones = _scaled(float(data().tribe.stones_cost), rules.get("tribe_stones_cost", {}), depth)
	if kind == "cave" and depth >= 0 and depth < data().cave.depth_costs.size():
		out.mana = float(_scaled(float(data().cave.depth_costs[depth]), rules.get("cave_mana_cost", {}), depth))
		var stone_costs: Array = data().cave.get("depth_stones_costs", [])
		if not stone_costs.is_empty():
			out.stones = _scaled(float(stone_costs[mini(depth, stone_costs.size() - 1)]), rules.get("cave_stones_cost", {}), depth)
	return out

func reward_config(kind: String, depth: int = 0) -> Dictionary:
	var cfg: Dictionary = data().rewards[kind].duplicate(true)
	var rules: Dictionary = data().get("progression", {}).get("rewards", {}).get(kind, {})
	if rules.is_empty(): return cfg
	for key in ["amount", "grade", "tier"]:
		if cfg.has(key) and not rules.get(key, {}).is_empty():
			var scaled: int = _scaled(float(cfg[key]), rules[key], depth)
			if key in ["grade", "tier"]: scaled = clampi(scaled, 1, 5)
			# Preserve the JSON-loaded scalar type when a zero rule is identity.
			if float(scaled) != float(cfg[key]): cfg[key] = scaled
	if kind == "rune" and cfg.has("grade") and game.unlocks != null and int(cfg.grade) > game.unlocks.rune_grade_cap():
		cfg.grade = game.unlocks.rune_grade_cap()        # F4: rune grade cap (Grace DR13/DR14)
	if cfg.has("rarity") and not rules.get("rarity", {}).is_empty():
		var rarities: Array = Towers.data().rarities.keys()
		var rank: int = clampi(_scaled(float(rarities.find(str(cfg.rarity)) + 1), rules.get("rarity", {}), depth), 1, rarities.size())
		cfg.rarity = str(rarities[rank - 1])
	return cfg

## Depth-specific pools are optional. The final authored pool repeats at later depths.
func reward_pool(kind: String, depth: int = 0) -> Array:
	var by_depth: Array = data().get("pools_by_depth", {}).get(kind, [])
	if not by_depth.is_empty(): return by_depth[clampi(depth, 0, by_depth.size() - 1)]
	var pool: Array = data().pools.get(kind, [])
	# Caravans can also leave a relic token (converted to a real offer in _grant). Artifacts are always on.
	if kind == "caravan" and game.unlocks != null and not game.unlocks.artifacts_open(): return pool   # VN3-1b: relics locked
	if kind == "caravan": return pool + [{"kind": "artifact_token", "weight": Artifacts.source_config("caravan").reward_weight}]
	return pool

## One roll's public expectation, never its hidden seeded outcome. Item fields are counts.
## Trap mana loss is conservative: runtime clips losses at the wallet's zero boundary.
func expected_rewards(kind: String, depth: int = 0) -> Dictionary:
	var out: Dictionary = {"mana": 0.0, "stones": 0.0, "rune": 0.0, "body": 0.0, "trap": 0.0, "empty": 0.0, "artifact_token": 0.0}
	var pool: Array = [{"kind": kind, "weight": 1.0}] if data().rewards.has(kind) else reward_pool(kind, depth)
	var total: float = 0.0
	for entry in pool:
		if entry is Dictionary: total += maxf(0.0, float(entry.weight))
	if total <= 0.0: return out
	for entry in pool:
		var reward_kind: String = str(entry.kind)
		var probability: float = maxf(0.0, float(entry.weight)) / total
		var cfg: Dictionary = reward_config(reward_kind, depth)
		if reward_kind in ["mana", "stones"]: out[reward_kind] += probability * float(cfg.amount)
		elif reward_kind == "stones_quote":
			# VN3-2b: the removed passive reward's replacement — its expected value IS Mana Stones.
			out.stones += probability * float(_quote_stones(cfg))
		elif reward_kind == "trap":
			# a caravan trap costs mana; a cave trap burns the carried bag instead (callers weigh out.trap)
			if kind != "cave": out.mana -= probability * float(cfg.amount)
			out.trap += probability
		else: out[reward_kind] += probability
	return out

func _cost_text(quote: Dictionary) -> String:
	var parts: Array[String] = []
	if float(quote.mana) > 0.0: parts.append(T.t("structure_cost", {"n": int(quote.mana)}))
	if int(quote.stones) > 0: parts.append(T.t("structure_stones_cost", {"n": int(quote.stones)}))
	return " / ".join(parts)

## Future artifacts set campaign.run.modifiers[feature] = true. No artifact engine is implied.
static func feature_active(feature: String, modifiers: Dictionary = {}) -> bool:
	return bool(modifiers.get(feature, data().get(feature, {}).get("enabled", false)))

func feature_enabled(feature: String) -> bool:
	return feature_active(feature, game.campaign.run.get("modifiers", {}))

func is_seraph(p: Dictionary) -> bool:
	var saved: Dictionary = game.world_rt.content.get(str(p.id), {}) if game.world_rt != null else {}
	return feature_enabled("seraph") and bool(saved.get("seraph", p.get("seraph", false)))

func _init(g) -> void:
	game = g

func setup() -> void:
	local_meta = {"bosses": {}, "shown": [], "decision": {}}
	dressing = Dressing.new()
	dressing.setup(game)
	meta()
	for p in game.map.get("pois", []):
		if data().kinds.has(str(p.kind)): state(str(p.id))
	refresh()

func dispose() -> void:
	if is_open(): game.set_menu_pause(false, "structure")
	if dressing != null: dressing.dispose()

func meta() -> Dictionary:
	if game.world_rt == null: return local_meta
	if not game.world_rt.content.has("_structures"):
		game.world_rt.content["_structures"] = {"bosses": {}, "shown": [], "decision": {}}
	return game.world_rt.content._structures

func poi(id: String) -> Dictionary:
	for p in game.map.get("pois", []):
		if str(p.id) == id and data().kinds.has(str(p.kind)): return p
	return {}

func state(id: String) -> Dictionary:
	if game.world_rt == null or poi(id).is_empty(): return {}
	if not game.world_rt.content.has(id):
		game.world_rt.content[id] = {"used": false, "vanished": false, "seraph": bool(poi(id).get("seraph", false)), "seraph_result": "", "rights": int(data().seraph.normal_rights), "depth": 0, "paid": false, "offers": [], "pending": [], "history": []}
	return game.world_rt.content[id]

func is_open() -> bool:
	return not meta().decision.is_empty()

func at_cell(cell: Vector2i) -> String:
	if dressing == null: return ""
	return dressing.at_cell(cell)

func refresh() -> void:
	if dressing != null: dressing.refresh()
	if game.hud != null and game.hud.structure_decision != null:
		game.hud.structure_decision.refresh()

func _changed() -> void:
	if game.meta != null: game.meta.settle_pois()     # F3: POI pity, once per completed POI
	refresh()
	game.changed.emit()

func _open(d: Dictionary) -> void:
	if game.hud != null and game.hud.menu_open: game.hud.close_menu()
	meta().decision = d
	game.set_menu_pause(true, "structure")
	_changed()

func _close() -> void:
	meta().decision = {}
	game.set_menu_pause(false, "structure")
	_changed()
	# The final camp's reveal is resolved before the normal map transition.
	if game.wave_state == "build" and game.wave >= game.camps.last_wave():
		game.complete_map()

func restore() -> void:
	if is_open(): game.set_menu_pause(true, "structure")
	refresh()

func hidden_candidates(exclude: String = "") -> Array:
	var out: Array = []
	for p in game.map.get("pois", []):
		if not data().kinds.has(str(p.kind)) or str(p.id) == exclude or game.cell_visible(p.cell): continue
		var s := state(str(p.id))
		if not s.used and not s.vanished and str(p.id) not in meta().shown: out.append(p)
	return out

func _rng(id: String, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%s/%s/structures_v1" % [game.seed_value, id, stream])
	return rng

## Narrative has its own immutable stream; UI refreshes never consume reward/combat RNG.
func story(voice: String, moment: String, identity: String = "", args: Dictionary = {}) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%s/%s/%s/%s/story_v1" % [game.campaign.run.seed, game.seed_value, identity, voice, moment])
	return T.t("story_%s_%s_%d" % [voice, moment, rng.randi_range(0, 1)], args)

## M03: after a sacred offer the voice reacts to the choice (take / replace / decline) as a short line; it never holds
## the flow with an extra panel (boss rewards, caravans and the map transition continue at once).
func _artifact_outcome(d: Dictionary, outcome: String) -> void:
	if not d.has("merchant"):
		var identity := "%s/%s/%s/%s" % [d.get("source", ""), d.get("poi", d.get("boss", "")), d.ids, d.get("picked", "")]
		game.notify(story("relic", outcome, identity, {"name": Artifacts.text(str(d.get("picked", "")), "name")}))
	_finish_artifact(d)

func _offers(id: String, stream: String) -> Array:
	var candidates := hidden_candidates(id)
	var rng := _rng(id, stream)
	# Shuffle locally, then stable distinct-kind priority. Never touch the shared world/combat RNG.
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var hold = candidates[i]; candidates[i] = candidates[j]; candidates[j] = hold
	var picked: Array = []
	var kinds: Array = []
	for p in candidates:
		if p.kind not in kinds:
			picked.append(str(p.id)); kinds.append(p.kind)
		if picked.size() >= int(data().reveal.offered): break
	for p in candidates:
		if picked.size() >= int(data().reveal.offered): break
		if str(p.id) not in picked: picked.append(str(p.id))
	for target in picked:
		meta().shown.append(target)
	return picked

func _queue_artifact_offer(id: String) -> void:
	var s := state(id)
	if not s.has("artifact_queue"): s["artifact_queue"] = []
	var source: String = str(poi(id).kind)
	var ids: Array = game.artifacts.roll(source, Artifacts.offer_count(source), int(s.depth))
	if not ids.is_empty(): (s.artifact_queue as Array).append(ids)

func _open_artifact(ids: Array, source: String, extra: Dictionary = {}) -> bool:
	var kept: Array = []
	for aid in ids:
		if Artifacts.known_ids().has(str(aid)) and not game.artifacts.has(str(aid)): kept.append(str(aid))
	if kept.is_empty() or game.artifacts == null: return false
	game.artifacts.offer(kept, source)
	var d: Dictionary = {"mode": "artifact", "ids": kept, "source": source, "phase": "pick", "picked": ""}
	for k in extra: d[k] = extra[k]
	_open(d)
	return true

func after_camp(boss_wave: int) -> bool:
	if game.world_rt == null or not game.campaign.boss_wave(boss_wave): return false
	var key := str(boss_wave)
	if meta().bosses.has(key): return is_open()
	var reveal_on: bool = feature_enabled("boss_reveal")
	var offers: Array = _offers("", "boss_" + key) if reveal_on else []
	var source: String = ""
	var camp: int = game.camps.owner(boss_wave) + 1
	for candidate in Artifacts.data().sources:
		if Artifacts.source_config(str(candidate)).get("camps", []).any(func(n): return int(n) == camp): source = str(candidate)
	# A boss with nothing to give (no reveal, no artifact source for its camp) leaves no record.
	if not reveal_on and source == "": return false
	var artifact_ids: Array = game.artifacts.roll(source) if source != "" else []
	meta().bosses[key] = {"offers": offers, "picked": "", "artifact_ids": artifact_ids, "artifact_done": false, "artifact_source": source}
	if not offers.is_empty():
		_open({"mode": "reveal", "boss": key, "offers": offers})
		return true
	if not artifact_ids.is_empty():
		return _open_artifact(artifact_ids, source, {"boss": key})
	return false

func _reveal(id: String) -> bool:
	var p := poi(id)
	if p.is_empty() or game.cell_visible(p.cell) or state(id).used: return false
	var cells = game.world_rt.vis.reveal_disk(Vector2(p.cell), float(data().reveal.radius))
	game.world_rt._on_revealed(cells)
	return true

func interact(id: String) -> bool:
	var p := poi(id)
	if is_open() or p.is_empty() or not game.cell_visible(p.cell) or not game.merchants.pending.is_empty(): return false
	var s := state(id)
	if s.used or s.vanished:
		game.notify(T.t("structure_seraph_loss" if s.vanished else "structure_used"))
		return false
	if is_seraph(p) and s.seraph_result == "":
		_open({"mode": "seraph", "poi": id})
	else:
		_enter(id)
	return true

func _tribe_offers(id: String) -> void:
	var s := state(id)
	s.offers = s.offers.filter(func(target):
		var q := poi(str(target))
		return not q.is_empty() and not game.cell_visible(q.cell) and not state(str(target)).used)
	if s.offers.is_empty() and int(s.rights) > 0: s.offers = _offers(id, "tribe_%d" % int(s.rights))

func _enter(id: String) -> void:
	var p := poi(id)
	var s := state(id)
	if p.kind == "tribe": _tribe_offers(id)
	if game.meta != null: game.meta.poi_roll(id)      # F3: one seeded hrp-card roll per POI instance
	_open({"mode": "structure", "poi": id})

func _curse_candidates() -> Array:
	var out: Array = []
	for id in data().curses:
		var c: Dictionary = data().curses[id]
		if game.structure_run.curses.count(id) >= int(c.max_stacks): continue
		if c.axis == "inventory":
			var limit: int = game.inventory_limit() - int(c.locked_slots)
			var safe: bool = limit >= 0 and game.unplaced_runes.is_empty() and game.craft.base == null and game.craft.output == null and game.craft.pending.is_empty()
			for i in range(maxi(0, limit), game.inventory.size()):
				if game.inventory[i] != null: safe = false
			if not safe: continue
		out.append(id)
	return out

func modifier(axis: String) -> float:
	var m := 1.0
	for id in game.structure_run.curses:
		var c: Dictionary = data().curses[id]
		if c.axis == axis: m *= float(c.get("multiplier", 1.0))
	return m

func raw_locked_slots() -> int:
	var n := 0
	for id in game.structure_run.curses:
		var c: Dictionary = data().curses[id]
		if c.axis == "inventory": n += int(c.locked_slots)
	return n

func locked_slots() -> int:
	return maxi(0, raw_locked_slots() - int(game.artifacts.param("S03", "inventory_unlock", 0)))

func seraph_text() -> String:
	var win: int = roundi(float(data().seraph.win_chance) * 100.0)
	return T.t("structure_seraph", {"win": win, "loss": 100 - win})

func curse_name(id: String) -> String:
	var cfg: Dictionary = data().curses[id]
	var n: int = int(cfg.locked_slots) if cfg.axis == "inventory" else roundi(absf(float(cfg.multiplier) - 1.0) * 100.0)
	return T.t("structure_curse_" + id, {"n": n})

func apply_curse(id: String) -> void:
	game.structure_run.curses.append(id)
	game.castle_max = maxi(1, roundi(float(game.spec.economy.start.castle_hp) * modifier("castle")) + game.artifacts.castle_bonus())
	game.castle_hp = mini(game.castle_hp, game.castle_max)
	game.store.invalidate()

func _altar_targets() -> Array:
	var out: Array = []
	if "blessing" not in data().altar.options: return out
	for i in game.inventory.size():
		var n = game.inventory[i]
		if n != null and not n.get("blessed", false): out.append({"inventory": i})
	for tower in game.towers:
		if tower.rune != null and not tower.rune.get("blessed", false): out.append({"tower": tower.tid})
	return out

func _target(t: Dictionary):
	if t.has("inventory"):
		var i := int(t.inventory)
		return game.inventory[i] if i >= 0 and i < game.inventory.size() else null
	for tower in game.towers:
		if tower.tid == int(t.get("tower", -1)): return tower.rune
	return null

func _roll_reward(id: String, ordinal: String, kind: String = "") -> Dictionary:
	var rng := _rng(id, ordinal)
	if kind == "":
		var pool: Array = reward_pool(str(poi(id).kind), int(state(id).depth))
		kind = str(pool[Towers.weighted(rng, pool.map(func(x): return x.weight))].kind)
	var out := {"kind": kind}
	var cfg: Dictionary = reward_config(kind, int(state(id).depth))
	if cfg.has("amount"): out.amount = int(cfg.amount)
	match kind:
		"rune":
			var ids: Array = game.unlocks.filter("rune", game.spec.runes.keys()) if game.unlocks != null else game.spec.runes.keys()
			out.item = {"rune": ids[rng.randi_range(0, ids.size() - 1)], "grade": int(cfg.grade), "grafts": {}}
		"body":
			# VN3-2b: structure body rewards deliver v2 bodies (grade = rolled rarity rank + 1, nearest
			# lower open rarity) — the removed passive reward pays its shop value instead (kind "stones_quote").
			var rank: int = maxi(0, Towers.data().rarities.keys().find(str(cfg.rarity)))
			var rng2 := Towers.rng_for(game.seed_value, int(rng.randi()), 5)
			out.item = Packs.roll_body(game, rng2, rank)
		"stones_quote":
			out.amount = _quote_stones(cfg)
	return out


## The Mana Stone amount that replaces one removed passive reward at this depth: the item's old shop value
## (base tower cost x quality multiplier of the depth-scaled tier; the removed kinds' own price multiplier
## was 1.0). Same quote as the save migration refund, see Packs.removed_value.
func _quote_stones(cfg: Dictionary) -> int:
	var Packs := preload("res://scripts/packs.gd")
	var tier := clampi(int(cfg.get("tier", 1)), 1, 5)
	return maxi(1, Packs.removed_value({"tier": tier}, game.economy.tower_cost(0, false)))

func _room(rewards: Array) -> bool:
	var runes := 0
	var bodies := 0
	for reward in rewards:
		match str(reward.kind):
			"rune": runes += 1
			"body": bodies += 1
	# VN3-2b: the passive reward is gone; its replacement ("stones_quote") needs no armory cell.
	return game.inv_free_slots() >= runes and game.armory_free_slots("tower") >= bodies and game.armory.count(null) >= bodies + game.merchants.reserved_slots()

func _grant(rewards: Array, id: String) -> void:
	for reward in rewards:
		match str(reward.kind):
			"mana": game.mana += int(reward.amount)
			"stones": game.stones += int(reward.amount)
			"trap": game.mana = maxf(0.0, game.mana - int(reward.amount))
			"rune": game.store.put(reward.item)
			"body":
				var item: Dictionary = reward.item
				if not Towers.is_v2_body(item):
					# VN3-2b: a legacy class item still bagged in an old save delivers its v2 body equivalent
					# (grade = its rarity rank + 1, nearest lower open rarity), never a dead class item.
					var rank: int = maxi(0, Towers.data().rarities.keys().find(str(item.get("rarity", "common"))))
					item = Packs.roll_body(game, Towers.rng_for(game.seed_value, int(str(reward.item).hash()), 5), rank)
				game.store.put_armory(item)
			"passive":
				# VN3-2b: a passive still bagged in an old save pays its shop value instead (never delivered).
				game.stones += Packs.removed_value(reward.item, game.economy.tower_cost(0, false))
			"artifact_token":
				_queue_artifact_offer(id)

## Leaving the cave (or reaching its floor) grants everything in the bag at once.
func _carry_out(id: String) -> void:
	var s := state(id)
	_grant(s.get("bag", []), id)
	s.bag = []
	s.used = true

func _spend_right(id: String) -> void:
	var s := state(id)
	s.rights = maxi(0, int(s.rights) - 1)
	if int(s.rights) == 0: s.used = true

## `story` (M03/QoL 2026-11-19) travels as its own line so the panel can set it apart from the outcome
## (rewards like "+480 mana"); it is never mixed into `lines`.
func _receipt(id: String, lines: Array, story := "", rewards: Array = []) -> void:
	_open({"mode": "receipt", "poi": id, "lines": lines, "story": story, "rewards": rewards.duplicate(true)})

func _reward_name(r: Dictionary) -> String:
	if r.has("item"):
		if r.kind == "rune": return "%s G%d" % [game.rl.rune_name(str(r.item.rune)), int(r.item.grade)]
		if r.kind == "passive":
			# VN3-2b: only an old save's bag can still hold one; it pays its shop value when granted.
			return T.t("structure_reward_stones_quote", {"n": Packs.removed_value(r.item, game.economy.tower_cost(0, false))})
		if Towers.is_v2_body(r.item):
			var bd: Dictionary = preload("res://scripts/bodies.gd").def(str(r.item.tower))
			return T.t("structure_reward_body") + " · %s G%d" % [str(bd.get("tr" if T.lang == "tr" else "en", r.item.tower)), int(r.item.grade)]
		return T.t("structure_reward_body") + " · " + T.t("class_" + str(r.item.tower))
	return T.t("structure_reward_" + str(r.kind), {"n": r.get("amount", "")})

## Seraph queues can contain the same candidate in two earned offers. Once owned,
## skip stale offers rather than reopening the completed decision.
func _open_queued_artifact(id: String) -> bool:
	var s: Dictionary = state(id)
	var queue: Array = s.get("artifact_queue", [])
	while not queue.is_empty():
		var ids: Array = queue.pop_front()
		s["artifact_queue"] = queue
		if _open_artifact(ids, str(poi(id).kind), {"poi": id}): return true
	return false

func _finish_artifact(d: Dictionary) -> void:
	if d.has("merchant"):
		game.merchants.leave(str(d.merchant))
		_close()
		return
	if d.has("boss"):
		var key := str(d.boss)
		if meta().bosses.has(key): meta().bosses[key].artifact_done = true
		_close()
		return
	if d.has("poi"):
		var id := str(d.poi)
		var s := state(id)
		if _open_queued_artifact(id): return
		if s.used: _close()
		else: _enter(id)
		return
	_close()

func _open_next_boss_artifact(key: String) -> void:
	var b: Dictionary = meta().bosses.get(key, {})
	var ids: Array = b.get("artifact_ids", [])
	if not ids.is_empty() and not bool(b.get("artifact_done", false)):
		if _open_artifact(ids, str(b.get("artifact_source", "boss")), {"boss": key}): return
	_close()

func choose(index: int) -> bool:
	if not is_open(): return false
	var d: Dictionary = meta().decision
	# A stored/open decision is not a second right to an already consumed POI.
	# Receipts remain valid after consumption so the player can acknowledge them.
	if d.mode in ["structure", "seraph"]:
		var target_id: String = str(d.get("poi", ""))
		if poi(target_id).is_empty(): return false
		var target_state := state(target_id)
		if target_state.used or target_state.vanished:
			game.notify(T.t("structure_seraph_loss" if target_state.vanished else "structure_used"))
			return false
	if d.mode == "receipt":
		# QoL (2026-11-19): a receipt's single action is its own gold Continue — it carries no option rows, so the
		# generic option guard below would always refuse it. Acknowledging = queued artifact, else enter / close.
		var rid: String = str(d.poi)
		if _open_queued_artifact(rid): return true
		if state(rid).used: _close()
		else: _enter(rid)
		return true
	var view := decision_view()
	if index < 0 or index >= view.options.size() or bool(view.options[index].get("disabled", false)): return false
	if d.mode == "structure" and bool(view.options[index].get("hrp", false)):
		return _choose_hrp(str(d.poi))
	if d.mode == "reveal":
		var id: String = str(d.offers[index])
		if not _reveal(id): return false
		meta().bosses[d.boss].picked = id
		_open_next_boss_artifact(str(d.boss))
		return true
	if d.mode == "artifact":
		if game.artifacts == null: return false
		if str(d.get("phase", "pick")) == "pick":
			var aid: String = str(d.ids[index])
			if game.artifacts.is_full():
				d.picked = aid; d.phase = "replace"; _changed(); return true
			if not (game.merchants.buy_artifact(str(d.merchant), str(d.offer_ids[index])) if d.has("merchant") else game.artifacts.add(aid)): return false
			d.picked = aid
			_artifact_outcome(d, "take")
			return true
		else:
			if not (game.merchants.buy_artifact(str(d.merchant), str(d.offer_ids[d.ids.find(d.picked)]), index) if d.has("merchant") else game.artifacts.replace(index, str(d.picked))): return false
			_artifact_outcome(d, "replace")
			return true
	var id: String = str(d.poi)
	var p := poi(id)
	var s := state(id)
	if d.mode == "seraph":
		if p.kind == "tribe":
			var quote: Dictionary = costs("tribe")
			if hidden_candidates(id).is_empty() or game.stones < int(quote.stones): return false
			game.stones -= int(quote.stones)
			s.paid = true
		# Exactly one immutable per-POI stream; persisted before any reward operation.
		if s.seraph_result == "":
			s.seraph_result = "win" if _rng(id, "seraph").randf() < float(data().seraph.win_chance) else "loss"
			s.rights = int(data().seraph.win_rights) if s.seraph_result == "win" else 0
		if s.seraph_result == "loss":
			s.used = true; s.vanished = true
			_receipt(id, [T.t("structure_seraph_loss")], story("seraph", "loss", id))
		else: _enter(id)
		return true
	match str(data().kinds[p.kind].handler):
		"tribe":
			var target: String = str(s.offers[index])
			var quote: Dictionary = costs("tribe")
			if not s.paid and game.stones < int(quote.stones): return false
			if not _reveal(target): return false
			if not s.paid:
				game.stones -= int(quote.stones); s.paid = true
			s.offers.remove_at(index)
			_spend_right(id)
			if not s.used: _tribe_offers(id)
			if s.offers.is_empty(): s.used = true
			if s.used: _close()
			else: _changed()
		"altar":
			var target: Dictionary = d.targets[index]
			var rune = _target(target)
			var curses := _curse_candidates()
			if rune == null or rune.get("blessed", false) or curses.is_empty(): return false
			var curse: String = str(curses[_rng(id, "curse_%d" % int(s.rights)).randi_range(0, curses.size() - 1)])
			if not game.rl.bless(rune): return false
			apply_curse(curse)
			for tower in game.towers:
				if target.has("tower") and tower.tid == int(target.tower): tower.set_rune(rune)
			game.store.invalidate()
			_spend_right(id)
			var altar_lines: Array = [T.t("structure_blessed"), curse_name(curse)]
			_queue_artifact_offer(id)
			altar_lines.append(T.t("structure_reward_artifact_token"))
			_receipt(id, altar_lines, story("altar", "blessed", id + "/" + game.recipe(rune)))
		"caravan", "cave", "runestone":
			var quote: Dictionary = costs(str(p.kind), int(s.depth))
			if game.mana < float(quote.mana) or game.stones < int(quote.stones): return false
			if s.pending.is_empty():
				var count: int = int(s.rights) if p.kind != "runestone" else 1
				for n in count:
					var kind: String = str(reward_pool("runestone", int(s.depth))[index]) if p.kind == "runestone" else ""
					s.pending.append(_roll_reward(id, "%s/%s/%s" % [int(s.depth), int(s.rights), n], kind))
			# the cave's bag must still fit when it is carried out, so it counts toward the room check
			if not _room(s.pending + (s.get("bag", []) if p.kind == "cave" else [])):
				game.notify(T.t("structure_full")); _changed(); return false
			game.mana -= float(quote.mana)
			game.stones -= int(quote.stones)
			var lines: Array = s.pending.map(func(r): return _reward_name(r))
			s.history.append({"depth": s.depth, "cost": float(quote.mana), "stone_cost": int(quote.stones), "rewards": s.pending.duplicate(true)})
			if p.kind == "cave":
				# crash rule: loot waits in the bag until you leave; a trap burns the whole bag and seals the cave
				if not s.has("bag"): s.bag = []
				if s.pending.any(func(r): return str(r.kind) == "trap"):
					lines = [T.t("structure_cave_collapse")]
					s.bag = []
					s.used = true
				else:
					(s.bag as Array).append_array(s.pending.filter(func(r): return str(r.kind) != "empty"))
					s.depth = int(s.depth) + 1
					if int(s.depth) >= data().cave.depth_costs.size(): _carry_out(id)
				s.pending = []
			else:
				_grant(s.pending, id)
				s.pending = []
			if p.kind == "caravan": s.used = true
			elif p.kind != "cave": _spend_right(id)
			var runestone_story := story("runestone", str(s.history.back().rewards[0].kind), id) if p.kind == "runestone" else ""
			_receipt(id, lines, runestone_story, s.pending)
		_:
			return false
	_changed()
	return true

func cancel() -> bool:
	if not is_open(): return false
	var d: Dictionary = meta().decision
	if d.mode in ["reveal", "receipt"]: return false
	if d.mode == "artifact":
		if str(d.get("phase", "pick")) == "replace":
			d.picked = ""; d.phase = "pick"; _changed(); return true
		_artifact_outcome(d, "decline")
		return true
	if d.mode == "structure" and poi(str(d.poi)).kind == "cave":
		_carry_out(str(d.poi))
		if _open_queued_artifact(str(d.poi)): return true
	_close()
	return true

## Public allowlisted view: reveal offers expose names only, never coordinates/IDs or hidden outcomes.
func decision_view() -> Dictionary:
	if not is_open(): return {}
	var d: Dictionary = meta().decision
	var out := {"title": T.t("structure_reveal"), "line": T.t("structure_reveal_line"), "options": [], "cancel": false, "archetype": "story"}
	if d.mode == "reveal":
		for id in d.offers:
			out.options.append({"label": T.t("structure_" + str(poi(str(id)).kind))})
		return out
	if d.mode == "artifact":
		out.cancel = true
		var identity := "%s/%s/%s/%s" % [d.get("source", ""), d.get("poi", d.get("boss", "")), d.ids, d.get("picked", "")]
		if not d.has("merchant"): out.story = story("altar" if d.get("source", "") == "altar" else "relic", "before", identity)
		out.archetype = "shop" if d.has("merchant") else ("relic" if str(d.get("phase", "pick")) == "pick" else "replace")
		if str(d.get("phase", "pick")) == "pick":
			out.title = T.t("merchant_artifact_keeper" if d.has("merchant") else "artifact_offer_title")
			out.confirm_text = T.t("artifact_buy" if d.has("merchant") else "artifact_take")
			out.cancel_text = T.t("artifact_decline")
			out.line = T.t("artifact_slots_full") if game.artifacts != null and game.artifacts.is_full() else T.t("artifact_single_offer" if d.ids.size() == 1 else "artifact_offer_line")
			if d.has("merchant"): out.line = T.t("merchant_keeper_line")
			for aid in d.ids:
				var rarity := str(Artifacts.catalog().get("artifacts", {}).get(str(aid), {}).get("rarity", ""))
				out.options.append({"label": T.t("artifact_" + str(aid) + "_name"), "cost": T.t("rarity_" + rarity), "reason": game.artifacts.tooltip(str(aid)), "icon": Artifacts.data().artifacts[aid].icon, "rarity": rarity})
				if d.has("merchant"):
					var offer_id: String = str(d.offer_ids[out.options.size() - 1])
					out.options.back().cost = T.t("structure_stones_cost", {"n": game.merchants.price_for(str(d.merchant), offer_id)})
					out.options.back().disabled = game.merchants.offer_reason(str(d.merchant), offer_id) != ""
		else:
			out.title = T.t("artifact_replace_title")
			out.line = T.t("artifact_replace_line", {"name": T.t("artifact_" + str(d.picked) + "_name")})
			for i in int(game.artifacts.ids().size()):
				var oid := str(game.artifacts.ids()[i])
				out.options.append({"label": T.t("artifact_" + oid + "_name"), "cost": str(i + 1), "reason": game.artifacts.tooltip(oid), "icon": Artifacts.data().artifacts[oid].icon, "rarity": str(Artifacts.catalog().get("artifacts", {}).get(oid, {}).get("rarity", ""))})
		return out
	var id: String = str(d.poi)
	var p := poi(id)
	var s := state(id)
	var quote: Dictionary = costs(str(p.kind), int(s.depth))
	out.title = T.t("structure_" + str(p.kind))
	out.line = T.t("structure_line_" + str(p.kind), {"mult": data().blessing.multiplier})
	out.cancel = d.mode != "receipt"
	if d.mode != "receipt" and p.kind in ["altar", "runestone"]:
		out.story = story(str(p.kind), "before", id)
	if d.mode == "structure" and s.seraph_result == "win":
		out.story = story("seraph", "win", id) + "\n" + str(out.get("story", ""))
	out.archetype = {"tribe": "story", "altar": "sacrifice", "cave": "depth", "caravan": "chance", "runestone": "pick"}.get(str(p.kind), "story")
	if d.mode == "seraph":
		out.archetype = "chance"
		out.line = seraph_text()
		out.story = story("seraph", "before", id)
		out.options.append({"label": T.t("structure_try"), "icon": "seal8", "disabled": p.kind == "tribe" and (hidden_candidates(id).is_empty() or game.stones < int(quote.stones)), "cost": _cost_text(quote) if p.kind == "tribe" else ""})
		return out
	if d.mode == "receipt":
		out.archetype = "receipt"
		out.line = "\n".join(d.lines)
		out.story = str(d.get("story", ""))
		# user 2026-11-19: rewards read as icon + coloured amount, not a plain "+480 mana" text line
		out.rewards = (d.get("rewards", []) as Array).map(func(r): return {"kind": str(r.get("kind", "")), "amount": r.get("amount", 0),
			"item": r.get("item", {}), "name": _reward_name(r)})
		out.confirm_text = T.t("structure_continue")
		# QoL (user 2026-11-19): the receipt's only action is the gold Continue button — the duplicate
		# option row reading the same "Devam et" is gone, so the panel carries exactly one button.
		return out
	match str(p.kind):
		"tribe":
			for target in s.offers:
				var q := poi(str(target))
				out.options.append({"label": T.t("structure_" + str(q.kind)), "cost": _cost_text(quote) if not s.paid else "", "icon": "icon_stone", "disabled": game.cell_visible(q.cell) or state(str(target)).used or (not s.paid and game.stones < int(quote.stones))})
		"altar":
			d.targets = _altar_targets()
			for target in d.targets:
				var rune = _target(target)
				out.options.append({"label": T.t("structure_target_inventory" if target.has("inventory") else "structure_target_tower", {"n": int(target.inventory) + 1 if target.has("inventory") else int(target.tower), "rune": game.rl.rune_name(str(rune.rune)), "grade": int(rune.grade)}), "cost": T.t("structure_curse_cost"), "icon": "rune_%s_g%d" % [rune.rune, int(rune.grade)], "disabled": _curse_candidates().is_empty()})
		"cave":
			# the bag: loot carried so far, granted only on leaving (a trap burns it)
			out.depth = int(s.depth) + 1
			out.bag = {"mana": 0, "stones": 0, "items": []}
			for r in s.get("bag", []):
				match str(r.get("kind", "")):
					"mana": out.bag.mana += int(r.get("amount", 0))
					"stones": out.bag.stones += int(r.get("amount", 0))
					_: out.bag.items.append(r)
			if int(s.depth) < data().cave.depth_costs.size():
				out.options.append({"label": T.t("structure_descend", {"n": int(s.depth) + 1}), "cost": _cost_text(quote), "icon": "icon_mana", "disabled": game.mana < float(quote.mana) or game.stones < int(quote.stones)})
		"caravan": out.options.append({"label": T.t("structure_search")})
		"runestone":
			if not s.pending.is_empty(): out.options.append({"label": T.t("structure_claim")})
			else:
				for kind in reward_pool("runestone", int(s.depth)):
					var cfg: Dictionary = reward_config(str(kind), int(s.depth))
					out.options.append({"label": T.t("structure_pick_" + str(kind)), "cost": ("+%d" % int(cfg.amount)) if kind in ["mana", "stones"] else ("G%d" % int(cfg.grade)), "icon": "icon_mana" if kind == "mana" else ("icon_stone" if kind == "stones" else "rune_fire_g%d" % clampi(int(cfg.get("grade", 1)), 1, 5)), "grade": clampi(int(cfg.get("grade", 1 + int(s.depth))), 1, 5)})
	# F3: the hrp card is one more alternative beside the structure's own options (they all stay).
	if d.mode == "structure" and game.meta != null and game.meta.poi_card_visible(id):
		var tribe_due: bool = p.kind == "tribe" and not s.paid
		var tq: Dictionary = costs("tribe") if tribe_due else {"mana": 0.0, "stones": 0}
		out.options.append({"label": T.t("hrp_card", {"n": int(game.meta.cfg().poi.quantity)}), "cost": _cost_text(tq) if tribe_due else "",
			"icon": HRP_ICON, "hrp": true, "disabled": tribe_due and game.stones < int(tq.stones)})
	return out


## Taking the hrp card consumes what this structure's own choice consumes (tribe: its stone price and a right;
## altar / runestone: a right; caravan: the caravan; cave: you leave with the bag), then the claim is written at once.
func _choose_hrp(id: String) -> bool:
	if game.meta == null or not game.meta.poi_card_visible(id): return false
	var s := state(id)
	match str(game.meta._kind_cfg(id).get("pays", "right")):
		"tribe_quote":
			var quote: Dictionary = costs("tribe")
			if not s.paid:
				if game.stones < int(quote.stones): return false
				game.stones -= int(quote.stones)
				s.paid = true
			_spend_right(id)
			if not s.used: _tribe_offers(id)
			if s.offers.is_empty(): s.used = true
		"caravan": s.used = true
		"leave": _carry_out(id)
		_: _spend_right(id)
	var n: int = game.meta.claim_poi(id)
	_receipt(id, [T.t("structure_reward_hrp", {"n": n})], "", [{"kind": "hrp", "amount": n}])
	return true

static func check_blob(run: Variant, world: Variant) -> String:
	if not run is Dictionary or not run.get("curses") is Array or not run.get("artifact_tokens") is Array: return "damaged structure run"
	for curse in run.curses:
		if not curse is String or not data().curses.has(curse) or run.curses.count(curse) > int(data().curses[curse].max_stacks): return "damaged curses"
	for token in run.artifact_tokens:
		if not token is Dictionary or not token.get("poi") is String or not _integer(token.get("map_seed")) or not _integer(token.get("depth")): return "damaged relic tokens"
	if not world is Dictionary: return "damaged structure world"
	if str(world.get("kind", "classic")) == "classic": return ""
	if not world.get("content") is Dictionary: return "damaged structure content"
	if not world.content.has("_structures"): return "missing structure metadata"
	for id in world.content:
		var s: Variant = world.content[id]
		if not s is Dictionary: return "damaged structure entry"
		if str(id) == "_structures":
			if not s.get("shown") is Array or not s.get("bosses") is Dictionary or not s.get("decision") is Dictionary: return "damaged structure decisions"
			for target in s.shown:
				if not target is String: return "damaged shown structure"
			for boss in s.bosses.values():
				if not boss is Dictionary or not boss.get("offers") is Array or not boss.get("picked") is String: return "damaged boss reveal"
			var d: Dictionary = s.decision
			if not d.is_empty():
				if d.get("mode") not in ["reveal", "seraph", "structure", "receipt", "artifact"]: return "unknown structure decision"
				if d.mode == "reveal":
					if not d.get("offers") is Array or not d.get("boss") is String: return "damaged reveal decision"
				elif d.mode == "artifact":
					if not d.get("ids") is Array or d.ids.is_empty() or not d.get("source") is String: return "damaged artifact decision"
					if d.get("phase") not in ["pick", "replace"]: return "damaged artifact decision"
					if d.get("phase") == "replace" and (not d.get("picked") is String or d.picked not in d.ids): return "damaged artifact replacement"
					if d.has("merchant") and (d.get("source") != "keeper" or not d.merchant is String or not d.get("offer_ids") is Array or d.offer_ids.size() != d.ids.size()): return "damaged keeper decision"
					for aid in d.ids:
						if not aid is String or not Artifacts.known_ids().has(aid): return "damaged artifact decision"
				else:
					if not d.get("poi") is String: return "damaged POI decision"
					if d.mode == "receipt" and not d.get("lines") is Array: return "damaged receipt"
		elif s.has("seraph_result"):
			if s.has("seraph") and not s.seraph is bool: return "damaged Seraph variant"
			for key in ["used", "vanished", "paid"]:
				if not s.get(key) is bool: return "damaged structure flags"
			if s.seraph_result not in ["", "win", "loss"]: return "damaged Seraph outcome"
			for key in ["rights", "depth"]:
				if not _integer(s.get(key)): return "damaged structure progress"
			if int(s.rights) > int(data().seraph.win_rights) or int(s.depth) > data().cave.depth_costs.size(): return "structure progress outside bounds"
			for key in ["offers", "pending", "history"]:
				if not s.get(key) is Array: return "damaged structure rewards"
			if s.has("artifact_queue"):
				if not s.get("artifact_queue") is Array: return "damaged artifact queue"
				for offer in s.artifact_queue:
					if not offer is Array or offer.is_empty(): return "damaged artifact queue"
					for aid in offer:
						if not aid is String or not Artifacts.known_ids().has(aid): return "damaged artifact queue"
			if s.has("bag") and not s.get("bag") is Array: return "damaged structure rewards"
			for reward in s.pending + s.get("bag", []):
				# VN3-2b: kind "passive" survives only inside old blobs' bags; it validates so the save loads and
				# pays its shop value when granted. No new roll produces it.
				if not reward is Dictionary or not (data().rewards.has(str(reward.get("kind", ""))) or str(reward.get("kind", "")) == "passive"): return "unknown structure reward"
				var kind: String = reward.kind
				if kind in ["mana", "stones", "trap", "stones_quote"] and not _integer(reward.get("amount")): return "damaged structure amount"
				if kind in ["rune", "passive", "body"] and not reward.get("item") is Dictionary: return "missing structure item"
				if kind == "passive" and not Towers.passive_ok(reward.item): return "damaged structure passive"
				if kind == "body" and not Towers.body_ok(reward.item): return "damaged structure body"
	var content: Dictionary = world.content
	var metadata: Dictionary = content.get("_structures", {})
	var refs: Array = []
	if not metadata.is_empty():
		refs.append_array(metadata.shown)
		for boss in metadata.bosses.values():
			refs.append_array(boss.offers)
			if boss.picked != "": refs.append(boss.picked)
		var decision: Dictionary = metadata.decision
		if not decision.is_empty():
			if decision.mode == "reveal":
				if not metadata.bosses.has(decision.boss) or decision.offers.is_empty(): return "damaged boss reference"
				refs.append_array(decision.offers)
			elif decision.mode == "artifact":
				if decision.has("poi"): refs.append(decision.poi)
				if decision.has("boss") and not metadata.bosses.has(str(decision.boss)): return "damaged boss reference"
			else: refs.append(decision.poi)
	for id in content:
		var entry: Dictionary = content[id]
		if entry.has("seraph_result"): refs.append_array(entry.offers)
	for id in refs:
		if not id is String or not content.has(id) or not content[id].has("seraph_result"): return "unknown structure reference"
	var active: Dictionary = metadata.get("decision", {})
	if active.get("mode") in ["structure", "seraph"]:
		var entry: Dictionary = content[active.poi]
		if entry.used or entry.vanished: return "spent structure decision"
	return ""

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= 0.0
