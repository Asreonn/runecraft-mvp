extends RefCounted
## Merchant V2 offers (VN3-4, 2026-11-19; docs/design/vn3/RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md). Pure, seeded
## generation — no wallet, no inventory; scripts/merchants.gd owns purchase, escrow and saving.
## Four merchants: rune_trader (runes), tower_architect (tower bodies), relic_dealer (artifacts; only when relics
## are unlocked — otherwise it is never generated), gambler (only risky bets: single dice + packs that can be fully
## blank). Every merchant has a level L1–L5 and a background rarity (merchant_rarity) that bend the shared quality
## roll (scripts/quality.gd). Normal merchants sell singles AND N→K packs; prices in Mana Stones.
## A pack's contents are drawn from its own stored seed when it is opened, so save/load or closing the UI can never
## re-roll it (escrow lives in merchants.gd).

const Q := preload("res://scripts/quality.gd")
const Bodies := preload("res://scripts/bodies.gd")

const TYPES := ["rune_trader", "tower_architect", "relic_dealer", "gambler"]
const UNIT := {"rune_trader": "rune", "tower_architect": "tower", "relic_dealer": "artifact"}


## Which merchant types can appear (relic dealer only with relics unlocked).
static func available_types(unlocks) -> Array:
	return TYPES.filter(func(t): return (t != "relic_dealer" or unlocks == null or unlocks.relic_dealer_open()) and (unlocks == null or unlocks.merchant_open(t)))


## ST3 Rune Quality / Body Quality: the quality roll of a product type runs at a higher merchant level (all merchants
## that sell that type; capped at L5). Never a per-merchant-type rarity skill.
static func quality_level(game, unit: String, level: int) -> int:
	var m = game.get("mods") if game != null else null
	if m == null or not m.any("shop_quality"):
		return level
	return clampi(level + int(m.flat("shop_quality", {"unit": unit})), 1, 5)


## The open item pools for a unit kind.
static func pool(game, kind: String) -> Array:
	var u = game.unlocks
	match kind:
		"rune":
			var ids: Array = game.spec.runes.keys()
			if u != null: ids = u.filter("rune", ids)
			return _weighted(game, ids).map(func(r): return {"item_id": r})
		"tower":
			var out: Array = []
			for b in Bodies.pool_ids(game):
				if u == null or u.body_open(b, Bodies.rarity(b)):
					out.append({"item_id": b, "rarity": Bodies.rarity(b)})
			return out
	return []


## F7 Specialization UM10 / UM14: rune pool weights as repeated entries (the draw is uniform over the list; locked
## families are already filtered out, so nothing locked can appear and no family ever drops to 0).
##   UM10 see missing: families the player owns no rune of ×weight;
##   UM14 narrow specialty: the two chosen tags (rune families) ×weight; chosen = campaign.run.um14_tags, else the two
##        families the player owns most runes of.
static func _weighted(game, ids: Array) -> Array:
	var fx = game.get("spec_fx")
	if fx == null or not (fx.has("merchant.see_missing") or fx.has("merchant.narrow_specialty")):
		return ids
	var owned := owned_families(game)
	var tags: Array = specialty_tags(game, owned) if fx.has("merchant.narrow_specialty") else []
	var out: Array = []
	for r in ids:
		var w := 1.0
		if fx.has("merchant.see_missing") and not owned.has(r): w *= float(fx.p("merchant.see_missing", "weight", 1.5))
		if r in tags: w *= float(fx.p("merchant.narrow_specialty", "weight", 1.6))
		for i in maxi(1, int(round(w * 10.0))): out.append(r)
	return out


## Rune family -> count of runes the player owns (bag, unplaced, towers).
static func owned_families(game) -> Dictionary:
	var out := {}
	var add := func(n):
		if n is Dictionary and n.has("rune"): out[str(n.rune)] = int(out.get(str(n.rune), 0)) + 1
	for n in game.inventory: add.call(n)
	for n in game.get("unplaced_runes") if game.get("unplaced_runes") != null else []: add.call(n)
	for t in game.towers:
		if is_instance_valid(t) and t.rune != null: add.call(t.rune)
	return out


static func specialty_tags(game, owned: Dictionary) -> Array:
	var chosen: Array = game.campaign.run.get("um14_tags", [])
	if chosen.size() >= 1:
		return chosen.slice(0, int(game.spec_fx.p("merchant.narrow_specialty", "tags", 2)))
	var fams: Array = owned.keys()
	fams.sort_custom(func(a, b): return int(owned[a]) > int(owned[b]) if int(owned[a]) != int(owned[b]) else str(a) < str(b))
	return fams.slice(0, int(game.spec_fx.p("merchant.narrow_specialty", "tags", 2)))


## A merchant identity for a map position: level from the campaign stage, background rarity from the shared roll.
static func identity(rng: RandomNumberGenerator, type: String, map_index: int) -> Dictionary:
	var lo := clampi(map_index, 1, 3)                       # map 1: L1–2, map 2: L2–3, map 3: L3–5
	var hi := clampi(map_index + 1 + (1 if map_index >= 3 else 0), 2, 5)
	var level := rng.randi_range(lo, hi)
	var bg_rank = Q.roll(rng, "pack_rarity", level, "common")
	return {"type": type, "level": level, "rarity": Q.RANKS[int(bg_rank)], "biome": clampi(map_index, 1, 3)}


## Stock for one visit: singles + pack offers (normal merchants) or bets (gambler). Each pack carries `seed` for
## its later opening. Deterministic for (rng state, identity, unlocks).
static func stock(game, rng: RandomNumberGenerator, ident: Dictionary) -> Array:
	var level := int(ident.level)
	var bg := str(ident.rarity)
	var biome := int(ident.get("biome", 1))
	var st: Dictionary = Q.data().stock[str(level)]
	var out: Array = []
	if ident.type == "gambler":
		for kind in ["rune", "tower"]:
			var die: Dictionary = Q.data().gambler.single_die[kind]
			if not pool(game, kind).is_empty():
				out.append({"type": "die", "unit": kind, "price": int(die.price), "blank": float(die.blank), "seed": rng.randi(), "sold": false})
		for i in int(st.pack_slots):
			var kind := "rune" if i % 2 == 0 else "tower"
			var fmt := Q.pack_format(rng, level)
			if not str(fmt.id) in Q.data().gambler.formats:
				fmt = Q.format_by_id("2to1")
			var n := int(fmt.n)
			out.append({"type": "pack", "unit": kind, "format": str(fmt.id), "quality": "common", "gambler": true,
				"blank": float(Q.data().gambler.blank_chance[str(n)]), "price": Q.price_pack_gambler(kind, str(fmt.id), "common"),
				"seed": rng.randi(), "sold": false})
		return out
	var unit: String = UNIT[ident.type]
	var items := pool(game, unit) if unit != "artifact" else []
	for i in int(st.singles):
		if unit == "artifact":
			var ids: Array = game.artifacts.roll("keeper", 1) if game.artifacts != null else []
			if not ids.is_empty():
				out.append({"type": "single", "unit": "artifact", "item_id": str(ids[0]), "price": Q.price_single("artifact", 0), "sold": false})
			continue
		var c = Q.open_pack(rng, unit, "2to1", quality_level(game, unit, level), bg, items, "common", biome, false, _grade_cap(game, unit))   # one candidate draw = the single's roll
		if c == null or c.is_empty():
			continue
		var it: Dictionary = _cap(game, unit, c[0])
		var price := Q.price_single(unit, int(it.grade) - 1, str(it.get("rarity", "")))
		out.append({"type": "single", "unit": unit, "item_id": str(it.item_id), "grade": int(it.grade), "rarity": str(it.get("rarity", "")), "price": price, "sold": false})
	if unit == "artifact":
		return out
	for i in int(st.pack_slots):
		var fmt := Q.pack_format(rng, level)
		var pq: String = Q.RANKS[int(Q.roll(rng, "pack_rarity", level, bg))]
		out.append({"type": "pack", "unit": unit, "format": str(fmt.id), "quality": pq, "gambler": false,
			"price": Q.price_pack(unit, str(fmt.id), pq), "seed": rng.randi(), "sold": false})
	return out


## Open a bought pack / die from its stored seed: null = cannot be delivered (refund in merchants.gd), [] = blank.
static func open(game, offer: Dictionary, ident: Dictionary):
	var rng := RandomNumberGenerator.new()
	rng.seed = int(offer.seed)
	var items := pool(game, str(offer.unit))
	var out
	if offer.type == "die":
		out = Q.open_single_die(rng, str(offer.unit), int(ident.level), str(ident.rarity), items, int(ident.get("biome", 1)), _grade_cap(game, str(offer.unit)))
	else:
		out = Q.open_pack(rng, str(offer.unit), str(offer.format), quality_level(game, str(offer.unit), int(ident.level)), str(ident.rarity), items, str(offer.quality),
			int(ident.get("biome", 1)), bool(offer.get("gambler", false)), _grade_cap(game, str(offer.unit)))
	if out is Array:
		for it in out:
			if it is Dictionary: _cap(game, str(offer.unit), it)
	return out


## F4: the run's grade cap for a unit (Grace DR13/DR14, DT10/DT11); locked grades are never drawn.
static func _grade_cap(game, unit: String) -> int:
	if game.unlocks == null: return 5
	return game.unlocks.rune_grade_cap() if unit == "rune" else game.unlocks.body_grade_cap()


## Safety net after the draw (the draw already respects the cap).
static func _cap(game, unit: String, it: Dictionary) -> Dictionary:
	if game.unlocks != null and it.has("grade"):
		it.grade = game.unlocks.cap_rune(int(it.grade)) if unit == "rune" else game.unlocks.cap_body(int(it.grade))
	return it


## Picks allowed by a pack format (K of N).
static func picks(offer: Dictionary) -> int:
	return 1 if offer.type == "die" else int(Q.format_by_id(str(offer.format)).k)
