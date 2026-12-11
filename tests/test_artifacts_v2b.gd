extends RefCounted
## ARTIFACTS-V2B acceptance suite covering:
## 1. L06 merchant-specific Royal Offers (all archetypes incl. Relic Dealer) + persistence + save validation
## 2. N18 Roadside Fortune Trade Favours (replaces damage rule, UI prices & badge, save/load, EN/TR texts)
## 3. N25 Elemental Covenant qualifying-family grade rule (>= max(2, root_grade - 1))
## 4. N10 Mint Licence invariants (unequip/discard/save-load/panel-reopen/wave-reset/discount-immunity)
## 5. N15 Ancient Foundation full UI + transaction test (drag-drop & click, full armory, G5 cap, refusal, save/load)
## 6. Abandoned Forge Melt option (unused armory body only, 50% undiscounted body_price, single-use Recover OR Melt)

const Pools := preload("res://scripts/merchant_pools.gd")
const Packs := preload("res://scripts/packs.gd")
const Art := preload("res://scripts/artifacts.gd")
const T := preload("res://ui/i18n.gd")


func _royal(g, mid: String) -> Dictionary:
	for o in g.merchants.offers_for(mid):
		if bool(o.get("royal", false)):
			return o
	return {}


func _drop_body(g, target: int, donor: int) -> void:
	var slot = g.hud.armory_slots[target]
	var drag := {"src": "armory", "idx": donor, "node": g.armory[donor], "from": g.hud.armory_slots[donor]}
	slot._drop_data(Vector2.ZERO, drag)


func _click_body(g, idx: int) -> void:
	g.hud.armory_slots[idx].on_click.call(false)


func _find_poi(g, kind: String) -> Dictionary:
	for p in g.map.get("pois", []):
		if str(p.kind) == kind:
			return p
	return {}


func run(_game, t) -> void:
	t.context = "artifacts_v2b"
	await _test_l06(t)
	await _test_n18(t)
	await _test_n25(t)
	await _test_n10(t)
	await _test_n15(t)
	await _test_forge_melt(t)
	await _test_curated_builds(t)
	t.finish()


# ------------------------------------------------------------------ 1. L06 Merchant Kingdom
func _test_l06(t) -> void:
	var g = await t.fresh_director()
	g.paused = false
	g.mana = 50000.0
	g.stones = 50000
	var c: Vector2i = g.map.castle
	# Prepare one traveling merchant of every archetype on explored castle cell
	var archetypes: Array[String] = ["tower_smith", "runesmith", "charm_seller", "pack_trader", "artifact_keeper"]
	for arch in archetypes:
		var mid: String = "m_v2b_" + arch
		var stock: Array = g.merchants.visit_stock(mid, arch)
		g.merchants.traveling[mid] = {
			"id": mid,
			"cell": [c.x, c.y],
			"discovered_wave": 0,
			"expires_wave": 5,
			"archetype": arch,
			"joined": false,
			"stock_cycle": 0,
			"offers": stock,
		}
	# Snapshot normal stock before L06
	var before_stocks := {"castle": g.merchants.castle.offers.duplicate(true)}
	for arch in archetypes:
		var mid: String = "m_v2b_" + arch
		before_stocks[mid] = g.merchants.traveling[mid].offers.duplicate(true)

	t.check(g.artifacts.add("L06"), "L06: equip Merchant Kingdom")

	# Castle: Royal Rune G2 on map 1, G3 on map 2, <= shop_grade_cap, mana price = rune_grade_cost
	var r_castle := _royal(g, "castle")
	t.check(not r_castle.is_empty() and str(r_castle.id) == "castle_royal_0", "L06 castle: id is castle_royal_<wave>")
	t.check(str(r_castle.type) == "rune" and str(r_castle.currency) == "mana" and int(r_castle.item.grade) == 2,
		"L06 castle: map 1 Royal Rune is G2 in mana")
	t.check(g.merchants.price_for("castle", str(r_castle.id)) == g.economy.rune_grade_cost(str(r_castle.item.rune), 2),
		"L06 castle: price equals rune_grade_cost")
	# Map 2 -> G3
	g.campaign.run.map_index = 2
	g.merchants.castle.wave = 1
	var r_castle_m2 := _royal(g, "castle")
	t.check(str(r_castle_m2.id) == "castle_royal_1" and int(r_castle_m2.item.grade) == 3,
		"L06 castle: map 2 Royal Rune is G3")
	g.campaign.run.map_index = 1
	g.merchants.castle.wave = 0
	g.merchants.castle.erase("royal_offer")

	# Tower Smith: Royal Body +1 grade above normal roll, undiscounted body_price
	var r_ts := _royal(g, "m_v2b_tower_smith")
	t.check(not r_ts.is_empty() and str(r_ts.id) == "m_v2b_tower_smith_royal_0", "L06 tower_smith: id is <merchant>_royal_<cycle>")
	t.check(str(r_ts.type) == "body" and str(r_ts.currency) == "stones", "L06 tower_smith: Royal Body in stones")
	var ts_expected: int = g.body_price(str(r_ts.item.tower), int(r_ts.item.grade), false)
	t.check(g.merchants.price_for("m_v2b_tower_smith", str(r_ts.id)) == ts_expected,
		"L06 tower_smith: price is undiscounted body_price", "%d vs %d" % [g.merchants.price_for("m_v2b_tower_smith", str(r_ts.id)), ts_expected])

	# Runesmith: Royal Recipe (curated crafted rune with grafts), mana price = sum rune_grade_cost + graft fees
	var r_rs := _royal(g, "m_v2b_runesmith")
	t.check(not r_rs.is_empty() and str(r_rs.type) == "rune" and str(r_rs.currency) == "mana", "L06 runesmith: Royal Recipe in mana")
	t.check(not (r_rs.item.get("grafts", {}) as Dictionary).is_empty(), "L06 runesmith: Royal Recipe is a pre-crafted grafted rune")
	t.check(g.merchants.price_for("m_v2b_runesmith", str(r_rs.id)) == g.merchants._royal_recipe_cost(r_rs.item),
		"L06 runesmith: price equals sum rune_grade_cost + graft fees")

	# Charm Seller: Royal Rune +1 grade over stock's best rune
	var r_cs := _royal(g, "m_v2b_charm_seller")
	var cs_best := 0
	for o in before_stocks["m_v2b_charm_seller"]:
		if str(o.type) == "rune":
			cs_best = maxi(cs_best, int(o.item.grade))
	t.check(not r_cs.is_empty() and str(r_cs.type) == "rune" and int(r_cs.item.grade) == mini(g.shop_grade_cap(), cs_best + 1),
		"L06 charm_seller: Royal Offer is +1 grade above stock best (capped)")

	# Pack Trader: Royal Pack +1 quality over best stock pack, Packs.price
	var r_pt := _royal(g, "m_v2b_pack_trader")
	var pt_best := -1
	for o in before_stocks["m_v2b_pack_trader"]:
		if str(o.type) == "pack":
			pt_best = maxi(pt_best, Pools.QUALITIES.find(str(o.pack.quality)))
	var pt_want_q: String = Pools.QUALITIES[mini(Pools.QUALITIES.size() - 1, pt_best + 1)]
	t.check(not r_pt.is_empty() and str(r_pt.type) == "pack" and str(r_pt.pack.quality) == pt_want_q,
		"L06 pack_trader: Royal Pack is +1 quality above stock best (capped)")
	t.check(g.merchants.price_for("m_v2b_pack_trader", str(r_pt.id)) == Packs.price(r_pt.pack, g.economy.tower_cost(0, false)),
		"L06 pack_trader: price equals Packs.price")

	# Artifact Keeper (Relic Dealer): Royal Relic included, no roll_serial mutation, rarity >= epic, no stock duplicate
	var serial_before: int = g.artifacts.roll_serial
	var r_ak := _royal(g, "m_v2b_artifact_keeper")
	t.check(g.artifacts.roll_serial == serial_before, "L06 artifact_keeper: rolling Royal Relic never mutates roll_serial")
	t.check(not r_ak.is_empty() and str(r_ak.type) == "artifact" and str(r_ak.currency) == "stones",
		"L06 artifact_keeper: Relic Dealer gets additive Royal Relic")
	var ak_rar: String = str(Art.data().artifacts[str(r_ak.artifact)].rarity)
	t.check(ak_rar in ["epic", "legendary"], "L06 artifact_keeper: Royal Relic rarity floor >= epic", ak_rar)
	t.check(not before_stocks["m_v2b_artifact_keeper"].any(func(o): return str(o.artifact) == str(r_ak.artifact)),
		"L06 artifact_keeper: Royal Relic never duplicates existing stock")
	t.check(g.merchants.price_for("m_v2b_artifact_keeper", str(r_ak.id)) == int(Pools.definition("artifact_keeper").prices[ak_rar]),
		"L06 artifact_keeper: price equals dealer's normal price for rarity")

	# Never replaces or reorders discovered stock
	for mid in before_stocks:
		var live: Array = g.merchants.castle.offers if mid == "castle" else g.merchants.traveling[mid].offers
		t.check(live == before_stocks[mid], "L06 %s: discovered stock untouched" % mid)

	# No reroll on unequip/re-equip or panel reopen
	var snap_rs := r_rs.duplicate(true)
	var snap_ak := r_ak.duplicate(true)
	t.check(g.artifacts.remove("L06") and _royal(g, "m_v2b_runesmith").is_empty() and _royal(g, "m_v2b_artifact_keeper").is_empty(),
		"L06: unequip hides Royal Offers")
	t.check(g.artifacts.add("L06"), "L06: re-equip")
	t.check(_royal(g, "m_v2b_runesmith") == snap_rs and _royal(g, "m_v2b_artifact_keeper") == snap_ak,
		"L06: re-equip does not reroll Royal Offers")
	g.hud.open_merchant("m_v2b_runesmith")
	g.hud.open_merchant("castle")
	g.hud.open_merchant("m_v2b_runesmith")
	t.check(_royal(g, "m_v2b_runesmith") == snap_rs, "L06: reopening merchant panel never rerolls Royal Offer")

	# Buy Royal Recipe & verify rune_buys advances for all nodes and sold state persists
	var rs_id := str(r_rs.id)
	var host_k_before: float = float(g.economy.rune_buys.get(str(r_rs.item.rune), 0.0))
	t.check(g.merchants.buy_offer("m_v2b_runesmith", rs_id), "L06 runesmith: buy Royal Recipe succeeds")
	t.check(float(g.economy.rune_buys.get(str(r_rs.item.rune), 0.0)) > host_k_before, "L06 runesmith: buying Royal Recipe advances rune_buys")
	t.check(bool(_royal(g, "m_v2b_runesmith").sold), "L06 runesmith: Royal Recipe marked sold")

	# Save validation for all Royal Offer types (unsold & sold) + negative checks
	var saved_all: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.saves.check(saved_all) == "", "L06: save with all 6 Royal Offer types validates", g.saves.check(saved_all))
	var bad_recipe: Dictionary = saved_all.duplicate(true)
	bad_recipe.merchants.traveling["m_v2b_runesmith"].royal_offer.item.grafts = {"not_an_ability": [{"rune": "fire", "grade": 1, "grafts": {}}]}
	t.check(g.saves.check(bad_recipe) != "", "L06 validator: rejects Royal Recipe with invalid graft slot")
	var bad_pack: Dictionary = saved_all.duplicate(true)
	bad_pack.merchants.traveling["m_v2b_pack_trader"].royal_offer.pack.quality = "mythic"
	t.check(g.saves.check(bad_pack) != "", "L06 validator: rejects Royal Pack with invalid quality")
	var bad_relic: Dictionary = saved_all.duplicate(true)
	bad_relic.merchants.traveling["m_v2b_artifact_keeper"].royal_offer.artifact = str(before_stocks["m_v2b_artifact_keeper"][0].artifact)
	t.check(g.saves.check(bad_relic) != "", "L06 validator: rejects Royal Relic duplicating stock")
	var bad_relic_arch: Dictionary = saved_all.duplicate(true)
	bad_relic_arch.merchants.traveling["m_v2b_tower_smith"].royal_offer = bad_relic_arch.merchants.traveling["m_v2b_artifact_keeper"].royal_offer.duplicate(true)
	t.check(g.saves.check(bad_relic_arch) != "", "L06 validator: rejects Royal Relic on non-keeper merchant")

	# Buy Royal Relic on artifact_keeper -> departs keeper and saves/reloads cleanly
	var ak_id := str(r_ak.id)
	var ak_aid := str(r_ak.artifact)
	t.check(g.merchants.buy_offer("m_v2b_artifact_keeper", ak_id), "L06 artifact_keeper: buy Royal Relic succeeds")
	t.check(g.artifacts.has(ak_aid) and bool(g.merchants.traveling["m_v2b_artifact_keeper"].get("departed", false)),
		"L06 artifact_keeper: Royal Relic granted and keeper departed")
	var path: String = t.fixture_dir + "/v2b-l06-roundtrip.json"
	t.check(g.saves.save(path, true), "L06: save to disk after Royal Recipe & Royal Relic purchases")
	t.check(g.load_game(path), "L06: reload from disk")
	t.check(bool(_royal(g, "m_v2b_runesmith").sold) and g.artifacts.has(ak_aid), "L06: sold Royal Recipe and bought Royal Relic survive reload")

	# Fallback refusal check: if nothing unlocked fits, no Royal Offer is shown
	var g2 = await t.fresh_director()
	g2.paused = false
	g2.unlocks.all_open = false
	g2.unlocks.artifacts = true
	g2.unlocks.artifact_slots = 6
	g2.unlocks.legendary_capacity = 2
	g2.unlocks.artifact_rarity = ["common", "rare"]  # epic & legendary locked -> keeper Royal Relic cannot form
	g2.unlocks.artifact_groups = ["basic", "combat", "fire", "chain", "poison", "graft", "tower"]
	g2.unlocks.max_rune_grade = 1                     # no curated build has max grade 1 -> runesmith cannot form
	g2.unlocks.rune_families = ["fire"]
	t.check(g2.artifacts.add("L06"), "L06 no-fallback: equip L06")
	g2.merchants.traveling["m_empty_rs"] = {"id": "m_empty_rs", "cell": [g2.map.castle.x, g2.map.castle.y],
		"discovered_wave": 0, "expires_wave": 5, "archetype": "runesmith", "joined": false, "stock_cycle": 0, "offers": []}
	g2.merchants.traveling["m_empty_ak"] = {"id": "m_empty_ak", "cell": [g2.map.castle.x, g2.map.castle.y],
		"discovered_wave": 0, "expires_wave": 5, "archetype": "artifact_keeper", "joined": false, "stock_cycle": 0, "offers": []}
	t.check(_royal(g2, "m_empty_rs").is_empty(), "L06 no-fallback: runesmith shows no Royal Offer when no curated build fits grade cap")
	t.check(_royal(g2, "m_empty_ak").is_empty(), "L06 no-fallback: artifact_keeper shows no Royal Offer when epic+legendary locked")
	# Unlock epic (but NOT legendary) -> artifact_keeper rolls epic only
	g2.unlocks.artifact_rarity = ["common", "rare", "epic"]
	var r_ak_epic := _royal(g2, "m_empty_ak")
	t.check(not r_ak_epic.is_empty() and str(Art.data().artifacts[str(r_ak_epic.artifact)].rarity) == "epic",
		"L06 artifact_keeper: rolls epic (never legendary) when legendary is locked")


# ------------------------------------------------------------------ 2. N18 Trade Favours
func _test_n18(t) -> void:
	var g = await t.fresh_director()
	g.paused = false
	g.mana = 5000.0
	g.stones = 5000
	t.check(not g.artifacts.has_method("roadside_damage_mult"), "N18: old roadside_damage_mult damage path removed")
	# EN & TR texts updated and in parity
	T.load_lang("en")
	var en_desc := Art.text("N18", "desc")
	t.check(en_desc.contains("30") and en_desc.contains("3") and not en_desc.to_lower().contains("damage"),
		"N18 EN desc describes 30% discount & max 3 Favours without damage", en_desc)
	T.load_lang("tr")
	var tr_desc := Art.text("N18", "desc")
	t.check(tr_desc.contains("30") and tr_desc.contains("3") and not tr_desc.to_lower().contains("hasar"),
		"N18 TR desc describes 30% discount & max 3 Favours without damage", tr_desc)
	T.load_lang("en")

	# Discoveries before N18 do not count
	g.artifacts.note_roadside_discovery("pre_n18_poi")
	t.check(g.artifacts.trade_favours() == 0, "N18: ignores discoveries made before N18 is held")
	t.check(g.artifacts.add("N18"), "N18: equip Roadside Fortune")
	t.check(g.artifacts.trade_favours() == 0, "N18: starts with 0 Favours")
	t.check(is_equal_approx(g.combat.effects.tower_damage_mult({"tower": 0}), 1.0), "N18: zero combat damage bonus")

	# Physical exploration grants 1 Favour per unique POI, capped at 3
	g.artifacts.note_roadside_discovery("poi_a")
	g.artifacts.note_roadside_discovery("poi_a") # duplicate ignored
	t.check(g.artifacts.trade_favours() == 1, "N18: unique discovery grants 1 Favour, duplicate ignored")
	g.artifacts.note_roadside_discovery("poi_b")
	g.artifacts.note_roadside_discovery("poi_c")
	g.artifacts.note_roadside_discovery("poi_d")
	t.check(g.artifacts.trade_favours() == 3, "N18: Trade Favours cap at 3")

	# UI slot count badge shows Favour count
	g.hud.refresh(false)
	var art_slots: Array = g.hud.get_meta("artifact_slots", [])
	var n18_slot = null
	for sl in art_slots:
		if str(sl.get_meta("artifact_id", "")) == "N18":
			n18_slot = sl; break
	t.check(n18_slot != null and int(n18_slot.stack_existing) == 3, "N18 UI: artifact slot displays Favour count badge = 3")

	# Castle rune purchase (mana): -30% rounded down, consumes 1 Favour
	var base_fire: int = g.rune_grade_cost("fire", 1)
	var disc_fire: int = floori(float(base_fire) * 0.7)
	t.check(g.castle_rune_price("fire", 1) == disc_fire, "N18: castle rune price discounted 30% floor")
	g.hud.open_merchant("castle")
	g.hud.refresh(false)
	t.check(g.hud.shop_prices["fire"].text == str(disc_fire), "N18 UI: castle rune card shows discounted price", g.hud.shop_prices["fire"].text)
	var mana0: float = g.mana
	t.check(g.buy_rune("fire", 1), "N18: buy castle rune with Trade Favour")
	t.check(is_equal_approx(g.mana, mana0 - float(disc_fire)) and g.artifacts.trade_favours() == 2,
		"N18: buying castle rune pays discounted mana and consumes 1 Favour")

	# Royal Offer on Relic Dealer (stones): -30% rounded down, consumes 1 Favour, save validates!
	t.check(g.artifacts.add("L06"), "N18+L06: equip L06")
	var ak_mid := "m_n18_keeper"
	g.merchants.traveling[ak_mid] = {"id": ak_mid, "cell": [g.map.castle.x, g.map.castle.y],
		"discovered_wave": 0, "expires_wave": 5, "archetype": "artifact_keeper", "joined": false, "stock_cycle": 0,
		"offers": g.merchants.visit_stock(ak_mid, "artifact_keeper")}
	var ak_royal := _royal(g, ak_mid)
	var ak_base: int = int(ak_royal.price)
	var ak_disc: int = maxi(1, floori(float(ak_base) * 0.7))
	t.check(g.merchants.price_for(ak_mid, str(ak_royal.id)) == ak_disc, "N18: Relic Dealer Royal Offer shows -30% price")
	var st0: int = g.stones
	t.check(g.merchants.buy_offer(ak_mid, str(ak_royal.id)), "N18: buy Relic Dealer Royal Offer with Favour")
	t.check(g.stones == st0 - ak_disc and g.artifacts.trade_favours() == 1, "N18: paid discounted stones and consumed 1 Favour")
	var n18_save: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.saves.check(n18_save) == "", "N18: save with discounted keeper Royal Relic & remaining Favour validates", g.saves.check(n18_save))

	# Mint exchange NEVER uses or consumes Favour
	t.check(g.artifacts.add("N10"), "N18+N10: equip Mint Licence")
	var m_before: float = g.mana
	t.check(g.merchants.price_for("castle", "castle_mint_exchange") == 14, "N18: Mint price unaffected by Trade Favour")
	t.check(g.merchants.buy_offer("castle", "castle_mint_exchange"), "N18: buy Mint exchange")
	t.check(is_equal_approx(g.mana, m_before - 14.0) and g.artifacts.trade_favours() == 1,
		"N18: Mint exchange pays full 14 mana and does NOT consume Favour")

	# Removing N18 clears Favours (and badge)
	t.check(g.artifacts.remove("N18") and g.artifacts.trade_favours() == 0, "N18: removing N18 clears Favours")
	var bad_fav: Dictionary = n18_save.duplicate(true)
	bad_fav.artifacts.map["trade_favours"] = 9
	t.check(g.saves.check(bad_fav) != "", "N18 validator: rejects trade_favours > max_favours")


# ------------------------------------------------------------------ 3. N25 Elemental Covenant
func _test_n25(t) -> void:
	var g = await t.fresh_director()
	g.paused = false
	t.check(g.artifacts.add("N25"), "N25: equip Elemental Covenant")
	var cell: Vector2i = g.wb.buildable.keys().filter(func(c):
		return g.cell_visible(c) and g.tower_at_cell(c) == null and g.merchants.at_cell(c) == "" and g.structures.at_cell(c) == "")[0]
	var tw = g.place_tower(cell, 0)
	tw.configure_body("hunter", 1)

	# G2 root: min = max(2, 1) = 2
	tw.set_rune(g.rl.parse("fire2{burn:[poison1:poison_tick]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.0), "N25: G1 graft on G2 root does NOT qualify")
	tw.set_rune(g.rl.parse("fire2{burn:[poison2:toxic_stack]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.08), "N25: G2 graft on G2 root qualifies (+8%)")

	# G3 root: min = max(2, 2) = 2
	tw.set_rune(g.rl.parse("fire3{burn:[ice1:ice_hit]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.0), "N25: G1 graft on G3 root does NOT qualify")
	tw.set_rune(g.rl.parse("fire3{burn:[ice2:chill{chill:[water2:wet]}]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.16), "N25: nested depth-2 qualifying family counts (+16%)")

	# G4 root: min = max(2, 3) = 3
	tw.set_rune(g.rl.parse("fire4{burn:[ice2:chill]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.0), "N25: G2 graft on G4 root does NOT qualify (needs >= 3)")
	tw.set_rune(g.rl.parse("fire4{burn:[ice3:freeze]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.08), "N25: G3 graft on G4 root qualifies (+8%)")
	tw.set_rune(g.rl.parse("fire4{burn:[ice1:ice_hit],fire_trail:[ice3:freeze]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.08), "N25: same family with G1 + G3 counts once (+8%)")

	# G5 root: min = max(2, 4) = 4
	tw.set_rune(g.rl.parse("fire5{burn:[ice3:freeze]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.0), "N25: G3 graft on G5 root does NOT qualify (needs >= 4)")
	tw.set_rune(g.rl.parse("fire5{burn:[ice4:ice_shards]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.08), "N25: G4 graft on G5 root qualifies (+8%)")

	# Cap at +40% (5+ qualifying extra families)
	tw.set_rune(g.rl.parse("fire3{burn:[ice2:chill,water2:wet,electric2:chain,poison2:toxic_stack,stone2:armor_shred,blood2:bleed]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.40), "N25: caps at +40% with 6 qualifying extra families")


# ------------------------------------------------------------------ 4. N10 Mint Licence invariants
func _test_n10(t) -> void:
	var g = await t.fresh_director()
	g.paused = false
	g.mana = 2000.0
	g.stones = 10
	t.check(g.artifacts.add("N10"), "N10: equip Mint Licence")
	t.check(g.artifacts.add("C02"), "N10: equip C02 discount artifact")
	t.check(g.artifacts.add("N18"), "N10: equip N18 Trade Favours")
	g.artifacts.note_roadside_discovery("n10_fav_poi")
	g.structure_run.curses.append("greed") # +20% merchant curse must not touch Mint

	t.check(g.merchants.buy_offer("castle", "castle_mint_exchange"), "N10: 1st exchange (14 mana)")
	t.check(g.artifacts.mint_remaining() == 3 and g.artifacts.mint_price() == 15, "N10: remaining 3, next price 15")
	t.check(g.artifacts.trade_favours() == 1, "N10: Mint did not consume N18 Favour")

	# Unequip / re-equip preserves quota
	t.check(g.artifacts.remove("N10") and g.artifacts.add("N10"), "N10: unequip/re-equip")
	t.check(g.artifacts.mint_remaining() == 3 and g.artifacts.mint_price() == 15, "N10: quota survives unequip/re-equip")

	# Discard / re-pick preserves quota
	t.check(g.artifacts.discard("N10") and g.artifacts.add("N10"), "N10: discard/re-pick")
	t.check(g.artifacts.mint_remaining() == 3 and g.artifacts.mint_price() == 15, "N10: quota survives discard/re-pick")

	# Merchant panel close/reopen preserves quota
	g.hud.open_merchant("castle")
	g.hud.select_tab("craft", false)
	g.hud.open_merchant("castle")
	t.check(g.artifacts.mint_remaining() == 3 and g.hud.merchant_panel.mint_button.visual.price_label.text == "15",
		"N10: quota and price survive panel close/reopen")

	# Save/load preserves quota
	var path: String = t.fixture_dir + "/v2b-n10-roundtrip.json"
	t.check(g.saves.save(path, true) and g.load_game(path), "N10: save/load round-trip")
	t.check(g.artifacts.mint_remaining() == 3 and g.artifacts.mint_price() == 15, "N10: quota survives save/load")

	# Exhaust remaining 3 uses -> exact 15 + 16 + 17 = 48 mana
	var m_before: float = g.mana
	for _i in 3:
		t.check(g.merchants.buy_offer("castle", "castle_mint_exchange"), "N10: remaining exchange succeeds")
	t.check(is_equal_approx(g.mana, m_before - 48.0), "N10: immune to C02, N18 and Greed curse (15+16+17=48)")
	t.check(g.artifacts.mint_remaining() == 0 and not g.merchants.buy_offer("castle", "castle_mint_exchange"),
		"N10: 5th exchange refused in same wave")

	# Resets ONLY on new wave
	g.wave += 1
	t.check(g.artifacts.mint_remaining() == 4 and g.artifacts.mint_price() == 14, "N10: quota resets cleanly on next wave")


# ------------------------------------------------------------------ 5. N15 Ancient Foundation full UI + transaction
func _test_n15(t) -> void:
	var g = await t.fresh_director()
	g.paused = false
	g.hud.select_tab("craft", false)
	g.armory.fill(null)

	# Without N15: click selects second body instead of combining
	g.armory[0] = {"tower": "hunter", "grade": 1, "paid": 7}
	g.armory[1] = {"tower": "ricochet", "grade": 1, "paid": 8}
	g.store.invalidate_armory()
	g.hud.refresh(false)
	_click_body(g, 0)
	_click_body(g, 1)
	t.check(g.armory[0] != null and g.armory[1] != null and int(g.armory[0].grade) == 1 and g.selected_body == 1,
		"N15 UI click: without N15 clicking different body switches selection without combining")

	# Equip N15 -> click primary (slot 0 hunter) then donor (slot 1 ricochet): primary survives at G2
	t.check(g.artifacts.add("N15"), "N15: equip Ancient Foundation")
	g.selected_body = -1
	_click_body(g, 0)
	_click_body(g, 1)
	t.check(g.armory[0] == {"tower": "hunter", "grade": 2, "paid": 15} and g.armory[1] == null and g.selected_body == -1,
		"N15 UI click: player-selected primary survives at +1 grade and donor is consumed")

	# Full armory (all 8 unlocked tower slots occupied) -> drag-drop AND click both succeed
	g.armory.fill(null)
	for i in 8:
		g.armory[i] = {"tower": "hunter" if i % 2 == 0 else "prism", "grade": 1, "paid": 7}
	g.store.invalidate_armory()
	g.hud.refresh(false)
	t.check(g.armory_free_slots("tower") == 0, "N15: armory is full (0 free slots)")
	_drop_body(g, 0, 1)
	t.check(g.armory[0] == {"tower": "hunter", "grade": 2, "paid": 14} and g.armory[1] == null,
		"N15 UI drag-drop: succeeds when armory is full")
	_click_body(g, 2)
	_click_body(g, 3)
	t.check(g.armory[2] == {"tower": "hunter", "grade": 2, "paid": 14} and g.armory[3] == null,
		"N15 UI click: succeeds when armory is full")

	# Grade 5 cap refusal: leaves BOTH bodies untouched (drag-drop AND click)
	var g5_a := {"tower": "hunter", "grade": 5, "paid": 50}
	var g5_b := {"tower": "ricochet", "grade": 5, "paid": 60}
	g.armory[4] = g5_a.duplicate(true)
	g.armory[5] = g5_b.duplicate(true)
	g.store.invalidate_armory()
	g.hud.refresh(false)
	_drop_body(g, 4, 5)
	t.check(g.armory[4] == g5_a and g.armory[5] == g5_b, "N15 G5 cap drag-drop: refusal leaves both bodies untouched")
	g.selected_body = -1
	_click_body(g, 4)
	_click_body(g, 5)
	t.check(g.armory[4] == g5_a and g.armory[5] == g5_b, "N15 G5 cap click: refusal leaves both bodies untouched")

	# Combat lock refusal: leaves both bodies untouched
	var c_a := {"tower": "hunter", "grade": 2, "paid": 14}
	var c_b := {"tower": "prism", "grade": 2, "paid": 14}
	g.armory[6] = c_a.duplicate(true)
	g.armory[7] = c_b.duplicate(true)
	g.wave_state = "fighting"
	_drop_body(g, 6, 7)
	t.check(g.armory[6] == c_a and g.armory[7] == c_b, "N15 combat lock: refusal leaves both bodies untouched")
	g.wave_state = "build"

	# Save/load mid-run preserves combined body and N15 state
	var path: String = t.fixture_dir + "/v2b-n15-roundtrip.json"
	t.check(g.saves.save(path, true) and g.load_game(path), "N15: mid-run save/load succeeds")
	t.check(g.armory[0] == {"tower": "hunter", "grade": 2, "paid": 14} and g.armory[1] == null and g.artifacts.has("N15"),
		"N15: upgraded body, paid sum, empty donor slot and N15 survive save/load")


# ------------------------------------------------------------------ 6. Abandoned Forge Melt
func _test_forge_melt(t) -> void:
	var g = await t.fresh_director()
	g.paused = false
	var forge_poi := _find_poi(g, "forge")
	t.check(not forge_poi.is_empty(), "Forge Melt: map has Abandoned Forge")
	g.world_rt.vis.explore(forge_poi.cell)
	g.structures.refresh()

	# Place 1 tower AND put 1 unused body in armory
	g.armory.fill(null)
	var cell: Vector2i = g.wb.buildable.keys().filter(func(c):
		return g.cell_visible(c) and g.tower_at_cell(c) == null and g.merchants.at_cell(c) == "" and g.structures.at_cell(c) == "")[0]
	var tw = g.place_tower(cell, 7)
	tw.configure_body("hunter", 2)
	g.armory[0] = {"tower": "ricochet", "grade": 2, "paid": 15}
	g.store.invalidate_armory()

	t.check(g.structures.interact(str(forge_poi.id)), "Forge Melt: open Abandoned Forge")
	var v0: Dictionary = g.structures.decision_view()
	var melt_idx := -1
	for i in v0.options.size():
		if str(v0.options[i].get("action", "")) == "melt_menu":
			melt_idx = i
	t.check(melt_idx >= 0 and not bool(v0.options[melt_idx].get("disabled", true)),
		"Forge Melt: mutually exclusive Melt option is enabled when unused armory body exists")

	# Open Melt sub-screen -> lists ONLY unused armory body, never placed tower
	t.check(g.structures.choose(melt_idx), "Forge Melt: enter Melt sub-screen")
	var vm: Dictionary = g.structures.decision_view()
	t.check(vm.options.size() == 1 and str(vm.options[0].get("action", "")) == "melt" and int(vm.options[0].get("armory_slot", -1)) == 0,
		"Forge Melt: sub-screen lists only unused armory bodies (never placed towers)")

	# Save/load while Melt sub-screen is open validates
	var open_blob: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.saves.check(open_blob) == "", "Forge Melt: open Melt sub-screen save validates", g.saves.check(open_blob))

	# Cancel returns to main Forge without spending it
	t.check(g.structures.cancel() and g.structures.is_open() and not bool(g.structures.state(str(forge_poi.id)).used),
		"Forge Melt: Back returns to main Forge screen without consuming Forge")
	t.check(g.structures.choose(melt_idx), "Forge Melt: re-enter Melt sub-screen")

	# Melt unused body -> 50% of current undiscounted body_price in stones, single-use spent, placed tower intact
	var expected_payout: int = floori(float(g.body_price("ricochet", 2, false)) * 0.5)
	var stones_before: int = g.stones
	t.check(g.structures.choose(0), "Forge Melt: melt unused ricochet G2 body")
	t.check(g.structures.choose(0), "Forge Melt: acknowledge receipt")
	t.check(g.stones == stones_before + expected_payout,
		"Forge Melt: awards 50% of current undiscounted body_price", "%d vs %d" % [g.stones - stones_before, expected_payout])
	t.check(g.armory[0] == null, "Forge Melt: melted body removed from armory")
	t.check(g.tower_at_cell(cell) == tw, "Forge Melt: placed tower left intact")
	t.check(bool(g.structures.state(str(forge_poi.id)).used) and not g.structures.interact(str(forge_poi.id)),
		"Forge Melt: Forge is spent (one use total: Recover OR Melt)")


# ------------------------------------------------------------------ 7. Curated Runestones
func _test_curated_builds(t) -> void:
	var g = await t.fresh_director()
	var Structures := preload("res://scripts/structures.gd")
	var builds: Array = Structures.curated_builds()
	t.check(builds.size() == 31, "Curated builds: 21 original + 10 passing V2b builds", str(builds.size()))
	var start_fams := ["fire", "water", "electric", "ice"]
	var start_count := 0
	var all_compile := true
	var all_en_tr := true
	for b in builds:
		var bid := str(b.id)
		var parsed = g.rl.parse(str(b.recipe))
		if not (parsed is Dictionary) or parsed.has("error"):
			all_compile = false
		else:
			var prog: Dictionary = g.rl.compile_recipe(parsed)
			if prog.is_empty() or prog.has("error"):
				all_compile = false
		var key := "curated_" + bid
		T.load_lang("en")
		if not T.has(key): all_en_tr = false
		T.load_lang("tr")
		if not T.has(key): all_en_tr = false
		var req: Array = b.get("required_families", [])
		if req.all(func(f): return str(f) in start_fams) and int(b.get("min_unlocked_grade", 1)) <= 3:
			start_count += 1
	T.load_lang("en")
	t.check(all_compile, "Curated builds: all 31 recipes parse and compile cleanly")
	t.check(all_en_tr, "Curated builds: all 31 recipes have EN and TR curated_<id> locale keys")
	t.check(start_count >= 8, "Curated builds: at least 8 starting-family G2-G3 builds available", str(start_count))
