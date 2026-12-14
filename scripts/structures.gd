extends RefCounted
## One data registry, one persistent transaction/decision protocol for optional map content.
const RunV3 := preload("res://scripts/run_v3.gd")
const T = preload("res://ui/i18n.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Towers = preload("res://scripts/towers.gd")
const Packs = preload("res://scripts/packs.gd")
const Dressing = preload("res://scripts/structure_dressing.gd")
const Artifacts = preload("res://scripts/artifacts.gd")
const HRP_ICON := "rune_light_g5"     # temporary: an existing Penpot export until the hrp icon is designed
static var _data: Dictionary = {}
static var _curated: Dictionary = {}
var game
var dressing
var local_meta: Dictionary = {"bosses": {}, "shown": [], "decision": {}}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = preload("res://scripts/data_override.gd").load_json("res://data/structures_v1.json")
	return _data

static func curated_builds() -> Array:
	if _curated.is_empty():
		_curated = preload("res://scripts/data_override.gd").load_json("res://data/curated_builds_v1.json")
	return _curated.get("builds", [])

func _has_stage_e_structures() -> bool:
	return game != null and game.get("camps") != null and bool(game.camps.roads_v1) and (
		int(game.campaign.run.modifiers.get("roads_rev", 0)) >= preload("res://scripts/world/world_rules.gd").ROADS_STAGE_E)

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
	if kind == "watchtower": out.mana = float(data().get("watchtower", {}).get("mana_cost", 30))
	if kind == "cleanse": out.stones = _scaled(float(data().altar.cleanse_stones), rules.get("tribe_stones_cost", {}), depth)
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
	var out: Dictionary = {"mana": 0.0, "stones": 0.0, "rune": 0.0, "body": 0.0, "trap": 0.0, "empty": 0.0, "artifact_token": 0.0, "curse": 0.0, "cursed_cache": 0.0}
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
	if game.artifacts != null:
		game.artifacts.offer_requested.connect(_on_artifact_offer_requested)

func _on_artifact_offer_requested(ids: Array, source: String) -> void:
	if source.begins_with("event:"):
		_open_artifact(ids, source, {}, false)

func setup() -> void:
	local_meta = {"bosses": {}, "shown": [], "decision": {}}
	dressing = Dressing.new()
	dressing.setup(game)
	meta()
	for p in game.map.get("pois", []):
		if data().kinds.has(str(p.kind)): state(str(p.id))
	refresh()

func dispose() -> void:
	if game.artifacts != null and game.artifacts.offer_requested.is_connected(_on_artifact_offer_requested):
		game.artifacts.offer_requested.disconnect(_on_artifact_offer_requested)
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

func _pack_open() -> bool:
	return game != null and game.hud != null and game.hud.get("pack_stage") != null and bool(game.hud.pack_stage.visible)


## Center-screen exclusivity (user, 10 Dec): only one center panel at a time.
## Structures replace each other (single decision state); while a chest/pack panel
## is open a structure decision waits — it opens when the chest resolves.
func _open(d: Dictionary) -> void:
	if _pack_open():
		meta()["deferred"] = d.duplicate(true)
		return
	if game.hud != null and game.hud.menu_open: game.hud.close_menu()
	meta().decision = d
	game.set_menu_pause(true, "structure")
	_changed()


## Called by the pack panel when it closes: open whatever waited behind it.
func flush_deferred() -> void:
	if meta().get("deferred", {}).is_empty() or _pack_open():
		return
	var d: Dictionary = meta().deferred.duplicate(true)
	meta().erase("deferred")
	_open(d)
	_schedule_curse_replacement()

func _close() -> void:
	meta().decision = {}
	game.set_menu_pause(false, "structure")
	_changed()
	# The final camp's reveal is resolved before the normal map transition.
	if game.wave_state == "build" and game.wave >= game.camps.last_wave():
		game.complete_map()

## Run v3 run start (K2): with a start tier above 0 unlocked the player first picks it, then the start relic.
func open_run_start() -> bool:
	var max_tier := int(game.account.data.get("v3", {}).get("max_tier", 0)) if game.account != null else 0
	if max_tier > 0 and not game.v3_state().has("start_tier_chosen"):
		if is_open(): return false
		_open({"mode": "start_tier", "max": max_tier})
		return true
	return open_start_artifact()


func _tier_view(d: Dictionary) -> Dictionary:
	var out := {"title": T.t("v3_tier_title"), "line": "", "options": [], "cancel": false, "archetype": "relic",
		"is_tier": true, "confirm_text": T.t("ev3_choose")}
	for k in int(d.max) + 1:
		var desc := T.t("v3_tier_desc", {"hp": roundi((pow(float(RunV3.cfg().tier.hp_growth), k) - 1.0) * 100.0),
			"faith": roundi(float(RunV3.cfg().tier.faith_growth) * k * 100.0)})
		out.options.append({"label": T.t("v3_seal_tier", {"n": k}), "cost": "", "desc": desc, "disabled": false, "reason": desc,
			"icon": "seal8", "rarity": ["common", "rare", "epic", "legendary"][clampi(k, 0, 3)]})
	return out


## Run v3 start artifact (K5, Neow): three start relics, one reroll (+ tree rerolls), no skip.
func open_start_artifact() -> bool:
	if is_open() or game.v3_state().has("start_artifact"): return false
	if not game.v3_state().has("start_offers"):
		game.v3_state()["start_offers"] = preload("res://scripts/v3_artifacts.gd").start_offers(game, 0)
		game.v3_state()["start_rerolls"] = 1 + (int(game.mods.flat("v3_start_artifact_rerolls")) if game.mods != null else 0)
	_open({"mode": "start_relic"})
	return true


func _start_view() -> Dictionary:
	var out := {"title": T.t("v3_start_title"), "line": "", "options": [], "cancel": false,
		"archetype": "relic", "is_start": true, "confirm_text": T.t("ev3_choose")}
	for id in game.v3_state().start_offers:
		var row: Dictionary = Artifacts.data().artifacts.get(str(id), {})
		out.options.append({"label": T.t("artifact_%s_name" % id), "cost": "", "desc": T.t("artifact_%s_desc" % id), "disabled": false,
			"reason": T.t("artifact_%s_desc" % id), "icon": str(row.get("icon", "icon_ar_C01")), "rarity": "epic"})
	# The reroll is NOT a fourth card (user, 10 Dec): it rides beside the confirm
	# button as its own action. options stay the 3 real relics; reroll_index == options.size().
	var left := int(game.v3_state().get("start_rerolls", 0))
	out["reroll_label"] = T.t("v3_start_reroll", {"n": left})
	out["reroll_n"] = left
	out["reroll_disabled"] = left <= 0
	out["reroll_index"] = out.options.size()
	return out


## Run v3 seal choice (K2): two seals for the next map in this decision panel ("seal" mode); no cancel.
func open_seal() -> bool:
	if is_open(): return false
	_open({"mode": "seal", "seals": game.v3_seal_offers().duplicate(true)})
	return true


func _seal_view() -> Dictionary:
	var RunV3 := preload("res://scripts/run_v3.gd")
	var next_idx := int(game.campaign.run.map_index) + 1
	var minfo := RunV3.map_info(next_idx)
	var map_kind := str(minfo.get("kind", "normal"))
	var camp_count := (minfo.get("camps", []) as Array).size()
	var v3s: Dictionary = game.v3_state()
	var start_tier := int(v3s.get("start_tier", 0))
	var out := {"title": T.t("v3_seal_title"), "line": "",
		"options": [], "cancel": false, "archetype": "relic", "is_seal": true, "confirm_text": T.t("ev3_choose")}
	var offers: Array = meta().decision.seals if meta().decision.get("seals") is Array else game.v3_seal_offers()
	for seal: Dictionary in offers:
		var mods_raw: Array = seal.get("mods", [])
		var t_add := int(seal.get("tier_add", 0))
		var total_tier := RunV3.tier(next_idx, t_add, start_tier)
		var is_plain := mods_raw.is_empty() and t_add == 0
		var label := T.t("v3_seal_plain") if is_plain else T.t("v3_seal_name_t%d" % clampi(t_add, 0, 2))
		var map_line := T.t("v3_seal_map_boss" if map_kind == "boss" else "v3_seal_map_normal", {"n": camp_count})
		var lines: Array = []
		lines.append({"text": T.t("v3_seal_enemy_tier", {"n": total_tier}), "tone": "neutral"})
		for id in mods_raw:
			var sid := str(id)
			var desc_key := "v3_seal_desc_" + sid
			lines.append({"text": T.t(desc_key) if T.has(desc_key) else T.t("v3_seal_" + sid), "tone": "mod"})
		var reward_pct := roundi(float(seal.get("reward", 0.0)) * 100.0)
		if not is_plain and reward_pct > 0:
			lines.append({"text": T.t("v3_seal_reward_full", {"n": reward_pct}), "tone": "gain"})
		if int(seal.get("relic_choices", 0)) > 0:
			lines.append({"text": T.t("v3_seal_reward_relic", {"n": int(seal.relic_choices)}), "tone": "gain"})
		var icon_id := "plain" if is_plain else (str(mods_raw[0]) if not mods_raw.is_empty() else ("tier2" if t_add >= 2 else "tier1"))
		var desc_parts: Array[String] = [map_line]
		for ln in lines:
			desc_parts.append(str(ln.text))
		out.options.append({"label": label, "cost": "", "desc": "\n".join(desc_parts), "disabled": false, "reason": "",
			"icon": icon_id, "map_line": map_line, "map_kind": map_kind, "camp_count": camp_count,
			"lines": lines, "is_plain": is_plain,
			"rarity": "common" if is_plain else (["uncommon", "rare", "epic"][clampi(t_add, 0, 2)])})
	return out


## Run v3 castle letter (K19, docs/design/run_v3/EVENTS.md): shown in this same decision panel ("event" mode).
func open_event(event_id: String) -> bool:
	if is_open() or game.get("events") == null or not game.events.can_open(): return false
	if not event_id in game.events.pending(): return false
	_open({"mode": "event", "event": event_id})
	return true


func _event_choice_view(event_id: String, card_idx: int) -> Dictionary:
	var choice: Dictionary = game.events.card_choices(event_id, card_idx)
	var options: Array = []
	for raw in choice.get("ids", []):
		var id := str(raw)
		var row := {"pick_id": id, "disabled": false, "cost": "", "reason": "", "desc": "", "rarity": "common"}
		var grade := int(choice.get("grade", 1))
		match str(choice.field):
			"artifact_id":
				var artifact: Dictionary = Artifacts.data().artifacts.get(id, {})
				row.merge({"label": Artifacts.text(id, "name"), "desc": Artifacts.card_text(id),
					"icon": str(artifact.get("icon", "")), "rarity": str(artifact.get("rarity", "common"))}, true)
			"body_id":
				var item := {"tower": id, "grade": grade}
				var skin := preload("res://ui/merchant_skin.gd")
				row.merge({"label": skin.body_name(item), "desc": skin.body_mechanic_line(id, grade),
					"rarity": Bodies.rarity(id), "item": item}, true)
			"rune_family":
				var item := {"rune": id, "grade": grade, "grafts": {}}
				row.merge({"label": game.rl.node_label(item), "desc": game.rl.rune_summary(item, 2), "item": item}, true)
		options.append(row)
	var label := "ev3_pick_sacrifice" if choice.get("field") == "artifact_id" else "ev3_choose"
	return {"title": T.t(label), "options": options, "cancel": true, "archetype": "relic",
		"confirm_text": T.t(label), "event_pick_field": str(choice.get("field", ""))}


func _event_view(d: Dictionary) -> Dictionary:
	var eid := str(d.event)
	if d.has("event_card"):
		return _event_choice_view(eid, int(d.event_card))
	if game.get("events") != null and game.events.has_method("panel_view"):
		var pv: Dictionary = game.events.panel_view(eid)
		if not pv.is_empty():
			return pv
	var v: Dictionary = game.events.view(eid)
	var out := {"title": str(v.get("title", "")), "line": str(v.get("line", "")), "story": str(v.get("line", "")), "silence": "",
		"options": [], "cancel": true, "archetype": "relic", "is_event": true,
		"confirm_text": T.t("ev3_choose") if T.has("ev3_choose") else T.t("structure_reveal_confirm")}
	var raw_cards: Array = v.get("cards", [])
	for i in raw_cards.size():
		var card: Dictionary = raw_cards[i]
		if bool(card.get("ignore", false)):
			continue
		var cost_lines: Array = []
		for k in ["mana", "stones", "castle_hp"]:
			if card.cost.has(k):
				var amt_f := float(card.cost[k])
				var amt_s := str(roundi(amt_f)) if is_equal_approx(amt_f, roundf(amt_f)) else T._fmt_param(amt_f)
				var ckey: String = "ev3_cost_line_" + str(k)
				var ctxt: String = T.t(ckey, {"n": amt_s}) if T.has(ckey) else ("−%s %s" % [amt_s, T.t("ev3_cost_" + str(k)) if T.has("ev3_cost_" + str(k)) else str(k)])
				cost_lines.append({"text": ctxt, "tone": "cost", "icon": k})
		var lines: Array = []
		if str(card.get("label", "")) != "":
			lines.append({"text": str(card.label), "tone": "neutral", "icon": "seal"})
		for g in card.get("gamble", []):
			if g.has("label"):
				lines.append({"text": str(g.label), "tone": "chance", "icon": "dice"})
		var title := str(card.label).split(":")[0]
		out.options.append({"label": title, "cost": "", "desc": str(card.label), "disabled": bool(card.disabled),
			"reason": str(card.reason), "icon": "seal", "rarity": "rare" if not cost_lines.is_empty() else "common",
			"cost_lines": cost_lines, "lines": lines, "rune": {}, "card_index": i})
	var extra_c := int(game.mods.flat("v3_event_extra_choice")) if game.get("mods") != null and game.mods.any("v3_event_extra_choice") else 0
	for _ei in extra_c:
		var mm := preload("res://scripts/run_v3.gd").money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0
		var bm := roundi(30.0 * mm)
		var bs := maxi(1, roundi(2.0 * mm))
		out.options.append({"label": T.t("ev3_extra_choice") if T.has("ev3_extra_choice") else "+%d Mana · +%d ◆" % [bm, bs],
			"cost": "", "desc": "", "disabled": false, "reason": "", "v3_extra": true, "mana": bm, "stones": bs, "icon": "mana",
			"cost_lines": [], "lines": [{"text": "+%d %s" % [bm, T.t("ev3_word_mana")], "tone": "gain", "icon": "mana"},
				{"text": "+%d %s" % [bs, T.t("ev3_word_stones")], "tone": "gain", "icon": "stones"}]})
	return out


## Save the completed reveals on the open offer. Old saves have no reveals recorded.
func reveal_boss_relic(id: String) -> void:
	var d: Dictionary = meta().decision
	if d.get("mode") != "artifact" or not d.has("boss") or d.get("phase") != "pick" or id not in d.ids:
		return
	var revealed: Array = d.get("revealed_ids", [])
	if id not in revealed:
		revealed.append(id)
		d.revealed_ids = revealed


func restore() -> void:
	if is_open(): game.set_menu_pause(true, "structure")
	refresh()
	_schedule_curse_replacement()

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

func _open_artifact(ids: Array, source: String, extra: Dictionary = {}, announce := true) -> bool:
	if game.artifacts == null: return false
	var kept: Array = []
	for aid in ids:
		if Artifacts.known_ids().has(str(aid)) and not game.artifacts.has(str(aid)): kept.append(str(aid))
	if kept.is_empty(): return false
	if announce: game.artifacts.offer(kept, source)
	var d: Dictionary = {"mode": "artifact", "ids": kept, "source": source, "phase": "pick", "picked": ""}
	for k in extra: d[k] = extra[k]
	_open(d)
	return true

## Stage C uses the same reveal and relic panels, with one decision chain per camp.
func open_camp_resolution(entry: Dictionary) -> bool:
	var id: int = entry.id
	var key := "camp_%d" % id
	var champion: Dictionary = entry.champion
	var source := str(champion.relic_source)
	var ids: Array = game.artifacts.roll(source, 3, int(champion.get("relic_depth", 0))) if entry.relic else []
	var offers: Array = _offers("", key) if feature_enabled("boss_reveal") else []
	if entry.has("v3_ids"):                         # run v3: the champion's 3-of choice, no reveal structures
		ids = entry.v3_ids
		offers = []
		source = "v3"
	if ids.is_empty() and offers.is_empty(): return false
	meta().bosses[key] = {"offers": offers, "picked": "", "artifact_ids": ids,
		"artifact_done": false, "artifact_source": source}
	if not offers.is_empty():
		_open({"mode": "reveal", "boss": key, "offers": offers})
		return true
	return _open_artifact(ids, source, {"boss": key})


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
	var artifact_ids: Array = game.artifacts.roll(source, -1, camp - 1) if source != "" else []     # by_depth = camp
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
	if game.has_method("gate") and not game.gate("structure", {"id": id}):
		return false
	var p := poi(id)
	if is_open() or p.is_empty() or not game.cell_visible(p.cell) or not game.merchants.pending.is_empty(): return false
	var s := state(id)
	if s.used or s.vanished:
		game.notify_key("structure_seraph_loss", T.t("structure_seraph_loss" if s.vanished else "structure_used"))
		return false
	var parked: Dictionary = meta().get("intro_parked", {})
	if parked.has(id):
		var decision: Dictionary = parked[id]
		parked.erase(id)
		_open(decision)
		return true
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

func _curated_for_runestone(id: String) -> Array:
	var s := state(id)
	if s.get("curated_ids") is Array and not (s.curated_ids as Array).is_empty():
		return s.curated_ids
	var gcap: int = int(game.shop_grade_cap()) if game.has_method("shop_grade_cap") else 5
	var eligible: Array = []
	for b in curated_builds():
		if not b is Dictionary: continue
		if int(b.get("min_unlocked_grade", 1)) > gcap: continue
		var ok := true
		for fam in b.get("required_families", []):
			if game.unlocks != null and not game.unlocks.rune_open(str(fam)):
				ok = false; break
		if ok: eligible.append(b)
	var rng := _rng(id, "curated_%d" % int(s.rights))
	for i in range(eligible.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var hold = eligible[i]; eligible[i] = eligible[j]; eligible[j] = hold
	var picked: Array = []
	var hosts: Array = []
	for b in eligible:
		var h := str(b.get("host", ""))
		if h not in hosts:
			picked.append(str(b.id)); hosts.append(h)
		if picked.size() >= 3: break
	for b in eligible:
		if picked.size() >= 3: break
		if str(b.id) not in picked: picked.append(str(b.id))
	s["curated_ids"] = picked
	return picked

static func curated_name(build: Dictionary) -> String:
	var key := "curated_" + str(build.get("id", ""))
	return T.t(key) if T.has(key) else str(build.get("name", build.get("id", "")))

func _curated_by_id(bid: String) -> Dictionary:
	for b in curated_builds():
		if b is Dictionary and str(b.get("id", "")) == bid:
			return b
	return {}

func _tribe_v2_body(id: String) -> Dictionary:
	var cfg: Dictionary = data().get("tribe_v2", {})
	var target_g: int = int(cfg.get("contract_grade", 2))
	if game.unlocks != null:
		target_g = mini(target_g, int(game.unlocks.body_grade_cap()))
	var body: Dictionary = Packs.roll_body(game, _rng(id, "tribe_contract"), maxi(0, target_g - 1))
	if body.is_empty():
		body = {"tower": "hunter", "grade": maxi(1, target_g)}
	else:
		body["grade"] = clampi(target_g, 1, 5)
	return body

func _hidden_road_sites(exclude: String = "") -> Array:
	var out: Array = []
	for p in game.map.get("pois", []):
		if str(p.id) == exclude or game.cell_visible(p.cell): continue
		if str(p.kind) == "merchant":
			out.append(p)
		elif data().kinds.has(str(p.kind)):
			var st := state(str(p.id))
			if not st.used and not st.vanished:
				out.append(p)
	return out

func _hidden_standing_camps() -> Array:
	var out: Array = []
	if game.camps == null or not game.camps.roads_v1: return out
	var Director = preload("res://scripts/world/wave_director.gd")
	for c in game.camps.camps:
		if not bool(c.get("discovered", false)) and not Director.is_terminal(c):
			out.append(c)
	return out

func _enter(id: String) -> void:
	var p := poi(id)
	if p.kind == "tribe" and not _has_stage_e_structures(): _tribe_offers(id)
	if p.kind == "runestone" and _has_stage_e_structures(): _curated_for_runestone(id)
	if game.meta != null: game.meta.poi_roll(id)      # F3: one seeded hrp-card roll per POI instance
	_open({"mode": "structure", "poi": id})

func _curse_candidates(reserved_runes := 0) -> Array:
	var out: Array = []
	if game.artifacts.is_full() and game.artifacts.ids().is_empty(): return out
	for id in data().curses:
		var c: Dictionary = data().curses[id]
		if game.structure_run.curses.count(id) >= int(c.max_stacks): continue
		if c.axis == "inventory":
			var limit: int = game.inventory_limit() - int(c.locked_slots)
			var safe: bool = limit >= 0 and game.unplaced_runes.is_empty() and game.craft.base == null and game.craft.output == null and game.craft.pending.is_empty()
			for i in range(maxi(0, limit), game.inventory.size()):
				if game.inventory[i] != null: safe = false
			if reserved_runes > 0 and game.inventory.slice(0, maxi(0, limit)).count(null) < reserved_runes:
				safe = false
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

func offset(axis: String) -> int:
	var total := 0
	for id in game.structure_run.curses:
		var curse: Dictionary = data().curses[id]
		if curse.axis == axis: total += int(curse.get("offset", 0))
	return total

func locked_slots() -> int:
	return maxi(0, raw_locked_slots() - int(game.artifacts.param("S03", "inventory_unlock", 0)))

func seraph_text() -> String:
	return T.t("structure_seraph")

static func is_curse(id: String) -> bool:
	return data().curses.has(id)

func curse_title(id: String) -> String:
	return T.t("structure_curse_%s_name" % id)

func curse_effect(id: String) -> String:
	var cfg: Dictionary = data().curses[id]
	var n: int = int(cfg.get("locked_slots", absi(int(cfg.get("offset", 0)))))
	var roads: bool = game != null and game.camps != null and game.camps.roads_v1 and cfg.has("roads_multiplier")
	if roads:
		return T.t("structure_curse_%s_effect_roads" % id, {"n": roundi(absf(float(cfg.roads_multiplier) - 1.0) * 100.0)})
	if cfg.has("multiplier"):
		n = roundi(absf(float(cfg.multiplier) - 1.0) * 100.0)
	return T.t("structure_curse_%s_effect" % id, {"n": n})

func curse_name(id: String) -> String:
	return "%s: %s" % [curse_title(id), curse_effect(id)]

func curse_tooltip(id: String) -> String:
	return "[b][color=#FF9EA8]%s[/color][/b]\n%s" % [curse_title(id), curse_effect(id)]

func apply_curse(id: String, replace_slot := -1) -> bool:
	if not is_curse(id) or game.structure_run.curses.count(id) >= int(data().curses[id].max_stacks): return false
	var relics: Array = game.artifacts.ids()
	var full: bool = game.artifacts.is_full()
	var replace_count: int = game.structure_run.curses.size() if relics.is_empty() else relics.size()
	if full and (replace_slot < 0 or replace_slot >= replace_count): return false
	if full and relics.is_empty(): game.structure_run.curses.remove_at(replace_slot)
	game.structure_run.curses.append(id)
	game.runlog.add("curse", {"id": id})
	if full and not relics.is_empty(): game.artifacts.remove(str(relics[replace_slot]))
	else: game.artifacts.on_curses_changed()
	if not game.audio.play("ui.notice_loss"): game.audio.play("ui.notice_warning")
	return true

func _roll_curse(id: String, stream: String, reserved: Array = [], reserved_runes := 0) -> String:
	var candidates := _curse_candidates(reserved_runes).filter(func(curse): return curse not in reserved)
	if candidates.is_empty(): return ""
	return str(candidates[_rng(id, stream).randi_range(0, candidates.size() - 1)])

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
			# user 2026-11-24: nothing locked from structures — open families only and the run's rune grade cap
			var rg: int = game.unlocks.cap_rune(int(cfg.grade)) if game.unlocks != null else int(cfg.grade)
			out.item = {"rune": ids[rng.randi_range(0, ids.size() - 1)], "grade": rg, "grafts": {}}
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

## Old saves may still carry a legacy class item. Both grant and flight matching use its V2 equivalent.
func reward_body_item(item: Dictionary) -> Dictionary:
	if Towers.is_v2_body(item):
		return item
	var rank := maxi(0, Towers.data().rarities.keys().find(str(item.get("rarity", "common"))))
	return Packs.roll_body(game, Towers.rng_for(game.seed_value, int(str(item).hash()), 5), rank)


func _grant(rewards: Array, id: String) -> void:
	for reward in rewards:
		match str(reward.kind):
			"mana": game.mana += int(reward.amount)
			"stones": game.stones += int(reward.amount)
			"trap": game.mana = maxf(0.0, game.mana - int(reward.amount))
			"rune": game.store.put(reward.item)
			"body":
				game.store.put_armory(reward_body_item(reward.item))
			"passive":
				# VN3-2b: a passive still bagged in an old save pays its shop value instead (never delivered).
				game.stones += Packs.removed_value(reward.item, game.economy.tower_cost(0, false))
			"artifact_token", "cursed_cache":
				_queue_artifact_offer(id)

## Leaving the cave (or reaching its floor) grants everything in the bag at once.
func _carry_out(id: String, curses: Array = []) -> bool:
	var s := state(id)
	var bag: Array = s.get("bag", [])
	if not _room(bag):
		game.notify_key("structure_full", T.t("structure_full"))
		return false
	for reward in bag:
		if reward.kind == "curse": curses.append(str(reward.curse))
	_grant(bag, id)
	s.bag = []
	s.used = true
	return true

func _spend_right(id: String) -> void:
	var s := state(id)
	s.rights = maxi(0, int(s.rights) - 1)
	if int(s.rights) == 0: s.used = true

## `story` (M03/QoL 2026-11-19) travels as its own line so the panel can set it apart from the outcome
## (rewards like "+480 mana"); it is never mixed into `lines`.
func _receipt(id: String, lines: Array, story := "", rewards: Array = [], curses: Array = []) -> void:
	_settle_curses({"mode": "receipt", "poi": id, "lines": lines, "story": story, "rewards": rewards.duplicate(true)}, curses)

func _settle_curses(receipt: Dictionary, curses: Array) -> void:
	while not curses.is_empty():
		var curse: String = str(curses.front())
		if game.artifacts.is_full():
			_open({"mode": "curse_replace", "poi": receipt.poi, "curses": curses, "receipt": receipt})
			_schedule_curse_replacement()
			return
		if not apply_curse(curse): return
		curses.pop_front()
	_open(receipt)

func _schedule_curse_replacement() -> void:
	var decision: Dictionary = meta().decision
	if decision.get("mode") == "curse_replace" and DisplayServer.get_name() == "headless":
		_default_curse_replacement.call_deferred(decision)

func _default_curse_replacement(decision: Dictionary) -> void:
	if is_same(meta().decision, decision):
		choose(maxi(0, game.artifacts.lowest_rarity_slot()))

func _reward_name(r: Dictionary) -> String:
	var kind := str(r.get("kind", ""))
	if kind == "blessed_rune" and r.has("item"):
		return "%s G%d" % [game.rl.rune_name(str(r.item.rune)), int(r.item.grade)]
	if kind == "curse":
		return curse_name(str(r.curse)) if r.has("curse") else T.t("structure_curse_cost")
	if kind == "cursed_cache":
		return T.t("structure_reward_cursed_cache")
	if kind == "collapse":
		return T.t("structure_cave_collapse")
	if kind == "seraph_loss":
		return T.t("structure_seraph_loss")
	if r.has("item"):
		if kind == "rune": return "%s G%d" % [game.rl.rune_name(str(r.item.rune)), int(r.item.grade)]
		if kind == "passive":
			# VN3-2b: only an old save's bag can still hold one; it pays its shop value when granted.
			return T.t("structure_reward_stones_quote", {"n": Packs.removed_value(r.item, game.economy.tower_cost(0, false))})
		if Towers.is_v2_body(r.item):
			var bd: Dictionary = preload("res://scripts/bodies.gd").def(str(r.item.tower))
			return T.t("structure_reward_body") + " · %s G%d" % [str(bd.get("tr" if T.lang == "tr" else "en", r.item.tower)), int(r.item.grade)]
		return T.t("structure_reward_body") + " · " + T.t("class_" + str(r.item.tower))
	return T.t("structure_reward_" + kind, {"n": r.get("amount", "")})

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

var intro_modal: Dictionary = {}

func suspend_intro() -> void:
	if not is_open(): return
	var decision: Dictionary = meta().decision
	if decision.mode in ["structure", "seraph"]:
		var parked: Dictionary = meta().get("intro_parked", {})
		parked[str(decision.poi)] = decision
		meta()["intro_parked"] = parked
	else:
		intro_modal = decision
	_close()

func resume_intro() -> void:
	if intro_modal.is_empty(): return
	var decision := intro_modal
	intro_modal = {}
	_open(decision)

func choose(index: int) -> bool:
	if not is_open(): return false
	var d: Dictionary = meta().decision
	if game.has_method("guide_gate") and not game.guide_gate("structure_choose" if d.mode in ["structure", "seraph"] else "structure_reward"): return false
	if not _choose(index, d): return false
	if game.get("telemetry") != null: game.telemetry.structure_used()
	game.runlog.add("structure", {"mode": str(d.get("mode", "")), "poi": str(d.get("poi", "")),
		"kind": str(poi(str(d.get("poi", ""))).get("kind", "")), "option": index})
	return true

func _choose(index: int, d: Dictionary) -> bool:
	if d.mode == "start_tier":
		if index < 0 or index > int(d.max): return false
		game.v3_state()["start_tier"] = index
		game.v3_state()["start_tier_chosen"] = true
		_close()
		open_start_artifact.call_deferred()
		return true
	if d.mode == "start_relic":
		var v3: Dictionary = game.v3_state()
		var offers: Array = v3.start_offers
		if index == offers.size():                     # reroll
			if int(v3.get("start_rerolls", 0)) <= 0: return false
			v3.start_rerolls = int(v3.start_rerolls) - 1
			v3["start_reroll_n"] = int(v3.get("start_reroll_n", 0)) + 1
			v3.start_offers = preload("res://scripts/v3_artifacts.gd").start_offers(game, int(v3.start_reroll_n))
			_changed()
			return true
		if index < 0 or index > offers.size(): return false
		var id := str(offers[index])
		if not game.artifacts.add(id): return false
		v3["start_artifact"] = id
		_close()
		return true
	if d.mode == "seal":
		var offers: Array = d.seals if d.get("seals") is Array else game.v3_seal_offers()
		if index < 0 or index >= offers.size(): return false
		game.v3_state()["seal_pick"] = index
		game.v3_state()["seal_picked"] = offers[index].duplicate(true)
		game.v3_state()["seal_chosen_for"] = str(int(game.campaign.run.map_index) + 1)
		_close()                                       # closing on the final wave runs complete_map -> travel
		return true
	if d.mode == "event":
		var ev_view := _event_view(d)
		var opts: Array = ev_view.get("options", [])
		if index < 0 or index >= opts.size(): return false
		if d.has("event_card"):
			var ok: bool = game.events.choose(str(d.event), int(d.event_card), {str(ev_view.event_pick_field): opts[index].pick_id})
			if ok and is_same(d, meta().decision): _close()
			return ok
		if bool((opts[index] as Dictionary).get("v3_extra", false)):
			var opt: Dictionary = opts[index]
			var eid := str(d.event)
			var blob: Dictionary = game.events.to_blob()
			var pend: Array = blob.get("pending", [])
			pend.erase(eid)
			blob["pending"] = pend
			var res: Array = blob.get("resolved", [])
			if eid not in res: res.append(eid)
			blob["resolved"] = res
			game.events.from_blob(blob)
			var pos: Vector3 = game.wb.castle_pos if game.get("wb") != null else Vector3.ZERO
			game.add_mana(float(opt.get("mana", 30.0)), pos, "v3_event_extra")
			game.add_stones(int(opt.get("stones", 2)), pos)
			_close()
			return true
		var card_idx := int((opts[index] as Dictionary).get("card_index", index))
		var picks: Dictionary = game.events.card_choices(str(d.event), card_idx)
		if not picks.is_empty():
			if picks.ids.is_empty(): return false
			d["event_card"] = card_idx
			_changed()
			return true
		var ok: bool = game.events.choose(str(d.event), card_idx)
		if ok and is_same(d, meta().decision): _close()
		return ok
	# A stored/open decision is not a second right to an already consumed POI.
	# Receipts remain valid after consumption so the player can acknowledge them.
	if d.mode in ["structure", "seraph"]:
		var target_id: String = str(d.get("poi", ""))
		if poi(target_id).is_empty(): return false
		var target_state := state(target_id)
		if target_state.used or target_state.vanished:
			game.notify_key("structure_seraph_loss", T.t("structure_seraph_loss" if target_state.vanished else "structure_used"))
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
	if d.mode == "curse_replace":
		if not apply_curse(str(d.curses.front()), index): return false
		d.curses.pop_front()
		_settle_curses(d.receipt, d.curses)
		return true
	if d.mode == "artifact":
		if game.artifacts == null: return false
		if str(d.get("phase", "pick")) == "pick":
			var aid: String = str(d.ids[index])
			if game.artifacts.is_full():
				if game.artifacts.ids().is_empty(): return false
				d.picked = aid; d.phase = "replace"; _changed(); return true
			if not (game.merchants.buy_artifact(str(d.merchant), str(d.offer_ids[index])) if d.has("merchant") else game.artifacts.add(aid)): return false
			d.picked = aid
			_artifact_outcome(d, "take")
			return true
		else:
			if not d.has("merchant") and not game.artifacts.is_full():
				# a relic was discarded from the belt meanwhile (2026-11-27): the pick simply joins the belt
				if not game.artifacts.add(str(d.picked)): return false
				_artifact_outcome(d, "take")
				return true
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
			_receipt(id, [T.t("structure_seraph_loss")], story("seraph", "loss", id), [{"kind": "seraph_loss"}])
		else: _enter(id)
		return true
	match str(data().kinds[p.kind].handler):
		"watchtower":
			var wcfg: Dictionary = data().get("watchtower", {})
			var wquote: Dictionary = costs("watchtower")
			var hidden := _hidden_standing_camps()
			if hidden.is_empty() or game.mana < float(wquote.mana): return false
			game.mana -= float(wquote.mana)
			var rng := _rng(id, "watchtower_%d" % int(s.rights))
			for i in range(hidden.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var hold = hidden[i]; hidden[i] = hidden[j]; hidden[j] = hold
			var want_n: int = mini(hidden.size(), rng.randi_range(int(wcfg.get("reveal_count_min", 1)), int(wcfg.get("reveal_count_max", 2))))
			var rad: float = float(wcfg.get("reveal_radius", 2.0))
			for i in want_n:
				var camp: Dictionary = hidden[i]
				camp["discovered"] = true
				var cells: Array[Vector2i] = game.world_rt.vis.reveal_disk(Vector2(camp.cell), rad)
				# Watchtower remote camp reveals NEVER grant N18 Roadside Fortune stacks!
				game.world_rt._on_revealed(cells, false)
			game.camps.update_visibility()
			_spend_right(id)
			_receipt(id, [T.t("structure_watchtower_reveal", {"n": want_n})], "", [])
		"forge":
			var opt: Dictionary = view.options[index]
			match str(opt.get("action", "recover")):
				"melt_menu":
					d.forge_melt = true
					_changed()
					return true
				"melt":
					var slot_idx := int(opt.get("armory_slot", -1))
					if slot_idx < 0 or slot_idx >= game.armory.size(): return false
					var item = game.armory[slot_idx]
					if item == null or not Towers.is_v2_body(item): return false
					var bid := str(item.tower)
					var bgrade := int(item.grade)
					var payout: int = floori(float(game.body_price(bid, bgrade, false)) * 0.5)
					game.armory[slot_idx] = null
					if game.selected_body == slot_idx:
						game.selected_body = -1
					game.store.invalidate_armory()
					game.stones += payout
					_spend_right(id)
					var bdef: Dictionary = preload("res://scripts/bodies.gd").def(bid)
					var bname := str(bdef.get("tr" if T.lang == "tr" else "en", bid))
					_receipt(id, [T.t("structure_forge_melted", {"body": bname, "grade": bgrade, "n": payout})], "", [{"kind": "stones", "amount": payout}])
				"recover":
					var tid := int(opt.get("tid", -1))
					var target_tower = null
					for tw in game.towers:
						if is_instance_valid(tw) and int(tw.tid) == tid:
							target_tower = tw; break
					if target_tower == null: return false
					if game.armory_free_slots("tower") < 1 or (target_tower.rune != null and game.store.free_slots() < 1):
						game.notify_key("structure_full", T.t("structure_full")); _changed(); return false
					var bid := str(target_tower.body_id)
					var bgrade := int(target_tower.body_grade)
					var recovered := {"tower": bid, "grade": bgrade, "paid": int(target_tower.get_meta("paid", 0))}
					if target_tower.rune != null:
						game.store.put(target_tower.rune)
						target_tower.set_rune(null)
					game.store.put_armory(recovered)
					target_tower.cleanup()
					game.towers.erase(target_tower)
					game.combat.support.invalidate()
					game.wb.release_cell(target_tower.cell)
					game.dmg_log.erase(target_tower.tid)
					if game.selected_tower == target_tower:
						game.selected_tower = null
					target_tower.queue_free()
					_spend_right(id)
					var bdef: Dictionary = preload("res://scripts/bodies.gd").def(bid)
					var bname := str(bdef.get("tr" if T.lang == "tr" else "en", bid))
					_receipt(id, [T.t("structure_forge_dismantled", {"body": bname, "grade": bgrade})], "", [{"kind": "body", "item": recovered}])
				_:
					return false
		"tribe":
			if _has_stage_e_structures():
				var tcfg: Dictionary = data().get("tribe_v2", {})
				var opt_action := str(view.options[index].get("action", ""))
				match opt_action:
					"supply":
						var smana := float(tcfg.get("supply_mana_cost", 25))
						var sstones := int(tcfg.get("supply_stones", 16))
						if game.mana < smana: return false
						game.mana -= smana
						game.stones += sstones
						_spend_right(id)
						_receipt(id, [T.t("structure_tribe_v2_supply_done", {"n": sstones})], "", [{"kind": "stones", "amount": sstones}])
					"contract":
						var cstones := int(tcfg.get("contract_stones_cost", 12))
						if game.stones < cstones or game.armory_free_slots("tower") < 1: return false
						var body := _tribe_v2_body(id)
						if not game.store.put_armory(body.duplicate(true)): return false
						game.stones -= cstones
						_spend_right(id)
						var bd: Dictionary = preload("res://scripts/bodies.gd").def(str(body.tower))
						var bn := str(bd.get("tr" if T.lang == "tr" else "en", str(body.tower)))
						_receipt(id, [T.t("structure_tribe_v2_contract_done", {"body": bn, "grade": int(body.grade)})], "", [{"kind": "body", "item": body}])
					"guide":
						var gstones := int(tcfg.get("guide_stones_cost", 10))
						var sites := _hidden_road_sites(id)
						if game.stones < gstones or sites.is_empty(): return false
						var rng := _rng(id, "tribe_guide_%d" % int(s.rights))
						var pick: Dictionary = sites[rng.randi_range(0, sites.size() - 1)]
						game.stones -= gstones
						var cells: Array[Vector2i] = game.world_rt.vis.reveal_disk(Vector2(pick.cell), float(data().reveal.radius))
						game.world_rt._on_revealed(cells, true)
						_spend_right(id)
						_receipt(id, [T.t("structure_tribe_v2_guide_done")], "", [])
					_:
						return false
			else:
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
			var option: Dictionary = view.options[index]
			match str(option.get("action", "")):
				"cleanse":
					d.cleanse = true
					_changed()
					return true
				"remove_curse":
					var cleanse_stones: int = int(costs("cleanse").stones)
					if game.stones < cleanse_stones: return false
					var removed: String = str(option.curse)
					game.stones -= cleanse_stones
					game.structure_run.curses.erase(removed)
					game.artifacts.on_curses_changed()
					_spend_right(id)
					_receipt(id, [T.t("structure_cleansed", {"name": curse_title(removed)})])
					return true
			var target: Dictionary = d.targets[index]
			var rune = _target(target)
			var curse := _roll_curse(id, "curse_%d" % int(s.rights))
			if rune == null or rune.get("blessed", false) or curse.is_empty(): return false
			if not game.rl.bless(rune): return false
			for tower in game.towers:
				if target.has("tower") and tower.tid == int(target.tower): tower.set_rune(rune)
			game.store.invalidate()
			_spend_right(id)
			var altar_lines: Array = [T.t("structure_blessed"), curse_name(curse)]
			var altar_rewards: Array = [
				{"kind": "blessed_rune", "item": rune.duplicate(true)},
				{"kind": "curse", "curse": curse},
			]
			_receipt(id, altar_lines, story("altar", "blessed", id + "/" + game.recipe(rune)), altar_rewards, [curse])
		"caravan", "cave", "runestone":
			if p.kind == "runestone" and _has_stage_e_structures():
				var cids: Array = _curated_for_runestone(id)
				if not cids.is_empty():
					if index < 0 or index >= cids.size(): return false
					var build := _curated_by_id(str(cids[index]))
					if build.is_empty(): return false
					if game.inv_free_slots() < 1:
						game.notify_key("structure_full", T.t("structure_full")); _changed(); return false
					var crafted = game.rl.parse(str(build.recipe))
					if crafted == null or not (crafted is Dictionary): return false
					if not game.store.put(crafted): return false
					_spend_right(id)
					var cname := curated_name(build)
					_receipt(id, [cname], story("runestone", "rune", id), [{"kind": "rune", "item": crafted.duplicate(true), "name": cname}])
					_changed()
					return true
			var quote: Dictionary = costs(str(p.kind), int(s.depth))
			if game.mana < float(quote.mana) or game.stones < int(quote.stones): return false
			if s.pending.is_empty():
				var count: int = int(s.rights) if p.kind != "runestone" else 1
				for n in count:
					var kind: String = str(reward_pool("runestone", int(s.depth))[index]) if p.kind == "runestone" else ""
					s.pending.append(_roll_reward(id, "%s/%s/%s" % [int(s.depth), int(s.rights), n], kind))
			# the cave's bag must still fit when it is carried out, so it counts toward the room check
			if not _room(s.pending + (s.get("bag", []) if p.kind == "cave" else [])):
				game.notify_key("structure_full", T.t("structure_full")); _changed(); return false
			game.mana -= float(quote.mana)
			game.stones -= int(quote.stones)
			var lines: Array = s.pending.map(func(r): return _reward_name(r))
			var granted: Array = s.pending.duplicate(true)     # the receipt shows these (s.pending is cleared below)
			s.history.append({"depth": s.depth, "cost": float(quote.mana), "stone_cost": int(quote.stones), "rewards": s.pending.duplicate(true)})
			var collapsed := false
			var cave_curses: Array = []
			if p.kind == "cave":
				# crash rule: loot waits in the bag until you leave; a trap burns the whole bag and seals the cave
				if not s.has("bag"): s.bag = []
				if s.pending.any(func(r): return str(r.kind) == "trap"):
					lines = [T.t("structure_cave_collapse")]
					s.bag = []
					s.used = true
					collapsed = true
				else:
					var curse_slots: int = maxi(0, game.artifacts.slot_limit() - game.artifacts.belt_size()) + game.artifacts.ids().size()
					var reserved_runes: int = (s.bag + granted).filter(func(r): return r.kind == "rune").size()
					var reserved: Array = s.bag.filter(func(r): return r.kind == "curse").map(func(r): return r.curse)
					for n in granted.size():
						if granted[n].kind not in ["curse", "cursed_cache"]: continue
						var cave_curse := _roll_curse(id, "cave_curse_%d_%d" % [int(s.depth), n], reserved, reserved_runes) if reserved.size() < curse_slots else ""
						if cave_curse.is_empty():
							granted[n] = {"kind": "empty"}
						else:
							reserved.append(cave_curse)
							s.bag.append({"kind": "curse", "curse": cave_curse})
					(s.bag as Array).append_array(granted.filter(func(r): return r.kind not in ["empty", "curse"]))
					s.depth = int(s.depth) + 1
					if int(s.depth) >= data().cave.depth_costs.size():
						granted = s.bag.duplicate(true)
						lines = granted.filter(func(r): return r.kind != "curse").map(func(r): return _reward_name(r))
						_carry_out(id, cave_curses)
					else:
						lines = granted.map(func(r): return _reward_name(r))
				s.pending = []
			else:
				_grant(s.pending, id)
				s.pending = []
			if p.kind == "caravan": s.used = true
			elif p.kind != "cave": _spend_right(id)
			var runestone_story := story("runestone", str(s.history.back().rewards[0].kind), id) if p.kind == "runestone" else ""
			var receipt_rewards: Array = [{"kind": "collapse"}] if collapsed else granted.filter(func(r): return str(r.kind) != "empty")
			if receipt_rewards.is_empty() and not granted.is_empty():
				receipt_rewards = [{"kind": "empty"}]
			receipt_rewards = receipt_rewards.filter(func(r): return r.kind != "curse")
			for curse in cave_curses:
				lines.append(curse_name(str(curse)))
				receipt_rewards.append({"kind": "curse", "curse": curse})
			_receipt(id, lines, runestone_story, receipt_rewards, cave_curses)
		_:
			return false
	_changed()
	return true

func cancel() -> bool:
	if not is_open(): return false
	var d: Dictionary = meta().decision
	if d.mode in ["reveal", "receipt", "curse_replace", "seal", "start_relic", "start_tier"]: return false
	if d.mode == "event":                             # closing keeps the letter pending until map end
		if d.erase("event_card"):
			_changed()
			return true
		_close()
		return true
	if d.mode == "structure" and d.get("cleanse", false):
		d.erase("cleanse")
		_changed()
		return true
	if d.mode == "structure" and d.get("forge_melt", false):
		d.erase("forge_melt")
		_changed()
		return true
	if d.mode == "artifact":
		if str(d.get("phase", "pick")) == "replace":
			d.picked = ""; d.phase = "pick"; _changed(); return true
		_artifact_outcome(d, "decline")
		return true
	if d.mode == "structure" and poi(str(d.poi)).kind == "cave":
		var curses: Array = []
		if not _carry_out(str(d.poi), curses): return false
		if not curses.is_empty():
			var rewards := curses.map(func(id): return {"kind": "curse", "curse": id})
			_receipt(str(d.poi), curses.map(func(id): return curse_name(str(id))), "", rewards, curses)
			if meta().decision.get("mode") == "receipt": choose(0)
			return true
		if _open_queued_artifact(str(d.poi)): return true
	_close()
	return true

## Public allowlisted view: reveal offers expose names only, never coordinates/IDs or hidden outcomes.
func decision_view() -> Dictionary:
	if not is_open(): return {}
	var d: Dictionary = meta().decision
	if d.mode == "event": return _event_view(d)
	if d.mode == "seal": return _seal_view()
	if d.mode == "start_relic": return _start_view()
	if d.mode == "start_tier": return _tier_view(d)
	var out := {"title": T.t("structure_reveal"), "line": T.t("structure_reveal_line"), "options": [], "cancel": false, "archetype": "story"}
	if d.mode == "reveal":
		out.is_reveal = true
		out.confirm_text = T.t("structure_reveal_confirm")
		for id in d.offers:
			var rkind := str(poi(str(id)).kind)
			out.options.append({"label": T.t("structure_" + rkind), "kind": rkind})
		return out
	if d.mode == "curse_replace":
		var incoming: String = str(d.curses.front())
		out.archetype = "replace"
		out.title = T.t("artifact_replace_title")
		out.line = ""
		out.confirm_text = T.t("artifact_replace_confirm")
		out.incoming = _curse_option(incoming)
		out.default_option = maxi(0, game.artifacts.lowest_rarity_slot())
		_replacement_options(out)
		if out.options.is_empty():
			for curse in game.structure_run.curses: out.options.append(_curse_option(str(curse)))
		return out
	if d.mode == "artifact":
		out.cancel = true
		if game.artifacts != null:
			out.belt_used = game.artifacts.belt_size()
			out.belt_limit = game.artifacts.slot_limit()
		out.owned_stones = int(game.stones)
		var identity := "%s/%s/%s/%s" % [d.get("source", ""), d.get("poi", d.get("boss", "")), d.ids, d.get("picked", "")]
		if not d.has("merchant"): out.story = story("altar" if d.get("source", "") == "altar" else "relic", "before", identity)
		out.archetype = "shop" if d.has("merchant") else ("relic" if str(d.get("phase", "pick")) == "pick" else "replace")
		# User 2026-11-27: a camp warlord's relics get their own Rune Language reward screen (ui/relic_reward.gd):
		# victory banner, face-down cards revealed by player selection, the effect on the card; Take or Skip.
		var boss_screen: bool = d.has("boss") and not d.has("merchant")
		var director_reward := boss_screen and str(d.boss).begins_with("camp_")
		if boss_screen:
			var camp := 0
			if not director_reward and game.camps != null: camp = game.camps.owner(int(d.boss)) + 1
			var final: bool = str(d.get("source", "")) == "boss_final"
			out.boss_reward = {"camp": camp, "final": final}
			out.erase("story")
		if str(d.get("phase", "pick")) == "pick":
			out.title = T.t("merchant_artifact_keeper" if d.has("merchant") else "artifact_offer_title")
			out.confirm_text = T.t("artifact_buy" if d.has("merchant") else "artifact_take")
			out.cancel_text = T.t("artifact_decline")
			out.line = T.t("artifact_slots_full") if game.artifacts != null and game.artifacts.is_full() else T.t("artifact_single_offer" if d.ids.size() == 1 else "artifact_offer_line")
			if d.has("merchant"): out.line = T.t("merchant_keeper_line")
			if boss_screen:
				out.archetype = "boss_relic"
				out.cancel_text = T.t("artifact_leave")
				out.revealed_ids = d.get("revealed_ids", []).duplicate()
			for aid in d.ids:
				var rarity := str(Artifacts.catalog().get("artifacts", {}).get(str(aid), {}).get("rarity", ""))
				out.options.append({"label": T.t("artifact_" + str(aid) + "_name"), "cost": T.t("rarity_" + rarity), "reason": game.artifacts.tooltip(str(aid)), "icon": Artifacts.data().artifacts[aid].icon, "rarity": rarity,
					"desc": Artifacts.card_text(str(aid))})
				if boss_screen:
					out.options.back().id = aid
				var no_replacement: bool = game.artifacts.is_full() and game.artifacts.ids().is_empty()
				if no_replacement: out.options.back().disabled = true
				if d.has("merchant"):
					var offer_id: String = str(d.offer_ids[out.options.size() - 1])
					var mprice: int = game.merchants.price_for(str(d.merchant), offer_id)
					var mreason: String = game.merchants.offer_reason(str(d.merchant), offer_id)
					out.options.back().cost = T.t("structure_stones_cost", {"n": mprice})
					out.options.back().cost_stones = mprice
					out.options.back().owned_stones = int(game.stones)
					out.options.back().deficit_stones = maxi(0, mprice - int(game.stones))
					out.options.back().offer_reason = mreason
					out.options.back().disabled = mreason != "" or no_replacement
		else:
			out.title = T.t("artifact_replace_title")
			out.line = ""
			out.cancel_text = T.t("artifact_back")
			out.confirm_text = T.t("artifact_replace_confirm")
			out.incoming = {"label": T.t("artifact_" + str(d.picked) + "_name"), "icon": Artifacts.data().artifacts[d.picked].icon,
				"rarity": str(Artifacts.catalog().get("artifacts", {}).get(str(d.picked), {}).get("rarity", "")), "desc": Artifacts.card_text(str(d.picked)), "reason": game.artifacts.tooltip(str(d.picked))}
			if boss_screen:
				out.archetype = "boss_replace"
			_replacement_options(out)
		if boss_screen:
			var br: Dictionary = out.boss_reward
			out.title = T.t("director_camp_fell") if director_reward else T.t("boss_reward_title_final" if br.final else "boss_reward_title", {"n": br.camp})
		return out
	var id: String = str(d.poi)
	var p := poi(id)
	var s := state(id)
	var quote: Dictionary = costs(str(p.kind), int(s.depth))
	out.title = T.t("structure_" + str(p.kind))
	out.line = T.t("structure_line_" + str(p.kind), {"mult": T._fmt_param(float(data().blessing.multiplier))})
	out.cancel = d.mode != "receipt"
	out.poi_kind = str(p.kind)
	out.owned_mana = int(floorf(game.mana))
	out.owned_stones = int(game.stones)
	if d.mode != "receipt" and p.kind in ["altar", "runestone"]:
		out.story = story(str(p.kind), "before", id)
	if d.mode == "structure" and s.seraph_result == "win":
		out.story = story("seraph", "win", id) + "\n" + str(out.get("story", ""))
	out.archetype = {"tribe": "story", "altar": "sacrifice", "cave": "depth", "caravan": "chance", "runestone": "pick", "watchtower": "story", "forge": "sacrifice"}.get(str(p.kind), "story")
	if d.mode == "seraph":
		out.title = T.t("structure_seraph_title")      # final polish 2026-11-27: the Seraph event, not the host structure's name
		out.archetype = "chance"
		out.is_seraph = true
		out.confirm_text = T.t("structure_seraph_confirm")
		out.line = seraph_text()
		out.story = story("seraph", "before", id)
		var scost: int = int(quote.stones) if p.kind == "tribe" else 0
		out.options.append({"label": T.t("structure_try"), "icon": "seal8", "disabled": p.kind == "tribe" and (hidden_candidates(id).is_empty() or game.stones < scost),
			"cost": _cost_text(quote) if p.kind == "tribe" else "", "cost_stones": scost, "owned_stones": int(game.stones), "deficit_stones": maxi(0, scost - int(game.stones))})
		return out
	if d.mode == "receipt":
		out.archetype = "receipt"
		out.line = "\n".join(d.lines)
		out.story = str(d.get("story", ""))
		# user 2026-11-19: rewards read as icon + coloured amount, not a plain "+480 mana" text line
		out.rewards = (d.get("rewards", []) as Array).map(func(r): return {"kind": str(r.get("kind", "")), "amount": r.get("amount", 0),
			"item": r.get("item", {}), "curse": str(r.get("curse", "")), "name": str(r.get("name", "")) if str(r.get("name", "")) != "" else _reward_name(r)})
		out.negative = (out.rewards as Array).any(func(r): return str(r.get("kind", "")) in ["trap", "collapse", "seraph_loss"]) or out.line.contains(T.t("structure_seraph_loss")) or out.line.contains(T.t("structure_cave_collapse"))
		out.confirm_text = T.t("structure_continue")
		# QoL (user 2026-11-19): the receipt's only action is the gold Continue button — the duplicate
		# option row reading the same "Devam et" is gone, so the panel carries exactly one button.
		return out
	match str(p.kind):
		"watchtower":
			out.confirm_text = T.t("structure_watchtower_confirm")
			var wmana := int(quote.mana)
			var hidden := _hidden_standing_camps()
			out.options.append({"label": T.t("structure_watchtower_action") if not hidden.is_empty() else T.t("structure_watchtower_none"),
				"cost": _cost_text(quote), "cost_mana": wmana, "owned_mana": int(floorf(game.mana)),
				"deficit_mana": maxi(0, wmana - int(floorf(game.mana))),
				"icon": "rune/resource__icon__mana", "disabled": hidden.is_empty() or game.mana < float(wmana)})
		"forge":
			var Bodies := preload("res://scripts/bodies.gd")
			if d.get("forge_melt", false):
				out.title = T.t("structure_forge_melt")
				out.line = T.t("structure_line_forge_melt")
				out.confirm_text = T.t("structure_forge_melt_confirm")
				out.cancel_text = T.t("artifact_back")
				for i in game.armory.size():
					var item = game.armory[i]
					if item == null or not Towers.is_v2_body(item): continue
					var bid := str(item.tower)
					var bgrade := int(item.grade)
					var bdef: Dictionary = Bodies.def(bid)
					var bname := str(bdef.get("tr" if T.lang == "tr" else "en", bid))
					var payout: int = floori(float(game.body_price(bid, bgrade, false)) * 0.5)
					out.options.append({"action": "melt", "armory_slot": i, "body": item.duplicate(true), "payout": payout,
						"label": "%s G%d (+%d)" % [bname, bgrade, payout],
						"cost": T.t("structure_reward_stones", {"n": payout}), "icon": "rune/resource__icon__mana-stone", "disabled": false})
				return out
			out.confirm_text = T.t("structure_forge_confirm")
			var targets: Array = []
			for tw in game.towers:
				if not is_instance_valid(tw) or str(tw.body_id) == "": continue
				targets.append(int(tw.tid))
				var bdef: Dictionary = Bodies.def(str(tw.body_id))
				var bname := str(bdef.get("tr" if T.lang == "tr" else "en", str(tw.body_id)))
				var need_inv: bool = (tw.rune != null and game.store.free_slots() < 1)
				var no_armory: bool = game.armory_free_slots("tower") < 1
				out.options.append({"action": "recover", "label": "%s G%d (#%d)" % [bname, int(tw.body_grade), int(tw.tid)],
					"body": {"tower": str(tw.body_id), "grade": int(tw.body_grade)},
					"cost": "", "icon": "icon_tower", "tid": int(tw.tid), "disabled": need_inv or no_armory})
			d.targets = targets
			var has_unused := false
			for item in game.armory:
				if item != null and Towers.is_v2_body(item):
					has_unused = true; break
			out.options.append({"action": "melt_menu", "label": T.t("structure_forge_melt"),
				"cost": "", "icon": "rune/resource__icon__mana-stone", "disabled": not has_unused})
		"tribe":
			if _has_stage_e_structures():
				var tcfg: Dictionary = data().get("tribe_v2", {})
				out.confirm_text = T.t("artifact_take")
				var smana := int(tcfg.get("supply_mana_cost", 25))
				var sstones := int(tcfg.get("supply_stones", 16))
				out.options.append({"action": "supply", "label": T.t("structure_tribe_v2_supply", {"n": sstones}),
					"cost": T.t("structure_cost", {"n": smana}), "cost_mana": smana,
					"owned_mana": int(floorf(game.mana)), "deficit_mana": maxi(0, smana - int(floorf(game.mana))),
					"icon": "rune/resource__icon__mana-stone", "disabled": game.mana < float(smana)})
				var body := _tribe_v2_body(id)
				var bd: Dictionary = preload("res://scripts/bodies.gd").def(str(body.tower))
				var bn := str(bd.get("tr" if T.lang == "tr" else "en", str(body.tower)))
				var cstones := int(tcfg.get("contract_stones_cost", 12))
				out.options.append({"action": "contract", "label": T.t("structure_tribe_v2_contract", {"body": bn, "grade": int(body.grade)}),
					"cost": T.t("structure_stones_cost", {"n": cstones}), "cost_stones": cstones,
					"owned_stones": int(game.stones), "deficit_stones": maxi(0, cstones - int(game.stones)),
					"icon": "icon_tower", "disabled": game.stones < cstones or game.armory_free_slots("tower") < 1})
				var gstones := int(tcfg.get("guide_stones_cost", 10))
				var sites := _hidden_road_sites(id)
				out.options.append({"action": "guide", "label": T.t("structure_tribe_v2_guide"),
					"cost": T.t("structure_stones_cost", {"n": gstones}), "cost_stones": gstones,
					"owned_stones": int(game.stones), "deficit_stones": maxi(0, gstones - int(game.stones)),
					"icon": "rune/resource__icon__mana-stone", "disabled": game.stones < gstones or sites.is_empty()})
			else:
				out.confirm_text = T.t("structure_reveal_confirm")
				var tstones: int = int(quote.stones) if not s.paid else 0
				out.cost_stones = tstones
				for target in s.offers:
					var q := poi(str(target))
					var qkind := str(q.kind)
					out.options.append({"label": T.t("structure_" + qkind), "kind": qkind, "cost": _cost_text(quote) if not s.paid else "",
						"cost_stones": tstones, "owned_stones": int(game.stones), "deficit_stones": maxi(0, tstones - int(game.stones)),
						"icon": "rune/resource__icon__mana-stone", "disabled": game.cell_visible(q.cell) or state(str(target)).used or (not s.paid and game.stones < int(quote.stones))})
		"altar":
			if d.get("cleanse", false):
				var cleanse_quote := costs("cleanse")
				var stones := int(cleanse_quote.stones)
				out.title = T.t("structure_cleanse")
				out.archetype = "replace"
				out.erase("story")
				out.confirm_text = T.t("structure_cleanse")
				out.cancel_text = T.t("artifact_back")
				out.cost_stones = stones
				for curse in game.structure_run.curses:
					var option := _curse_option(str(curse))
					option.action = "remove_curse"
					option.cost = _cost_text(cleanse_quote)
					option.disabled = game.stones < stones
					option.deficit_stones = maxi(0, stones - int(game.stones))
					out.options.append(option)
				return out
			out.confirm_text = T.t("structure_altar_confirm")
			out.blessing_mult = float(data().blessing.multiplier)
			var cands := _curse_candidates()
			out.curse_pool = cands.map(func(cid): return curse_name(str(cid)))
			d.targets = _altar_targets()
			for target in d.targets:
				var rune = _target(target)
				out.options.append({"label": T.t("structure_target_inventory" if target.has("inventory") else "structure_target_tower", {"n": int(target.inventory) + 1 if target.has("inventory") else int(target.tower), "rune": game.rl.rune_name(str(rune.rune)), "grade": int(rune.grade)}),
					"cost": T.t("structure_curse_cost"), "icon": "rune_%s_g%d" % [rune.rune, int(rune.grade)], "rune": rune.duplicate(true),
					"source_kind": "inventory" if target.has("inventory") else "tower",
					"slot_index": int(target.inventory) if target.has("inventory") else int(target.tower),
					"disabled": cands.is_empty()})
			if "cleanse" in data().altar.options and not game.structure_run.curses.is_empty():
				var cleanse_quote := costs("cleanse")
				out.options.append({"action": "cleanse", "label": T.t("structure_cleanse"), "cost": _cost_text(cleanse_quote),
					"cost_stones": int(cleanse_quote.stones), "icon": "rune/resource__icon__mana-stone"})
		"cave":
			# the bag: loot carried so far, granted only on leaving (a trap burns it)
			out.depth = int(s.depth)          # final polish 2026-11-27: the plaque shows where you ARE; the action names the next depth
			out.confirm_text = T.t("structure_cave_descend")
			out.cancel_text = T.t("structure_cave_leave") if int(s.depth) > 0 else T.t("structure_cave_exit")
			out.bag = {"mana": 0, "stones": 0, "items": []}
			for r in s.get("bag", []):
				match str(r.get("kind", "")):
					"mana": out.bag.mana += int(r.get("amount", 0))
					"stones": out.bag.stones += int(r.get("amount", 0))
					_: out.bag.items.append(r)
			if int(s.depth) < data().cave.depth_costs.size():
				var cm: int = int(quote.mana)
				var cs: int = int(quote.stones)
				var dm: int = maxi(0, cm - int(floorf(game.mana)))
				var ds: int = maxi(0, cs - int(game.stones))
				out.next_cost_mana = cm
				out.next_cost_stones = cs
				out.next_deficit_mana = dm
				out.next_deficit_stones = ds
				out.options.append({"label": T.t("structure_descend", {"n": int(s.depth) + 1}), "cost": _cost_text(quote),
					"cost_mana": cm, "cost_stones": cs, "owned_mana": int(floorf(game.mana)), "owned_stones": int(game.stones),
					"deficit_mana": dm, "deficit_stones": ds,
					"icon": "rune/resource__icon__mana", "disabled": game.mana < float(quote.mana) or game.stones < int(quote.stones)})
				if not _curse_candidates().is_empty() and reward_pool("cave", int(s.depth)).any(func(entry): return entry.kind in ["curse", "cursed_cache"]):
					out.options.back().label = T.t("structure_descend_risk", {"n": int(s.depth) + 1})
		"caravan":
			out.confirm_text = T.t("structure_caravan_open")
			out.options.append({"label": T.t("structure_search")})
		"runestone":
			out.confirm_text = T.t("artifact_take")
			var cids: Array = _curated_for_runestone(id) if _has_stage_e_structures() else []
			if not cids.is_empty():
				out.line = T.t("structure_runestone_curated_line")
				for cid in cids:
					var build := _curated_by_id(str(cid))
					if build.is_empty(): continue
					var hg := int(build.get("host_grade", 2))
					var crafted = game.rl.parse(str(build.get("recipe", "")))
					out.options.append({"label": curated_name(build), "pick_kind": "curated_rune",
						"rune": crafted.duplicate(true) if crafted is Dictionary else {},
						"curated_id": str(cid), "recipe": str(build.get("recipe", "")),
						"cost": "", "grade": hg,
						"icon": "rune_%s_g%d" % [str(build.get("host", "fire")), hg],
						"disabled": game.inv_free_slots() < 1})
			elif not s.pending.is_empty():
				out.options.append({"label": T.t("structure_claim")})
			else:
				for kind in reward_pool("runestone", int(s.depth)):
					var cfg: Dictionary = reward_config(str(kind), int(s.depth))
					var rkind := str(kind)
					out.options.append({"label": T.t("structure_pick_" + rkind), "pick_kind": rkind, "amount": int(cfg.get("amount", 0)),
						"cost": ("+%d" % int(cfg.amount)) if rkind in ["mana", "stones"] else ("G%d" % int(cfg.grade)),
						"icon": "rune/resource__icon__mana" if rkind == "mana" else ("rune/resource__icon__mana-stone" if rkind == "stones" else "rune/meta__emblem"),
						"grade": clampi(int(cfg.get("grade", 1 + int(s.depth))), 1, 5)})
	# F3: the hrp card is one more alternative beside the structure's own options (they all stay).
	if d.mode == "structure" and game.meta != null and game.meta.poi_card_visible(id):
		var tribe_due: bool = p.kind == "tribe" and not s.paid
		var tq: Dictionary = costs("tribe") if tribe_due else {"mana": 0.0, "stones": 0}
		var hstones: int = int(tq.stones) if tribe_due else 0
		out.options.append({"label": T.t("hrp_card", {"n": int(game.meta.cfg().poi.quantity)}), "cost": _cost_text(tq) if tribe_due else "",
			"cost_stones": hstones, "owned_stones": int(game.stones), "deficit_stones": maxi(0, hstones - int(game.stones)),
			"hrp_amount": int(game.meta.cfg().poi.quantity),
			"icon": "rune/resource__icon__krp-64", "hrp": true, "disabled": tribe_due and game.stones < int(tq.stones)})
	return out

func _curse_option(id: String) -> Dictionary:
	return {"label": curse_title(id), "desc": curse_effect(id), "reason": curse_tooltip(id), "curse": id}

func _replacement_options(view: Dictionary) -> void:
	var relics: Array = game.artifacts.ids()
	for i in relics.size():
		var id: String = str(relics[i])
		var cfg: Dictionary = Artifacts.data().artifacts[id]
		view.options.append({"label": Artifacts.text(id, "name"), "cost": str(i + 1), "reason": game.artifacts.tooltip(id),
			"icon": cfg.icon, "rarity": cfg.rarity, "desc": Artifacts.card_text(id)})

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
		"leave":
			if not _carry_out(id): return false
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
	# Deferred decisions use the same schema and reference checks as a visible decision.
	var md: Variant = world.content._structures
	if md is Dictionary and md.has("deferred"):
		if not md.deferred is Dictionary: return "damaged deferred structure decision"
		var shadow: Dictionary = world.duplicate()
		shadow.content = world.content.duplicate()
		shadow.content._structures = md.duplicate()
		shadow.content._structures.decision = md.deferred
		shadow.content._structures.erase("deferred")
		var why := check_blob(run, shadow)
		if why != "": return why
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
				if d.get("mode") not in ["reveal", "seraph", "structure", "receipt", "artifact", "curse_replace", "start_relic", "start_tier", "seal", "event"]: return "unknown structure decision"
				if d.mode == "reveal":
					if not d.get("offers") is Array or not d.get("boss") is String: return "damaged reveal decision"
				elif d.mode == "artifact":
					if not d.get("ids") is Array or d.ids.is_empty() or not d.get("source") is String: return "damaged artifact decision"
					if d.get("phase") not in ["pick", "replace"]: return "damaged artifact decision"
					if d.get("phase") == "replace" and (not d.get("picked") is String or d.picked not in d.ids): return "damaged artifact replacement"
					if d.has("merchant") and (d.get("source") != "keeper" or not d.merchant is String or not d.get("offer_ids") is Array or d.offer_ids.size() != d.ids.size()): return "damaged keeper decision"
					for aid in d.ids:
						if not aid is String or not Artifacts.known_ids().has(aid): return "damaged artifact decision"
					if d.has("revealed_ids"):
						if not d.has("boss") or not d.revealed_ids is Array: return "damaged boss artifact reveals"
						for aid in d.revealed_ids:
							if aid not in d.ids or d.revealed_ids.count(aid) != 1: return "damaged boss artifact reveals"
				elif d.mode == "event":
					if not d.get("event") is String or d.event.is_empty(): return "damaged event decision"
					if d.has("event_card") and not _integer(d.event_card): return "damaged event card choice"
				elif d.mode == "start_tier":
					if not _integer(d.get("max")) or int(d.max) < 1: return "damaged start tier"
				elif d.mode not in ["start_relic", "seal"]:
					if not d.get("poi") is String: return "damaged POI decision"
					if d.has("cleanse") and (d.mode != "structure" or not d.cleanse is bool): return "damaged cleanse decision"
					if d.has("forge_melt") and (d.mode != "structure" or not d.forge_melt is bool): return "damaged forge melt decision"
					if d.mode == "receipt" and not d.get("lines") is Array: return "damaged receipt"
					if d.mode == "curse_replace":
						if not d.get("curses") is Array or d.curses.is_empty(): return "damaged curse replacement"
						for curse in d.curses:
							if not curse is String or not is_curse(curse) or d.curses.count(curse) + run.curses.count(curse) > int(data().curses[curse].max_stacks): return "damaged curse replacement"
						var receipt: Variant = d.get("receipt")
						if not receipt is Dictionary or receipt.get("mode") != "receipt" or receipt.get("poi") != d.poi or not receipt.get("lines") is Array or not receipt.get("rewards") is Array: return "damaged curse receipt"
						for reward in receipt.rewards:
							if not reward is Dictionary: return "damaged curse receipt"
							if reward.get("kind") == "curse" and not data().curses.has(reward.get("curse")): return "damaged curse receipt"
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
			elif decision.has("poi"): refs.append(decision.poi)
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
