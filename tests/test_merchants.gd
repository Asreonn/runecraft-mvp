extends RefCounted
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")

func _offer(id := "fixture", size := "mega") -> Dictionary:
	return {"id": id, "type": "pack", "pack": {"kind": "tower_any", "size": size, "quality": "rare"}, "price": 80, "currency": "stones", "sold": false}

func run(g, t) -> void:
	t.context = "merchants"
	var m = g.merchants
	t.check(m != null and m.castle.offers.all(func(o): return o.type != "pack"), "permanent castle merchant sells no packs (AV5)")
	var stall: Vector2i = Vector2i(int(m.castle.cell[0]), int(m.castle.cell[1]))
	t.check(g.cell_visible(stall) and not g.wb.path_set.has(stall) and not g.wb.buildable.has(stall), "castle stall occupies explored non-path cell")
	t.check(m.at_cell(stall) == "castle", "castle stall is clickable world target")
	var initial: Dictionary = m.castle.duplicate(true)
	m.refresh_castle()
	t.check(m.castle == initial, "same seed and wave gives same castle stock")
	var allowed := true
	for offer in m.castle.offers:
		if offer.type == "pack":
			allowed = allowed and offer.pack.size in ["small", "large"] and offer.pack.quality in ["common", "uncommon", "rare"]
	t.check(allowed, "castle pack stock follows size and quality range")
	g.wave += 1
	m.on_wave_cleared()
	t.check(m.castle != initial, "completed wave refreshes castle stock")
	initial = m.castle.duplicate(true)
	m.refresh_castle()
	t.check(m.castle == initial, "refreshed castle stock deterministic")
	# Controlled stock tests transactions independently from which offers a seed rolls.
	m.castle.offers = [_offer()]
	t.fill_armory(g, true)
	var before: Dictionary = g.serialize()
	t.check(not m.buy_offer("castle", "fixture") and g.serialize() == before, "full pack purchase atomic before payment and stock consumption")
	g.armory[0] = null
	before = g.serialize()
	t.check(not m.buy_offer("castle", "fixture") and g.serialize() == before, "mega needs room for both kept options before payment")
	g.armory[1] = null
	var rich: int = g.stones
	g.stones = 0
	before = g.serialize()
	t.check(not m.buy_offer("castle", "fixture") and g.serialize() == before, "unaffordable pack changes nothing")
	g.stones = rich
	var stones: int = g.stones
	var mana: float = g.mana
	t.check(m.buy_offer("castle", "fixture") and stones - g.stones == 80 and g.mana == mana, "pack purchase charges exactly once")
	t.check(m.pending.options.size() == 4 and int(m.pending.kept) == 2, "mega stage owns four choices and two keeps")
	before = g.serialize()
	t.check(not m.buy_offer("castle", "fixture") and g.serialize() == before, "second purchase refused while paid opening is unresolved")
	t.check(g.buy_rune("fire"), "paid armory escrow leaves rune inventory independent")
	var chosen: Array = [m.pending.options[0].duplicate(true), m.pending.options[2].duplicate(true)]
	before = g.serialize()
	t.check(not m.confirm_pack([0, 1, 2]) and g.serialize() == before, "cannot keep more than limit")
	t.check(not m.confirm_pack([0, 0]) and g.serialize() == before, "duplicate selection refused atomically")
	t.check(not m.confirm_pack([-1]) and g.serialize() == before, "negative selection refused atomically")
	t.check(not m.confirm_pack([4]) and g.serialize() == before, "out of range selection refused atomically")
	t.check(m.confirm_pack([0, 2]), "keep selected cards and confirm")
	t.check(g.armory[0] == chosen[0].merged({"paid": 40}) and g.armory[1] == chosen[1].merged({"paid": 40}) and m.pending.is_empty(), "exact selected items reach inventory once")
	before = g.serialize()
	t.check(not m.confirm_pack([0]) and g.serialize() == before, "cannot confirm a paid pack twice")
	t.fill_armory(g, false)
	m.castle.offers = [_offer("save_pack", "small")]
	t.check(m.buy_offer("castle", "save_pack"), "open paid pack for save fixture")
	var d: Dictionary = g.serialize()
	t.check(int(d.version) == g.SAVE_VERSION and g.saves.check(d) == "", "v6 save including paid unopened pack validates")
	_corrupt_saves(g, t, d)
	var pending: Dictionary = m.pending.duplicate(true)
	var merchant_state: Dictionary = m.serialize().duplicate(true)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(d))
	g._clear_run()
	t.check(g.restore(parsed), "v6 JSON round trip restores merchant state")
	m = g.merchants
	t.check(m.pending == pending and m.serialize() == merchant_state, "stock serials and paid pack choices persist exactly")
	t.check(m.confirm_pack([]) and m.pending.is_empty(), "explicit keep-nothing confirmation resolves paid pack")
	# Legacy migration intentionally starts a fresh castle with no discovered merchants.
	var legacy: Dictionary = g.serialize()
	legacy.version = 5
	legacy.erase("merchants")
	g._clear_run()
	t.check(g.restore(legacy), "v5 still loads")
	m = g.merchants
	t.check(m.castle.has("offers") and m.traveling.is_empty() and m.pending.is_empty(), "v5 gets fresh castle and undiscovered traveling merchants")
	if g.world_rt != null:
		_traveling(g, t)
	# AO5: castle packs are mostly common, a higher grade only rarely (weighted roll from data)
	var cfg: Dictionary = Packs.data().castle
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var counts := {"common": 0, "uncommon": 0, "rare": 0}
	for i in 10000:
		counts[g.merchants._pick_quality(cfg, rng)] += 1
	t.check(counts.common >= 8500 and counts.common <= 9100 and counts.rare >= 100 and counts.rare <= 320, "castle pack quality: about 88 / 10 / 2 percent", str(counts))
	t.finish()

func _traveling(g, t) -> void:
	var m = g.merchants
	var poi: Dictionary = {}
	for p in g.map.pois:
		if p.kind == "merchant" and not g.cell_visible(p.cell):
			poi = p
			break
	if not t.check(not poi.is_empty(), "fixture has merchant under fog"):
		return
	var id: String = poi.id
	m.discover()
	t.check(not m.traveling.has(id) and m.offers_for(id).is_empty(), "unexplored merchant unavailable and undiscovered")
	var cells: Array[Vector2i] = [poi.cell]
	g.world_rt.vis.explore(poi.cell)
	g.world_rt._on_revealed(cells)
	m.discover()
	if not t.check(m.traveling.has(id), "exploration discovers merchant"):
		return
	t.check(m.at_cell(poi.cell) == id, "explored traveling stall is clickable")
	var discovered: Dictionary = m.traveling[id].duplicate(true)
	t.check(g.world_rt.content.has(id), "discovered merchant state occupies reserved world content point")
	t.check(int(discovered.expires_wave) - int(discovered.discovered_wave) == int(Packs.data().traveling.lifetime_waves), "lifetime derives from data")
	m.discover()
	t.check(m.traveling[id] == discovered, "rediscovery neither rerolls stock nor resets lifetime")
	var cfg: Dictionary = m.identity(id)
	var allowed: bool = m.offers_for(id).size() == int(cfg.stock_size)
	var body: Dictionary = {}
	for offer in m.offers_for(id):
		allowed = allowed and cfg.product_mix.has(offer.type)
		if offer.type == "pack":
			allowed = allowed and (cfg.pack_kinds == "all" or Packs.data().kinds[offer.pack.kind].type == cfg.pack_kinds)
		elif offer.type == "body":
			body = offer
	t.check(allowed, "traveling merchant stock follows its archetype pool")
	t.fill_armory(g, false)
	if not body.is_empty():
		g.stones = 99999
		g.mana = 99999.0
		var count: int = g.armory_free_slots()
		t.check(m.buy_offer(id, body.id) and g.armory_free_slots() == count - 1, "body contract purchase gives one inventory body")
		var before: Dictionary = g.serialize()
		t.check(not m.buy_offer(id, body.id) and g.serialize() == before, "limited traveling offer buys only once")
	var saved: Dictionary = g.serialize()
	var state: Dictionary = m.traveling[id].duplicate(true)
	g._clear_run()
	t.check(g.restore(JSON.parse_string(JSON.stringify(saved))), "discovered merchant save restores")
	m = g.merchants
	t.check(m.traveling[id] == state, "discovery timing stock and purchases survive round trip", "expected=" + var_to_str(state) + " actual=" + var_to_str(m.traveling[id]))
	g.wave = int(state.expires_wave)
	m.on_wave_cleared()
	t.check(not m.joined(id) and not m.offers_for(id).is_empty(), "after N road waves page remains and AQ8 paid recruitment is still required")
	t.check(m.at_cell(poi.cell) == "", "departed traveling stall is hidden and unclickable")
	t.check(m.offers_for(id) == state.offers, "unjoined merchant page keeps road stock, prices and sold slots")
	g.wave = int(state.expires_wave)
	g.wave_state = "fighting"
	t.check(m.active(id) and m.remaining_waves(id) == 1, "merchant remains through final wave until completion")
	g.wave_state = "build"
	m.on_wave_cleared()
	t.check(m.active(id), "the settled merchant stays available after its road lifetime")

func _corrupt_saves(g, t, valid: Dictionary) -> void:
	var mutations := {
		"missing merchant blob": func(d): d.erase("merchants"),
		"fractional merchant serial": func(d): d.merchants.serial = 1.5,
		"negative offer price": func(d): d.merchants.castle.offers[0].price = -1,
		"invalid offer currency": func(d): d.merchants.castle.offers[0].currency = "gold",
		"duplicate offer identity": func(d): d.merchants.castle.offers.append(d.merchants.castle.offers[0].duplicate(true)),
		"unknown stock pack kind": func(d): d.merchants.castle.offers[0].pack.kind = "rune",
		"paid pack kept count": func(d): d.merchants.pending.kept = 2,
		"paid pack shown count": func(d): d.merchants.pending.options.pop_back(),
		"paid pack invalid body": func(d): d.merchants.pending.options[0].grade = 6,
		"paid pack missing capacity": func(d): d.armory.fill({"tower": "hunter", "grade": 1}),
	}
	for label in mutations:
		var bad: Dictionary = valid.duplicate(true)
		mutations[label].call(bad)
		_reject_save(g, t, bad, label)
	var body := {"tower": "volley", "rarity": "epic", "rolls": Towers.roll_stats(17, 3, "epic")}
	var with_body := valid.duplicate(true)
	with_body.armory[0] = body
	t.check(g.saves.check(with_body) == "", "v6 paid pack and body inventory fixture validates")
	var body_mutations := {
		"unknown class": func(d): d.armory[0].tower = "missing",
		"unknown rarity": func(d): d.armory[0].rarity = "mythic",
		"missing rolls": func(d): d.armory[0].erase("rolls"),
		"out of bounds roll": func(d): d.armory[0].rolls.power = 999,
		"unrounded roll": func(d): d.armory[0].rolls.power = 1.151,
		"rune body hybrid": func(d): d.armory[0].rune = "fire",
		"passive body hybrid": func(d): d.armory[0].passive = "echo",
	}
	for label in body_mutations:
		var bad: Dictionary = with_body.duplicate(true)
		body_mutations[label].call(bad)
		_reject_save(g, t, bad, "body " + label)
	var bad_legacy := with_body.duplicate(true)
	bad_legacy.version = 5
	bad_legacy.inventory[0] = body
	bad_legacy.erase("armory")
	_reject_save(g, t, bad_legacy, "v5 cannot contain v6 body")

func _reject_save(g, t, bad: Dictionary, label: String) -> void:
	var before: Dictionary = g.serialize()
	t.check(g.saves.check(bad) != "", "reject corrupt " + label)
	t.check(not g.restore(bad) and g.serialize() == before, "corrupt " + label + " leaves live state unchanged")
