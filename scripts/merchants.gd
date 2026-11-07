extends RefCounted
## Deterministic finite consignments, recruitment and paid pack escrow.
const Pools := preload("res://scripts/merchant_pools.gd")
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")
const GLB := preload("res://scripts/glb.gd")
const S := preload("res://ui/skin.gd")
var game
var castle: Dictionary = {}
var traveling: Dictionary = {}
var pending: Dictionary = {}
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
		for i in 2:
			var cls: String = str(Towers.data().classes.keys()[rng.randi_range(0, Towers.data().classes.size() - 1)])
			var rarity: String = str(cfg.body_rarities[i % cfg.body_rarities.size()])
			out.append({"id": "%s_body_%d" % [id, i], "type": "body", "item": {"tower": cls, "rarity": rarity, "rolls": Towers.roll_stats(game.seed_value, salt + i, rarity)}, "price": roundi(game.economy.tower_cost(0, false) * float(Packs.data().prices.body_mult[rarity])), "currency": "stones", "sold": false})
	return out

func visit_stock(id: String, archetype_id: String = "") -> Array:
	if archetype_id == "": archetype_id = Pools.archetype(game.seed_value, id, preload("res://scripts/structures.gd").feature_active("artifacts", game.campaign.run.modifiers))
	var stock := Pools.roll(game, id, archetype_id)
	if archetype_id == "artifact_keeper": return stock
	var budget := 0
	for offer in _stock(id, 0, true):
		budget += int(offer.price)
	Pools.budget_packs(stock, budget)
	return stock

func identity(id: String) -> Dictionary:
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
		var rank: int = Pools.QUALITIES.find(str(old.pack.quality)) if old.type == "pack" else (Pools.QUALITIES.find(str(old.item.rarity)) if old.type == "body" else int(old.item.get("tier", old.item.get("grade", 1))) - 1)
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
		if not traveling.has(id):
			var archetype_id: String = Pools.archetype(game.seed_value, id, preload("res://scripts/structures.gd").feature_active("artifacts", game.campaign.run.modifiers))
			traveling[id] = {"id": id, "cell": [poi.cell.x, poi.cell.y], "discovered_wave": completed_wave(), "expires_wave": completed_wave() + int(Packs.data().traveling.lifetime_waves), "archetype": archetype_id, "joined": false, "offers": visit_stock(id, archetype_id)}
			game.world_rt.content[id] = traveling[id]
		if not stalls.has(id) and active(id) and not joined(id) and remaining_waves(id) > 0:
			_stall(id, poi.cell)
	_update_stalls()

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
	if o.is_empty():
		return 0
	if o.type == "artifact": return int(o.price)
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
	if o.type == "pack" and str(o.pack.kind).begins_with("passive_") and o.pack.quality in ["rare", "epic", "legendary"] and not game.towers.is_empty() and Packs.useful_options(o.pack, game.towers).is_empty():
		return "merchant_no_effect"
	var need: int = int(Packs.data().sizes[o.pack.size].kept) if o.type == "pack" else 1
	var kind: String = "tower" if o.type == "body" or (o.type == "pack" and not str(o.pack.kind).begins_with("passive_")) else "passive"
	if (game.store.free_slots() if o.type == "rune" else game.armory_free_slots(kind)) < need:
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
	var extra: int = game.artifacts.pack_extra_options(id) if o.type == "pack" else 0
	var options: Array = Packs.generate(game.seed_value, serial, o.pack, game.towers, extra) if o.type == "pack" else []
	if o.type == "pack" and options.is_empty():
		return false
	if o.type in ["body", "passive"] and not game.store.put_armory(o.item.duplicate(true)):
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
	o.price = cost
	o.sold = true
	if o.type == "pack":
		pending = {"pack": o.pack.duplicate(true), "options": options, "kept": int(Packs.data().sizes[o.pack.size].kept), "merchant": id, "offer": offer_id}
		if extra > 0: pending["extra_options"] = extra
		game.artifacts.pack_bought(id)
	serial += 1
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
	# Physical capacity includes escrow; release only after validation.
	if game.armory.count(null) < indices.size():
		return false
	var options: Array = pending.options
	pending = {}
	for i in indices:
		game.armory[game.armory.find(null)] = options[i].duplicate(true)
	game.store.invalidate_armory()
	game.changed.emit()
	return true

func at_cell(cell: Vector2i) -> String:
	for id in stalls:
		var n: Node3D = stalls[id]
		if is_instance_valid(n) and n.visible and n.get_meta("cell") == cell:
			return id
	return ""

func _stall(id: String, cell: Vector2i) -> void:
	var n := GLB.instance("props/deco_crate.glb")
	n.name = "Merchant_" + id
	n.set_meta("cell", cell)
	n.position = game.cell_world(cell)
	game.add_child(n)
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
	return {"castle": castle.duplicate(true), "traveling": traveling.duplicate(true), "pending": pending.duplicate(true), "serial": serial}

func restore(blob: Dictionary, legacy := false) -> void:
	for id in stalls.keys():
		if id != "castle":
			stalls[id].queue_free()
			stalls.erase(id)
	pending = {}
	traveling = {}
	serial = 0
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
		Pools.migrate_singles(game, str(id), str(m.archetype), m.offers)
	pending = blob.pending.duplicate(true)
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
			if not offer is Dictionary or not offer.get("id") is String or ids.has(offer.id) or not offer.get("sold") is bool or not _integer(offer.get("price")) or offer.get("currency") != ("mana" if offer.get("type") == "rune" else "stones"):
				return "damaged merchant offer"
			ids[offer.id] = true
			if offer.get("type") == "pack":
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
			elif offer.get("type") != "passive" or not Towers.passive_ok(offer.get("item")):
				return "bad merchant item"
	var p: Dictionary = blob.pending
	if not p.is_empty():
		if not Packs.valid(p.get("pack")) or not p.get("options") is Array or not _integer(p.get("kept")):
			return "damaged paid pack"
		var size: Dictionary = Packs.data().sizes[p.pack.size]
		var extra: Variant = p.get("extra_options", 0)
		if not _integer(extra) or int(extra) > int(preload("res://scripts/artifacts.gd").data().artifacts.R08.params.extra_options): return "bad pack artifact bonus"
		if p.options.size() != int(size.shown) + int(extra) or int(p.kept) != int(size.kept) or inventory.count(null) < int(p.kept):
			return "bad paid pack capacity"
		for item in p.options:
			if not (Towers.passive_ok(item) if Packs.data().kinds[p.pack.kind].type == "passive" else Towers.body_ok(item)):
				return "bad paid pack item"
	return ""

static func _integer(n) -> bool:
	return (n is int or n is float) and is_finite(float(n)) and float(n) == floorf(float(n)) and float(n) >= 0

static func _rune_ok(item) -> bool:
	if not item is Dictionary or item.size() != 3 or not item.get("rune") is String or not _integer(item.get("grade")) or int(item.grade) < 1 or int(item.grade) > 5 or item.get("grafts") != {}:
		return false
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_mechanics_v1.json"))
	return spec.runes.has(item.rune)
