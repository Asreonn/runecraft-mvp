extends RefCounted
const Artifacts = preload("res://scripts/artifacts.gd")
const Packs = preload("res://scripts/packs.gd")
const Towers = preload("res://scripts/towers.gd")

func clear_camp(g, wave: int) -> void:
	g.wave = wave
	g.camps.prepare(wave, [], true)
	g.camps.camps[g.camps.owner(wave)].troops.clear()
	g.camps.champion_killed()
	g.camps.finish_wave()

func pack_offer(g, merchant: String, suffix: String = "0") -> Dictionary:
	var pack: Dictionary = {"kind": "tower_any", "size": "small", "quality": "common"}
	var o: Dictionary = {"id": merchant + suffix, "type": "pack", "pack": pack, "price": 20, "currency": "stones", "sold": false}
	if merchant == "castle":
		g.merchants.castle.offers = [o]
	else:
		g.merchants.traveling[merchant] = {"id": merchant, "cell": [g.map.castle.x, g.map.castle.y], "discovered_wave": 0, "expires_wave": 100, "archetype": "pack_trader", "joined": true, "joined_wave": 0, "restock_wave": 100, "stock_cycle": 0, "offers": [o]}
	return o

func run(g, t) -> void:
	t.context = "artifacts/data-api"
	var a = g.artifacts
	t.check(Artifacts.data().artifacts.keys().filter(func(k): return not bool(Artifacts.data().artifacts[k].get("v3_only", false))).size() == 68 and int(Artifacts.data().slots) == 8, "68 catalogue entries (27 + 36 tree-v2 X* + 5 Gameplay V2) and eight runtime slots")
	for id in Artifacts.data().artifacts:
		var row: Dictionary = Artifacts.data().artifacts[id]
		t.check(row.name_key == "artifact_%s_name" % id and row.desc_key == "artifact_%s_desc" % id, id + " uses locale keys only")
	t.check(a.ids().is_empty() and not a.has("C02") and a.param("C02", "merchant_discount", 9) == 9, "new run is empty; absent param returns caller default")
	var events: Dictionary = {"changed": 0, "offers": []}
	a.changed.connect(func(): events.changed += 1)
	a.offer_requested.connect(func(ids, source): events.offers.append([ids, source]))
	t.check(not a.add("unknown") and not a.replace(0, "C01") and not a.remove("C01"), "invalid operations fail without changes")
	t.check(events.changed == 0, "failed operations emit no changed signal")
	for id in ["C01", "C02", "C03", "C04", "R01", "R02", "R03", "R04"]:
		t.check(a.add(id), "add " + id)
	t.check(not a.add("C01") and not a.add("R05"), "duplicates and ninth item rejected")
	var copy: Array = a.ids(); copy.clear()
	t.check(a.ids().size() == 8, "ids is a defensive copy")
	a.offer(["R05", "R06"], "test")
	t.check(events.offers == [[["R05", "R06"], "test"]] and a.ids().size() == 8, "offer is signal only")
	t.check(not a.resolve_offer(["R05"]) and not a.resolve_offer([]), "headless default declines full or empty offer")
	t.check(not a.replace(-1, "R05") and not a.replace(8, "R05") and not a.replace(0, "C02"), "replacement validates slot and duplicate")
	t.check(a.replace(0, "R05") and a.ids()[0] == "R05" and not a.has("C01"), "explicit replacement retains slot order")
	t.check(a.remove("R05") and a.resolve_offer(["R06", "R07"]) and a.has("R06") and not a.has("R07"), "remove and first-option default resolver")
	t.check(events.changed == 11 and g.campaign.run.carry.artifacts == a.ids(), "one changed per successful mutation and synchronized carry")

	t.context = "artifacts/roll"
	a.restore()
	var saved_roll: Dictionary = a.serialize()
	var first: Array = a.roll("boss", 12)
	a.restore(saved_roll)
	seed(999)
	t.check(a.roll("boss", 12) == first, "seeded roll independent from global RNG")
	t.check(first.size() == 12 and first.all(func(id): return Artifacts.data().artifacts[id].rarity != "legendary"), "unique weighted offers; no starting Legendary")
	var unique: Dictionary = {}; for id in first: unique[id] = true
	t.check(unique.size() == first.size(), "no repeated ID within an offer")
	a.add(str(first[0]))
	t.check(not str(first[0]) in a.roll("cave", 50), "owned artifacts excluded and oversized requests bounded by pool")
	var state: Dictionary = a.serialize()
	var next: Array = a.roll("altar", 3)
	a.restore(JSON.parse_string(JSON.stringify(state)))
	t.check(a.roll("altar", 3) == next and a.roll("boss", 0).is_empty(), "save restores next roll; zero count empty")
	var other = Artifacts.new(g)
	other.restore(state)
	t.check(other.roll("altar", 3) == next, "fresh controller reproduces roll after load")
	a.restore()

	t.context = "artifacts/supply"
	a.add("C01")
	var inv_size: int = g.inventory.size()
	var supplies: Array = []
	a.supply_requested.connect(func(options): supplies.append(options))
	t.check(a.request_supply() and supplies[0].size() == 3, "C01 emits three mutually exclusive supply options")
	var mana: float = g.mana
	t.check(not a.choose_supply(-1) and a.choose_supply(0), "C01 validates selection and pays mana")
	t.check(g.mana == mana + float(a.param("C01", "mana")) and not a.choose_supply(1) and not a.request_supply(), "C01 only one supply this map")
	a.remove("C01"); a.add("C01")
	t.check(a.supply_options().is_empty(), "C01 removal/reacquisition never refills supply")
	a.on_new_map()
	var stones: int = g.stones
	t.check(a.choose_supply(1) and g.stones == stones + int(a.param("C01", "stones")), "C01 stone supply on new map")
	a.on_new_map()
	t.fill(g, true)
	t.check(not a.choose_supply(2) and not bool(a.map_state.supply_used), "full inventory preserves C01 entitlement")
	g.inventory[0] = null
	var rune: Dictionary = a.supply_options()[2].item
	t.check(a.choose_supply(2) and g.inventory[0] == rune and g.inventory.size() == inv_size, "C01 rune supply conserves inventory capacity")
	t.fill(g, false)
	a.restore()

	t.context = "artifacts/prices-refunds"
	var rune_price: int = g.rune_cost("fire")
	var tower_price: int = g.tower_cost()
	a.add("C02")
	t.check(g.rune_cost("fire") == maxi(1, roundi(rune_price * 0.95)) and g.tower_cost() == maxi(1, roundi(tower_price * 0.95)), "C02 direct rune and tower shops discount exactly once")
	t.check(a.merchant_price(1) == 1 and a.merchant_price(0) == 0, "C02 never turns paid price into free purchase")
	for merchant in ["castle", "artifact_merchant"]:
		var o: Dictionary = pack_offer(g, merchant)
		t.check(g.merchants.price_for(merchant, o.id) == 19, "C02 " + merchant + " pack quote discounted once")
		var before: int = g.stones
		t.check(g.merchants.buy_offer(merchant, o.id) and g.stones == before - 19 and g.merchants.price_for(merchant, o.id) == 19, "C02 actual stone debit and sold receipt stable")
		t.check(g.merchants.confirm_pack([0]), "resolve paid pack")
	var tower = t.build(g)
	tower.set_meta("paid", 100)
	g.economy.tower_buys = 100
	var baseline_refund: int = g.economy.tower_refund(tower)
	a.add("R05")
	var expected: int = floori(mini(100, g.tower_cost()) * 0.7)
	t.check(g.economy.tower_refund(tower) == expected and expected >= baseline_refund, "R05 boosts real refund on min(paid,rebuild)")
	var wallet: int = g.stones
	t.check(g.sell_tower(tower) and g.stones == wallet + expected and expected <= 100, "R05 actual sale pays bounded stones")
	a.restore()

	t.context = "artifacts/first-tower"
	# Earlier placements count even if C03 was not owned.
	a.map_state.first_placed = true
	a.add("C03")
	tower = t.build(g)
	t.check(a.attack_speed_mult(tower) == 1.0, "C03 does not move first-placement right to a later tower")
	g.sell_tower(tower)
	a.on_new_map()
	tower = t.build(g)
	var speed: float = tower.attack_speed()
	a.remove("C03")
	t.check(is_equal_approx(speed, tower.attack_speed() * 1.1), "C03 first placed tower attacks ten percent faster")
	a.add("C03")
	g.sell_tower(tower)
	tower = t.build(g)
	t.check(a.attack_speed_mult(tower) == 1.0, "C03 sale does not transfer bonus")
	g.sell_tower(tower)
	a.restore()

	t.context = "artifacts/bosses"
	for id in ["C04", "R01", "R06", "E04"]: a.add(id)
	var before_stones: int = g.stones
	g.castle_hp = g.castle_max - 3
	g.camps.prepare(5, [], true)
	t.check(not g.camps.finish_wave() and a.bosses.is_empty(), "failed boss gate grants no artifact effects")
	clear_camp(g, 5)
	t.check(g.stones == before_stones + int(a.param("C04", "boss_stones")) and g.castle_hp == g.castle_max - 1, "C04 stone bonus and R06 bounded healing on real camp completion")
	t.check(a.graft_bosses == 1 and a.reward_progress == 1 and a.reward_offers.is_empty(), "R01 and E04 count first boss exactly once")
	var snapshot: Dictionary = a.serialize()
	g.camps.finish_wave()
	t.check(a.serialize() == snapshot, "repeated camp completion cannot double rewards")
	for wave in [10, 15, 20]: clear_camp(g, wave)
	t.check(a.graft_bosses == 4 and a.graft_price(100) == 92 and g.castle_hp == g.castle_max, "R01 four bosses gives eight percent and R06 cannot overheal")
	t.check(a.reward_offers.size() == 2 and a.reward_progress == 0, "E04 one extra selection for every two bosses")
	g.craft = {"base": t.node("fire", 3), "pending": {"fire_hit": [t.node("ice")]}, "output": null}
	var fee: int = g.craft_fee()
	a.remove("R01")
	var raw_fee: int = g.craft_fee()
	a.add("R01")
	t.check(fee == maxi(1, roundi(raw_fee * 0.92)), "R01 affects actual crafting quote once")
	g.craft = {"base": null, "pending": {}, "output": null}
	t.check(g.craft_fee() == 0, "empty craft remains free of charges")
	a.graft_bosses = 1000
	t.check(a.graft_price(1) == 1 and a.graft_price(100) == 5, "R01 long run floor and provisional cap")
	a.graft_bosses = 4
	t.check(a.request_extra_reward() and events.offers.back()[1] == "artifact:E04", "E04 dispatches saved extra reward through shared offer signal")
	var chosen: String = str(a.reward_offers[0][0])
	t.check(not a.claim_extra_reward("bad") and a.claim_extra_reward(chosen) and a.has(chosen) and a.reward_offers.size() == 1, "E04 consumes entitlement only after valid selection")
	t.check(a.claim_extra_reward("", -1, true) and a.reward_offers.is_empty() and not a.request_extra_reward(), "E04 decline explicit and entitlement consumed once")

	t.context = "artifacts/pack-options"
	a.restore()
	a.add("R08")
	for merchant in ["castle", "artifact_merchant"]:
		var o: Dictionary = pack_offer(g, merchant)
		t.check(g.merchants.buy_offer(merchant, o.id), "R08 buy " + merchant)
		t.check(g.merchants.pending.options.size() == int(Packs.data().sizes.small.shown) + 1 and int(g.merchants.pending.kept) == int(Packs.data().sizes.small.kept), "R08 one extra alternative; kept count unchanged for " + merchant)
		t.check(g.merchants.check_blob(g.merchants.serialize(), g.armory) == "", "R08 paid escrow validates", g.merchants.check_blob(g.merchants.serialize(), g.armory))
		g.merchants.confirm_pack([0])
		o = pack_offer(g, merchant, "1")
		t.check(g.merchants.buy_offer(merchant, o.id) and g.merchants.pending.options.size() == int(Packs.data().sizes.small.shown), "R08 reopen/refresh same merchant gives no second bonus")
		g.merchants.confirm_pack([0])
	a.remove("R08"); a.add("R08")
	t.check(a.pack_extra_options("castle") == 0 and a.pack_extra_options("different") == 1, "R08 remove/readd does not refill; distinct merchant has separate right")
	# Recreate a valid native merchant set before testing full save and map carry.
	g.merchants.traveling.clear(); g.merchants.refresh_castle()
	a.restore()
	for id in ["C01", "C03", "C04", "R01", "R06", "R08", "E04"]: a.add(id)
	a.on_new_map()
	tower = t.build(g)
	clear_camp(g, 5)
	a.choose_supply(0)
	a.pack_bought("castle")

	t.context = "artifacts/save-map"
	var saved: Dictionary = g.serialize()
	var artifact_state: Dictionary = a.serialize()
	t.check(int(saved.version) == g.SAVE_VERSION and g.saves.check(saved) == "", "current (v%d) snapshot validates" % g.SAVE_VERSION)
	var path: String = "res://tests/artifacts/fixtures/artifacts-v10.json"
	t.check(g.save_game(path) and g.load_game(path), "actual artifact save file round-trip")
	t.check(a.serialize() == artifact_state and a.attack_speed_mult(g.towers[0]) == 1.1, "save keeps ownership counters supply first tower and merchant use")
	var old: Dictionary = saved.duplicate(true)
	old.version = 9; old.erase("artifacts"); old.run.carry.artifacts = []
	g._clear_run()
	t.check(g.restore(old) and a.ids().is_empty() and a.graft_bosses == 0 and a.reward_progress == 0, "old v9 save migrates to empty artifact state")
	g._clear_run()
	t.check(g.restore(saved) and a.serialize() == artifact_state, "v10 JSON-compatible restore after migration")
	var before: Dictionary = g.serialize()
	for kind in ["unknown", "duplicate", "overflow", "counter", "carry", "map", "offer"]:
		var bad: Dictionary = before.duplicate(true)
		match kind:
			"unknown": bad.artifacts.ids = ["bad"]
			"duplicate": bad.artifacts.ids = ["C01", "C01"]
			"overflow": bad.artifacts.ids = ["C01", "C02", "C03", "C04", "R01", "R02", "R03", "R04", "R05"]
			"counter": bad.artifacts.graft_bosses = -1
			"carry": bad.run.carry.artifacts = []
			"map": bad.artifacts.map.supply_used = "bad"
			"offer": bad.artifacts.reward_offers = [["bad"]]
		t.check(not g.restore(bad) and g.serialize() == before, "invalid " + kind + " rejected atomically")
	var old_index: int = g.campaign.run.map_index
	await g._next_map()
	t.check(g.campaign.run.map_index == old_index + 1 and a.ids() == artifact_state.ids and g.campaign.run.carry.artifacts == a.ids(), "real map transition carries eight-slot ownership list")
	t.check(a.graft_bosses == 1 and a.reward_progress == 1 and not bool(a.map_state.supply_used) and a.pack_extra_options("castle") == 1, "run counters survive; supply and merchant rights renew per map")
	clear_camp(g, 5)
	t.check(a.graft_bosses == 2 and a.reward_offers.size() == 1, "same local boss in next map has new receipt and completes E04 pair")
	t.check(g.saves.check(g.serialize()) == "", "new map artifact save validates")
	g.hud.refresh()
	var slots: Array = g.hud.get_meta("artifact_slots")
	t.check(slots.size() == Artifacts.slot_count() and slots[0].get_node("ArtifactName").text == Artifacts.text("C01", "name") and not slots[0].locked, "HUD shows the data's 8 artifact cells (user 30 Nov: 8, not 16) and owned names")
	t.check(slots[0].tooltip_fn.call().contains(Artifacts.text("C01", "name")), "HUD owned artifact tooltip uses locale or ID fallback")
	t.finish()
