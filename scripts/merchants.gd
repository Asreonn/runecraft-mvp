extends RefCounted
## Deterministic finite consignments, recruitment and paid pack escrow.
const Pools := preload("res://scripts/merchant_pools.gd")
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")
const GLB := preload("res://scripts/glb.gd")
const S := preload("res://ui/skin.gd")
const Offers := preload("res://scripts/merchant_offers.gd")
const Q := preload("res://scripts/quality.gd")
const T := preload("res://ui/i18n.gd")
## VN3-4: new runs meet the four V2 merchants (scripts/merchant_offers.gd); saves without the flag keep V1 stock.
## A V2 merchant reuses the V1 archetype of its kind for icon, stall and restock timing; the Relic Dealer is the V1
## artifact keeper unchanged (one artifact, then it leaves).
var v2 := false
const V2_ARCHETYPE := {"rune_trader": "runesmith", "tower_architect": "tower_smith", "relic_dealer": "artifact_keeper", "gambler": "pack_trader"}
const V2_MAX_JOINED := 2
var game
var castle: Dictionary = {}
var traveling: Dictionary = {}
var pending: Dictionary = {}
## QoL (user 2026-11-19, gambler): a blank bet's outcome is shown by the pack ritual (ui/pack_stage.gd) as
## an opening animation. The transaction itself is already complete when it lands here — payment kept,
## nothing delivered — so this payload is presentation-only state and is never saved.
var reveal: Dictionary = {}
var serial := 0
var stalls: Dictionary = {}
var _vis_revision := -1

func _init(g) -> void:
	game = g

func setup() -> void:
	refresh_castle()
	var cells: Array = game.wb.buildable.keys()
	var center: Vector2i = game.map.castle
	cells.sort_custom(func(a, b):
		var da: int = (a - center).length_squared()
		var db: int = (b - center).length_squared()
		return da < db if da != db else (a.y < b.y if a.y != b.y else a.x < b.x))
	if not cells.is_empty():
		castle["cell"] = [cells[0].x, cells[0].y]
		_stall("castle", cells[0])
	discover()

func refresh_castle() -> void:
	var cell = castle.get("cell")
	castle = {"id": "castle", "wave": game.wave, "offers": _stock("castle", game.wave, false)}
	if cell != null:
		castle["cell"] = cell

## Castle packs are mostly common with a rare higher grade (user, 2026-11-04, AO5): weighted by `quality_weights`
## when present, uniform otherwise (traveling stock keeps its own table).
static func _pick_quality(cfg: Dictionary, rng: RandomNumberGenerator) -> String:
	var weights: Array = cfg.get("quality_weights", [])
	if weights.size() != cfg.qualities.size():
		return str(cfg.qualities[rng.randi_range(0, cfg.qualities.size() - 1)])
	var total := 0.0
	for w in weights: total += float(w)
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			return str(cfg.qualities[i])
	return str(cfg.qualities.back())

func _stock(id: String, wave: int, travel: bool) -> Array:
	var cfg: Dictionary = Packs.data().traveling if travel else Packs.data().castle
	var salt := int(id.hash()) if travel else wave
	var rng := Towers.rng_for(game.seed_value, salt, 43)
	var kinds: Array = Packs.data().kinds.keys()
	var out := []
	for i in int(cfg.slots):
		var kind: String = str(kinds[rng.randi_range(0, kinds.size() - 1)])
		var pack := {"kind": kind, "size": cfg.sizes[rng.randi_range(0, cfg.sizes.size() - 1)], "quality": _pick_quality(cfg, rng)}
		out.append({"id": "%s_%d_pack_%d" % [id, salt, i], "type": "pack", "pack": pack, "price": Packs.price(pack, game.economy.tower_cost(0, false)), "currency": "stones", "sold": false})
	if travel:
		# VN3-2b: the road shelf sells v2 bodies (grade = rarity rank + 1, nearest lower open rarity) at the
		# native body quote game.body_price.
		for i in 2:
			var rank: int = Pools.QUALITIES.find(str(cfg.body_rarities[i % cfg.body_rarities.size()]))
			var body: Dictionary = Packs.roll_body(game, rng, rank)
			if body.is_empty():
				continue
			out.append({"id": "%s_body_%d" % [id, i], "type": "body", "item": body,
				"price": game.body_price(str(body.tower), int(body.grade)), "currency": "stones", "sold": false})
	return out

func visit_stock(id: String, archetype_id: String = "") -> Array:
	if archetype_id == "": archetype_id = Pools.archetype(game.seed_value, id, game.unlocks == null or game.unlocks.relic_dealer_open())
	var stock := Pools.roll(game, id, archetype_id)
	if archetype_id == "artifact_keeper": return stock
	var budget := 0
	for offer in _stock(id, 0, true):
		budget += int(offer.price)
	Pools.budget_packs(stock, budget)
	return stock

func identity(id: String) -> Dictionary:
	var m: Dictionary = traveling.get(id, {}) if id != "castle" else {}
	if m.get("v2") is Dictionary:
		var d: Dictionary = Pools.definition(str(m.archetype)).duplicate(true)
		d["name_key"] = "merchant_v2_" + str(m.v2.type)
		d.erase("catalogue")
		return d
	return Pools.definition("castle" if id == "castle" else str(traveling.get(id, {}).get("archetype", "castle")))

func is_keeper(id: String) -> bool:
	return str(traveling.get(id, {}).get("archetype", "")) == "artifact_keeper"

func leave(id: String) -> bool:
	if not is_keeper(id) or bool(traveling[id].get("departed", false)): return false
	traveling[id]["departed"] = true
	if stalls.has(id):
		stalls[id].queue_free()
		stalls.erase(id)
	var c: Array = traveling[id].cell
	var cell: Vector2i = Vector2i(int(c[0]), int(c[1]))
	if game.tower_at_cell(cell) == null: game.wb.release_cell(cell)
	game.changed.emit()
	return true

func joined(id: String) -> bool:
	return bool(traveling.get(id, {}).get("joined", false))

func recruit_cost() -> int:
	return int(Pools.data().recruitment.stones)

func recruit_reason(id: String) -> String:
	if is_keeper(id): return "merchant_keeper_no_join"
	if not pending.is_empty():
		return "merchant_pending"
	if not traveling.has(id) or not active(id):
		return "merchant_hidden"
	if joined(id):
		return "merchant_joined"
	if traveling[id].get("v2") is Dictionary:           # V2: at most two merchants in the castle, one per kind
		var n := 0
		for k in traveling:
			if joined(str(k)):
				n += 1
				if str(traveling[k].get("v2", {}).get("type", "")) == str(traveling[id].v2.type):
					return "merchant_join_same_type"
		var cap: int = game.unlocks.merchant_host_limit(V2_MAX_JOINED) if game.unlocks != null else V2_MAX_JOINED
		if cap <= 0:
			return "merchant_join_locked"           # ST3: Grace Castle Hosting
		if n >= cap:
			return "merchant_join_full"
	if game.stones < recruit_cost():
		return "merchant_stones"
	return ""

func recruit(id: String) -> bool:
	var why: String = recruit_reason(id)
	if why != "":
		game.notify(preload("res://ui/i18n.gd").t(why))
		return false
	game.stones -= recruit_cost()
	_join(id)
	game.changed.emit()
	return true

## A merchant moves into the castle: same stock, prices and sold slots; its road stall closes and frees the cell.
func _join(id: String) -> void:
	var m: Dictionary = traveling[id]
	m["joined"] = true
	m["joined_wave"] = completed_wave()
	m["archetype"] = str(m.get("archetype", Pools.archetype(game.seed_value, id)))
	m["restock_wave"] = completed_wave() + int(identity(id).restock.waves)
	m["stock_cycle"] = 0
	var cell := Vector2i(int(m.cell[0]), int(m.cell[1]))
	if game.tower_at_cell(cell) == null:
		game.wb.release_cell(cell)
	_update_stalls()

func restock_in(id: String) -> int:
	return maxi(0, int(traveling.get(id, {}).get("restock_wave", completed_wave())) - completed_wave())

func _restock_joined(id: String) -> void:
	var m: Dictionary = traveling[id]
	var cfg := identity(id)
	if m.get("v2") is Dictionary:
		# V2: a fresh visit stock on the merchant's restock wave (new seed per cycle; nothing carried over)
		if str(cfg.restock.rule) == "never" or completed_wave() < int(m.restock_wave):
			return
		m.stock_cycle = int(m.stock_cycle) + 1
		m.offers = _v2_offers(id, m.v2, Towers.rng_for(game.seed_value, int(id.hash()) + int(m.stock_cycle) * 7919, 97), int(m.stock_cycle))
		m.restock_wave = completed_wave() + int(cfg.restock.waves)
		return
	if cfg.restock.rule != "unsold" or completed_wave() < int(m.restock_wave):
		return
	m.stock_cycle = int(m.stock_cycle) + 1
	var rng := Towers.rng_for(game.seed_value, int(id.hash()) + int(m.stock_cycle) * 7919, 79)
	for i in m.offers.size():
		var old: Dictionary = m.offers[i]
		if old.sold:
			continue
		# Preserve the offer kind, grade/quality, price and paid state. Refresh only
		# identities within the same pool: no extra items or rarity farming.
		# v2 body items carry their grade (rank + 1), not a rolled rarity (VN3-2b)
		var rank: int = Pools.QUALITIES.find(str(old.pack.quality)) if old.type == "pack" else (Pools.QUALITIES.find(str(old.item.rarity)) if old.type == "body" and old.item.has("rarity") else int(old.item.get("tier", old.item.get("grade", 1))) - 1)
		var fixed_cfg := cfg.duplicate(true)
		fixed_cfg.rarity_weights = [0, 0, 0, 0, 0]
		fixed_cfg.rarity_weights[rank] = 1
		var fresh := Pools.roll_offer(game, id, fixed_cfg, str(old.type), rng, i, int(m.stock_cycle))
		if old.type == "pack":
			fresh.pack.size = old.pack.size
		fresh.price = old.price
		m.offers[i] = fresh
	m.restock_wave = completed_wave() + int(cfg.restock.waves)

func discover() -> void:
	if game.world_rt == null:
		return
	for poi in game.map.get("pois", []):
		if poi.kind != "merchant" or not game.cell_visible(poi.cell):
			continue
		var id := str(poi.id)
		if not traveling.has(id) and v2:
			traveling[id] = _v2_merchant(id, poi.cell)
			game.world_rt.content[id] = traveling[id]
		if not traveling.has(id):
			var archetype_id: String = Pools.archetype(game.seed_value, id, game.unlocks == null or game.unlocks.relic_dealer_open())
			traveling[id] = {"id": id, "cell": [poi.cell.x, poi.cell.y], "discovered_wave": completed_wave(), "expires_wave": completed_wave() + int(Packs.data().traveling.lifetime_waves), "archetype": archetype_id, "joined": false, "offers": visit_stock(id, archetype_id)}
			game.world_rt.content[id] = traveling[id]
		if not stalls.has(id) and active(id) and not joined(id) and remaining_waves(id) > 0:
			_stall(id, poi.cell)
	_update_stalls()

## A V2 merchant for a road POI: kind among the open kinds, level + background rarity from the campaign stage.
func _v2_merchant(id: String, cell: Vector2i) -> Dictionary:
	var rng := Towers.rng_for(game.seed_value, int(id.hash()), 97)
	var types: Array = Offers.available_types(game.unlocks)
	var type: String = str(types[rng.randi_range(0, types.size() - 1)])
	var ident: Dictionary = Offers.identity(rng, type, int(game.campaign.run.map_index) if game.campaign != null else 1)
	return {"id": id, "cell": [cell.x, cell.y], "discovered_wave": completed_wave(),
		"expires_wave": completed_wave() + int(Packs.data().traveling.lifetime_waves), "archetype": str(V2_ARCHETYPE[type]),
		"v2": ident, "joined": false, "offers": _v2_offers(id, ident, rng, 0)}


## V2 stock as merchant offers: singles are ordinary rune / body offers (paid in Mana Stones); packs and gambler dice
## are "pack" offers whose `v2` entry keeps the format, unit and the seed the contents open from (never re-rolled).
func _v2_offers(id: String, ident: Dictionary, rng: RandomNumberGenerator, cycle: int) -> Array:
	if str(ident.type) == "relic_dealer":
		return Pools.roll(game, id, "artifact_keeper")
	var out: Array = []
	var i := 0
	for o in Offers.stock(game, rng, ident):
		var oid := "%s_v2_%d_%d" % [id, cycle, i]
		i += 1
		if str(o.type) == "single":
			if str(o.unit) == "artifact":
				continue
			var item: Dictionary = {"rune": str(o.item_id), "grade": int(o.grade), "grafts": {}} if str(o.unit) == "rune" else {"tower": str(o.item_id), "grade": int(o.grade)}
			out.append({"id": oid, "type": "rune" if str(o.unit) == "rune" else "body", "item": item, "price": int(o.price), "currency": "stones", "sold": false, "v2": true})
			continue
		var raw: Dictionary = o.duplicate(true)
		raw.erase("sold")
		raw.erase("price")
		out.append({"id": oid, "type": "pack", "pack": {"kind": "tower_any" if str(o.unit) == "tower" else "rune_any",
			"size": "die" if str(o.type) == "die" else str(o.format), "quality": str(o.get("quality", "common"))},
			"v2": raw, "price": int(o.price), "currency": "stones", "sold": false})
	return out


static func _v2_item(unit: String, c: Dictionary) -> Dictionary:
	return {"rune": str(c.item_id), "grade": int(c.grade), "grafts": {}} if unit == "rune" else {"tower": str(c.item_id), "grade": int(c.grade)}


## Shown / kept counts of a pack offer or escrow pack (V1 size table, or the V2 format / die).
static func pack_counts(pack: Dictionary) -> Dictionary:
	var size := str(pack.get("size", ""))
	if size == "die":
		return {"shown": 1, "kept": 1}
	var f: Dictionary = Q.format_by_id(size)
	if not f.is_empty():
		return {"shown": int(f.n), "kept": int(f.k)}
	return Packs.data().sizes[size]


static func _v2_pack(o: Dictionary) -> bool:
	return o.get("type") == "pack" and o.get("v2") is Dictionary


func process() -> void:
	if game.world_rt != null and _vis_revision != game.world_rt.vis.revision:
		_vis_revision = game.world_rt.vis.revision
		discover()

func on_wave_cleared() -> void:
	refresh_castle()
	for id in traveling:
		if joined(str(id)):
			_restock_joined(str(id))
		elif is_keeper(str(id)) and remaining_waves(str(id)) == 0:
			leave(str(id))
		elif remaining_waves(str(id)) == 0 and stalls.has(id):
			# The road stall leaves; its page persists until the player explicitly pays to join.
			stalls[id].queue_free()
			stalls.erase(id)
			var c: Array = traveling[id].cell
			var cell := Vector2i(int(c[0]), int(c[1]))
			if game.tower_at_cell(cell) == null: game.wb.release_cell(cell)
	_update_stalls()
	game.changed.emit()

func completed_wave() -> int:
	return maxi(0, game.wave - 1) if game.wave_state in ["spawning", "fighting"] else game.wave

func remaining_waves(id: String) -> int:
	return maxi(0, int(traveling.get(id, {}).get("expires_wave", completed_wave())) - completed_wave())

func active(id: String) -> bool:
	if id == "castle":
		return true
	if not traveling.has(id):
		return false
	var m: Dictionary = traveling[id]
	if is_keeper(id) and (bool(m.get("departed", false)) or remaining_waves(id) <= 0): return false
	if joined(id):
		return true
	return game.cell_visible(Vector2i(int(m.cell[0]), int(m.cell[1])))

func offers_for(id: String) -> Array:
	if not active(id):
		return []
	return castle.offers if id == "castle" else traveling[id].offers

func _offer(id: String, offer_id: String) -> Dictionary:
	for offer in offers_for(id):
		if str(offer.id) == offer_id:
			return offer
	return {}

func reserved_slots() -> int:
	return int(pending.get("kept", 0))

func price_for(id: String, offer_id: String) -> int:
	var o := _offer(id, offer_id)
	var p := _base_price(id, o)
	if o.is_empty() or o.sold or str(o.get("currency", "stones")) != "stones" or not first_buy_ready(id):
		return p
	if game.mods != null and game.mods.any("shop_first_discount"):       # ST3 Haggling: a share off, never below 1
		return maxi(1, roundi(float(p) * (1.0 - game.mods.value("shop_first_discount", 0.0))))
	return maxi(int(game.spec_fx.p("merchant.price_memory", "min_price", 1)), p - int(game.spec_fx.p("merchant.price_memory", "stones_off", 1)))


## F7 Specialization UM02 inspect: on a travelling merchant's first visit one offer may be re-rolled from the eligible
## pool (once per merchant); UM06 offer tag: that re-roll may pick one of two rune families it must show.
func reroll_ready(id: String) -> bool:
	if v3_reroll():
		return false                                    # ST3 runs reroll the whole stock (reroll_stock), not one offer
	return game.spec_fx != null and game.spec_fx.has("merchant.inspect") and traveling.has(id) and traveling[id].has("v2") \
		and not game.campaign.run.get("um02_used", {}).has(id)


# ------------------------------------------------------------------ ST3 market reroll + offer lock

## Grace "Market Reroll" is owned in this run (v3 snapshots only).
func v3_reroll() -> bool:
	return game.unlocks != null and game.unlocks.v3 and game.unlocks.feature("shop_reroll")


## Rerolls a merchant allows this wave: progression shop.reroll_per_merchant + Specialization Extra Reroll.
func rerolls_total() -> int:
	var base := int(preload("res://scripts/meta/progression.gd").rules().shop.reroll_per_merchant)
	return base + (int(game.mods.flat("shop_rerolls")) if game.mods != null else 0)


func _reroll_key(id: String) -> String:
	return "%s|%d" % [id, int(game.wave)]


func rerolls_left(id: String) -> int:
	if not v3_reroll() or not traveling.has(id) or not traveling[id].has("v2"):
		return 0
	return maxi(0, rerolls_total() - int(game.campaign.run.get("st3_rerolls", {}).get(_reroll_key(id), 0)))


## Offers that may be kept while the rest reroll (Specialization Offer Lock).
func lock_capacity() -> int:
	return int(game.mods.flat("shop_offer_lock")) if game.mods != null and v3_reroll() else 0


func locked(id: String) -> Array:
	return game.campaign.run.get("st3_locks", {}).get(id, [])


func toggle_lock(id: String, offer_id: String) -> bool:
	if lock_capacity() <= 0:
		return false
	if not game.campaign.run.has("st3_locks"): game.campaign.run["st3_locks"] = {}
	var l: Array = (game.campaign.run.st3_locks.get(id, []) as Array).duplicate()
	if offer_id in l:
		l.erase(offer_id)
	elif l.size() < lock_capacity() and not _offer(id, offer_id).is_empty():
		l.append(offer_id)
	else:
		return false
	game.campaign.run.st3_locks[id] = l
	serial += 1
	game.changed.emit()
	return true


## Reroll every unsold, unlocked offer of a merchant once (deterministic per merchant / wave / reroll number).
## `tag` (Tagged Offer): one rerolled rune single is drawn from that rune family.
func reroll_stock(id: String, tag := "") -> bool:
	if rerolls_left(id) <= 0:
		return false
	if not game.campaign.run.has("st3_rerolls"): game.campaign.run["st3_rerolls"] = {}
	var n := int(game.campaign.run.st3_rerolls.get(_reroll_key(id), 0)) + 1
	var keep: Array = locked(id)
	var tagged := false
	var changed := 0
	for o in offers_for(id):
		if o.sold or not o.get("v2", false) or str(o.id) in keep:
			continue
		var t := tag if not tagged and o.type == "rune" else ""
		if _reroll_one(id, o, "st3|%d" % n, t):
			changed += 1
			if t != "": tagged = true
	game.campaign.run.st3_rerolls[_reroll_key(id)] = n
	game.combat.count("merchant.reroll")
	serial += 1
	game.changed.emit()
	return changed > 0


## UM06: the two rune families offered for the re-roll (deterministic per merchant; [] without UM06).
func reroll_tags(id: String) -> Array:
	if game.spec_fx == null or not game.spec_fx.has("merchant.offer_tag"):
		return []
	var fams: Array = Offers.pool(game, "rune").map(func(x): return str(x.item_id))
	var uniq: Array = []
	for f in fams:
		if not f in uniq: uniq.append(f)
	if uniq.size() <= 2:
		return uniq
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("um06|%s|%d" % [id, game.seed_value])
	var a: String = uniq[rng.randi_range(0, uniq.size() - 1)]
	uniq.erase(a)
	return [a, uniq[rng.randi_range(0, uniq.size() - 1)]]


func reroll_offer(id: String, offer_id: String, tag := "") -> bool:
	if not reroll_ready(id):
		return false
	var o := _offer(id, offer_id)
	if o.is_empty() or o.sold or not o.get("v2", false):
		return false
	if not _reroll_one(id, o, "um02", tag):
		return false
	if not game.campaign.run.has("um02_used"): game.campaign.run["um02_used"] = {}
	game.campaign.run.um02_used[id] = true
	game.combat.count("merchant.inspect")
	serial += 1
	game.changed.emit()
	return true


## One offer redrawn from the eligible pool (never locked content: the pool is the run's unlock filter).
func _reroll_one(id: String, o: Dictionary, salt: String, tag := "") -> bool:
	var offer_id := str(o.id)
	var ident: Dictionary = traveling[id].v2
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%s|%d|%d" % [salt, id, offer_id, game.seed_value, game.wave])
	if o.type == "pack":
		o.v2.seed = rng.randi()
	else:
		var unit := "rune" if o.type == "rune" else "tower"
		var items: Array = Offers.pool(game, unit)
		if unit == "rune" and tag != "" and tag in reroll_tags(id):
			items = items.filter(func(x): return str(x.item_id) == tag)
			game.combat.count("merchant.offer_tag")
		var c = Q.open_pack(rng, unit, "2to1", Offers.quality_level(game, unit, int(ident.level)), str(ident.rarity), items, "common", int(ident.get("biome", 1)), false, Offers._grade_cap(game, unit))
		if c == null or (c as Array).is_empty():
			return false
		var it: Dictionary = Offers._cap(game, unit, c[0])
		o.item = {"rune": str(it.item_id), "grade": int(it.grade), "grafts": {}} if unit == "rune" else {"tower": str(it.item_id), "grade": int(it.grade)}
		o.price = Q.price_single(unit, int(it.grade) - 1, str(it.get("rarity", "")))
	return true


## F7 Specialization UM01: the first purchase from each merchant in each wave costs stones_off Mana Stones less.
func first_buy_ready(id: String) -> bool:
	var has_discount: bool = (game.spec_fx != null and game.spec_fx.has("merchant.price_memory")) or (game.mods != null and game.mods.any("shop_first_discount"))
	return has_discount \
		and int(game.campaign.run.get("um01_used", {}).get(id, -1)) != game.wave


func _first_buy_done(id: String) -> void:
	if first_buy_ready(id):
		if not game.campaign.run.has("um01_used"): game.campaign.run["um01_used"] = {}
		game.campaign.run.um01_used[id] = game.wave
		game.combat.count("merchant.price_memory")


## ST3 Wholesaler: unsold offers ×shop_price (sold offers keep the price they were bought at).
func _base_price(id: String, o: Dictionary) -> int:
	var p := _raw_price(id, o)
	if p > 0 and not o.get("sold", false) and game.mods != null and game.mods.any("shop_price"):
		return maxi(1, roundi(float(p) * game.mods.value("shop_price", 1.0)))
	return p


func _raw_price(id: String, o: Dictionary) -> int:
	if o.is_empty():
		return 0
	if o.type == "artifact": return int(o.price)
	if o.has("v2"):
		return int(o.price) if o.sold else game.artifacts.merchant_price(int(o.price) * (game.structures.modifier("merchant") if game.structures != null else 1.0))
	if o.type == "rune" and not o.sold:
		return maxi(1, game.artifacts.merchant_price(Pools.rune_quote(game, o.item) * float(identity(id).price_modifiers.get("rune", 1.0)) * (game.structures.modifier("merchant") if game.structures != null else 1.0)))
	return int(o.price) if o.sold else game.artifacts.merchant_price(int(o.price) * (game.structures.modifier("merchant") if game.structures != null else 1.0))

func offer_reason(id: String, offer_id: String) -> String:
	if not pending.is_empty():
		return "merchant_pending"
	if not active(id):
		return "merchant_expired" if traveling.has(id) else "merchant_hidden"
	var o := _offer(id, offer_id)
	if o.is_empty():
		return "merchant_invalid"
	if o.sold:
		return "merchant_sold"
	if o.type == "artifact":
		if not is_keeper(id) or game.artifacts.has(str(o.artifact)): return "merchant_invalid"
		return "merchant_stones" if game.stones < price_for(id, offer_id) else ""
	var need: int = (Offers.picks(o.v2) if _v2_pack(o) else int(Packs.data().sizes[o.pack.size].kept)) if o.type == "pack" else 1
	var runes: bool = o.type == "rune" or (_v2_pack(o) and str(o.v2.unit) == "rune")
	if (game.store.free_slots() if runes else game.armory_free_slots("tower")) < need:
		return "merchant_full"
	if (game.mana if o.currency == "mana" else game.stones) < price_for(id, offer_id):
		return "merchant_mana" if o.currency == "mana" else "merchant_stones"
	return ""

func buy_offer(id: String, offer_id: String) -> bool:
	if offer_reason(id, offer_id) != "":
		return false
	var o := _offer(id, offer_id)
	if o.type == "artifact":
		if game.artifacts.is_full(): return open_keeper(id)
		return buy_artifact(id, offer_id)
	if _v2_pack(o):
		return _buy_v2_pack(id, o)
	var extra: int = game.artifacts.pack_extra_options(id) if o.type == "pack" else 0
	var options: Array = Packs.generate(game, game.seed_value, serial, o.pack, extra) if o.type == "pack" else []
	if o.type == "pack" and options.is_empty():
		return false
	if o.type == "body" and not game.store.put_armory(o.item.duplicate(true)):
		return false
	var cost := price_for(id, offer_id)
	if o.type == "rune":
		if not game.store.put(o.item.duplicate(true)):
			return false
		for i in int(pow(2, int(o.item.grade) - 1)):
			game.economy.on_rune_bought(str(o.item.rune))
	if o.currency == "mana":
		game.mana -= cost
	else:
		game.stones -= cost
	if o.currency != "mana": _first_buy_done(id)
	o.price = cost
	o.sold = true
	if o.type == "pack":
		pending = {"pack": o.pack.duplicate(true), "options": options, "kept": int(Packs.data().sizes[o.pack.size].kept), "merchant": id, "offer": offer_id}
		if extra > 0: pending["extra_options"] = extra
		game.artifacts.pack_bought(id)
	serial += 1
	game.changed.emit()
	return true

## V2 pack / gambler die: contents open from the offer's own seed. Nothing eligible → no sale; a gambler blank keeps
## the payment (no refund) and is revealed by the ritual; a won die becomes the paid escrow and is delivered by the
## same opening ritual as packs (user 2026-11-19: the result never drops straight into the inventory);
## a pack becomes the paid escrow (K of N).
func _buy_v2_pack(id: String, o: Dictionary) -> bool:
	var v: Dictionary = o.v2
	var got = Offers.open(game, v, traveling[id].v2)
	if got == null:
		game.notify(T.t("merchant_v2_unavailable"))
		return false
	var cost := price_for(id, str(o.id))
	game.stones -= cost
	_first_buy_done(id)
	o.price = cost
	o.sold = true
	serial += 1
	var items: Array = (got as Array).map(func(c): return _v2_item(str(v.unit), c))
	if items.is_empty():
		reveal = {"outcome": "blank", "unit": str(v.unit), "die": str(v.type) == "die",
			"pack": o.pack.duplicate(true), "merchant": id}
	else:
		pending = {"pack": o.pack.duplicate(true), "options": items, "kept": maxi(1, Offers.picks(v)),
			"merchant": id, "offer": str(o.id), "v2": true, "die": str(v.type) == "die"}
	game.changed.emit()
	return true

## The same saved artifact modal handles full-slot replacement. No debit until commit.
func open_keeper(id: String) -> bool:
	if not is_keeper(id) or not active(id) or game.structures.is_open(): return false
	var ids: Array = []
	var offer_ids: Array = []
	for o in offers_for(id):
		if not o.sold and not game.artifacts.has(str(o.artifact)):
			ids.append(str(o.artifact)); offer_ids.append(str(o.id))
	return game.structures._open_artifact(ids, "keeper", {"merchant": id, "offer_ids": offer_ids})

func buy_artifact(id: String, offer_id: String, slot: int = -1) -> bool:
	if not is_keeper(id) or offer_reason(id, offer_id) != "": return false
	var o: Dictionary = _offer(id, offer_id)
	var cost: int = price_for(id, offer_id)
	if not (game.artifacts.replace(slot, str(o.artifact)) if slot >= 0 else game.artifacts.add(str(o.artifact))): return false
	game.stones -= cost
	_first_buy_done(id)
	o.sold = true
	o.price = cost
	serial += 1
	leave(id)
	return true

func confirm_pack(indices: Array) -> bool:
	if pending.is_empty() or indices.size() > int(pending.kept):
		return false
	var seen := {}
	for i in indices:
		if not (i is int) or i < 0 or i >= pending.options.size() or seen.has(i):
			return false
		seen[i] = true
	# Physical capacity includes escrow; release only after validation. A legacy passive option settles to
	# its Mana Stone value instead of taking a cell (VN3-2b: never a passive item, never a lost payment).
	var items: int = 0
	var runes: int = 0
	for i in indices:
		if pending.options[i].has("rune"):
			runes += 1                                     # V2 rune packs fill the rune bag
		elif not Towers.is_passive(pending.options[i]):
			items += 1
	if game.armory.count(null) < items or game.store.free_slots() < runes:
		return false
	var options: Array = pending.options
	pending = {}
	for i in indices:
		var option: Dictionary = options[i]
		if Towers.is_passive(option):
			game.stones += Packs.removed_value(option, game.economy.tower_cost(0, false))
			continue
		if option.has("rune"):
			game.store.put(option.duplicate(true))
			continue
		game.armory[game.armory.find(null)] = option.duplicate(true)
	game.store.invalidate_armory()
	game.changed.emit()
	return true

func at_cell(cell: Vector2i) -> String:
	for id in stalls:
		var n: Node3D = stalls[id]
		if is_instance_valid(n) and n.visible and n.get_meta("cell") == cell:
			return id
	return ""

## VN3 (2026-11-19): a real merchant stall per merchant type (props/v2/stall_*), replacing the placeholder crate.
const STALL_BY_ARCHETYPE := {"runesmith": "rune_trader", "charm_seller": "rune_trader", "castle": "castle",
	"tower_smith": "tower_architect", "pack_trader": "gambler", "artifact_keeper": "relic_dealer",
	"rune_trader": "rune_trader", "tower_architect": "tower_architect", "relic_dealer": "relic_dealer", "gambler": "gambler"}

func _stall(id: String, cell: Vector2i) -> void:
	var kind: String = "castle" if id == "castle" else STALL_BY_ARCHETYPE.get(str(traveling.get(id, {}).get("archetype", "")), "rune_trader")
	var n := GLB.instance("props/v2/stall_%s.glb" % kind)
	for dy in range(-1, 2):                      # VN3: keep decor canopies off the stall
		for dx in range(-1, 2):
			game.wb.clear_decor(cell + Vector2i(dx, dy))
	n.name = "Merchant_" + id
	n.set_meta("cell", cell)
	n.position = game.cell_world(cell)
	game.add_child(n)
	preload("res://scripts/voxel_snap.gd").node(n)
	var chip := Sprite3D.new()
	chip.texture = S.tex(str(identity(id).icon)) if is_keeper(id) else S.tex("merchant_sign")  # Penpot "Merchant / sign" (sheet merchant8)
	chip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	chip.pixel_size = 0.0075
	chip.position.y = 1.7
	n.add_child(chip)
	stalls[id] = n
	game.wb.take_cell(cell)

func _update_stalls() -> void:
	for id in stalls:
		if is_instance_valid(stalls[id]):
			stalls[id].visible = id == "castle" or (active(id) and not joined(str(id)) and remaining_waves(str(id)) > 0)

func serialize() -> Dictionary:
	var out := {"castle": castle.duplicate(true), "traveling": traveling.duplicate(true), "pending": pending.duplicate(true), "serial": serial}
	if v2: out["v2"] = true
	return out

func restore(blob: Dictionary, legacy := false) -> void:
	for id in stalls.keys():
		if id != "castle":
			stalls[id].queue_free()
			stalls.erase(id)
	pending = {}
	traveling = {}
	serial = 0
	v2 = bool(blob.get("v2", false))
	if legacy:
		refresh_castle()
		if game.world_rt != null:
			for poi in game.map.get("pois", []):
				if poi.kind == "merchant":
					game.world_rt.content.erase(str(poi.id))
		# Do not retroactively discover content merely because a v5 explored cell was restored.
		_vis_revision = game.world_rt.vis.revision if game.world_rt != null else -1
		return
	castle = blob.castle.duplicate(true)
	traveling = blob.traveling.duplicate(true)
	# Additive migration: old offers, prices, purchases and escrow stay byte-for-byte.
	for id in traveling:
		var m: Dictionary = traveling[id]
		if not m.has("archetype"):
			m["archetype"] = Pools.archetype(game.seed_value, str(id))
		if not m.has("joined"):
			m["joined"] = false
		if m.get("v2") is Dictionary:
			continue
		Pools.migrate_singles(game, str(id), str(m.archetype), m.offers)
	pending = blob.pending.duplicate(true)
	# VN3-2b save migration: a paid escrow whose options are all passive items settles at once into their Mana
	# Stone value — never a passive item, never a lost payment. The pack was paid for `kept` picks, so the
	# settle pays the shop value of the `kept` highest-valued options. (A mixed escrow cannot occur — pack
	# kinds are homogeneous — and confirm_pack independently settles any passive option.)
	var escrow: Array = pending.get("options", []) if not pending.is_empty() else []
	if not escrow.is_empty() and escrow.all(func(item): return Towers.is_passive(item)):
		var values: Array = []
		for item in escrow:
			values.append(Packs.removed_value(item, game.economy.tower_cost(0, false)))
		values.sort()
		var total := 0
		for i in mini(int(pending.get("kept", 1)), values.size()):
			total += int(values[values.size() - 1 - i])
		if total > 0:
			game.stones += total
			game.notify(preload("res://ui/i18n.gd").t("legacy_pack_settled", {"n": total}))
		pending = {}
	# VN3-2b save migration: unsold offers of the removed passive product leave the stock — the player paid
	# nothing for them, so nothing is lost; the sold tombstones stay byte-for-byte.
	var _drop := func(o: Dictionary) -> bool:
		return not bool(o.get("sold", false)) and (str(o.get("type", "")) == "passive"
			or (str(o.get("type", "")) == "pack" and Packs.removed_kinds().has(str(o.get("pack", {}).get("kind", "")))))
	castle.offers = (castle.offers as Array).filter(func(o): return not _drop.call(o))
	for id in traveling:
		traveling[id].offers = (traveling[id].offers as Array).filter(func(o): return not _drop.call(o))
	serial = int(blob.serial)
	if game.world_rt != null:
		for id in traveling:
			game.world_rt.content[id] = traveling[id]
	for id in traveling:
		var c: Array = traveling[id].cell
		if active(id) and not joined(str(id)) and remaining_waves(str(id)) > 0:
			_stall(id, Vector2i(int(c[0]), int(c[1])))
	_update_stalls()


static func check_blob(blob, inventory: Array) -> String:
	if not blob is Dictionary or not blob.get("castle") is Dictionary or not blob.get("traveling") is Dictionary or not blob.get("pending") is Dictionary:
		return "damaged merchants"
	if not _integer(blob.get("serial")):
		return "bad merchant serial"
	if blob.castle.get("id") != "castle":
		return "bad castle merchant identity"
	for id in blob.traveling:
		if not id is String or id == "castle" or not blob.traveling[id] is Dictionary or blob.traveling[id].get("id") != id:
			return "bad traveling merchant identity"
	var all_merchants: Array = [blob.castle]
	all_merchants.append_array(blob.traveling.values())
	for m in all_merchants:
		if not m is Dictionary or not m.get("id") is String or not m.get("offers") is Array:
			return "damaged merchant stock"
		if m.id != "castle":
			if not _integer(m.get("discovered_wave")) or not _integer(m.get("expires_wave")) or int(m.expires_wave) <= int(m.discovered_wave):
				return "bad merchant lifetime"
			if not m.get("cell") is Array or m.cell.size() != 2 or not m.cell.all(func(n): return _integer(n)):
				return "bad merchant cell"
		if m.has("archetype") and (not m.archetype is String or not Pools.enabled_ids(true).has(m.archetype)):
			return "bad merchant archetype"
		if m.has("v2") and (not m.v2 is Dictionary or not str(m.v2.get("type", "")) in Offers.TYPES or not _integer(m.v2.get("level"))
				or int(m.v2.level) < 1 or int(m.v2.level) > 5 or not str(m.v2.get("rarity", "")) in Q.RANKS or V2_ARCHETYPE.get(str(m.v2.type)) != m.get("archetype")):
			return "bad merchant v2 identity"
		if m.has("joined") and not m.joined is bool:
			return "bad merchant recruitment"
		if m.get("archetype", "") == "artifact_keeper":
			if bool(m.get("joined", false)) or (m.has("departed") and not m.departed is bool): return "bad keeper state"
			if m.offers.size() > preload("res://scripts/artifacts.gd").offer_count("keeper"): return "bad keeper stock"
			var sold: int = 0
			var artifacts_seen: Array = []
			for o in m.offers:
				if not o is Dictionary or o.get("type") != "artifact" or o.get("artifact") in artifacts_seen: return "bad keeper stock"
				artifacts_seen.append(o.get("artifact"))
				if o is Dictionary and o.get("sold", false) == true: sold += 1
			if sold > 1 or (sold == 1 and not bool(m.get("departed", false))): return "bad keeper receipt"
		if bool(m.get("joined", false)):
			if not m.has("archetype") or not _integer(m.get("joined_wave")) or not _integer(m.get("restock_wave")) or not _integer(m.get("stock_cycle")) or int(m.restock_wave) < int(m.joined_wave):
				return "bad merchant restock"
		var ids := {}
		for offer in m.offers:
			if not offer is Dictionary or not offer.get("id") is String or ids.has(offer.id) or not offer.get("sold") is bool or not _integer(offer.get("price")) or offer.get("currency") != ("mana" if offer.get("type") == "rune" and not offer.has("v2") else "stones"):
				return "damaged merchant offer"
			ids[offer.id] = true
			if offer.has("v2") and not m.has("v2"):
				return "bad merchant v2 offer"
			if _v2_pack(offer):
				var v: Dictionary = offer.v2
				if not str(v.get("unit", "")) in ["rune", "tower"] or not str(v.get("type", "")) in ["pack", "die"] or not _integer(v.get("seed")) \
						or (str(v.type) == "pack" and Q.format_by_id(str(v.get("format", ""))).is_empty()):
					return "bad merchant v2 pack"
			elif offer.get("type") == "pack":
				if not Packs.valid(offer.get("pack")):
					return "bad merchant pack"
			elif offer.get("type") == "body":
				if not Towers.body_ok(offer.get("item")):
					return "bad merchant body"
			elif offer.get("type") == "rune":
				if not _rune_ok(offer.get("item")):
					return "bad merchant rune"
			elif offer.get("type") == "artifact":
				var row: Dictionary = preload("res://scripts/artifacts.gd").data().artifacts.get(str(offer.get("artifact", "")), {})
				if m.get("archetype", "") != "artifact_keeper" or row.is_empty() or "keeper" not in row.get("sources", []) or int(offer.price) != int(Pools.definition("artifact_keeper").prices.get(row.get("rarity", ""), -1)): return "bad keeper artifact"
			# VN3-2b: type "passive" items validate only so an old blob still loads; unsold ones are dropped
			# at restore and delivered copies were refunded by the migration.
			elif offer.get("type") != "passive" or not Towers.passive_ok(offer.get("item")):
				return "bad merchant item"
	var p: Dictionary = blob.pending
	if not p.is_empty() and bool(p.get("v2", false)):
		if not p.get("options") is Array or not _integer(p.get("kept")) or int(p.kept) < 1 or int(p.kept) > p.options.size() or p.options.size() > 5:
			return "damaged paid pack"
		for item in p.options:
			if not (_rune_ok(item) if item is Dictionary and item.has("rune") else Towers.body_ok(item)):
				return "bad paid pack item"
		return ""
	if not p.is_empty():
		if not Packs.valid(p.get("pack")) or not p.get("options") is Array or not _integer(p.get("kept")):
			return "damaged paid pack"
		var size: Dictionary = Packs.data().sizes[p.pack.size]
		var extra: Variant = p.get("extra_options", 0)
		if not _integer(extra) or int(extra) > int(preload("res://scripts/artifacts.gd").data().artifacts.R08.params.extra_options): return "bad pack artifact bonus"
		if p.options.size() != int(size.shown) + int(extra) or int(p.kept) != int(size.kept) or inventory.count(null) < int(p.kept):
			return "bad paid pack capacity"
		# VN3-2b: a removed kind's saved options are passive items (validated for old blobs, settled at load).
		for item in p.options:
			if not (Towers.passive_ok(item) if Packs.kind_type(str(p.pack.kind)) == "passive" else Towers.body_ok(item)):
				return "bad paid pack item"
	return ""

static func _integer(n) -> bool:
	return (n is int or n is float) and is_finite(float(n)) and float(n) == floorf(float(n)) and float(n) >= 0

static func _rune_ok(item) -> bool:
	if not item is Dictionary or item.size() != 3 or not item.get("rune") is String or not _integer(item.get("grade")) or int(item.grade) < 1 or int(item.grade) > 5 or item.get("grafts") != {}:
		return false
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_mechanics_v1.json"))
	return spec.runes.has(item.rune)
