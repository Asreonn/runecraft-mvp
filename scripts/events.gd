extends RefCounted
## Run v3 castle events engine (no UI; docs/design/run_v3/EVENTS.md, BALANCE.md §6).
## Data lives in data/events_v1.json; this engine knows only generic cost, effect and condition types.
## Timed effects are written to the run ledger for their runtime consumers.

const PATH := "res://data/events_v1.json"
const T := preload("res://ui/i18n.gd")
const Bodies := preload("res://scripts/bodies.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const Artifacts := preload("res://scripts/artifacts.gd")
const Structures := preload("res://scripts/structures.gd")
const DataOverride := preload("res://scripts/data_override.gd")

const LEDGER_ONLY_TYPES := [
	"catalogue_line",
	"catalogue_capacity",
	"map_buff",
	"next_map_mult",
	"seal_preview",
	"faith",
	"graft_coupon",
	"curse",
	"wave_preview",
	"map_element",
	"castle_max_hp_run",
]

static var _data: Dictionary = {}

var game
var _pending: Array[String] = []
var _seen: Array[String] = []
var _resolved: Array[String] = []
var _scheduled_waves: Array[int] = []
var _fired_waves: Array[int] = []
var _schedule_initialized := false
var _map_kind := "normal"
var _map_index := 1
var _map_seed := 0
var _pick_serial := 0
var _gamble_serial := 0
var _last_outcome: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var loaded: Variant = DataOverride.load_json(PATH)
		_data = loaded if loaded is Dictionary else {}
	return _data


static func curses_data() -> Dictionary:
	return data().get("curses", {})


func _init(g) -> void:
	game = g
	_ensure_v3_state()


# ------------------------------------------------------------------ public API

## Waves after which a castle event arrives on this map (EVENTS.md §1).
func schedule(map_kind: String, map_index: int, seed_val: int) -> Array:
	var sched_table: Dictionary = data().get("schedule", {})
	var kind: String = map_kind if sched_table.has(map_kind) else "normal"
	var entries: Array = sched_table.get(kind, [])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ev3_schedule", seed_val, map_index, kind])
	var waves: Array[int] = []
	for raw in entries:
		if not raw is Dictionary:
			continue
		var entry: Dictionary = raw
		var chance: float = float(entry.get("chance", 1.0))
		if chance >= 1.0 or rng.randf() < chance:
			waves.append(int(entry.get("wave", 0)))
	_scheduled_waves = waves.duplicate()
	_fired_waves.clear()
	_schedule_initialized = true
	_map_kind = kind
	_map_index = map_index
	_map_seed = seed_val
	return waves.duplicate()


## Called after a wave is cleared; queues a newly picked event if scheduled for this wave.
func on_wave_cleared(wave_in_map: int) -> void:
	_tick_timers()
	if not _schedule_initialized:
		var idx := _current_map_index()
		var info := RunV3.map_info(idx)
		schedule(str(info.get("kind", "normal")), idx, _run_seed())
	if wave_in_map not in _scheduled_waves or wave_in_map in _fired_waves:
		return
	_fired_waves.append(wave_in_map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ev3_pick", _run_seed(), _current_map_index(), wave_in_map, _pick_serial])
	_pick_serial += 1
	var eid := pick(rng)
	if eid.is_empty():
		return
	if eid not in _pending:
		_pending.append(eid)
	_log("event_arrived", {"id": eid, "wave": wave_in_map})
	_emit_changed()


## Queues a specific event as a sealed letter now (the run-start castle-rune category pick, MERCHANTS_V4 §1).
func offer(event_id: String) -> bool:
	if not data().get("events", {}).has(event_id) or event_id in _pending:
		return false
	_pending.append(event_id)
	_log("event_arrived", {"id": event_id, "wave": 0})
	_emit_changed()
	return true


## Pending event IDs waiting as sealed letters on the HUD.
func pending() -> Array:
	return _pending.duplicate()


## Events may only be opened and resolved by the player during preparation ("build").
func can_open() -> bool:
	if game == null:
		return true
	return str(game.get("wave_state")) == "build"


## Player-facing view of an event: title, one-line situation, and choice cards.
## Gamble weights are stripped so only the possible outcomes are exposed.
func view(event_id: String) -> Dictionary:
	var ev: Dictionary = data().get("events", {}).get(event_id, {})
	if ev.is_empty():
		return {}
	var cards_out: Array = []
	var raw_cards: Array = ev.get("cards", [])
	for i in raw_cards.size():
		var card: Dictionary = raw_cards[i]
		var block_reason := _card_block_reason(event_id, card, false)
		var resolved_effects := _resolve_effects_for_view(event_id, i, card.get("effects", []))
		var gamble_view: Array = []
		for raw_out in card.get("gamble", []):
			if not raw_out is Dictionary:
				continue
			var out_d: Dictionary = raw_out
			var out_item: Dictionary = {
				"effects": _resolve_effects_for_view(event_id, i, out_d.get("effects", [])),
			}
			var lkey := str(out_d.get("label_key", ""))
			if not lkey.is_empty():
				out_item["label"] = T.t(lkey)
			gamble_view.append(out_item)
		cards_out.append({
			"label": T.t(str(card.get("label_key", ""))),
			"cost": (card.get("cost", {}) as Dictionary).duplicate(true),
			"effects": resolved_effects,
			"gamble": gamble_view,
			"ignore": bool(card.get("ignore", false)),
			"disabled": not block_reason.is_empty(),
			"reason": block_reason,
		})
	return {
		"id": event_id,
		"group": str(ev.get("group", "")),
		"title": T.t(str(ev.get("title_key", event_id))),
		"line": T.t(str(ev.get("line_key", ""))),
		"can_open": can_open(),
		"cards": cards_out,
	}


## A letter is risky when any answer gambles, curses or costs castle health, or when leaving it unanswered hurts
## (user 13 Dec 2026: letters show by colour whether they are risky or ordinary).
func risky(event_id: String) -> bool:
	var ev: Dictionary = data().get("events", {}).get(event_id, {})
	for card: Dictionary in ev.get("cards", []):
		if not (card.get("gamble", []) as Array).is_empty():
			return true
		for f: Dictionary in card.get("effects", []):
			if _hurts(f): return true
	for f: Dictionary in ev.get("silence", []):
		if _hurts(f): return true
	return false


static func _hurts(f: Dictionary) -> bool:
	var kind := str(f.get("type", ""))
	if kind == "curse": return true
	if kind == "castle_hp":
		return float(f.get("amount", 0.0)) < 0.0
	if kind == "castle_max_hp_run":
		return float(f.get("delta", 0.0)) < 0.0
	if kind == "next_map_mult":                       # a price going up or a gain going down
		var m := float(f.get("mult", 1.0))
		return m > 1.0 if "price" in str(f.get("axis", "")) else m < 1.0
	return false


## Pays the card's cost, applies its effects (or rolls its gamble), and records the resolution.
func choose(event_id: String, card: int, extra: Dictionary = {}) -> bool:
	return _apply_card(event_id, card, extra, false)


## Map end: an unanswered letter is closed. v2 events (user 9 Dec: no "ignore" card) apply their `silence` effects;
## v1 data without `silence` still falls back to its ignore card.
func expire_all() -> void:
	var waiting := _pending.duplicate()
	for eid in waiting:
		var ev: Dictionary = data().get("events", {}).get(eid, {})
		var cards: Array = ev.get("cards", [])
		if ev.has("silence") or int(data().get("version", 1)) >= 2:
			for raw in ev.get("silence", []):
				if raw is Dictionary:
					apply_effect(raw, eid, {}, -1)
			_pending.erase(eid)
			if eid not in _resolved:
				_resolved.append(eid)
			_log("event_choose", {"id": eid, "card": -1, "ignore": true, "expired": true, "gamble_index": -1})
			continue
		if cards.is_empty():
			_pending.erase(eid)
			continue
		var ignore_idx := -1
		for i in cards.size():
			if bool((cards[i] as Dictionary).get("ignore", false)):
				ignore_idx = i
				break
		if ignore_idx < 0:
			ignore_idx = cards.size() - 1
		_apply_card(eid, ignore_idx, {}, true)
	_pending.clear()


## Weighted event pick respecting unlocked groups, conditions, x2 build fit, and no repeat in a run.
func pick(rng) -> String:
	var events: Dictionary = data().get("events", {})
	var ids: Array = events.keys()
	ids.sort()
	var fit_mult: float = float(data().get("weighting", {}).get("build_fit_mult", 2.0))
	var eligible: Array[String] = []
	var weights: Array[float] = []
	var total := 0.0
	for raw_id in ids:
		var eid := str(raw_id)
		if eid in _seen or eid in _pending or eid in _resolved:
			continue
		var ev: Dictionary = events[eid]
		if not _group_open(str(ev.get("group", ""))):
			continue
		if not conditions_met(ev.get("conditions", {})):
			continue
		var w: float = maxf(0.0, float(ev.get("weight", 1.0)))
		if w <= 0.0:
			continue
		if _matches_build(ev):
			w *= fit_mult
		eligible.append(eid)
		weights.append(w)
		total += w
	if eligible.is_empty() or total <= 0.0:
		return ""
	var roll: float = float(rng.randf()) * total
	var acc := 0.0
	var chosen := eligible[eligible.size() - 1]
	for i in eligible.size():
		acc += weights[i]
		if roll <= acc:
			chosen = eligible[i]
			break
	if chosen not in _seen:
		_seen.append(chosen)
	return chosen


## Save state: pending letters, seen/resolved events in this run, schedule state, RNG serials, and run ledger.
func to_blob() -> Dictionary:
	return {
		"version": 1,
		"pending": _pending.duplicate(),
		"seen": _seen.duplicate(),
		"resolved": _resolved.duplicate(),
		"scheduled_waves": _scheduled_waves.duplicate(),
		"fired_waves": _fired_waves.duplicate(),
		"schedule_initialized": _schedule_initialized,
		"map_kind": _map_kind,
		"map_index": _map_index,
		"map_seed": _map_seed,
		"pick_serial": _pick_serial,
		"gamble_serial": _gamble_serial,
		"ledger": ledger().duplicate(true),
		"timers": _timers().duplicate(true),
	}


## Restore state from a save blob (normalizing JSON float numbers back to ints).
func from_blob(d: Dictionary) -> void:
	_pending.clear()
	_seen.clear()
	_resolved.clear()
	_scheduled_waves.clear()
	_fired_waves.clear()
	_schedule_initialized = bool(d.get("schedule_initialized", false))
	_map_kind = str(d.get("map_kind", "normal"))
	_map_index = int(d.get("map_index", 1))
	_map_seed = int(d.get("map_seed", 0))
	_pick_serial = int(d.get("pick_serial", 0))
	_gamble_serial = int(d.get("gamble_serial", 0))
	_last_outcome = {}
	for x in d.get("pending", []):
		_pending.append(str(x))
	for x in d.get("seen", []):
		_seen.append(str(x))
	for x in d.get("resolved", []):
		_resolved.append(str(x))
	for x in d.get("scheduled_waves", []):
		_scheduled_waves.append(int(x))
	for x in d.get("fired_waves", []):
		_fired_waves.append(int(x))
	var v3 := _ensure_v3_state()
	var restored_ledger: Array = []
	for raw in d.get("ledger", []):
		if not raw is Dictionary:
			continue
		var entry: Dictionary = (raw as Dictionary).duplicate(true)
		entry["type"] = str(entry.get("type", ""))
		entry["maps_left"] = int(entry.get("maps_left", 1))
		entry["source"] = str(entry.get("source", ""))
		if not entry.get("params") is Dictionary:
			entry["params"] = {}
		if not _retired_effect(str(entry.type), str(entry.params.get("axis", ""))):
			restored_ledger.append(entry)
	v3["ledger"] = restored_ledger
	if d.get("timers") is Array:
		var restored_timers: Array = []
		for raw in d.timers:
			if raw is Dictionary:
				var t: Dictionary = (raw as Dictionary).duplicate(true)
				t["waves_left"] = int(t.get("waves_left", 1))
				restored_timers.append(t)
		v3["ev_timers"] = restored_timers


# ------------------------------------------------------------------ ledger API

func ledger() -> Array:
	var v3 := _ensure_v3_state()
	if not v3.get("ledger") is Array:
		v3["ledger"] = []
	return v3["ledger"]


## Product of all active multiplicative modifiers for `axis` (map_buff, next_map_mult, curses, faith).
## Entries marked `starts_next_map` stay dormant until `on_map_end()` advances them to the next map.
func ledger_mult(axis: String) -> float:
	var m := 1.0
	for raw in ledger():
		if not raw is Dictionary:
			continue
		var entry: Dictionary = raw
		var params: Dictionary = entry.get("params", {})
		if bool(params.get("starts_next_map", false)):
			continue
		if str(params.get("axis", "")) == axis and params.has("mult"):
			m *= float(params.get("mult", 1.0))
	return m


## Removes and returns all ledger entries matching `type`.
func ledger_delta(axis: String) -> float:
	var total := 0.0
	for entry: Dictionary in ledger():
		var params: Dictionary = entry.get("params", {})
		if params.get("axis") == axis and not bool(params.get("starts_next_map", false)):
			total += float(params.get("delta", 0.0))
	return total


func ledger_take(type: String) -> Array:
	var arr := ledger()
	var taken: Array = []
	var kept: Array = []
	for raw in arr:
		if raw is Dictionary and str((raw as Dictionary).get("type", "")) == type:
			taken.append(raw)
		else:
			kept.append(raw)
	arr.clear()
	arr.append_array(kept)
	return taken


## Advances map durations: decrements `maps_left`, activates `starts_next_map` entries for the
## upcoming map, drops finished entries, and resets per-map scheduling state.
func on_map_end() -> void:
	var arr := ledger()
	var kept: Array = []
	var temp_castle_revert := 0
	for raw in arr:
		if not raw is Dictionary:
			continue
		var entry: Dictionary = raw
		var left: int = int(entry.get("maps_left", 0))
		if left < 0:
			kept.append(entry)
			continue
		left -= 1
		entry["maps_left"] = left
		var params: Dictionary = entry.get("params", {})
		if bool(params.get("starts_next_map", false)):
			params["starts_next_map"] = false
		if left > 0:
			kept.append(entry)
		elif str(entry.get("type", "")) == "map_buff" and str(params.get("axis", "")) == "castle_max_temp":
			temp_castle_revert += int(params.get("delta", 0))
	arr.clear()
	arr.append_array(kept)
	if temp_castle_revert > 0 and game != null:
		game.castle_max = maxi(1, int(game.castle_max) - temp_castle_revert)
		game.castle_hp = mini(int(game.castle_hp), int(game.castle_max))
		_emit_changed()
	_scheduled_waves.clear()
	_fired_waves.clear()
	_schedule_initialized = false


func active_curses() -> Array:
	var out: Array = []
	for raw in ledger():
		if raw is Dictionary and str((raw as Dictionary).get("type", "")) == "curse":
			out.append(raw)
	return out


func last_outcome() -> Dictionary:
	return _last_outcome.duplicate(true)


# ------------------------------------------------------------------ conditions

func conditions_met(conds: Dictionary) -> bool:
	if conds.is_empty():
		return true
	for raw_key in conds:
		var key := str(raw_key)
		var val: Variant = conds[raw_key]
		match key:
			"biome":
				var cur_biome := _current_biome()
				if val is Array:
					var ok := false
					for b in val:
						if int(b) == cur_biome:
							ok = true
							break
					if not ok:
						return false
				elif cur_biome != int(val):
					return false
			"map_kind":
				var cur_kind := _current_map_kind()
				if val is Array:
					if cur_kind not in val:
						return false
				elif cur_kind != str(val):
					return false
			"has_family":
				if not _family_open(str(val)):
					return false
			"has_artifact_axis":
				if str(val) not in _owned_artifact_axes():
					return false
			"castle_hp_below":
				if game == null or int(game.castle_hp) >= int(val):
					return false
			"mana_at_least":
				if game == null or float(game.mana) < float(val):
					return false
			"stones_at_least":
				if game == null or int(game.stones) < int(val):
					return false
			"tier_at_least":
				if _current_tier() < int(val):
					return false
			"has_curse":
				var has_any := not active_curses().is_empty() or _legacy_curse_count() > 0
				if has_any != bool(val):
					return false
			"resident":                       # MERCHANTS_V4 §3: a profession's events need it living in the castle
				if game == null or game.get("merchants") == null or not game.merchants.v3_has_resident(str(val)):
					return false
			"has_artifact":
				var has_art := game != null and game.get("artifacts") != null and not (game.artifacts.ids() as Array).is_empty()
				if has_art != bool(val):
					return false
			_:
				push_error("events: unknown condition %s" % key)
				return false
	return true


# ------------------------------------------------------------------ card execution

func _apply_card(event_id: String, card_idx: int, extra: Dictionary, force_ignore: bool) -> bool:
	var ev: Dictionary = data().get("events", {}).get(event_id, {})
	if ev.is_empty():
		return false
	if event_id in _resolved:
		return false
	var cards: Array = ev.get("cards", [])
	if card_idx < 0 or card_idx >= cards.size():
		return false
	var card: Dictionary = cards[card_idx]
	if not force_ignore:
		var reason := _card_block_reason(event_id, card, false)
		if not reason.is_empty():
			return false
	var effects: Array = card.get("effects", []).duplicate()
	var gamble_list: Array = card.get("gamble", [])
	var gamble_idx := -1
	var outcome: Dictionary = {}
	if not gamble_list.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(["ev3_gamble", _run_seed(), _current_map_index(), event_id, card_idx, _gamble_serial])
		gamble_idx = _pick_weighted_index(gamble_list, rng)
		if gamble_idx >= 0:
			outcome = gamble_list[gamble_idx]
			effects.append_array(outcome.get("effects", []))
	if not extra.is_empty():
		var picks := card_choices(event_id, card_idx)
		if not picks.is_empty() and extra.has(picks.field) and not extra[picks.field] in picks.ids:
			return false
	if not _effects_ready(effects, event_id, card_idx, extra):
		return false
	var cost: Dictionary = card.get("cost", {})
	if not _pay_cost(event_id, cost, extra):
		return false
	for effect: Dictionary in effects:
		if not apply_effect(effect, event_id, extra, card_idx):
			return false
	if not gamble_list.is_empty():
		_gamble_serial += 1
	_last_outcome = {
		"event_id": event_id,
		"card": card_idx,
		"gamble_index": gamble_idx,
		"effects": outcome.get("effects", effects).duplicate(true),
	}
	if outcome.has("label_key"):
		_last_outcome["label"] = T.t(str(outcome.label_key))
	_pending.erase(event_id)
	if event_id not in _seen:
		_seen.append(event_id)
	if event_id not in _resolved:
		_resolved.append(event_id)
	_log("event_choose", {
		"id": event_id,
		"card": card_idx,
		"ignore": bool(card.get("ignore", false)),
		"expired": force_ignore,
		"gamble_index": gamble_idx,
	})
	_emit_changed()
	return true


## Delivery checks include the chosen gamble branch. Resolve the same branch on retry.
func _effects_ready(effects: Array, event_id: String, card_idx: int, extra: Dictionary) -> bool:
	var runes := _count_needed_slots(effects, "rune")
	var bodies := _count_needed_slots(effects, "body")
	if runes > 0 and (game == null or game.get("store") == null or game.store.free_slots() < runes):
		return false
	if bodies > 0 and (game == null or game.get("store") == null or game.store.free_armory_slots() < bodies):
		return false
	for raw in effects:
		if not raw is Dictionary:
			return false
		var kind := str(raw.get("type", ""))
		match kind:
			"pack", "merchant_chest":
				if game == null or game.get("merchants") == null or not game.merchants._bazaar_v3().pack_open(raw):
					return false
			"rune_category":
				if (game == null or game.get("merchants") == null or _ensure_v3_state().has("castle_rune_category")
						or str(raw.get("category", "")) not in game.merchants._bazaar_v3().rune_categories()):
					return false
			"body":
				if _body_candidates(event_id, card_idx, str(raw.get("role", "any")), 1).is_empty():
					return false
			"rune":
				if str(raw.get("mode", "")) == "upgrade" and _find_upgradable_rune(extra).is_empty():
					return false
			"artifact_swap":
				if (game == null or game.get("artifacts") == null or game.artifacts.ids().is_empty()
						or _roll_artifacts(event_id, card_idx, 1, raw.get("rarities", ["common", "rare", "epic"]), "").is_empty()):
					return false
			"curse_remove":
				if active_curses().is_empty() and _legacy_curse_count() == 0:
					return false
			"merchant_visit", "resident_restock", "exchange_rate", "priest_heal", "free_dismantle":
				if game == null or game.get("merchants") == null or not RunV3.active(game):
					return false
			"mana", "stones", "castle_hp":
				if game == null:
					return false
			"followup":
				if not data().get("events", {}).has(str(raw.get("event", ""))):
					return false
			"artifact_offer", "resident_capacity", "delayed":
				pass
			_:
				if kind not in LEDGER_ONLY_TYPES:
					return false
	return true


func _card_block_reason(event_id: String, card: Dictionary, bypass_phase: bool) -> String:
	if not bypass_phase and not can_open():
		return T.t("ev3_reason_not_build")
	var event: Dictionary = data().get("events", {}).get(event_id, {})
	var required_resident := str(event.get("conditions", {}).get("resident", ""))
	if required_resident != "" and not conditions_met({"resident": required_resident}):
		return T.t("ev3_reason_condition")
	var conds: Dictionary = card.get("conditions", {})
	if not conds.is_empty() and not conditions_met(conds):
		if conds.has("has_family"):
			return T.t("ev3_reason_family_locked", {"family": T.rune_name(str(conds.get("has_family", "")))})
		return T.t("ev3_reason_condition")
	var cost: Dictionary = card.get("cost", {})
	if cost.has("mana") and (game == null or float(game.mana) < float(cost.mana)):
		return T.t("ev3_reason_mana", {"n": int(ceili(float(cost.mana)))})
	if cost.has("stones") and (game == null or int(game.stones) < int(cost.stones)):
		return T.t("ev3_reason_stones", {"n": int(cost.stones)})
	if cost.has("castle_hp") and (game == null or int(game.castle_hp) <= int(cost.castle_hp)):
		return T.t("ev3_reason_castle_hp")
	if cost.has("artifact_sacrifice"):
		var need := int(cost.artifact_sacrifice)
		if game == null or game.get("artifacts") == null or (game.artifacts.ids() as Array).size() < need:
			return T.t("ev3_reason_no_artifact")
	var direct_effects: Array = card.get("effects", [])
	var max_runes := _count_needed_slots(direct_effects, "rune")
	var max_bodies := _count_needed_slots(direct_effects, "body")
	for raw_out in card.get("gamble", []):
		if raw_out is Dictionary:
			var oeffs: Array = (raw_out as Dictionary).get("effects", [])
			max_runes = maxi(max_runes, _count_needed_slots(direct_effects + oeffs, "rune"))
			max_bodies = maxi(max_bodies, _count_needed_slots(direct_effects + oeffs, "body"))
	if max_runes > 0 and (game == null or game.get("store") == null or int(game.store.free_slots()) < max_runes):
		return T.t("ev3_reason_inv_full")
	if max_bodies > 0 and (game == null or game.get("store") == null or int(game.store.free_armory_slots()) < max_bodies):
		return T.t("ev3_reason_armory_full")
	for raw_eff in direct_effects:
		if not raw_eff is Dictionary:
			continue
		var eff: Dictionary = raw_eff
		match str(eff.get("type", "")):
			"pack", "merchant_chest":
				if game == null or game.get("merchants") == null or not game.merchants._bazaar_v3().pack_open(eff):
					return T.t("merchant_v2_unavailable")
			"curse_remove":
				if active_curses().is_empty() and _legacy_curse_count() == 0:
					return T.t("ev3_reason_no_curse")
			"artifact_swap":
				if game == null or game.get("artifacts") == null or (game.artifacts.ids() as Array).is_empty():
					return T.t("ev3_reason_no_artifact")
			"castle_max_hp_run":
				var delta := int(eff.get("delta", 0))
				if delta < 0 and (game == null or int(game.castle_max) + delta < 1):
					return T.t("ev3_reason_castle_max")
			"rune":
				if str(eff.get("mode", "")) == "upgrade" and _find_upgradable_rune({}).is_empty():
					return T.t("ev3_reason_no_rune")
	return ""


func _count_needed_slots(effects: Array, kind: String) -> int:
	var n := 0
	for raw in effects:
		if not raw is Dictionary:
			continue
		var eff: Dictionary = raw
		if str(eff.get("type", "")) == kind:
			if kind == "rune" and str(eff.get("mode", "")) == "upgrade":
				continue
			n += int(eff.get("count", 1))
	return n


func _pay_cost(event_id: String, cost: Dictionary, extra: Dictionary) -> bool:
	if cost.is_empty():
		return true
	if cost.has("mana"):
		var amt := float(cost.mana)
		if game == null or float(game.mana) < amt:
			return false
		game.mana = maxf(0.0, float(game.mana) - amt)
		_log("event_spend", {"id": event_id, "currency": "mana", "amount": amt})
	if cost.has("stones"):
		var amt_s := int(cost.stones)
		if game == null or int(game.stones) < amt_s:
			return false
		game.stones = maxi(0, int(game.stones) - amt_s)
		_log("event_spend", {"id": event_id, "currency": "stones", "amount": amt_s})
	if cost.has("castle_hp"):
		var dmg := int(cost.castle_hp)
		if game == null or int(game.castle_hp) <= dmg:
			return false
		game.castle_hp = maxi(1, int(game.castle_hp) - dmg)
		_log("event_spend", {"id": event_id, "currency": "castle_hp", "amount": dmg})
	if cost.has("artifact_sacrifice"):
		var count := int(cost.artifact_sacrifice)
		if game == null or game.get("artifacts") == null:
			return false
		var owned: Array = game.artifacts.ids()
		if owned.size() < count:
			return false
		var preferred := str(extra.get("artifact_id", ""))
		var removed: Array = []
		for _i in count:
			var target := ""
			if not preferred.is_empty() and game.artifacts.has(preferred):
				target = preferred
				preferred = ""
			else:
				var cur: Array = game.artifacts.ids()
				if cur.is_empty():
					return false
				target = str(cur[0])
			if not game.artifacts.remove(target):
				return false
			removed.append(target)
		_log("event_sacrifice", {"id": event_id, "artifacts": removed})
	if cost.has("next_map_mult"):
		var spec: Variant = cost.next_map_mult
		if spec is Dictionary:
			var params: Dictionary = (spec as Dictionary).duplicate(true)
			params["starts_next_map"] = true
			_add_ledger("next_map_mult", params, 2, event_id)
	return true


# ------------------------------------------------------------------ effect application

func apply_effect(eff: Dictionary, source: String = "event", extra: Dictionary = {}, card_idx: int = 0) -> bool:
	var kind := str(eff.get("type", ""))
	if _retired_effect(kind, str(eff.get("axis", ""))) or (kind == "curse" and eff.get("id") == "thin_stock"):
		return true  # Older delayed effects still resolve.
	match kind:
		"mana":
			var amt := float(eff.get("amount", 0.0))
			if game == null:
				return false
			if amt > 0.0:
				game.add_mana(amt, _castle_pos(), "event")
			elif amt < 0.0:
				game.mana = maxf(0.0, float(game.mana) + amt)
			_log("event_effect", {"id": source, "type": "mana", "amount": amt})
			return true
		"stones":
			var amt_s := int(eff.get("amount", 0))
			if game == null:
				return false
			if amt_s > 0:
				game.add_stones(amt_s, _castle_pos())
			elif amt_s < 0:
				game.stones = maxi(0, int(game.stones) + amt_s)
			_log("event_effect", {"id": source, "type": "stones", "amount": amt_s})
			return true
		"castle_hp":
			var delta := int(eff.get("amount", 0))
			if game == null:
				return false
			if delta > 0:
				if bool(eff.get("temp_max", false)):
					game.castle_max = int(game.castle_max) + delta
					game.castle_hp = int(game.castle_hp) + delta
					_add_ledger("map_buff", {"axis": "castle_max_temp", "delta": delta}, 1, source)
				else:
					game.castle_hp = mini(int(game.castle_max), int(game.castle_hp) + delta)
			elif delta < 0:
				game.castle_hp = maxi(1, int(game.castle_hp) + delta)
			_log("event_effect", {"id": source, "type": "castle_hp", "amount": delta})
			return true
		"castle_max_hp_run":
			var delta_m := int(eff.get("delta", 0))
			_add_ledger("castle_max_hp_run", {"delta": delta_m}, -1, source)
			if game != null:
				game.castle_max = maxi(1, int(game.castle_max) + delta_m)
				if delta_m > 0:
					game.castle_hp = mini(int(game.castle_max), int(game.castle_hp) + delta_m)
				else:
					game.castle_hp = maxi(1, mini(int(game.castle_hp), int(game.castle_max)))
			_log("event_effect", {"id": source, "type": "castle_max_hp_run", "delta": delta_m})
			return true
		"rune":
			return _apply_rune_effect(eff, source, extra, card_idx)
		"body":
			return _apply_body_effect(eff, source, extra, card_idx)
		"artifact_offer":
			return _apply_artifact_offer(eff, source, card_idx)
		"artifact_swap":
			return _apply_artifact_swap(eff, source, extra, card_idx)
		"curse_remove":
			return _apply_curse_remove(eff, source, extra)
		"curse":
			var cid := _resolve_curse_id(source, card_idx, str(eff.get("id", "random")))
			var cdef: Dictionary = curses_data().get(cid, {})
			var maps_left := int(eff.get("maps", cdef.get("maps", 2)))
			var params: Dictionary = {"id": cid, "axis": str(cdef.get("axis", ""))}
			if cdef.has("mult"):
				params["mult"] = float(cdef.mult)
			if cdef.has("delta"):
				params["delta"] = float(cdef.delta)
			_add_ledger("curse", params, maps_left, source)
			_log("event_curse", {"id": source, "curse": cid, "maps": maps_left})
			return true
		"resident_capacity":                  # MERCHANTS_V4: one more merchant can live in the castle (whole run)
			_add_ledger(kind, _effect_params(eff), -1, source)
			return true
		"merchant_visit", "resident_restock", "exchange_rate", "priest_heal", "free_dismantle", "merchant_chest":
			if game == null or game.get("merchants") == null:
				return false
			_log("event_effect", {"id": source, "type": kind})
			return game.merchants.v3_apply_event(eff, source)
		"rune_category":                      # the run-start castle-rune category pick (MERCHANTS_V4 §1)
			return game != null and game.get("merchants") != null and game.merchants.v3_choose_category(str(eff.get("category", "")))
		"next_map_mult":
			var params_nm := _effect_params(eff)
			params_nm["starts_next_map"] = true
			_add_ledger("next_map_mult", params_nm, 2, source)
			return true
		"seal_preview":
			var params_sp := _effect_params(eff)
			_add_ledger("seal_preview", params_sp, 2, source)
			return true
		"delayed":
			var effs: Array = (eff.get("effects", []) as Array).duplicate(true)
			_timers().append({"kind": "delayed", "waves_left": maxi(1, int(eff.get("waves", 1))), "effects": effs, "source": source})
			_log("event_effect", {"id": source, "type": "delayed", "waves": int(eff.get("waves", 1))})
			return true
		"followup":
			var nxt := str(eff.get("event", ""))
			if nxt.is_empty() or not data().get("events", {}).has(nxt):
				return false
			var chance := float(eff.get("chance", 1.0))
			if chance < 1.0:
				var rng := RandomNumberGenerator.new()
				rng.seed = hash(["ev3_followup", _run_seed(), source, nxt, card_idx])
				if rng.randf() >= chance:
					_log("event_effect", {"id": source, "type": "followup", "event": nxt, "fired": false})
					return true
			_timers().append({"kind": "followup", "waves_left": maxi(1, int(eff.get("waves", 1))), "event": nxt, "source": source})
			_log("event_effect", {"id": source, "type": "followup", "event": nxt, "fired": true})
			return true
		"pack":
			return game != null and game.get("merchants") != null and game.merchants.v3_apply_event(eff, source)
		"map_buff", "faith", "graft_coupon", "wave_preview":
			var params_g := _effect_params(eff)
			var maps_g := int(eff.get("maps", 1))
			if bool(params_g.get("starts_next_map", false)) and maps_g < 2:
				maps_g = 2
			_add_ledger(kind, params_g, maps_g, source)
			return true
		_:
			push_error("events: unknown effect type %s" % kind)
			return false


static func _retired_effect(kind: String, axis: String) -> bool:
	return kind in ["catalogue_line", "catalogue_capacity", "map_element"] or axis in [
		"catalogue_lines", "alchemy_exchange", "next_champion_hp", "upgraded_rune_tower_speed"]


func _apply_rune_effect(eff: Dictionary, source: String, extra: Dictionary, card_idx: int) -> bool:
	if game == null or game.get("store") == null:
		return false
	if str(eff.get("mode", "")) == "upgrade":
		var target := _find_upgradable_rune(extra)
		if target.is_empty():
			return false
		var delta := int(eff.get("delta_grade", 1))
		var gcap := _rune_grade_cap()
		if target.where == "tower":
			var t = target.tower
			var r: Dictionary = t.rune.duplicate(true)
			r["grade"] = clampi(int(r.get("grade", 1)) + delta, 1, gcap)
			t.set_rune(r)
		else:
			var slot: int = int(target.slot)
			var r: Dictionary = (game.inventory[slot] as Dictionary).duplicate(true)
			r["grade"] = clampi(int(r.get("grade", 1)) + delta, 1, gcap)
			game.inventory[slot] = r
			game.store.invalidate(true, false)
		_log("event_effect", {"id": source, "type": "rune_upgrade", "where": target.where})
		return true
	var fam_rule := str(eff.get("family", "open"))
	var count := int(eff.get("count", 1))
	for i in count:
		var node: Dictionary = {}
		if fam_rule == "curated":
			var slot_idx := int(eff.get("slot_index", i))
			var c := _curated_choice(source, slot_idx)
			if not c.is_empty() and game.get("rl") != null:
				var parsed = game.rl.parse(str(c.get("recipe", "")))
				if parsed is Dictionary and parsed.has("rune"):
					node = parsed
		if node.is_empty():
			var fam := _pick_rune_family(fam_rule, source, card_idx, i, extra)
			var g := clampi(int(eff.get("grade", 1)), 1, _rune_grade_cap())
			node = {"rune": fam, "grade": g, "grafts": {}}
		if not game.store.put(node):
			return false
	_log("event_effect", {"id": source, "type": "rune", "family": fam_rule, "count": count})
	return true


func _apply_body_effect(eff: Dictionary, source: String, extra: Dictionary, card_idx: int) -> bool:
	if game == null or game.get("store") == null:
		return false
	var role := str(eff.get("role", "any"))
	var grade := clampi(int(eff.get("grade", 1)), 1, _body_grade_cap())
	var count := int(eff.get("count", 1))
	var choices := int(eff.get("choices", 1))
	var candidates := _body_candidates(source, card_idx, role, maxi(1, choices))
	if candidates.is_empty():
		return false
	for i in count:
		var chosen_id := ""
		var preferred := str(extra.get("body_id", ""))
		if not preferred.is_empty() and preferred in candidates:
			chosen_id = preferred
		else:
			chosen_id = str(candidates[i % candidates.size()])
		var item := {"tower": chosen_id, "grade": grade, "paid": 0}
		if not game.store.put_armory(item):
			return false
	_log("event_effect", {"id": source, "type": "body", "role": role, "grade": grade, "count": count})
	return true


func _apply_artifact_offer(eff: Dictionary, source: String, card_idx: int) -> bool:
	var count := maxi(1, int(eff.get("count", 3)))
	var rarities: Array = eff.get("rarities", ["common"])
	var ids := _roll_artifacts(source, card_idx, count, rarities, "")
	_add_ledger("artifact_offer", {
		"ids": ids,
		"count": count,
		"rarities": rarities.duplicate(),
	}, 1, source)
	if game != null and game.get("artifacts") != null and not ids.is_empty():
		game.artifacts.offer(ids, "event:" + source)
	_log("event_effect", {"id": source, "type": "artifact_offer", "ids": ids})
	return true


func _apply_artifact_swap(eff: Dictionary, source: String, extra: Dictionary, card_idx: int) -> bool:
	if game == null or game.get("artifacts") == null:
		return false
	var owned: Array = game.artifacts.ids()
	if owned.is_empty():
		return false
	var old_id := str(extra.get("artifact_id", ""))
	if old_id.is_empty() or not game.artifacts.has(old_id):
		old_id = str(owned[0])
	var rarities: Array = eff.get("rarities", ["common", "rare", "epic"])
	var rolled := _roll_artifacts(source, card_idx, 1, rarities, old_id)
	if rolled.is_empty():
		return false
	var new_id := str(rolled[0])
	if not game.artifacts.remove(old_id):
		return false
	if not game.artifacts.add(new_id):
		_add_ledger("artifact_offer", {"ids": [new_id], "count": 1, "rarities": rarities.duplicate()}, 1, source)
	_log("event_effect", {"id": source, "type": "artifact_swap", "old": old_id, "new": new_id})
	return true


func _apply_curse_remove(eff: Dictionary, source: String, extra: Dictionary) -> bool:
	var count := maxi(1, int(eff.get("count", 1)))
	var preferred := str(extra.get("curse_id", ""))
	var removed: Array = []
	var arr := ledger()
	for _k in count:
		var idx := -1
		if not preferred.is_empty():
			for i in arr.size():
				var e = arr[i]
				if e is Dictionary and str(e.get("type", "")) == "curse" and str(e.get("params", {}).get("id", "")) == preferred:
					idx = i
					preferred = ""
					break
		if idx < 0:
			for i in arr.size():
				var e = arr[i]
				if e is Dictionary and str(e.get("type", "")) == "curse":
					idx = i
					break
		if idx >= 0:
			var removed_entry: Dictionary = arr[idx]
			removed.append(str(removed_entry.get("params", {}).get("id", "")))
			arr.remove_at(idx)
		elif game != null and game.get("structure_run") is Dictionary:
			var leg: Array = game.structure_run.get("curses", [])
			if not leg.is_empty():
				removed.append(str(leg.pop_front()))
				if game.get("artifacts") != null:
					game.artifacts.on_curses_changed()
	if removed.is_empty():
		return false
	_log("event_effect", {"id": source, "type": "curse_remove", "removed": removed})
	return true


# ------------------------------------------------------------------ view helpers

func _resolve_effects_for_view(event_id: String, card_idx: int, raw_effects: Array) -> Array:
	var out: Array = []
	for raw in raw_effects:
		if not raw is Dictionary:
			continue
		var eff: Dictionary = (raw as Dictionary).duplicate(true)
		match str(eff.get("type", "")):
			"curse":
				var cid := _resolve_curse_id(event_id, card_idx, str(eff.get("id", "random")))
				var cdef: Dictionary = curses_data().get(cid, {})
				eff["id"] = cid
				if cdef.has("name_key"):
					eff["name"] = T.t(str(cdef.name_key))
				if cdef.has("effect_key"):
					eff["effect_text"] = T.t(str(cdef.effect_key))
			"rune":
				if str(eff.get("family", "")) == "curated":
					var c := _curated_choice(event_id, int(eff.get("slot_index", 0)))
					if not c.is_empty():
						eff["recipe"] = str(c.get("recipe", ""))
						eff["curated_id"] = str(c.get("id", ""))
						eff["name"] = Structures.curated_name(c)
			"body":
				var choices := int(eff.get("choices", 1))
				if choices > 1:
					eff["body_ids"] = _body_candidates(event_id, card_idx, str(eff.get("role", "any")), choices)
		out.append(eff)
	return out


# ------------------------------------------------------------------ deterministic helpers

func _add_ledger(type: String, params: Dictionary, maps_left: int, source: String) -> void:
	ledger().append({
		"type": type,
		"params": params.duplicate(true),
		"maps_left": maps_left,
		"source": source,
	})


func _effect_params(eff: Dictionary) -> Dictionary:
	var p: Dictionary = {}
	for k in eff:
		var ks := str(k)
		if ks == "type" or ks == "maps":
			continue
		p[ks] = eff[k]
	return p


func _ensure_v3_state() -> Dictionary:
	if game == null or game.get("campaign") == null or not game.campaign.get("run") is Dictionary:
		return _fallback_v3
	var run: Dictionary = game.campaign.run
	if not run.get("v3") is Dictionary:
		run["v3"] = {}
	var v3: Dictionary = run["v3"]
	if not v3.get("ledger") is Array:
		v3["ledger"] = []
	return v3

var _fallback_v3: Dictionary = {"ledger": []}


func _run_seed() -> int:
	if _map_seed != 0:
		return _map_seed
	if game != null and game.get("campaign") != null and game.campaign.get("run") is Dictionary:
		var rs := int(game.campaign.run.get("seed", 0))
		if rs != 0:
			return rs
	if game != null and game.get("seed_value") != null:
		return int(game.seed_value)
	return 1


func _current_map_index() -> int:
	if game != null and game.get("campaign") != null and game.campaign.get("run") is Dictionary:
		return maxi(1, int(game.campaign.run.get("map_index", _map_index)))
	return maxi(1, _map_index)


func _current_biome() -> int:
	var v3 := _ensure_v3_state()
	if v3.has("biome"):
		return int(v3.biome)
	return int(RunV3.map_info(_current_map_index()).get("biome", 1))


func _current_map_kind() -> String:
	var v3 := _ensure_v3_state()
	if v3.has("map_kind"):
		return str(v3.map_kind)
	if _schedule_initialized:
		return _map_kind
	return str(RunV3.map_info(_current_map_index()).get("kind", "normal"))


func _current_tier() -> int:
	var v3 := _ensure_v3_state()
	return RunV3.tier(_current_map_index(), int(v3.get("seal_add", 0)), int(v3.get("start_tier", 0)))


func _group_open(group: String) -> bool:
	var gdef: Dictionary = data().get("groups", {}).get(group, {})
	if bool(gdef.get("start_open", false)):
		return true
	var v3 := _ensure_v3_state()
	if group in v3.get("unlocked_event_groups", []):
		return true
	if game == null or game.get("unlocks") == null:
		return true
	var u = game.unlocks
	if bool(u.all_open):
		return true
	if bool(u.flag("event_group_" + group, false)) or bool(u.feature("event_group_" + group)):
		return true
	var flag_groups: Variant = u.flag("event_groups", [])
	return flag_groups is Array and group in flag_groups


func _family_open(fam: String) -> bool:
	if game != null and game.get("unlocks") != null:
		return bool(game.unlocks.rune_open(fam))
	if game != null and game.get("spec") is Dictionary:
		return (game.spec.get("runes", {}) as Dictionary).has(fam)
	return true


func _player_families() -> Array[String]:
	var out: Array[String] = []
	if game == null:
		return out
	# Owned runes on towers, inventory, and craft table.
	for item in (game.store.all_items() if game.get("store") != null else []):
		if item is Dictionary and item.has("rune"):
			var fam := str(item.rune)
			if fam not in out:
				out.append(fam)
	# Unlocked families when not in all_open mode.
	if game.get("unlocks") != null and not bool(game.unlocks.all_open):
		for fam_raw in game.unlocks.rune_families:
			var fam := str(fam_raw)
			if not game.unlocks.rune_excluded(fam) and fam not in out:
				out.append(fam)
	return out


func _owned_artifact_axes() -> Array[String]:
	var out: Array[String] = []
	var v3 := _ensure_v3_state()
	for ax in v3.get("artifact_axes", []):
		var s := str(ax)
		if s not in out:
			out.append(s)
	if game == null or game.get("artifacts") == null:
		return out
	var cat: Dictionary = Artifacts.data().get("artifacts", {})
	for raw_id in game.artifacts.ids():
		var aid := str(raw_id)
		var adef: Dictionary = cat.get(aid, {})
		if adef.has("axis"):
			var ax := str(adef.axis)
			if ax not in out:
				out.append(ax)
		var grp := Artifacts.group_of(aid)
		if grp not in out:
			out.append(grp)
		var mapped := _map_legacy_artifact_axis(adef, grp)
		for m in mapped:
			if m not in out:
				out.append(m)
	return out


func _map_legacy_artifact_axis(adef: Dictionary, grp: String) -> Array[String]:
	var res: Array[String] = []
	match grp:
		"fire", "poison":
			res.append("tick")
		"chain":
			res.append("bounce")
		"graft":
			res.append("graft")
		"tower":
			res.append("position")
	if str(adef.get("kind", "")) == "economy":
		res.append("economy")
	return res


func _matches_build(ev: Dictionary) -> bool:
	var fit: Dictionary = ev.get("fit", {})
	if fit.is_empty():
		return false
	var fams: Array = fit.get("families", [])
	if not fams.is_empty():
		var pf := _player_families()
		for f in fams:
			if str(f) in pf:
				return true
	var axes: Array = fit.get("axes", [])
	if not axes.is_empty():
		var pa := _owned_artifact_axes()
		for ax in axes:
			if str(ax) in pa:
				return true
	return false


func _legacy_curse_count() -> int:
	if game != null and game.get("structure_run") is Dictionary:
		return (game.structure_run.get("curses", []) as Array).size()
	return 0


func _rune_grade_cap() -> int:
	if game != null and game.get("unlocks") != null:
		return int(game.unlocks.rune_grade_cap())
	return 5


func _body_grade_cap() -> int:
	if game != null and game.get("unlocks") != null:
		return int(game.unlocks.body_grade_cap())
	return 5


func _castle_pos() -> Vector3:
	if game != null and game.get("wb") != null and game.wb.get("castle_pos") != null:
		return game.wb.castle_pos
	return Vector3.ZERO


func _open_rune_families() -> Array:
	var families: Array = game.spec.get("runes", {}).keys()
	families.sort()
	return families.filter(func(f): return _family_open(str(f)))


## A letter selection uses the same deterministic candidates as delivery.
func card_choices(event_id: String, card_idx: int) -> Dictionary:
	var cards: Array = data().get("events", {}).get(event_id, {}).get("cards", [])
	if card_idx < 0 or card_idx >= cards.size() or not _card_block_reason(event_id, cards[card_idx], false).is_empty():
		return {}
	var card: Dictionary = cards[card_idx]
	if int(card.get("cost", {}).get("artifact_sacrifice", 0)) > 0:
		return {"field": "artifact_id", "ids": game.artifacts.ids()}
	for eff: Dictionary in card.get("effects", []):
		if str(eff.type) == "body" and int(eff.get("choices", 1)) > 1:
			return {"field": "body_id", "ids": _body_candidates(event_id, card_idx, str(eff.get("role", "any")), int(eff.choices)),
				"grade": clampi(int(eff.get("grade", 1)), 1, _body_grade_cap())}
		if str(eff.type) == "rune" and bool(eff.get("selectable", false)):
			return {"field": "rune_family", "ids": _open_rune_families(), "grade": clampi(int(eff.get("grade", 1)), 1, _rune_grade_cap())}
	return {}


func _pick_rune_family(rule: String, source: String, card_idx: int, ordinal: int, extra: Dictionary) -> String:
	var preferred := str(extra.get("rune_family", ""))
	if not preferred.is_empty() and _family_open(preferred):
		return preferred
	var all_fams: Array = game.spec.get("runes", {}).keys() if (game != null and game.get("spec") is Dictionary) else ["fire", "ice", "water", "electric"]
	all_fams.sort()
	if rule != "open" and rule != "any" and rule in all_fams:
		return rule
	var pool: Array = all_fams.filter(func(f): return _family_open(str(f))) if rule == "open" else all_fams
	if pool.is_empty():
		pool = all_fams
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ev3_rune", _run_seed(), _current_map_index(), source, card_idx, ordinal])
	return str(pool[rng.randi_range(0, pool.size() - 1)])


func _curated_choice(source: String, slot_idx: int) -> Dictionary:
	var all_builds: Array = Structures.curated_builds()
	var gcap := _rune_grade_cap()
	var eligible: Array = []
	for raw in all_builds:
		if not raw is Dictionary:
			continue
		var b: Dictionary = raw
		if int(b.get("min_unlocked_grade", 1)) > gcap:
			continue
		var ok := true
		for fam in b.get("required_families", []):
			if not _family_open(str(fam)):
				ok = false
				break
		if ok:
			eligible.append(b)
	if eligible.is_empty():
		eligible = all_builds.duplicate()
	if eligible.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ev3_curated", _run_seed(), _current_map_index(), source])
	var pool := eligible.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool[slot_idx % pool.size()]


func _body_candidates(source: String, card_idx: int, role: String, count: int) -> Array:
	var pool: Array = Bodies.pool_ids(game)
	if role != "any" and not role.is_empty():
		pool = pool.filter(func(id): return Bodies.role(str(id)) == role)
	if game != null and game.get("unlocks") != null:
		var open_pool := pool.filter(func(id): return game.unlocks.body_open(str(id), Bodies.rarity(str(id))))
		if not open_pool.is_empty():
			pool = open_pool
	if pool.is_empty():
		pool = Bodies.attacker_ids()
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ev3_body", _run_seed(), _current_map_index(), source, card_idx, role])
	var shuffled := pool.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = tmp
	return shuffled.slice(0, mini(count, shuffled.size()))


func _roll_artifacts(source: String, card_idx: int, count: int, rarities: Array, exclude_id: String) -> Array:
	var cat: Dictionary = Artifacts.data().get("artifacts", {})
	var keys: Array = cat.keys()
	keys.sort()
	var owned: Array = game.artifacts.ids() if (game != null and game.get("artifacts") != null) else []
	var u = game.get("unlocks") if game != null else null
	var pool: Array = []
	for raw_id in keys:
		var aid := str(raw_id)
		if aid == exclude_id or aid in owned:
			continue
		var r := str(cat[aid].get("rarity", "common"))
		if not rarities.is_empty() and r not in rarities:
			continue
		if u != null and not u.artifact_rarity_open(r):
			continue
		pool.append(aid)
	if pool.size() < count:
		# Fallback to any unowned artifact if rarity filter is exhausted.
		for raw_id in keys:
			var aid := str(raw_id)
			if aid != exclude_id and aid not in owned and aid not in pool:
				pool.append(aid)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ev3_artifact", _run_seed(), _current_map_index(), source, card_idx, count])
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, mini(count, pool.size()))


func _resolve_curse_id(source: String, card_idx: int, requested: String) -> String:
	var table := curses_data()
	if requested != "" and requested != "random" and table.has(requested):
		return requested
	var keys: Array = table.keys()
	keys.sort()
	if keys.is_empty():
		return ""
	var held: Array[String] = []
	for e in active_curses():
		held.append(str((e as Dictionary).get("params", {}).get("id", "")))
	var pool: Array = keys.filter(func(k): return str(k) not in held)
	if pool.is_empty():
		pool = keys
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["ev3_curse", _run_seed(), _current_map_index(), source, card_idx])
	return str(pool[rng.randi_range(0, pool.size() - 1)])


func _find_upgradable_rune(extra: Dictionary) -> Dictionary:
	if game == null:
		return {}
	var gcap := _rune_grade_cap()
	if extra.has("inv_slot"):
		var s := int(extra.inv_slot)
		if s >= 0 and s < game.inventory.size() and game.inventory[s] is Dictionary:
			var r: Dictionary = game.inventory[s]
			if r.has("rune") and int(r.get("grade", 1)) < gcap:
				return {"where": "inventory", "slot": s}
	if extra.has("tower_index"):
		var ti := int(extra.tower_index)
		if ti >= 0 and ti < game.towers.size():
			var t = game.towers[ti]
			if is_instance_valid(t) and t.get("rune") is Dictionary and int(t.rune.get("grade", 1)) < gcap:
				return {"where": "tower", "tower": t}
	for t in game.towers:
		if is_instance_valid(t) and t.get("rune") is Dictionary and int(t.rune.get("grade", 1)) < gcap:
			return {"where": "tower", "tower": t}
	for i in game.inventory.size():
		var item = game.inventory[i]
		if item is Dictionary and item.has("rune") and int(item.get("grade", 1)) < gcap:
			return {"where": "inventory", "slot": i}
	return {}


func _pick_weighted_index(entries: Array, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for raw in entries:
		if raw is Dictionary:
			total += maxf(0.0, float((raw as Dictionary).get("w", 1.0)))
	if total <= 0.0:
		return 0 if not entries.is_empty() else -1
	var roll := rng.randf() * total
	var acc := 0.0
	for i in entries.size():
		var raw = entries[i]
		if raw is Dictionary:
			acc += maxf(0.0, float((raw as Dictionary).get("w", 1.0)))
			if roll <= acc:
				return i
	return entries.size() - 1


func _log(ev_name: String, payload: Dictionary) -> void:
	if game != null and game.get("runlog") != null:
		game.runlog.add(ev_name, payload)


func _emit_changed() -> void:
	if game != null and game.has_signal("changed"):
		game.changed.emit()


# ------------------------------------------------------------------ v2: timers (delayed effects, follow-up stages)

## Run-wide countdowns kept in campaign.run.v3.ev_timers: {kind: "delayed"|"followup", waves_left, effects|event, source}.
## They count cleared waves across maps (a loan taken on the last wave of a map is due on the next map).
func _timers() -> Array:
	var v3 := _ensure_v3_state()
	if not v3.get("ev_timers") is Array:
		v3["ev_timers"] = []
	return v3["ev_timers"]


func _tick_timers() -> void:
	var arr := _timers()
	if arr.is_empty():
		return
	var due: Array = []
	var kept: Array = []
	for raw in arr:
		if not raw is Dictionary:
			continue
		var t: Dictionary = raw
		t["waves_left"] = int(t.get("waves_left", 1)) - 1
		if int(t.waves_left) <= 0:
			due.append(t)
		else:
			kept.append(t)
	arr.clear()
	arr.append_array(kept)
	for t: Dictionary in due:
		var src := str(t.get("source", ""))
		if str(t.get("kind", "")) == "followup":
			var nxt := str(t.get("event", ""))
			if not nxt.is_empty() and nxt not in _pending and nxt not in _resolved:
				_pending.append(nxt)
				_log("event_arrived", {"id": nxt, "stage_of": src})
		else:
			var parts: Array = []
			for raw_eff in t.get("effects", []):
				if raw_eff is Dictionary:
					apply_effect(raw_eff, src, {}, -1)
					for ln in effect_lines(raw_eff, src, -1):
						parts.append(str(ln.text))
			var title := T.t(str(data().get("events", {}).get(src, {}).get("title_key", src)))
			if game != null and game.has_method("notify_key") and not parts.is_empty():
				game.notify_key("ev3_delayed_fired", T.t("ev3_delayed_fired", {"event": title, "what": ", ".join(parts)}))
			_log("event_delayed_fired", {"id": src})
	_emit_changed()


## Delayed effects and follow-ups still waiting (HUD / tests).
func timers() -> Array:
	return _timers().duplicate(true)


# ------------------------------------------------------------------ v2: panel view (docs/design/run_v3/PLAYTEST_2026-12-09.md D7)

const _BAD_WHEN_HIGH := ["tower_price_growth", "traveling_merchant_price", "shop_price", "graft_fee"]


## The whole decision-panel dict for one letter: story, silence footer, and per choice its cost lines, outcome lines
## (tone cost/gain/loss/delayed/chance/neutral + semantic icon) and, for a recipe, the rune item. All text comes from
## the effect data, so a card never promises something the engine does not do.
func panel_view(event_id: String) -> Dictionary:
	var ev: Dictionary = data().get("events", {}).get(event_id, {})
	if ev.is_empty():
		return {}
	var story := T.t(str(ev.get("story_key", ev.get("line_key", ""))))
	var out := {"title": T.t(str(ev.get("title_key", event_id))), "line": story, "story": story, "silence": "",
		"options": [], "cancel": true, "archetype": "relic", "is_event": true,
		"confirm_text": T.t("ev3_choose") if T.has("ev3_choose") else T.t("structure_reveal_confirm")}
	var sil: Array = []
	for raw in ev.get("silence", []):
		if raw is Dictionary:
			for ln in effect_lines(raw, event_id, -1):
				sil.append(str(ln.text))
	if not sil.is_empty():
		out.silence = T.t("ev3_silence", {"what": ", ".join(sil)})
	var raw_cards: Array = ev.get("cards", [])
	for i in raw_cards.size():
		var card: Dictionary = raw_cards[i]
		if bool(card.get("ignore", false)) and int(data().get("version", 1)) >= 2:
			continue
		var reason := _card_block_reason(event_id, card, false)
		var cost_lines: Array = []
		var cost: Dictionary = card.get("cost", {})
		for k in ["mana", "stones", "castle_hp", "artifact_sacrifice"]:
			if cost.has(k):
				cost_lines.append({"text": T.t("ev3_cost_line_" + k, {"n": _num(cost[k])}), "tone": "cost", "icon": _COST_ICON[k]})
		var lines: Array = []
		var rune_item: Dictionary = {}
		for raw_eff in card.get("effects", []):
			if not raw_eff is Dictionary:
				continue
			lines.append_array(effect_lines(raw_eff, event_id, i))
			if rune_item.is_empty() and str(raw_eff.get("type", "")) == "rune" and str(raw_eff.get("family", "")) == "curated":
				rune_item = _curated_item(event_id, int(raw_eff.get("slot_index", 0)))
		for g in card.get("gamble", []):
			if g is Dictionary:
				var gtext := T.t(str(g.label_key)) if g.has("label_key") else ", ".join(_texts(g.get("effects", []), event_id, i))
				lines.append({"text": T.t("ev3_maybe", {"what": gtext}), "tone": "chance", "icon": "dice"})
		var icon := _card_icon(card)
		var desc_parts: Array = []
		for ln in cost_lines + lines:
			desc_parts.append(str(ln.text))
		out.options.append({"label": T.t(str(card.get("label_key", ""))), "icon": icon, "desc": "\n".join(desc_parts),
			"disabled": not reason.is_empty(), "reason": reason, "rarity": "rare" if not cost_lines.is_empty() else "common",
			"cost": "", "cost_lines": cost_lines, "lines": lines, "rune": rune_item, "card_index": i})
	var extra_c := int(game.mods.flat("v3_event_extra_choice")) if game != null and game.get("mods") != null and game.mods.any("v3_event_extra_choice") else 0
	for _ei in extra_c:
		var mm := RunV3.money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0
		var bm := roundi(30.0 * mm)
		var bs := maxi(1, roundi(2.0 * mm))
		out.options.append({"label": T.t("ev3_extra_choice"), "icon": "mana", "desc": "", "disabled": false, "reason": "",
			"rarity": "common", "cost": "", "cost_lines": [], "v3_extra": true, "mana": bm, "stones": bs,
			"lines": [{"text": "+%d %s" % [bm, T.t("ev3_word_mana")], "tone": "gain", "icon": "mana"},
				{"text": "+%d %s" % [bs, T.t("ev3_word_stones")], "tone": "gain", "icon": "stones"}]})
	return out


const _COST_ICON := {"mana": "mana", "stones": "stones", "castle_hp": "castle", "artifact_sacrifice": "artifact"}


func _card_icon(card: Dictionary) -> String:
	for raw in card.get("effects", []):
		if raw is Dictionary:
			return _effect_icon(raw)
	if not (card.get("gamble", []) as Array).is_empty():
		return "dice"
	return "seal"


func _effect_icon(eff: Dictionary) -> String:
	match str(eff.get("type", "")):
		"mana": return "mana"
		"stones": return "stones"
		"castle_hp", "castle_max_hp_run": return "castle"
		"rune": return "rune"
		"body": return "body"
		"artifact_offer", "artifact_swap": return "artifact"
		"pack": return "chest"
		"curse", "curse_remove": return "curse"
		"faith": return "faith"
		"catalogue_line", "catalogue_capacity", "resident_capacity", "merchant_visit", "resident_restock", "exchange_rate", "free_dismantle", "merchant_chest", "rune_category": return "shop"
		"priest_heal": return "castle"
		"wave_preview", "seal_preview": return "eye"
		"graft_coupon": return "coupon"
		"map_element": return "map"
		"delayed", "followup": return "clock"
	return "seal"


func _texts(effs: Array, event_id: String, card_idx: int) -> Array:
	var out: Array = []
	for raw in effs:
		if raw is Dictionary:
			for ln in effect_lines(raw, event_id, card_idx):
				out.append(str(ln.text))
	return out


func _num(v) -> String:
	var f := float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.001 else T._fmt_param(f)


## Signed percent of a multiplier in the locale's style: TR "+%30", EN "+30%".
func _pct(mult: float) -> String:
	var p := int(round((mult - 1.0) * 100.0))
	var sign := "+" if p >= 0 else "−"
	return ("%s%%%d" % [sign, absi(p)]) if T.lang == "tr" else ("%s%d%%" % [sign, absi(p)])


func _signed(n: float) -> String:
	return ("+" if n >= 0.0 else "−") + _num(absf(n))


func _curated_item(event_id: String, slot_idx: int) -> Dictionary:
	var c := _curated_choice(event_id, slot_idx)
	if c.is_empty() or game == null or game.get("rl") == null:
		return {}
	var parsed = game.rl.parse(str(c.get("recipe", "")))
	return parsed if parsed is Dictionary and parsed.has("rune") else {}


## Player-facing lines of one effect: [{text, tone, icon}].
func effect_lines(eff: Dictionary, event_id: String, card_idx: int) -> Array:
	var kind := str(eff.get("type", ""))
	if _retired_effect(kind, str(eff.get("axis", ""))) or (kind == "curse" and eff.get("id") == "thin_stock"):
		return []
	var icon := _effect_icon(eff)
	match kind:
		"mana", "stones":
			var n := float(eff.get("amount", 0))
			return [{"text": "%s %s" % [_signed(n), T.t("ev3_word_" + kind)], "tone": "gain" if n >= 0.0 else "loss", "icon": icon}]
		"castle_hp":
			var d := int(eff.get("amount", 0))
			if d >= 0 and bool(eff.get("temp_max", false)):
				return [{"text": T.t("ev3_fx_castle_temp", {"n": d}), "tone": "gain", "icon": icon}]
			return [{"text": T.t("ev3_fx_castle", {"n": _signed(d)}), "tone": "gain" if d >= 0 else "loss", "icon": icon}]
		"castle_max_hp_run":
			var dm := int(eff.get("delta", 0))
			return [{"text": T.t("ev3_fx_castle_max_run", {"n": _signed(dm)}), "tone": "gain" if dm >= 0 else "loss", "icon": icon}]
		"rune":
			if str(eff.get("mode", "")) == "upgrade":
				return [{"text": T.t("ev3_fx_rune_upgrade", {"n": int(eff.get("delta_grade", 1))}), "tone": "gain", "icon": icon}]
			if str(eff.get("family", "")) == "curated":
				var c := _curated_choice(event_id, int(eff.get("slot_index", 0)))
				return [{"text": Structures.curated_name(c) if not c.is_empty() else T.t("ev3_fx_rune_recipe"), "tone": "gain", "icon": icon}]
			var key := "ev3_fx_rune_pick" if bool(eff.get("selectable", false)) else "ev3_fx_rune_open"
			return [{"text": T.t(key, {"g": clampi(int(eff.get("grade", 1)), 1, _rune_grade_cap())}), "tone": "gain", "icon": icon}]
		"body":
			var role := str(eff.get("role", "any"))
			var role_w := T.t("ev3_word_role_" + role) if T.has("ev3_word_role_" + role) else ""
			var ch := int(eff.get("choices", 1))
			if ch > 1 and game != null:
				ch = _body_candidates(event_id, card_idx, role, ch).size()
			var key_b := "ev3_fx_body_choice" if ch > 1 else "ev3_fx_body"
			var grade := clampi(int(eff.get("grade", 1)), 1, _body_grade_cap())
			return [{"text": T.t(key_b, {"n": ch, "role": role_w, "g": grade}).strip_edges().replace("  ", " "), "tone": "gain", "icon": icon}]
		"artifact_offer":
			var rar: Array = eff.get("rarities", ["common"])
			var names: Array = []
			for r in rar:
				names.append(T.t("rarity_" + str(r)))
			var cnt := int(eff.get("count", 1))
			var key_a := "ev3_fx_artifact_choice" if cnt > 1 else "ev3_fx_artifact"
			return [{"text": T.t(key_a, {"n": cnt, "rarity": " / ".join(names)}), "tone": "gain", "icon": icon}]
		"artifact_swap":
			return [{"text": T.t("ev3_fx_artifact_swap"), "tone": "neutral", "icon": icon}]
		"curse_remove":
			return [{"text": T.t("ev3_fx_curse_remove"), "tone": "gain", "icon": icon}]
		"curse":
			var cid := _resolve_curse_id(event_id, maxi(0, card_idx), str(eff.get("id", "random")))
			var cdef: Dictionary = curses_data().get(cid, {})
			var cname := T.t(str(cdef.get("name_key", ""))) if cdef.has("name_key") else cid
			var ctext := T.t(str(cdef.get("effect_key", ""))) if cdef.has("effect_key") else ""
			return [{"text": T.t("ev3_fx_curse", {"name": cname, "what": ctext, "n": int(eff.get("maps", cdef.get("maps", 2)))}), "tone": "loss", "icon": icon}]
		"resident_capacity":
			return [{"text": T.t("ev3_fx_resident_capacity", {"n": int(eff.get("delta", 1))}), "tone": "gain", "icon": icon}]
		"merchant_visit":
			var mtype := str(eff.get("merchant", ""))
			return [{"text": T.t("ev3_fx_merchant_visit", {"name": T.t("bz4_merchant_" + mtype) if mtype != "" else T.t("ev3_fx_any_merchant")}), "tone": "gain", "icon": icon}]
		"resident_restock":
			return [{"text": T.t("ev3_fx_resident_restock"), "tone": "gain", "icon": icon}]
		"exchange_rate":
			var dr := int(eff.get("delta", 0))
			return [{"text": T.t("ev3_fx_exchange_rate", {"n": _signed(dr)}), "tone": "gain" if dr < 0 else "loss", "icon": icon}]
		"priest_heal":
			return [{"text": T.t("ev3_fx_priest_heal_next" if bool(eff.get("starts_next_map", false)) else "ev3_fx_priest_heal", {"n": int(eff.get("amount", 0))}), "tone": "gain", "icon": icon}]
		"free_dismantle":
			return [{"text": T.t("ev3_fx_free_dismantle"), "tone": "gain", "icon": icon}]
		"merchant_chest":
			var kind_key := {"rune": "bz3_chest_rune", "artifact": "bz3_chest_artifact", "gamble": "bz4_gamble_name"}
			var label := T.t(str(kind_key.get(str(eff.get("kind", "body")), "bz3_chest_tower")))
			return [{"text": T.t("ev3_fx_merchant_chest", {"what": label}), "tone": "gain", "icon": icon}]
		"rune_category":
			return [{"text": T.t("ev3_fx_rune_category", {"what": T.t("bz4_cat_" + str(eff.get("category", "")))}), "tone": "gain", "icon": icon}]
		"pack":
			var size := str(eff.get("size", "small"))
			var pk := ("bz3_pack_rune_" if str(eff.get("kind", "body")) == "rune" else "bz3_pack_") + size
			var out_p: Array = [{"text": T.t(pk), "tone": "gain", "icon": icon}]
			if float(eff.get("curse_chance", 0.0)) > 0.0:
				out_p.append({"text": T.t("ev3_maybe", {"what": T.t("ev3_fx_cursed_card")}), "tone": "chance", "icon": "dice"})
			return out_p
		"map_buff", "next_map_mult", "faith":
			var axis := str(eff.get("axis", ""))
			var scope := "ev3_scope_this_map"
			if kind == "next_map_mult" or bool(eff.get("starts_next_map", false)):
				scope = "ev3_scope_next_map"
			if axis == "castle_max_temp":
				return [{"text": T.t("ev3_fx_castle_temp_next" if bool(eff.get("starts_next_map", false)) else "ev3_fx_castle_temp", {"n": int(eff.get("delta", 0))}), "tone": "gain", "icon": "castle"}]
			var mult := float(eff.get("mult", 1.0))
			var good := (mult >= 1.0) != (axis in _BAD_WHEN_HIGH)
			var akey := "ev3_axis_" + axis
			var what := T.t(akey, {"p": _pct(mult)}) if T.has(akey) else "%s %s" % [axis, _pct(mult)]
			return [{"text": T.t(scope, {"what": what}), "tone": "gain" if good else "loss", "icon": "faith" if kind == "faith" else icon}]
		"seal_preview":
			return [{"text": T.t("ev3_fx_seal_preview", {"n": int(eff.get("extra_choices", 1))}), "tone": "gain", "icon": icon}]
		"graft_coupon":
			var gk := "ev3_fx_coupon_next" if bool(eff.get("starts_next_map", false)) else "ev3_fx_coupon"
			return [{"text": T.t(gk, {"n": int(eff.get("count", 1))}), "tone": "gain", "icon": icon}]
		"wave_preview":
			var wl: Array = []
			if float(eff.get("double_wave_bonus_add", 0.0)) > 0.0:
				wl.append({"text": T.t("ev3_fx_double_bonus", {"p": _pct(1.0 + float(eff.double_wave_bonus_add))}), "tone": "gain", "icon": icon})
			return wl
		"delayed":
			var w := int(eff.get("waves", 1))
			var out_d: Array = []
			for raw in eff.get("effects", []):
				if raw is Dictionary:
					for ln in effect_lines(raw, event_id, card_idx):
						out_d.append({"text": T.t("ev3_later", {"n": w, "what": str(ln.text)}), "tone": "delayed", "icon": "clock"})
			return out_d
		"followup":
			var what_f := T.t(str(eff.get("text_key", "ev3_fu_generic")))
			if float(eff.get("chance", 1.0)) < 1.0:
				return [{"text": T.t("ev3_maybe", {"what": what_f}), "tone": "chance", "icon": "dice"}]
			return [{"text": T.t("ev3_later", {"n": int(eff.get("waves", 1)), "what": what_f}), "tone": "delayed", "icon": "clock"}]
	return []
