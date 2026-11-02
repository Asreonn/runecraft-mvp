extends RefCounted
## Deterministic stock, paid opening escrow and discovered merchant lifetime.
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

func _stock(id: String, wave: int, travel: bool) -> Array:
	var cfg: Dictionary = Packs.data().traveling if travel else Packs.data().castle
	var salt := int(id.hash()) if travel else wave
	var rng := Towers.rng_for(game.seed_value, salt, 43)
	var kinds: Array = Packs.data().kinds.keys()
	var out := []
	for i in int(cfg.slots):
		var kind: String = str(kinds[rng.randi_range(0, kinds.size() - 1)])
		var pack := {"kind": kind, "size": cfg.sizes[rng.randi_range(0, cfg.sizes.size() - 1)], "quality": cfg.qualities[rng.randi_range(0, cfg.qualities.size() - 1)]}
		out.append({"id": "%s_%d_pack_%d" % [id, salt, i], "type": "pack", "pack": pack, "price": Packs.price(pack, game.economy.tower_cost(0)), "currency": "stones", "sold": false})
	if travel:
		for i in 2:
			var cls: String = str(Towers.data().classes.keys()[rng.randi_range(0, Towers.data().classes.size() - 1)])
			var rarity: String = str(cfg.body_rarities[i % cfg.body_rarities.size()])
			out.append({"id": "%s_body_%d" % [id, i], "type": "body", "item": {"tower": cls, "rarity": rarity, "rolls": Towers.roll_stats(game.seed_value, salt + i, rarity)}, "price": roundi(game.economy.tower_cost(0) * float(Packs.data().prices.body_mult[rarity])), "currency": "stones", "sold": false})
	return out

func discover() -> void:
	if game.world_rt == null:
		return
	for poi in game.map.get("pois", []):
		if poi.kind != "merchant" or not game.cell_visible(poi.cell):
			continue
		var id := str(poi.id)
		if not traveling.has(id):
			traveling[id] = {"id": id, "cell": [poi.cell.x, poi.cell.y], "discovered_wave": completed_wave(), "expires_wave": completed_wave() + int(Packs.data().traveling.lifetime_waves), "offers": _stock(id, 0, true)}
			game.world_rt.content[id] = traveling[id]
		if not stalls.has(id) and active(id):
			_stall(id, poi.cell)
	_update_stalls()

func process() -> void:
	if game.world_rt != null and _vis_revision != game.world_rt.vis.revision:
		_vis_revision = game.world_rt.vis.revision
		discover()

func on_wave_cleared() -> void:
	refresh_castle()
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
	return completed_wave() < int(m.expires_wave) and game.cell_visible(Vector2i(int(m.cell[0]), int(m.cell[1])))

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
	if o.type == "pack" and str(o.pack.kind).begins_with("passive_") and o.pack.quality in ["rare", "epic", "legendary"] and not game.towers.is_empty() and Packs.useful_options(o.pack, game.towers).is_empty():
		return "merchant_no_effect"
	var need: int = int(Packs.data().sizes[o.pack.size].kept) if o.type == "pack" else 1
	if game.armory_free_slots() < need:
		return "merchant_full"
	if game.stones < int(o.price):
		return "merchant_stones"
	return ""

func buy_offer(id: String, offer_id: String) -> bool:
	if offer_reason(id, offer_id) != "":
		return false
	var o := _offer(id, offer_id)
	var options: Array = Packs.generate(game.seed_value, serial, o.pack, game.towers) if o.type == "pack" else []
	if o.type == "pack" and options.is_empty():
		return false
	if o.type in ["body", "passive"] and not game.store.put_armory(o.item.duplicate(true)):
		return false
	game.stones -= int(o.price)
	o.sold = true
	if o.type == "pack":
		pending = {"pack": o.pack.duplicate(true), "options": options, "kept": int(Packs.data().sizes[o.pack.size].kept), "merchant": id, "offer": offer_id}
	serial += 1
	game.changed.emit()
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
	chip.texture = S.tex("merchant_sign")  # Penpot "Merchant / sign" (sheet merchant8)
	chip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	chip.pixel_size = 0.0075
	chip.position.y = 1.7
	n.add_child(chip)
	stalls[id] = n
	game.wb.take_cell(cell)

func _update_stalls() -> void:
	for id in stalls:
		if is_instance_valid(stalls[id]):
			stalls[id].visible = active(id)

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
	pending = blob.pending.duplicate(true)
	serial = int(blob.serial)
	if game.world_rt != null:
		for id in traveling:
			game.world_rt.content[id] = traveling[id]
	for id in traveling:
		var c: Array = traveling[id].cell
		if active(id):
			_stall(id, Vector2i(int(c[0]), int(c[1])))
	_update_stalls()


static func check_blob(blob, inventory: Array) -> String:
	if not blob is Dictionary or not blob.get("castle") is Dictionary or not blob.get("traveling") is Dictionary or not blob.get("pending") is Dictionary:
		return "damaged merchants"
	if not _integer(blob.get("serial")):
		return "bad merchant serial"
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
		var ids := {}
		for offer in m.offers:
			if not offer is Dictionary or not offer.get("id") is String or ids.has(offer.id) or not offer.get("sold") is bool or not _integer(offer.get("price")) or offer.get("currency") != "stones":
				return "damaged merchant offer"
			ids[offer.id] = true
			if offer.get("type") == "pack":
				if not Packs.valid(offer.get("pack")):
					return "bad merchant pack"
			elif offer.get("type") == "body":
				if not Towers.body_ok(offer.get("item")):
					return "bad merchant body"
			elif offer.get("type") != "passive" or not Towers.passive_ok(offer.get("item")):
				return "bad merchant item"
	var p: Dictionary = blob.pending
	if not p.is_empty():
		if not Packs.valid(p.get("pack")) or not p.get("options") is Array or not _integer(p.get("kept")):
			return "damaged paid pack"
		var size: Dictionary = Packs.data().sizes[p.pack.size]
		if p.options.size() != int(size.shown) or int(p.kept) != int(size.kept) or inventory.count(null) < int(p.kept):
			return "bad paid pack capacity"
		for item in p.options:
			if not (Towers.passive_ok(item) if Packs.data().kinds[p.pack.kind].type == "passive" else Towers.body_ok(item)):
				return "bad paid pack item"
	return ""

static func _integer(n) -> bool:
	return (n is int or n is float) and is_finite(float(n)) and float(n) == floorf(float(n)) and float(n) >= 0
