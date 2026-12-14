extends RefCounted
## Run v3 shops and merchant instances, as specified in docs/design/MERCHANTS_V4.md.

const PATH := "res://data/merchants_v3.json"
const V4_PATH := "res://data/merchants_v4.json"
const RunV3 := preload("res://scripts/run_v3.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")
const Artifacts := preload("res://scripts/artifacts.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")
const DataOverride := preload("res://scripts/data_override.gd")
const T := preload("res://ui/i18n.gd")

const LEGACY_TYPES := {"smith": "tower_merchant", "runesmith": "rune_merchant", "keeper": "packer"}

static var _cfg: Dictionary = {}
static var _v4: Dictionary = {}

var game
var _merchants_ref: WeakRef
var _initialized := false
var _map_index := 1
var _castle_runes: Array = []
var _castle_towers: Array = []
var _added_runes: Array = []
var _visitors: Array = []
var _residents: Array = []
var _showcase: Array = []
var _arrivals: Array = []
var _next_heal := 0
var _visit_serial := 0
var _pack_serial := 0
var _showcase_serial := 0
var _free_opens_used := 0

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var loaded: Variant = DataOverride.load_json(PATH)
		_cfg = loaded if loaded is Dictionary else {}
	return _cfg


func _init(g, m) -> void:
	game = g
	_merchants_ref = weakref(m) if m != null else null


func _m():
	return _merchants_ref.get_ref() if _merchants_ref != null else null


func showcase() -> Array:
	if not _is_active():
		return []
	_ensure_initialized()
	var out: Array = []
	for entry in _showcase:
		out.append(_showcase_view(entry))
	return out


func buy_showcase(i: int) -> Dictionary:
	if not _is_active() or game.bazaar_closed():
		return {"ok": false, "reason": "not_v3"}
	if game != null and game.has_method("gate") and not game.gate("merchant"):
		return {"ok": false, "reason": "gated"}
	_ensure_initialized()
	if i < 0 or i >= _showcase.size():
		return {"ok": false, "reason": "invalid"}
	var entry: Dictionary = _showcase[i]
	if bool(entry.get("sold", false)):
		return {"ok": false, "reason": "merchant_sold"}
	var m = _m()
	if m != null and not m.pending.is_empty():
		return {"ok": false, "reason": "merchant_pending"}
	var price := _showcase_price(entry)
	var item := {"kind": str(entry.get("kind", "body")), "size": str(entry.size), "role": "any"}
	if not _can_deliver("pack", item):
		return {"ok": false, "reason": "merchant_full"}
	if not _can_afford("stones", price):
		_notify("merchant_stones")
		return {"ok": false, "reason": "merchant_stones"}
	var opened := _open_v3_pack(item, "showcase", str(entry.id), price)
	if opened.is_empty():
		return {"ok": false, "reason": "unavailable"}
	_spend("stones", price)
	entry["sold"] = true
	_after_tx("showcase_buy", {"id": str(entry.id), "size": str(entry.size), "price": price})
	return {
		"ok": true,
		"pack": _showcase_view(entry),
		"options": (opened.options as Array).duplicate(true),
		"kept": int(opened.kept),
		"price": price,
	}


func apply_pack_curse(curse_data: Dictionary) -> void:
	if not _is_active() or curse_data.is_empty():
		return
	var cid := str(curse_data.get("id", ""))
	if cid.is_empty() or cid == "thin_stock":
		return
	var cdef: Dictionary = cfg().pack_curses.curses.get(cid, {})
	var maps_left := int(curse_data.get("maps_left", cdef.get("maps", cfg().pack_curses.maps_left)))
	var params: Dictionary = {
		"id": cid,
		"axis": str(curse_data.get("axis", cdef.get("axis", ""))),
	}
	if curse_data.has("mult"):
		params["mult"] = float(curse_data.mult)
	elif cdef.has("mult"):
		params["mult"] = float(cdef.mult)
	if curse_data.has("delta"):
		params["delta"] = float(curse_data.delta)
	elif cdef.has("delta"):
		params["delta"] = float(cdef.delta)
	_ledger().append({
		"type": "curse",
		"params": params,
		"maps_left": maps_left,
		"source": "bazaar_v3_pack",
	})
	if game != null and game.get("runlog") != null:
		game.runlog.add("pack_curse_taken", {"curse": cid, "maps_left": maps_left})


func _open_v3_pack(item: Dictionary, source_merchant: String, source_offer: String, paid_price: int) -> Dictionary:
	var m = _m()
	if m == null or not m.pending.is_empty():
		return {}
	var kind := str(item.get("kind", "body"))
	var size := str(item.get("size", "small"))
	var ptable: Dictionary = _pack_table(kind)
	var pdef: Dictionary = ptable.get(size, {})
	if pdef.is_empty():
		return {}
	var shown := int(item.get("shown", pdef.get("shown", 4)))
	var kept := int(pdef.get("kept", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_run_seed(), _map_index, _pack_serial + 1, "bz3_pack", kind, size, str(item.get("role", "")), str(item.get("family", ""))])
	var options: Array = []
	if kind == "rune":
		options = _roll_rune_pack_options(item, pdef, shown, rng)
	elif kind == "artifact":
		options = _roll_artifact_pack_options(pdef, shown, rng)
	elif kind == "gamble":
		options = _roll_gamble_options(shown, rng)
	else:
		options = _roll_body_pack_options(item, pdef, shown, rng)
	if options.size() != shown or options.size() < kept:
		return {}
	# Pack curse rule (BALANCE.md §6): large and mega packs have 0.20 chance that 1 shown card is cursed
	# (one grade or one rarity higher + a visible curse from the 8-curse table, maps_left = 2).
	var curse_chance := pack_curse_chance(pdef, size)
	if curse_chance > 0.0 and rng.randf() < curse_chance:
		var eligible: Array = options.filter(_curse_upgrade_available)
		if not eligible.is_empty():
			_apply_curse_to_option(eligible[rng.randi_range(0, eligible.size() - 1)], kind, rng)
	var quality := str(pdef.get("quality", "common"))
	var pending_pack := {
		"pack": {"kind": {"body": "tower_any", "artifact": "artifact_any", "gamble": "gamble_any"}.get(kind, "rune_any"), "size": size, "quality": quality},
		"options": options,
		"kept": kept,
		"merchant": source_merchant,
		"offer": source_offer,
		"paid": paid_price,
		"v3": true,
	}
	_pack_serial += 1
	m.pending = pending_pack
	return pending_pack


## The price/roll table of a pack kind ("body" | "rune" | "artifact").


static func _pack_table(kind: String) -> Dictionary:
	var pr: Dictionary = cfg().prices
	match kind:
		"rune": return pr.rune_packs
		"artifact": return pr.get("artifact_packs", {})
		"gamble": return config().get("gamble", {})
	return pr.packs


static func pack_definition(kind: String, size: String) -> Dictionary:
	return _pack_table(kind).get(size, {})


static func pack_curse_chance(pdef: Dictionary, size: String) -> float:
	var rule: Dictionary = cfg().pack_curses
	return float(pdef.get("curse_chance", rule.chance)) if size in rule.sizes and not pdef.is_empty() else 0.0


## Artifact packs (user 9 Dec 2026): N unowned artifacts from one narrow rarity band, keep one.


func _roll_artifact_pack_options(pdef: Dictionary, shown: int, rng: RandomNumberGenerator) -> Array:
	var band := _artifact_band(pdef)
	if band.is_empty():
		return []
	var used := {}
	var out: Array = []
	for _i in shown:
		var rar := _weighted_key(rng, band)
		var pool: Array = _artifact_pool(rar).filter(func(x): return not used.has(x))
		if pool.is_empty():
			for r in band:
				pool = _artifact_pool(str(r)).filter(func(x): return not used.has(x))
				if not pool.is_empty():
					rar = str(r)
					break
		if pool.is_empty():
			break
		var aid := str(pool[rng.randi_range(0, pool.size() - 1)])
		used[aid] = true
		out.append({"artifact": aid, "rarity": rar})          # the band rarity the pool was drawn from
	return out


## Unowned run-v3 artifacts of one rarity.


func _artifact_pool(rarity: String) -> Array:
	var owned: Array = game.artifacts.ids() if (game != null and game.get("artifacts") != null) else []
	var cat: Dictionary = Artifacts.data().get("artifacts", {})
	var out: Array = []
	var have := V3Artifacts.runes_in_play(game)
	for aid in V3Artifacts.pool():
		var s := str(aid)
		if not (s in owned) and cat.has(s) and (game.get("artifacts") == null or game.artifacts.legendary_room(s)) and V3Artifacts.rarity(s, str(cat[s].get("rarity", "common"))) == rarity \
				and V3Artifacts.fits(game, s, have):
			out.append(s)
	out.sort()
	return out


func _artifact_band(pdef: Dictionary) -> Dictionary:
	var band := {}
	for r in pdef.get("rarity_weights", {}):
		if float(pdef.rarity_weights[r]) > 0.0 and not _artifact_pool(str(r)).is_empty():
			band[str(r)] = float(pdef.rarity_weights[r])
	return band


func _roll_body_pack_options(item: Dictionary, pdef: Dictionary, shown: int, rng: RandomNumberGenerator) -> Array:
	var role := str(item.get("role", "any"))
	if pdef.get("rarity_weights") is Dictionary:
		# user 9 Dec 2026: a pack never mixes common with rare — every card comes from the pack's narrow rarity band
		# (only rarities with an open body count), its grade from the pack's own grade table
		var band := _pack_band(pdef, role)
		if band.is_empty():
			return []
		var out: Array = []
		for _i in shown:
			var rar := str(_weighted_key(rng, band))
			var pool := _band_bodies(rar, role)
			var gw: Array = pdef.get("grade_weights", [70, 25, 5, 0, 0])
			# the gamble (user 9 Dec 2026): a chest may roll up to G5, past the tree's crafting grade cap
			var grade := clampi(Towers.weighted(rng, gw) + 1, 1, int(Bodies.data().max_grade))
			out.append({"tower": str(pool[rng.randi_range(0, pool.size() - 1)]), "grade": grade})
		return out
	var quality := str(pdef.get("quality", "common"))
	var weights: Array = Packs.data().quality_weights.get(quality, Packs.data().quality_weights.common).get("tower", [60, 25, 10, 4, 1])
	var out_legacy: Array = []
	for _i in shown:
		var rank := Towers.weighted(rng, weights)
		var body := _roll_body_with_role(rng, rank, role)
		if body.is_empty():
			return []
		out_legacy.append(body)
	return out_legacy


## Open bodies of one rarity for a pack role ("any" = attackers and supporters alike).


func _band_bodies(rarity: String, role: String) -> Array:
	var open := _open_bodies() + (_open_supporters() if role in ["any", "supporter"] else [])
	if role == "attacker" or role == "supporter":
		open = open.filter(func(id): return Bodies.role(str(id)) == role)
	var seen := {}
	var out: Array = []
	for id in open:
		if Bodies.rarity(str(id)) == rarity and not seen.has(str(id)):
			seen[str(id)] = true
			out.append(str(id))
	return out


## The pack's rarity band restricted to rarities that have an open body for the role ({} = the pack cannot roll).


func _pack_band(pdef: Dictionary, role: String) -> Dictionary:
	var band := {}
	for r in pdef.get("rarity_weights", {}):
		if float(pdef.rarity_weights[r]) > 0.0 and not _band_bodies(str(r), role).is_empty():
			band[str(r)] = float(pdef.rarity_weights[r])
	return band


static func _weighted_key(rng: RandomNumberGenerator, w: Dictionary) -> String:
	var total := 0.0
	for k in w: total += float(w[k])
	var x := rng.randf() * total
	var keys: Array = w.keys()
	keys.sort()
	for k in keys:
		x -= float(w[k])
		if x <= 0.0:
			return str(k)
	return str(keys.back())


## A body pack of this size can be offered: its rarity band has an open body for the role.


func pack_open(item: Dictionary) -> bool:
	if str(item.get("kind", "body")) in ["rune", "gamble"]:
		var pdef: Dictionary = _pack_table(str(item.kind)).get(str(item.get("size", "small")), {})
		if pdef.is_empty(): return false
		if item.kind == "rune": return not _open_rune_families().is_empty()
		return _gamble_capacity() >= int(item.get("shown", pdef.get("shown", 4)))
	if str(item.get("kind", "")) == "artifact":
		var adef: Dictionary = _pack_table("artifact").get(str(item.get("size", "small")), {})
		if adef.is_empty() or game.artifacts.is_full(): return false
		var available: int = 0
		for r in _artifact_band(adef): available += _artifact_pool(str(r)).size()
		return available >= int(item.get("shown", adef.get("shown", 3)))
	var pdef: Dictionary = cfg().prices.packs.get(str(item.get("size", "small")), {})
	if pdef.is_empty(): return false
	if not pdef.get("rarity_weights") is Dictionary:
		return true
	return not _pack_band(pdef, str(item.get("role", "any"))).is_empty()


## The gambler's chest (MERCHANTS_V4 §2): every option is rolled with no rules — a body, a rune or an artifact, any
## rarity, any grade G1–G5; one chest can hold a legendary G5 next to a common G1.
func _roll_gamble_options(shown: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var bodies := _open_bodies() if game.armory_free_slots("tower") > 0 else []
	var runes := _open_rune_families() if game.store.free_slots() > 0 else []
	var arts: Array = []
	for r in ["common", "rare", "epic", "legendary"]:
		for id in (_artifact_pool(r) if not game.artifacts.is_full() else []):
			if id not in arts:
				arts.append(id)
	for i in shown:
		var kinds: Array = []
		if not bodies.is_empty(): kinds.append("body")
		if not runes.is_empty(): kinds.append("rune")
		if not arts.is_empty(): kinds.append("artifact")
		if kinds.is_empty():
			break
		match str(kinds[rng.randi_range(0, kinds.size() - 1)]):
			"body":
				out.append({"tower": str(bodies[rng.randi_range(0, bodies.size() - 1)]), "grade": rng.randi_range(1, 5)})
			"rune":
				out.append({"rune": str(runes[rng.randi_range(0, runes.size() - 1)]), "grade": rng.randi_range(1, 5), "grafts": {}})
			"artifact":
				var a := str(arts[rng.randi_range(0, arts.size() - 1)])
				arts.erase(a)
				out.append({"artifact": a, "rarity": V3Artifacts.rarity(a, str(Artifacts.data().artifacts[a].rarity))})
	return out


func _roll_rune_pack_options(item: Dictionary, pdef: Dictionary, shown: int, rng: RandomNumberGenerator) -> Array:
	var fams := _open_rune_families()
	if fams.is_empty():
		return []
	var wanted := str(item.get("family", "any"))
	var weights: Array = pdef.get("grade_weights", [65, 25, 8, 2, 0])
	var gcap: int = int(game.unlocks.rune_grade_cap()) if (game != null and game.get("unlocks") != null) else 5
	var out: Array = []
	for _i in shown:
		var fam := wanted if (wanted != "any" and wanted in fams) else str(fams[rng.randi_range(0, fams.size() - 1)])
		var grade := clampi(Towers.weighted(rng, weights) + 1, 1, 5)     # chests may roll past the cap (gamble, 9 Dec)
		out.append({"rune": fam, "grade": grade, "grafts": {}})
	return out


func _curse_upgrade_available(opt: Dictionary) -> bool:
	if opt.has("rune"):
		return int(opt.get("grade", 1)) < 5
	if opt.has("tower"):
		if int(opt.get("grade", 1)) < int(Bodies.data().max_grade): return true
		var order: Array = Bodies.rarity_order()
		var rank: int = order.find(Bodies.rarity(str(opt.tower)))
		return rank >= 0 and rank + 1 < order.size() and _open_bodies().any(func(id): return Bodies.rarity(str(id)) == str(order[rank + 1]))
	if opt.has("artifact"):
		var aid: String = str(opt.artifact)
		var order: Array = ["common", "rare", "epic", "legendary"]
		var rank: int = order.find(V3Artifacts.rarity(aid, str(Artifacts.data().artifacts[aid].rarity)))
		return rank >= 0 and rank + 1 < order.size() and not _artifact_pool(str(order[rank + 1])).is_empty()
	return false


func _apply_curse_to_option(opt: Dictionary, _kind: String, rng: RandomNumberGenerator) -> void:
	var upgraded := false
	if opt.has("tower"):
		var bid := str(opt.tower)
		var g := int(opt.get("grade", 1))
		var max_g := int(Bodies.data().max_grade)
		var order: Array = Bodies.rarity_order()
		var r_idx := order.find(Bodies.rarity(bid))
		var higher_bodies: Array = []
		if r_idx >= 0 and r_idx + 1 < order.size():
			var next_r := str(order[r_idx + 1])
			higher_bodies = _open_bodies().filter(func(id): return Bodies.rarity(str(id)) == next_r)
		var prefer_rarity := (not higher_bodies.is_empty()) and (g >= max_g or rng.randf() < 0.5)
		if prefer_rarity:
			opt["tower"] = str(higher_bodies[rng.randi_range(0, higher_bodies.size() - 1)])
			opt["cursed_upgrade"] = "rarity"
			upgraded = true
		elif g < max_g:
			opt["grade"] = g + 1
			opt["cursed_upgrade"] = "grade"
			upgraded = true
		elif not higher_bodies.is_empty():
			opt["tower"] = str(higher_bodies[rng.randi_range(0, higher_bodies.size() - 1)])
			opt["cursed_upgrade"] = "rarity"
			upgraded = true
	elif opt.has("rune"):
		var g := int(opt.get("grade", 1))
		if g < 5:
			opt["grade"] = g + 1
			opt["cursed_upgrade"] = "grade"
			upgraded = true
	elif opt.has("artifact"):
		var aid: String = str(opt.artifact)
		var order: Array = ["common", "rare", "epic", "legendary"]
		var rank: int = order.find(V3Artifacts.rarity(aid, str(Artifacts.data().artifacts[aid].rarity)))
		if rank >= 0 and rank + 1 < order.size():
			var higher: Array = _artifact_pool(str(order[rank + 1]))
			if not higher.is_empty():
				opt["artifact"] = str(higher[rng.randi_range(0, higher.size() - 1)])
				opt["rarity"] = str(order[rank + 1])
				opt["cursed_upgrade"] = "rarity"
				upgraded = true
	if not upgraded:
		return
	var curse := _pick_curse(rng)
	opt["curse"] = curse


func _pick_curse(rng: RandomNumberGenerator) -> Dictionary:
	var table: Dictionary = cfg().pack_curses.curses
	var keys: Array = table.keys()
	keys.sort()
	var active_ids: Array = []
	for e in _ledger():
		if e is Dictionary and str(e.get("type", "")) == "curse":
			active_ids.append(str(e.get("params", {}).get("id", "")))
	var pool := keys.filter(func(k): return not (str(k) in active_ids))
	if pool.is_empty():
		pool = keys
	var cid := str(pool[rng.randi_range(0, pool.size() - 1)])
	var cdef: Dictionary = table[cid]
	var out := {
		"id": cid,
		"axis": str(cdef.axis),
		"maps_left": int(cdef.get("maps", cfg().pack_curses.maps_left)),
		"name_key": "ev3_curse_%s_name" % cid,
		"effect_key": "ev3_curse_%s_effect" % cid,
	}
	if cdef.has("mult"):
		out["mult"] = float(cdef.mult)
	if cdef.has("delta"):
		out["delta"] = float(cdef.delta)
	return out


func _artifact_pack_price(pdef: Dictionary, shown: int) -> float:
	var arts: Dictionary = cfg().prices.artifacts
	var w := 0.0
	var sum := 0.0
	for r in pdef.get("rarity_weights", {}):
		w += float(pdef.rarity_weights[r])
		sum += float(pdef.rarity_weights[r]) * float(arts.get(str(r), 16))
	var single := sum / maxf(1.0, w)
	var f: Dictionary = cfg().prices.get("artifact_pack_pricing", {}).get("shown_factor", {"2": 0.6, "3": 0.75, "4": 0.9})
	return single * float(f.get(str(shown), 0.75))


func _shop_price_mult() -> float:
	var m := _ledger_mult("shop_price")
	if game != null and RunV3.active(game):           # "Expensive Bazaar" seal (old saves: "bazaar_closed")
		m *= RunV3.seal_value(game.v3_state().get("seal_mods", []), "price_mult", 1.0)
	if game != null and game.get("mods") != null and game.mods.any("shop_price"):
		m *= float(game.mods.value("shop_price", 1.0))
	return maxf(0.1, m)


func _merchant_price_mult() -> float:
	return maxf(0.1, _ledger_mult("traveling_merchant_price"))


func _can_afford(currency: String, price: int) -> bool:
	if game == null:
		return false
	if currency == "mana":
		return float(game.mana) >= float(price)
	return int(game.stones) >= price


func _spend(currency: String, price: int) -> void:
	if price <= 0 or game == null:
		return
	if currency == "mana":
		game.mana = maxf(0.0, float(game.mana) - float(price))
	else:
		game.stones = maxi(0, int(game.stones) - price)


func _pack_meta(item: Dictionary) -> Dictionary:
	var kind := str(item.get("kind", "body"))
	var size := str(item.get("size", "small"))
	var ptable: Dictionary = _pack_table(kind)
	var pdef: Dictionary = ptable.get(size, {})
	var shown := int(item.get("shown", pdef.get("shown", 4)))
	var kept := int(pdef.get("kept", 1))
	var min_rarity := str(pdef.get("min_rarity", pdef.get("quality", pdef.get("rarity", "common"))))
	return {
		"size": size,
		"kind": kind,
		"shown": shown,
		"kept": kept,
		"picks": kept,
		"min_rarity": min_rarity,
		"curse_chance": pack_curse_chance(pdef, size),
	}


func _showcase_view(entry: Dictionary) -> Dictionary:
	var size := str(entry.get("size", "small"))
	var kind := str(entry.get("kind", "body"))
	var meta := _pack_meta({"size": size, "kind": kind})
	return {
		"id": str(entry.id),
		"archetype": str(entry.archetype),
		"size": size,
		"kind": kind,
		"shown": int(meta.shown),
		"kept": int(meta.kept),
		"picks": int(meta.picks),
		"min_rarity": str(meta.min_rarity),
		"price": _showcase_price(entry),
		"currency": str(entry.get("currency", "stones")),
		"sold": bool(entry.get("sold", false)),
		"curse_chance": float(meta.curse_chance),
	}


func _is_active() -> bool:
	return RunV3.active(game)


func _run_seed() -> int:
	if game != null and game.get("campaign") != null and game.campaign.run is Dictionary:
		return int(game.campaign.run.get("seed", game.get("seed_value") if game.get("seed_value") != null else 0))
	return int(game.get("seed_value")) if (game != null and game.get("seed_value") != null) else 0


func _ledger() -> Array:
	if game == null or game.get("campaign") == null or not (game.campaign.run is Dictionary):
		return []
	if not (game.campaign.run.get("v3") is Dictionary):
		game.campaign.run["v3"] = {}
	var v3: Dictionary = game.campaign.run.v3
	if not (v3.get("ledger") is Array):
		v3["ledger"] = []
	return v3.ledger


func _ledger_mult(axis: String) -> float:
	var m := 1.0
	for raw in _ledger():
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		var params: Dictionary = entry.get("params", {}) if entry.get("params") is Dictionary else {}
		if bool(params.get("starts_next_map", false)):
			continue
		if str(params.get("axis", "")) == axis and params.has("mult"):
			m *= float(params.mult)
	return m


func _has_artifact(id: String) -> bool:
	return game != null and game.get("artifacts") != null and game.artifacts.has(id)


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _normalize_showcase(raw: Dictionary) -> Dictionary:
	return {
		"id": str(raw.get("id", "")),
		"archetype": str(raw.get("archetype", "outpost")),
		"size": str(raw.get("size", "small")),
		"kind": str(raw.get("kind", "body")),
		"currency": str(raw.get("currency", "stones")),
		"sold": bool(raw.get("sold", false)),
		"free": bool(raw.get("free", false)),
	}


func _notify(key: String) -> void:
	if game != null and game.has_method("notify_key"):
		game.notify_key(key, T.t(key))


func _after_tx(log_event: String, payload: Dictionary) -> void:
	if game != null and game.get("audio") != null:
		game.audio.play("eco.buy")
	if game != null and game.get("runlog") != null:
		game.runlog.add(log_event, payload)
	var m = _m()
	if m != null:
		m.serial += 1
	_emit_changed()


func _emit_changed() -> void:
	if game != null and game.has_signal("changed"):
		game.changed.emit()


func _extra_merchant_count() -> int:
	var extra := 0
	for entry in _ledger():
		if not (entry is Dictionary):
			continue
		var etype := str(entry.get("type", ""))
		var params: Dictionary = entry.get("params", {}) if entry.get("params") is Dictionary else {}
		if bool(params.get("starts_next_map", false)):
			continue
		if etype in ["extra_merchant", "travelling_merchant", "old_friend"] or str(params.get("axis", "")) == "extra_merchant":
			extra += int(params.get("delta", params.get("count", params.get("amount", entry.get("delta", entry.get("count", 1))))))
	if game != null and game.get("mods") != null:
		extra += int(game.mods.flat("extra_merchant")) + int(game.mods.flat("travelling_merchants"))
	if game != null and game.get("unlocks") != null:
		if bool(game.unlocks.flag("old_friend", false)) or bool(game.unlocks.flag("extra_merchant", false)):
			extra += 1
	return maxi(0, extra)


static func config() -> Dictionary:
	if _v4.is_empty():
		_v4 = DataOverride.load_json(V4_PATH)
	return _v4


static func income_scale(map_index: int) -> float:
	return 1.0 + float(config().price_scale_per_map) * maxi(0, map_index - 1)


func rune_categories() -> Array:
	if not _is_active() or _open_rune_families().size() <= int(config().castle.rune_limit):
		return []
	var open := _open_rune_families()
	return config().castle.categories.keys().filter(func(key): return _overlaps(config().castle.categories[key], open))


static func _overlaps(a: Array, b: Array) -> bool:
	return a.any(func(id): return id in b)


func choose_category(category: String) -> bool:
	if category not in rune_categories() or _state().has("castle_rune_category"):
		return false
	_state()["castle_rune_category"] = category
	_pick_castle_runes(category)
	# Category answers may be deferred until stock has already sold: update the pool without renewing uses.
	for merchant: Dictionary in _visitors + _residents:
		if merchant.type == "rune_merchant":
			merchant.pool = _instance_pool("rune", str(merchant.id), int(config().professions.rune_merchant.pool))
			merchant.products = merchant.products.slice(0, merchant.pool.size())
			for i: int in merchant.products.size():
				merchant.products[i].item.rune = merchant.pool[i]
	_added_runes.clear()
	for merchant: Dictionary in _residents:
		if merchant.type == "rune_merchant":
			for id in merchant.pool:
				if id not in _added_runes: _added_runes.append(id)
	_emit_changed()
	return true


func castle_runes() -> Array:
	if not _is_active():
		return []
	_ensure_initialized()
	return _castle_runes + _added_runes


func castle_towers() -> Array:
	if not _is_active():
		return []
	_ensure_initialized()
	return _castle_towers.duplicate()


func _pick_castle_runes(category: String) -> void:
	var settings: Dictionary = config().castle
	var open := _open_rune_families()
	var rng := _rng(["castle_runes", category])
	var preferred: Array = settings.categories.get(category, [])
	var picks := open.filter(func(id): return id in preferred)
	_shuffle(picks, rng)
	_castle_runes = picks.slice(0, int(settings.category_count))
	var rest := open.filter(func(id): return id not in _castle_runes)
	_shuffle(rest, rng)
	_castle_runes.append_array(rest.slice(0, int(settings.rune_limit) - _castle_runes.size()))


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_pick_castle_runes(str(_state().get("castle_rune_category", "")))
	var pool := _open_bodies()
	var rng := _rng(["castle_towers"])
	_shuffle(pool, rng)
	_castle_towers = pool.slice(0, int(config().castle.tower_start))
	if _castle_towers.any(func(id): return Bodies.role(str(id)) == "supporter"):
		return
	for id in pool:
		if Bodies.role(str(id)) == "supporter" and not _castle_towers.is_empty():
			_castle_towers[-1] = id
			break


func capacity() -> int:
	if not _is_active():
		return 0
	var extra := maxi(0, _flat("resident_capacity"))
	for entry in _ledger():                             # castle letters (guild_offer) can lodge more merchants
		if entry is Dictionary and str(entry.get("type", "")) == "resident_capacity":
			extra += int((entry.get("params", {}) as Dictionary).get("delta", 1))
	if _has_artifact("V3S_TRADER"):
		extra += int(V3Artifacts.param("V3S_TRADER", "capacity", 1.0))
	return mini(RunV3.CASTLE_BOOTH_LIMIT, int(config().merchant.resident_capacity) + extra)


func _trader_free_open_available() -> bool:
	return _has_artifact("V3S_TRADER") and _free_opens_used < int(V3Artifacts.param("V3S_TRADER", "free_recruits", 3.0))


func has_resident(type: String) -> bool:
	return _is_active() and _active_residents().any(func(m): return m.type == type)


func _flat(stat: String) -> int:
	return int(game.mods.flat(stat)) if game.get("mods") != null else 0


func catalogue() -> Array:
	var out: Array = []
	for id in castle_towers():
		out.append({"id": "castle_" + str(id), "type": "body", "item": {"tower": id, "grade": 1},
			"currency": "stones", "stock": -1, "price": castle_body_price(str(id))})
	return out


## The one castle body price (run v3): the catalogue card, the armory button and the charge all read it
## (10 Dec 2026: the charge used the old roads economy, e.g. map 6 offer 59 / charge 37 stones).
func castle_body_price(id: String, grade := 1) -> int:
	var price := _price("body", {"tower": id, "grade": clampi(grade, 1, 5)}, true)
	return game.artifacts.trade_favour_price(price) if price > 0 and game.get("artifacts") != null else price


func buy_line(id: String) -> bool:
	return _is_active() and id.begins_with("castle_") and game.buy_body(id.trim_prefix("castle_"))


func _active_residents() -> Array:
	var limit := RunV3.CASTLE_BOOTH_LIMIT
	if _residents.size() <= limit:
		return _residents
	# Older saves can own more merchants than there are booths. Rotate them without losing ownership.
	var first := ((_map_index - 1) * limit) % _residents.size()
	var active: Array = []
	for slot in limit:
		active.append(_residents[(first + slot) % _residents.size()])
	return active


func _active_merchants() -> Array:
	var active := _active_residents()
	return active + _visitors.slice(0, RunV3.CASTLE_BOOTH_LIMIT - active.size())


func visiting_merchants() -> Array:
	var views: Array = []
	if not _is_active() or game.bazaar_closed():
		return views
	for m: Dictionary in _active_merchants():
		var resident: bool = m in _residents
		var products: Array = []
		for p: Dictionary in m.products:
			var row := p.duplicate(true)
			row["buy_price"] = _product_price(m, p)
			if p.line_type == "exchange":
				row.item["rate"] = row.buy_price
			row["sold"] = not _available(m, p)
			if p.line_type == "pack":
				row.merge(_pack_meta(p.item), true)
				row.item.merge(_pack_meta(p.item))
			products.append(row)
		views.append({"id": m.id, "type": m.type, "name_key": "bz4_merchant_" + str(m.type),
			"resident": resident, "open_price": _resident_price(m), "products": products,
			"rate": int(m.get("rate", 0)), "heal": int(m.get("heal", 0))})
	return views


func add_to_stall(merchant_id: String, _product_id: String = "", replace_id: String = "") -> Dictionary:
	if not _allowed():
		return {"ok": false}
	var m := _find_merchant(merchant_id)
	if m not in _visitors or has_resident(str(m.type)):
		return {"ok": false}
	var replaced := _find_merchant(replace_id)
	if _residents.size() >= capacity() and replaced not in _residents:
		return {"ok": false, "need_replace": true}
	if not replace_id.is_empty() and replaced not in _residents:
		return {"ok": false}
	var price := _resident_price(m)
	if not _can_afford("stones", price):
		_notify("merchant_stones")
		return {"ok": false}
	if price == 0:
		_free_opens_used += 1
	_spend("stones", price)
	_residents.erase(replaced)
	_visitors.erase(m)
	_residents.append(m)
	if m.type == "rune_merchant":
		for id in m.pool:
			if id not in _added_runes:
				_added_runes.append(id)
	if game.get("court") != null:
		game.court.arrive(false)
	_after_tx("merchant_resident", {"merchant": merchant_id, "replace": replace_id, "price": price})
	return {"ok": true}


func buy_once(merchant_id: String, product_id: String, tower_id := -1, decision := false) -> bool:
	if not _is_active() or game.bazaar_closed() or (not decision and not _allowed()):
		return false
	var m := _find_merchant(merchant_id)
	var p := _find_product(m, product_id)
	if p.is_empty() or not _available(m, p):
		return false
	var kind := str(p.line_type)
	if decision and kind != "dismantle":
		return false
	var price := _product_price(m, p)
	var currency := str(p.currency)
	if not _can_afford(currency, price):
		_notify("merchant_mana" if currency == "mana" else "merchant_stones")
		return false
	match kind:
		"body":
			if game.armory_free_slots("tower") < 1 or not game.store.put_armory({"tower": p.item.tower, "grade": p.item.grade, "paid": price}):
				return false
			game.economy.note_body_bought(Bodies.role(str(p.item.tower)))
		"rune":
			var rune: Dictionary = p.item.duplicate(true)
			rune["paid_mana"] = price
			if not game.store.put(rune):
				return false
			game.economy.on_rune_bought(str(p.item.rune))
		"pack":
			if not _can_open_pack(p.item) or _open_v3_pack(p.item, merchant_id, product_id, price).is_empty():
				return false
		"exchange":
			game.stones += 1
			m["exchange_used"] = int(m.get("exchange_used", 0)) + 1
			m["exchange_bought"] = true
		"heal":
			_heal(int(m.heal))
		"dismantle":
			if tower_id < 0 and game.get("selected_tower") != null:
				tower_id = int(game.selected_tower.tid)       # the blacksmith works on the selected tower
			if tower_id < 0:
				_notify("bz4_pick_tower")
				return false
			if game.recover_tower(tower_id).is_empty():
				return false
			m["free_dismantle"] = false
	_spend(currency, price)
	if kind != "exchange":
		p["sold"] = true
	_after_tx("merchant_v4_buy", {"merchant": merchant_id, "product": product_id, "type": kind, "currency": currency, "price": price})
	return true


func _heal(amount: int) -> void:
	game.castle_hp = mini(int(game.castle_max), int(game.castle_hp) + amount)


func _available(m: Dictionary, p: Dictionary) -> bool:
	match str(p.line_type):
		"exchange":
			var limit := int(config().professions[m.type].max_per_wave) if m in _residents else 1
			return int(m.get("exchange_used", 0)) < limit and (m in _residents or not bool(m.get("exchange_bought", false)))
		"heal":
			return not bool(p.sold) and int(game.castle_hp) < int(game.castle_max)
		"pack":
			return not bool(p.sold) and pack_open(p.item)
	return not bool(p.sold)


func _product_price(m: Dictionary, p: Dictionary) -> int:
	if p.line_type == "exchange":
		var base := int(m.rate) + int(config().professions[m.type].step_mana) * int(m.get("exchange_used", 0))
		return maxi(1, roundi(base * _shop_price_mult() * (1.0 if m in _residents else float(config().merchant.buy_once_mult))))
	if p.line_type == "dismantle" and bool(m.get("free_dismantle", false)):
		return 0
	var premium := 1.0 if m in _residents else float(config().merchant.buy_once_mult)
	return _price(str(p.line_type), p.item, false, premium)


func _price(kind: String, item: Dictionary, castle: bool, mult := 1.0) -> int:
	var base := 0.0
	var prices: Dictionary = cfg().prices
	match kind:
		"body":
			var id := str(item.tower)
			if _has_artifact("V3S_SUPPORT_RING") and Bodies.role(id) == "supporter":
				return 0
			var tower: Dictionary = RunV3.cfg().economy.tower
			var growth := float(tower.growth)
			if _has_artifact("V3S_CROWD"):
				growth = float(V3Artifacts.entry("V3S_CROWD").params.growth)
			growth *= _ledger_mult("tower_price_growth")
			base = float(tower.base) * pow(growth, int(game.economy.tower_buys))
			base *= float(prices.body_rarity_mult.get(Bodies.rarity(id), 1.0)) * float(prices.body_grade_mult[int(item.grade) - 1])
			base *= float(prices.body_mult)
		"rune":
			return game.economy.rune_cost(str(item.rune), false, mult * _merchant_price_mult())
		"pack":
			var pdef: Dictionary = _pack_table(str(item.kind)).get(str(item.size), {})
			if item.kind == "artifact":
				base = _artifact_pack_price(pdef, int(item.get("shown", pdef.get("shown", 3))))
			else:
				base = float(pdef.get("price", cfg().prices.packs.get(str(item.size), {}).get("price", 10)))
		"heal":
			base = float(config().professions.priest.mana)
		"dismantle":
			base = float(config().professions.blacksmith.stones)
		"resident":
			base = float(config().professions[str(item.type)].resident_cost)
			mult *= float(game.mods.value("trade_open_price", 1.0)) if game.get("mods") != null else 1.0
	var quote := base * mult * income_scale(_map_index) * _shop_price_mult()
	if kind == "body" and game.get("mods") != null: quote *= game.mods.value("tower_cost", 1.0)
	if not castle:
		quote *= _merchant_price_mult()
	return maxi(1, game.artifacts.merchant_price(quote, castle) if game.get("artifacts") != null else roundi(quote))


func _resident_price(m: Dictionary) -> int:
	if _has_artifact("V3S_TRADER") and _free_opens_used < int(V3Artifacts.param("V3S_TRADER", "free_recruits", 3.0)):
		return 0
	return _price("resident", {"type": m.type}, false)


func _allowed() -> bool:
	return _is_active() and not game.bazaar_closed() and (not game.has_method("gate") or game.gate("merchant"))


func _find_merchant(id: String) -> Dictionary:
	for m: Dictionary in _active_merchants():
		if str(m.id) == id:
			return m
	return {}


static func _find_product(m: Dictionary, id: String) -> Dictionary:
	for p: Dictionary in m.get("products", []):
		if str(p.id) == id:
			return p
	return {}


func _state() -> Dictionary:
	_ledger()
	return game.campaign.run.v3


func _rng(salt: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_run_seed(), salt])
	return rng


func _open_bodies() -> Array:
	var pool := Bodies.ids()
	pool.sort()
	return game.unlocks.filter("body", pool, Bodies.rarity) if game.get("unlocks") != null else pool


func _open_rune_families() -> Array:
	var pool: Array = game.spec.runes.keys()
	pool.sort()
	return game.unlocks.filter("rune", pool) if game.get("unlocks") != null else pool


func _open_types() -> Array:
	var types: Array = config().professions.keys()
	if game.get("unlocks") == null or game.unlocks.all_open:
		return types
	var declared: Array = _state().get("open_merchants", [])
	var legacy := {}                                     # profiles from before v4 hold the old type names
	for old in LEGACY_TYPES:
		legacy[LEGACY_TYPES[old]] = old
	var out: Array = []
	if _state().has("open_merchants"):
		# Faith-tree run (game.gd writes the tree's merchant list at run start): only those visit, plus the tower
		# merchant (MERCHANT_ROOT). The snapshot's merchant_open() is true for every type in v3 runs, so it must not
		# widen this list (effect audit 11 Dec 2026: MERCH_M1..M6 had no effect). Runs without the list keep the old path.
		# User 13 Dec 2026: a merchant the tree has not opened never visits, the tower merchant included (it is
		# MERCHANT_ROOT's unlock, no longer a free default).
		for type in types:
			if type in declared or (legacy.has(type) and str(legacy[type]) in declared):
				out.append(type)
		return out
	for type in types:
		if type == "tower_merchant" or type in declared or game.unlocks.merchant_open(type) \
				or (legacy.has(type) and game.unlocks.merchant_open(str(legacy[type]))):
			out.append(type)
	return out


## False when a profession would arrive with nothing to sell (user 13 Dec 2026: a rune merchant came with an empty
## stall because every unlocked rune was already a castle rune).
func _has_stock(type: String) -> bool:
	var spec: Dictionary = config().professions.get(type, {})
	if not spec.has("pool"):
		return true
	return not _instance_pool(str(spec.product), "stock_check", 1).is_empty()


func _instance_pool(product: String, id: String, count: int) -> Array:
	var pool := _open_bodies().filter(func(key): return key not in _castle_towers) if product == "body" else 		_open_rune_families().filter(func(key): return key not in _castle_runes)
	_shuffle(pool, _rng(["merchant_pool", id]))
	return pool.slice(0, count)


func _create_merchant(type: String, id: String) -> Dictionary:
	var spec: Dictionary = config().professions[type]
	var rng := _rng(["merchant_traits", id])
	var m := {"id": id, "type": type, "pool": [], "products": [], "roll": 0}
	if spec.has("pool"):
		m.pool = _instance_pool(str(spec.product), id, int(spec.pool))
	if spec.has("rate"):
		m["rate"] = rng.randi_range(int(spec.rate[0]), int(spec.rate[1]))
	if spec.has("heal"):
		m["heal"] = rng.randi_range(int(spec.heal[0]), int(spec.heal[1]))
	_restock(m)
	return m


func _restock(m: Dictionary, reset_uses := true) -> void:
	m["roll"] = int(m.get("roll", 0)) + 1
	var rng := _rng(["merchant_stock", m.id, _map_index, m.roll])
	var spec: Dictionary = config().professions[m.type]
	var product := str(spec.product)
	if reset_uses:
		m["exchange_used"] = 0
		m["exchange_bought"] = false
		m["free_dismantle"] = false
	elif product in ["exchange", "heal", "dismantle"]:
		return
	var items: Array = []
	var kind := product
	var currency := "stones"
	match product:
		"body":
			var pool: Array = m.pool.filter(func(id): return id not in _castle_towers)
			_shuffle(pool, rng)
			for id in pool.slice(0, int(spec.stock)):
				items.append({"tower": id, "grade": 2 if rng.randf() < float(spec.grade_2_chance) else 1})
		"rune":
			currency = "mana"
			for id in m.pool:
				items.append({"rune": id, "grade": 1, "grafts": {}})
		"pack":
			for i in int(spec.stock):
				var pack := _roll_packer_chest(rng, spec)
				if not pack.is_empty():
					items.append(pack)
		"gamble":
			kind = "pack"
			for i in int(spec.stock):
				items.append({"kind": "gamble", "size": "small"})
		"exchange", "heal":
			currency = "mana"
			items.append({"kind": product, "amount": int(m.get("heal", 1))})
		"dismantle":
			items.append({"kind": product})
	m.products = []
	for i in items.size():
		m.products.append({"id": "%s_%d_%d_%d" % [m.id, _map_index, m.roll, i],
			"line_type": kind, "item": items[i], "currency": currency, "sold": false})


func _roll_packer_chest(rng: RandomNumberGenerator, spec: Dictionary) -> Dictionary:
	var kind := "artifact" if rng.randf() < float(spec.artifact_chance) else ("rune" if rng.randf() < 0.5 else "body")
	var band := {}
	for size in spec.size_weights:
		if pack_open({"kind": kind, "size": size}):
			band[size] = spec.size_weights[size]
	if band.is_empty():
		kind = "rune"
		band = spec.size_weights
	var out := {"kind": kind, "size": _weighted_key(rng, band)}
	if kind == "artifact":
		var counts: Array = cfg().prices.artifact_pack_pricing.shown_choices
		out["shown"] = counts[rng.randi_range(0, counts.size() - 1)]
	return out


func on_map_start(map_index: int) -> void:
	if not _is_active():
		return
	_map_index = maxi(1, map_index)
	_ensure_initialized()
	var expected := mini(int(config().castle.tower_limit), int(config().castle.tower_start) + _map_index - 1)
	var pool := _open_bodies().filter(func(id): return id not in _castle_towers)
	_shuffle(pool, _rng(["castle_towers_map", _map_index]))
	if _map_index > 1 and _castle_towers.size() < expected and not pool.is_empty():
		_castle_towers.append(pool.front())
	game.economy.rune_buys.clear()
	game.economy.tower_buys = 0
	game.economy.supporter_buys = 0
	_keep_letter_chests()
	_visitors.clear()
	var active := _active_residents()
	for m: Dictionary in active:
		_restock(m)
	var open := _open_types().filter(func(type): return not _residents.any(func(m): return m.type == type) and _has_stock(type))
	_shuffle(open, _rng(["visitors", _map_index]))
	var queued := _arrivals.duplicate()
	_arrivals.clear()
	for requested in queued:
		var type := str(open.front()) if str(requested).is_empty() and not open.is_empty() else str(requested)
		if type.is_empty() or _residents.any(func(m): return m.type == type) or _visitors.any(func(m): return m.type == type) \
				or not _has_stock(type):
			continue
		_admit_visitor(type, active.size())
		open.erase(type)
	for i in mini(open.size(), maxi(0, int(config().merchant.base_count) + _extra_merchant_count() - _visitors.size())):
		_admit_visitor(str(open[i]), active.size())
	if _next_heal > 0:
		_heal(_next_heal)
		_next_heal = 0
	# the run-start category pick (only with more unlocked runes than the castle sells)
	if _map_index == 1 and not rune_categories().is_empty() and not _state().has("castle_rune_category") \
			and game.get("events") != null and game.events != null:
		game.events.offer("castle_rune_category")
	_emit_changed()


func _admit_visitor(type: String, resident_count: int) -> void:
	if _visitors.size() + resident_count < RunV3.CASTLE_BOOTH_LIMIT:
		_arrive(type)
	elif type not in _arrivals:
		_arrivals.append(type)


func _arrive(type: String) -> void:
	_visit_serial += 1
	_visitors.append(_create_merchant(type, "bz4_%d_%d" % [_map_index, _visit_serial]))


func _keep_letter_chests() -> void:
	_showcase = _showcase.filter(func(chest): return bool(chest.get("free", false)) and not bool(chest.sold))


func on_map_end() -> void:
	_visitors.clear()
	_keep_letter_chests()


func on_wave_cleared() -> void:
	for m: Dictionary in _visitors + _residents:
		m["exchange_used"] = 0


func on_champion_killed(archetype: String) -> void:
	if not _is_active():
		return
	var size := str(cfg().showcase.champion_pack.get(archetype, RunV3.champion(archetype).get("pack", "small")))
	for i in 1 + maxi(0, _flat("showcase_extra")):
		var rng := _rng(["champion_chest", _map_index, _showcase_serial + 1])
		var weights: Dictionary = config().castle.chest_weights
		var kind := _weighted_key(rng, weights)
		var chosen_size := size
		while chosen_size != "small" and not pack_open({"kind": kind, "size": chosen_size}):
			chosen_size = "large" if chosen_size == "mega" else "small"
		if not pack_open({"kind": kind, "size": chosen_size}):
			kind = "rune"
			chosen_size = "large" if size == "mega" else size
		_add_chest(kind, chosen_size, archetype)
	_emit_changed()


func _add_chest(kind: String, size: String, archetype: String, free := false) -> void:
	_showcase_serial += 1
	_showcase.append({"id": "sc_%d_%d" % [_map_index, _showcase_serial], "archetype": archetype,
		"kind": kind, "size": size, "sold": false, "free": free})


func apply_event(effect: Dictionary, source: String) -> bool:
	if not _is_active():
		return false
	match str(effect.type):
		"merchant_visit":
			_arrivals.append(str(effect.get("merchant", effect.get("profession", ""))))
		"resident_restock":
			for m: Dictionary in _residents:
				_restock(m, false)
		"exchange_rate":
			for m: Dictionary in _residents:
				if m.type == "money_changer":
					m.rate = maxi(1, int(m.rate) + int(effect.delta))
		"priest_heal":
			if bool(effect.get("starts_next_map", false)):
				_next_heal += int(effect.amount)
			else:
				_heal(int(effect.amount))
		"free_dismantle":
			for m: Dictionary in _residents:
				if m.type == "blacksmith":
					m["free_dismantle"] = true
					for p: Dictionary in m.products:
						p.sold = false
		"pack", "merchant_chest":
			if not pack_open(effect): return false
			for _i in int(effect.get("count", 1)):
				_add_chest(str(effect.get("kind", "body")), str(effect.get("size", "small")), source, true)
		_:
			return false
	_emit_changed()
	return true


func _gamble_capacity() -> int:
	# Bodies/runes may repeat; artifacts are unique and must have a free destination.
	if (game.armory_free_slots("tower") > 0 and not _open_bodies().is_empty()) \
			or (game.store.free_slots() > 0 and not _open_rune_families().is_empty()):
		return 2147483647
	if game.artifacts.is_full(): return 0
	var count: int = 0
	for r in ["common", "rare", "epic", "legendary"]: count += _artifact_pool(r).size()
	return count


func _can_open_pack(item: Dictionary) -> bool:
	var m = _m()
	if m == null or not m.pending.is_empty() or not pack_open(item):
		return false
	var kind := str(item.kind)
	if kind == "gamble":
		return _gamble_capacity() >= int(item.get("shown", _pack_table(kind)[str(item.size)].get("shown", 4)))
	if kind == "artifact":
		return not game.artifacts.is_full()
	var kept := int(_pack_table(kind)[str(item.size)].kept)
	return game.store.free_slots() >= kept if kind == "rune" else game.armory_free_slots("tower") >= kept


func to_blob() -> Dictionary:
	return {"version": 2, "initialized": _initialized, "map_index": _map_index,
		"castle_runes": _castle_runes.duplicate(), "castle_towers": _castle_towers.duplicate(),
		"added_runes": _added_runes.duplicate(), "visitors": _visitors.duplicate(true),
		"residents": _residents.duplicate(true), "showcase": _showcase.duplicate(true),
		"arrivals": _arrivals.duplicate(), "next_heal": _next_heal, "visit_serial": _visit_serial,
		"pack_serial": _pack_serial, "showcase_serial": _showcase_serial, "free_opens_used": _free_opens_used}


func from_blob(d: Dictionary) -> void:
	if not _is_active() or d.is_empty():
		return
	_map_index = maxi(1, int(d.get("map_index", 1)))
	_pack_serial = int(d.get("pack_serial", 0))
	_showcase_serial = int(d.get("showcase_serial", 0))
	_free_opens_used = int(d.get("free_opens_used", 0))
	_showcase = (d.get("showcase", []) as Array).duplicate(true)
	if int(d.get("version", 1)) < 2:
		_migrate_v3(d)
		return
	_initialized = bool(d.get("initialized", false))
	_castle_runes = (d.get("castle_runes", []) as Array).duplicate()
	_castle_towers = (d.get("castle_towers", []) as Array).duplicate()
	_added_runes = (d.get("added_runes", []) as Array).duplicate()
	_residents = (d.get("residents", []) as Array).duplicate(true)
	_visitors = (d.get("visitors", []) as Array).duplicate(true)
	_arrivals = (d.get("arrivals", []) as Array).duplicate()
	_visit_serial = int(d.get("visit_serial", 0))
	_next_heal = int(d.get("next_heal", 0))


func _migrate_v3(d: Dictionary) -> void:
	_ensure_initialized()
	var bodies: Array = []
	for line: Dictionary in d.get("lines", []):
		var item: Dictionary = line.get("item", {})
		match str(line.get("type", "")):
			"body":
				var id := str(item.get("tower", ""))
				if Bodies.has(id) and id not in bodies:
					bodies.append(id)
			"consumable":
				if item.get("kind") == "castle_repair":
					game.stones += maxi(1, roundi(float(line.get("price", 30)) * _shop_price_mult()))
			"pack":
				if int(line.get("stock", 0)) > 0 and pack_open(item):
					_add_chest(str(item.kind), str(item.size), "legacy")
	if not bodies.is_empty():
		_castle_towers = bodies.slice(0, int(config().castle.tower_limit))
	if _state().has("open_merchants"):          # only rename; never create the key (it switches on the faith gate in _open_types)
		var open: Array = _state().get("open_merchants", [])
		_state()["open_merchants"] = open.map(func(type): return LEGACY_TYPES.get(type, type))
	_visitors = _migrate_instances(d.get("merchants", []))
	_residents = _migrate_instances(d.get("residents", []))
	for merchant: Dictionary in _residents:
		if merchant.type == "rune_merchant":
			for id in merchant.pool:
				if id not in _added_runes:
					_added_runes.append(id)


func _migrate_instances(old: Array) -> Array:
	var out: Array = []
	for raw: Dictionary in old:
		var old_type := str(raw.get("type", ""))
		var type := str(LEGACY_TYPES.get(old_type, old_type))
		if not config().professions.has(type):
			continue
		var m := _create_merchant(type, str(raw.id))
		var old_products: Array = raw.get("products", [])
		for i in mini(old_products.size(), m.products.size()):
			m.products[i].sold = bool(old_products[i].get("sold", false))
		out.append(m)
	return out


# ------------------------------------------------------------------ kept from v3

func _can_deliver(ltype: String, item: Dictionary) -> bool:
	if game == null:
		return false
	match ltype:
		"body":
			if game.armory_free_slots("tower") < 1:
				_notify("merchant_full")
				return false
			return Bodies.has(str(item.get("tower", "")))
		"pack":
			var m = _m()
			if m != null and not m.pending.is_empty():
				_notify("merchant_pending")
				return false
			if not pack_open(item):
				return false
			var kind := str(item.get("kind", "body"))
			var ptable: Dictionary = _pack_table(kind)
			var kept := int(ptable.get(str(item.get("size", "small")), {}).get("kept", 1))
			if kind == "gamble":
				return _can_open_pack(item)
			elif kind == "artifact":
				if game.get("artifacts") == null or game.artifacts.is_full():
					_notify("merchant_full")
					return false
			elif kind == "rune":
				if game.store.free_slots() < kept:
					_notify("merchant_full")
					return false
			else:
				if game.armory_free_slots("tower") < kept:
					_notify("merchant_full")
					return false
			return true
		"consumable":
			var cid := str(item.get("kind", ""))
			if cid == "castle_repair":
				return false
			return cid == "graft_coupon"
		"artifact":
			var aid := str(item.get("artifact", ""))
			if game.get("artifacts") == null or aid.is_empty() or game.artifacts.has(aid) or game.artifacts.is_full():
				return false
			return true
	return false


func _open_supporters() -> Array:
	var all_sup: Array = Bodies.supporter_ids()
	all_sup.sort()
	if game != null and game.get("unlocks") != null:
		return game.unlocks.filter("body", all_sup, Bodies.rarity)
	var common_sup := all_sup.filter(func(id): return Bodies.rarity(str(id)) == "common")
	return common_sup if not common_sup.is_empty() else all_sup


func _roll_body_with_role(rng: RandomNumberGenerator, rank: int, role: String) -> Dictionary:
	if role == "any" or role == "":
		var b := Packs.roll_body(game, rng, rank)
		if not b.is_empty():
			return b
	var rarities: Array = Towers.data().rarities.keys()
	var open := _open_bodies()
	if role == "attacker" or role == "supporter":
		open = open.filter(func(id): return Bodies.role(str(id)) == role)
	var grade := clampi(rank + 1, 1, int(Bodies.data().max_grade))
	if game != null and game.get("unlocks") != null:
		grade = game.unlocks.cap_body(grade)
	var from := clampi(rank, 0, rarities.size() - 1)
	for i in range(from, -1, -1):
		var pool := open.filter(func(id): return Bodies.rarity(str(id)) == str(rarities[i]))
		if not pool.is_empty():
			return {"tower": str(pool[rng.randi_range(0, pool.size() - 1)]), "grade": grade}
	if not open.is_empty():
		return {"tower": str(open[rng.randi_range(0, open.size() - 1)]), "grade": grade}
	return {}


## Champion chests (v4: tower / rune / artifact kinds) at the showcase rate, scaled with the map's income.
func _showcase_price(entry: Dictionary) -> int:
	if bool(entry.get("free", false)): return 0
	return _price("pack", {"kind": str(entry.get("kind", "body")), "size": str(entry.get("size", "small"))}, true, float(cfg().showcase.price_mult))
