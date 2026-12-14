extends RefCounted
## Run v3 merchants (v4 design, docs/design/MERCHANTS_V4.md §6): castle runes + category, castle towers, professions
## and their traits, residents (capacity, replace, restock), prices (no decay, income scale), services, the gamble
## chest, profession events, old-save conversion; plus the v3 pack curse rule.

const RunV3 := preload("res://scripts/run_v3.gd")
const BazaarV3 := preload("res://scripts/bazaar_v3.gd")
const Merchants := preload("res://scripts/merchants.gd")
const Bodies := preload("res://scripts/bodies.gd")
const T := preload("res://ui/i18n.gd")


func _enable_v3(g, run_seed: int = 101) -> void:
	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run["seed"] = run_seed
	g.campaign.run["map_index"] = 1
	g.campaign.run["v3"] = {"ledger": []}
	g.seed_value = run_seed
	g.wave_state = "build"
	g.economy.tower_buys = 0
	g.economy.supporter_buys = 0
	g.mana = 500.0
	g.stones = 200
	g.castle_max = 20
	g.castle_hp = 20
	g.merchants = Merchants.new(g)
	g.merchants.refresh_castle()


func run(g, t) -> void:
	t.context = "bazaar_v3"
	var old_lang: String = T.lang if not T.lang.is_empty() else "en"

	_test_inactive_when_not_v3(g, t)
	_test_cursed_pack_cards_seeded(g, t)
	_test_v4_castle_runes(g, t)
	_test_v4_castle_towers(g, t)
	_test_v4_professions(g, t)
	_test_v4_residents(g, t)
	_test_v4_prices(g, t)
	_test_v4_services(g, t)
	_test_v4_gamble(g, t)
	_test_v4_events(g, t)
	_test_v4_saves(g, t)

	# Clean up v3 modifier so runner finishes cleanly.
	g.campaign.run.modifiers.erase("run_v3")
	T.load_lang(old_lang)
	t.finish()


func _test_inactive_when_not_v3(g, t) -> void:
	g.campaign.run.modifiers.erase("run_v3")
	t.check(not RunV3.active(g), "v3 inactive on default game")
	t.check(g.merchants.v3_catalogue().is_empty(), "v3_catalogue empty when v3 inactive")
	t.check(g.merchants.v3_capacity() == 0, "v3_capacity is 0 when v3 inactive")
	t.check(g.merchants.v3_merchants().is_empty(), "v3_merchants empty when v3 inactive")
	t.check(g.merchants.v3_showcase().is_empty(), "v3_showcase empty when v3 inactive")
	g.merchants.on_champion_killed("outpost")
	t.check(g.merchants.v3_showcase().is_empty(), "on_champion_killed no-op when v3 inactive")
	t.check(not g.merchants.serialize().has("bazaar_v3"), "old serialize omits bazaar_v3")


func _test_cursed_pack_cards_seeded(g, t) -> void:
	_enable_v3(g, 808)
	t.fill_armory(g, false)
	var m = g.merchants
	m.v3_on_map_start(1)

	# Small showcase packs NEVER roll cursed cards.
	var small_cursed := 0
	for i in 30:
		g.stones = 500
		m.on_champion_killed("outpost")
		var idx: int = m.v3_showcase().size() - 1
		var res: Dictionary = m.v3_buy_showcase(idx)
		for opt in res.get("options", []):
			if opt is Dictionary and opt.has("curse"):
				small_cursed += 1
		m.confirm_pack([])
	t.check(small_cursed == 0, "small packs never contain cursed cards", "got %d/30" % small_cursed)

	# Large / mega packs roll cursed cards at ~20% across 100 seeded opens.
	_enable_v3(g, 909)
	t.fill_armory(g, false)
	m = g.merchants
	m.v3_on_map_start(1)
	var cursed_packs := 0
	var tested_take_curse := false
	var tested_skip_curse := false
	var valid_curses: Array = BazaarV3.cfg().pack_curses.curses.keys()

	for i in 100:
		g.stones = 500
		t.fill_armory(g, false)
		m.on_champion_killed("camp" if i % 2 == 0 else "fortress")
		var idx: int = m.v3_showcase().size() - 1
		var res: Dictionary = m.v3_buy_showcase(idx)
		var opts: Array = res.get("options", [])
		var cursed_idx := -1
		var clean_idx := -1
		for k in opts.size():
			if opts[k] is Dictionary and opts[k].has("curse"):
				cursed_idx = k
			else:
				clean_idx = k
		if cursed_idx >= 0:
			cursed_packs += 1
			var c_opt: Dictionary = opts[cursed_idx]
			var c_info: Dictionary = c_opt.curse
			t.check(str(c_info.id) in valid_curses and int(c_info.maps_left) == 2,
				"cursed card carries valid BALANCE.md §6 curse with maps_left=2", str(c_info))
			t.check(str(c_opt.get("cursed_upgrade", "")) in ["grade", "rarity"],
				"cursed card upgraded by grade or rarity", str(c_opt))
			if not tested_skip_curse and clean_idx >= 0:
				var before_len: int = g.campaign.run.v3.ledger.size()
				t.check(m.confirm_pack([clean_idx]), "picking non-cursed card succeeds")
				t.check(g.campaign.run.v3.ledger.size() == before_len, "picking non-cursed card adds NO curse to ledger")
				tested_skip_curse = true
			elif not tested_take_curse:
				var before_len: int = g.campaign.run.v3.ledger.size()
				t.check(m.confirm_pack([cursed_idx]), "picking cursed card succeeds")
				t.check(g.campaign.run.v3.ledger.size() == before_len + 1, "picking cursed card adds curse to run ledger")
				var added: Dictionary = g.campaign.run.v3.ledger.back()
				t.check(str(added.type) == "curse" and int(added.maps_left) == 2 and str(added.params.id) == str(c_info.id),
					"ledger curse entry matches chosen card with maps_left=2", str(added))
				# Delivered armory item must NOT carry raw curse metadata.
				# (v4 champion chests can be rune chests too: look in the armory and the inventory)
				var dirty: bool = (g.armory + g.inventory).any(func(it): return it is Dictionary and (it.has("curse") or it.has("cursed_upgrade")))
				t.check(not dirty, "delivered item is clean (no curse key)")
				tested_take_curse = true
			else:
				m.confirm_pack([])
		else:
			m.confirm_pack([])

	t.check(cursed_packs >= 8 and cursed_packs <= 36, "large/mega packs roll cursed card ~20%% of the time", "got %d/100" % cursed_packs)
	t.check(tested_take_curse and tested_skip_curse, "verified both taking and skipping a cursed card")


# ------------------------------------------------------------------ merchants v4

func _bz(g):
	return g.merchants._bazaar_v3()


func _test_v4_castle_runes(g, t) -> void:
	_enable_v3(g, 4401)
	var bz = _bz(g)
	var open: Array = bz._open_rune_families()
	var runes: Array = g.merchants.v3_castle_runes()
	t.check(runes.size() == mini(8, open.size()), "castle runes: at most 8", str(runes))
	if open.size() <= 8:
		t.check(bz.rune_categories().is_empty(), "no category pick with 8 or fewer runes")
		return
	var cats: Array = bz.rune_categories()
	t.check("elements" in cats and "summons" in cats, "categories offered", str(cats))
	t.check(g.merchants.v3_choose_category("summons"), "category chosen")
	runes = g.merchants.v3_castle_runes()
	var summons: Array = BazaarV3.config().castle.categories.summons
	var n_sum := runes.filter(func(r): return r in summons).size()
	var open_sum := open.filter(func(r): return r in summons).size()
	t.check(n_sum >= mini(4, open_sum) and runes.size() == 8, "4 from the chosen category + 4 others", str(runes))
	t.check(not g.merchants.v3_choose_category("elements"), "the pick happens once")
	var outside: Array = open.filter(func(r): return r not in runes)
	if not outside.is_empty():
		t.check(not g.castle_rune_open(str(outside[0])) and not g.buy_rune(str(outside[0])), "a non-castle rune is not sold in the castle")
	t.check(g.castle_rune_open(str(runes[0])), "a castle rune is sold in the castle")


func _test_v4_castle_towers(g, t) -> void:
	_enable_v3(g, 4402)
	var bz = _bz(g)
	var towers: Array = g.merchants.v3_castle_towers()
	t.check(towers.size() == mini(4, bz._open_bodies().size()), "4 castle towers at the start", str(towers))
	var has_sup: bool = bz._open_bodies().any(func(b): return Bodies.role(str(b)) == "supporter")
	t.check(not has_sup or towers.any(func(b): return Bodies.role(str(b)) == "supporter"), "one supporter among them")
	t.check(g.merchants.v3_catalogue().all(func(l): return int(l.stock) == -1), "castle towers are a sales area, not stocked rows")
	for mi in range(2, 7):
		g.merchants.v3_on_map_start(mi)
		var want := mini(mini(8, 4 + mi - 1), bz._open_bodies().size())
		t.check(g.merchants.v3_castle_towers().size() == want, "map %d: %d castle towers" % [mi, want], str(g.merchants.v3_castle_towers().size()))
	var first: String = str(g.merchants.v3_castle_towers()[0])
	g.stones = 500
	var before := int(g.stones)
	t.check(g.merchants.v3_buy_line("castle_" + first) and int(g.stones) < before, "a castle tower is bought for stones")


func _test_v4_professions(g, t) -> void:
	_enable_v3(g, 4403)
	var bz = _bz(g)
	bz.on_map_start(2)
	t.check(g.merchants.v3_merchants().size() >= 1, "a merchant visits at map start")
	var spec: Dictionary = BazaarV3.config().professions
	for type in spec:
		var m: Dictionary = bz._create_merchant(str(type), "t_" + str(type))
		var kinds: Array = m.products.map(func(p): return str(p.line_type))
		match str(type):
			"tower_merchant":
				t.check(m.products.size() <= 4 and kinds.all(func(k): return k == "body"), "tower merchant: up to 4 bodies", str(kinds))
				t.check(m.products.all(func(p): return str(p.item.tower) not in g.merchants.v3_castle_towers()), "tower merchant: not the castle towers")
			"rune_merchant":
				t.check(m.pool.all(func(r): return r not in bz._castle_runes), "rune merchant: runes the castle does not sell", str(m.pool))
			"money_changer":
				t.check(int(m.rate) >= 10 and int(m.rate) <= 18 and kinds == ["exchange"], "money changer: rate in [10, 18]", str(m.rate))
			"packer":
				t.check(kinds.size() == 3 and kinds.all(func(k): return k == "pack"), "packer: 3 chests", str(kinds))
			"gambler":
				t.check(kinds.size() == 2 and m.products.all(func(p): return str(p.item.kind) == "gamble"), "gambler: 2 gamble chests")
			"priest":
				t.check(int(m.heal) >= 3 and int(m.heal) <= 8 and kinds == ["heal"], "priest: heal in [3, 8]", str(m.heal))
			"blacksmith":
				t.check(kinds == ["dismantle"], "blacksmith: dismantle service")
	t.check(not spec.has("keeper"), "the keeper is gone")


func _first_visitor(bz, type: String) -> Dictionary:
	for i in 40:
		bz._arrive(type)
		var m: Dictionary = bz._visitors[-1]
		if str(m.type) == type:
			return m
	return {}


func _test_v4_residents(g, t) -> void:
	_enable_v3(g, 4404)
	var bz = _bz(g)
	bz.on_map_start(2)
	bz._visitors.clear()
	g.stones = 500
	var a := _first_visitor(bz, "packer")
	var b := _first_visitor(bz, "priest")
	# User 13 Dec 2026: no castle place before the faith tree (or a letter / artifact) opens one
	t.check(bz.capacity() == 0, "no resident place at base", str(bz.capacity()))
	t.check(not bool(g.merchants.v3_add_to_castle(str(a.id)).get("ok", false)) and not bz.has_resident("packer"), "without a place nobody moves in")
	bz._ledger().append({"type": "resident_capacity", "params": {"delta": 1}})
	t.check(bz.capacity() == 1, "an opened place holds one resident", str(bz.capacity()))
	t.check(bool(g.merchants.v3_add_to_castle(str(a.id)).get("ok", false)) and bz.has_resident("packer"), "a visitor moves into the castle")
	var full: Dictionary = g.merchants.v3_add_to_castle(str(b.id))
	t.check(bool(full.get("need_replace", false)) and not bz.has_resident("priest"), "a full castle asks which resident leaves")
	t.check(bool(g.merchants.v3_add_to_castle(str(b.id), str(a.id)).get("ok", false)) and bz.has_resident("priest") and not bz.has_resident("packer"), "replace swaps the resident")
	var p0: Dictionary = bz._residents[0].products[0]
	p0.sold = true
	bz.on_map_start(3)
	t.check(not bool(bz._residents[0].products[0].sold), "a resident restocks every map")
	t.check(bz._visitors.all(func(m): return str(m.type) != "priest"), "a resident profession does not visit again")


func _test_v4_prices(g, t) -> void:
	_enable_v3(g, 4405)
	var bz = _bz(g)
	t.check(is_equal_approx(BazaarV3.income_scale(1), 1.0) and is_equal_approx(BazaarV3.income_scale(3), 1.0 + 2.0 * float(BazaarV3.config().price_scale_per_map)), "income scale per map")
	var rid: String = str(g.merchants.v3_castle_runes()[0])
	g.mana = 2000.0
	var p1: int = g.castle_rune_price(rid)
	t.check(g.buy_rune(rid), "castle rune bought")
	var p2: int = g.castle_rune_price(rid)
	g.merchants.v3_on_wave_cleared()
	g.economy.on_wave_cleared()
	t.check(g.castle_rune_price(rid) == p2 and p2 >= p1, "no price decay inside a map", "%d %d %d" % [p1, p2, g.castle_rune_price(rid)])
	g.campaign.run["map_index"] = 3
	bz.on_map_start(3)
	t.check(g.castle_rune_price(rid) > p1, "map start resets the counter, income scale raises the base", "%d -> %d" % [p1, g.castle_rune_price(rid)])
	g.campaign.run["map_index"] = 1
	bz._map_index = 1
	var v := _first_visitor(bz, "tower_merchant")
	if not v.products.is_empty():
		var vp: int = bz._product_price(v, v.products[0])
		bz._visitors.erase(v)
		bz._residents.append(v)
		t.check(bz._product_price(v, v.products[0]) < vp, "a visitor sells at a premium, a resident does not")


func _test_v4_services(g, t) -> void:
	_enable_v3(g, 4406)
	var bz = _bz(g)
	bz.on_map_start(2)
	g.mana = 500.0
	var mc := _first_visitor(bz, "money_changer")
	bz._visitors.erase(mc)
	bz._residents.append(mc)
	var ex: Dictionary = mc.products[0]
	var stones0 := int(g.stones)
	var mana0 := float(g.mana)
	t.check(g.merchants.v3_buy_once(str(mc.id), str(ex.id)) and int(g.stones) == stones0 + 1 and is_equal_approx(mana0 - float(g.mana), float(mc.rate)), "exchange: rate mana -> 1 stone")
	t.check(bz._product_price(mc, ex) == int(mc.rate) + 1, "each exchange in a wave costs +1 mana")
	for i in 3: g.merchants.v3_buy_once(str(mc.id), str(ex.id))
	t.check(not g.merchants.v3_buy_once(str(mc.id), str(ex.id)), "at most 4 exchanges per wave")
	bz.on_wave_cleared()
	t.check(bz._product_price(mc, ex) == int(mc.rate), "a cleared wave resets the exchange")
	var pr := _first_visitor(bz, "priest")
	g.castle_max = 30
	g.castle_hp = 10
	var heal: Dictionary = pr.products[0]
	t.check(g.merchants.v3_buy_once(str(pr.id), str(heal.id)) and int(g.castle_hp) == 10 + int(pr.heal), "priest heals the castle by its amount")
	t.check(not g.merchants.v3_buy_once(str(pr.id), str(heal.id)), "the heal is once per map")
	var bs := _first_visitor(bz, "blacksmith")
	g.selected_tower = null
	t.check(not g.merchants.v3_buy_once(str(bs.id), str(bs.products[0].id)), "dismantle needs a selected tower")


func _test_v4_gamble(g, t) -> void:
	_enable_v3(g, 4407)
	var bz = _bz(g)
	var kinds := {}
	var grades := {}
	for i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9000 + i
		for o: Dictionary in bz._roll_gamble_options(4, rng):
			var k := "body" if o.has("tower") else ("rune" if o.has("rune") else "artifact")
			kinds[k] = true
			if o.has("grade"):
				grades[int(o.grade)] = true
	t.check(kinds.has("body") and kinds.has("rune"), "gamble chests mix kinds", str(kinds.keys()))
	t.check(grades.size() == 5, "gamble chests roll every grade G1-G5", str(grades.keys()))
	t.check(bz.pack_open({"kind": "gamble", "size": "small"}), "the gamble chest is always open")


func _test_v4_events(g, t) -> void:
	_enable_v3(g, 4408)
	var bz = _bz(g)
	if g.events == null:
		g.events = preload("res://scripts/events.gd").new(g)
	t.check(not g.events.conditions_met({"resident": "priest"}), "profession events need a resident")
	bz.on_map_start(2)
	var pr := _first_visitor(bz, "priest")
	bz._visitors.erase(pr)
	bz._residents.append(pr)
	t.check(g.events.conditions_met({"resident": "priest"}), "a resident priest opens the priest events")
	g.castle_max = 30
	g.castle_hp = 10
	t.check(g.events.apply_effect({"type": "priest_heal", "amount": 4}, "test") and int(g.castle_hp) == 14, "priest_heal effect")
	var n: int = bz._visitors.size()
	t.check(g.events.apply_effect({"type": "merchant_visit", "merchant": "gambler"}, "test"), "merchant_visit effect")
	bz.on_map_start(3)
	t.check(bz._visitors.any(func(m): return str(m.type) == "gambler") or n < 0, "the invited merchant arrives next map")


func _test_v4_saves(g, t) -> void:
	_enable_v3(g, 4409)
	var bz = _bz(g)
	bz.on_map_start(2)
	g.stones = 500
	var v := _first_visitor(bz, "rune_merchant")
	bz._ledger().append({"type": "resident_capacity", "params": {"delta": 1}})
	g.merchants.v3_add_to_castle(str(v.id))
	var blob: Dictionary = JSON.parse_string(JSON.stringify(g.merchants.v3_to_blob()))
	_enable_v3(g, 4409)
	g.merchants.v3_from_blob(blob)
	var again: Dictionary = JSON.parse_string(JSON.stringify(g.merchants.v3_to_blob()))
	t.check(JSON.stringify(again) == JSON.stringify(blob), "blob round-trip is exact after JSON")
	t.check(_bz(g).has_resident("rune_merchant"), "residents survive a save")
	# an old v3 save: catalogue body lines -> castle towers, keeper -> packer, the exchange line dropped
	_enable_v3(g, 4410)
	var bodies: Array = _bz(g)._open_bodies().slice(0, 3)
	var old := {"lines": [], "merchants": [{"id": "old_k", "type": "keeper", "products": []}], "map_index": 2}
	for b in bodies:
		old.lines.append({"type": "body", "item": {"tower": b, "grade": 1}, "stock": 2})
	old.lines.append({"type": "exchange", "item": {"kind": "exchange"}})
	g.merchants.v3_from_blob(old)
	t.check(g.merchants.v3_castle_towers() == bodies, "old lines become castle towers", str(g.merchants.v3_castle_towers()))
	t.check(_bz(g)._visitors.size() == 1 and str(_bz(g)._visitors[0].type) == "packer", "an old keeper becomes a packer")
