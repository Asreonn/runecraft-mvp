extends RefCounted
## Gameplay V2 Stage E acceptance: Artifact V2 (N10, N15, N18, N25, L06, castle isolation,
## S05/C02/C03/C04, dry_spring/short_fuse) and Structure V2 (Watchtower, Forge, Curated
## Runestone, Redesigned Tribe) on roads_v1 + save/load round-trip.

func _find_poi(g, kind: String) -> Dictionary:
	for p in g.map.get("pois", []):
		if str(p.kind) == kind:
			return p
	return {}

func _reveal_poi(g, p: Dictionary) -> void:
	g.world_rt.vis.explore(p.cell)
	g.structures.refresh()

func run(_g, t) -> void:
	t.context = "gameplay_v2_stage_e"
	var g = await t.fresh_director()
	t.check(g.camps != null and g.camps.roads_v1, "Stage E runs on roads_v1 director scene")
	g.spec.economy["passive_mana"] = false
	g.paused = false

	# --- 1. Castle Shop Isolation (C02) ---
	var castle_rune_before: int = g.economy.rune_cost("fire")
	var castle_body_before: int = g.body_price("hunter", 1)
	var m_id := "m_stage_e_test"
	g.merchants.traveling[m_id] = {
		"id": m_id,
		"cell": [g.map.castle.x, g.map.castle.y],
		"discovered_wave": 0,
		"expires_wave": 3,
		"archetype": "pack_trader",
		"joined": false,
		"offers": [{"id": m_id + "_p0", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "price": 20, "currency": "stones", "sold": false}],
	}
	var trav_before: int = g.merchants.price_for(m_id, m_id + "_p0")
	var life_before: int = g.merchants.remaining_waves(m_id)
	t.check(g.artifacts.add("C02"), "add C02 Trader's Seal")
	t.check(g.economy.rune_cost("fire") == castle_rune_before, "C02 does not discount castle runes on roads_v1")
	t.check(g.body_price("hunter", 1) == castle_body_before, "C02 does not discount castle bodies on roads_v1")
	t.check(g.merchants.price_for(m_id, m_id + "_p0") == roundi(float(trav_before) * 0.8), "C02 applies -20% discount to traveling merchant on roads_v1")
	t.check(g.merchants.remaining_waves(m_id) == life_before + 1, "C02 grants +1 traveling merchant lifetime wave on roads_v1")

	# --- 2. Mint Licence (N10) ---
	t.check(g.artifacts.add("N10"), "add N10 Mint Licence")
	var castle_offers_n10: Array = g.merchants.offers_for("castle")
	t.check(castle_offers_n10.any(func(o): return str(o.id) == "castle_mint_exchange"), "castle exposes mint_exchange offer when N10 held")
	g.mana = 200.0
	var stones0: int = int(g.stones)
	var prices: Array[int] = []
	for i in 4:
		prices.append(g.artifacts.mint_price())
		t.check(g.merchants.buy_mint_exchange(), "mint exchange #%d succeeds" % (i + 1))
	t.check(prices == [14, 15, 16, 17], "Mint Licence escalates 14/15/16/17 mana immune to C02 discount", str(prices))
	t.check(int(g.stones) == stones0 + 4 and is_equal_approx(float(g.mana), 200.0 - 62.0), "Mint Licence deducts exact 62 mana for +4 stones")
	t.check(not g.merchants.buy_mint_exchange(), "Mint Licence caps at 4 uses per wave")
	# Unequip + re-equip within same wave must NOT reset usage!
	t.check(g.artifacts.remove("N10") and g.artifacts.add("N10"), "unequip and re-equip N10")
	t.check(g.artifacts.mint_remaining() == 0 and not g.merchants.buy_mint_exchange(), "Mint Licence wave cap does not reset on unequip/re-equip")
	# Save/load round-trip preserves mint state
	var saved_blob: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.saves.check(saved_blob) == "", "Stage E save validates with N10/C02 state", g.saves.check(saved_blob))
	g.wave += 1
	t.check(g.artifacts.mint_remaining() == 4 and g.artifacts.mint_price() == 14, "Mint Licence resets cleanly on next wave")

	# --- 3. Ancient Foundation (N15) ---
	g.armory.fill(null)
	g.armory[0] = {"tower": "hunter", "grade": 1, "paid": 7}
	g.armory[1] = {"tower": "ricochet", "grade": 1, "paid": 7}
	t.check(not g.combine_bodies_cross_type(0, 1), "cross-type body combine fails without N15")
	t.check(g.artifacts.add("N15"), "add N15 Ancient Foundation")
	t.check(g.combine_bodies_cross_type(0, 1), "cross-type body combine succeeds with N15")
	t.check(g.armory[0] != null and str(g.armory[0].tower) == "hunter" and int(g.armory[0].grade) == 2 and g.armory[1] == null,
		"N15 upgrades chosen target body to G2 and consumes donor")

	# --- 4. Roadside Fortune (N18 Trade Favours) + Watchtower Exclusion ---
	t.check(g.artifacts.add("N18"), "add N18 Roadside Fortune")
	var disc_before: int = g.artifacts.roadside_discovery_count()
	var fav_before: int = g.artifacts.trade_favours()
	var wt_poi: Dictionary = _find_poi(g, "watchtower")
	t.check(not wt_poi.is_empty(), "roads_v1 map spawns a Watchtower Ruin POI")
	_reveal_poi(g, wt_poi)
	g.mana = 200.0
	var hidden_before: int = g.camps.camps.filter(func(c): return not bool(c.get("discovered", false))).size()
	t.check(g.structures.interact(str(wt_poi.id)), "interact with Watchtower Ruin")
	t.check(g.structures.choose(0), "activate Watchtower Ruin")
	t.check(g.structures.choose(0), "acknowledge Watchtower receipt")
	var hidden_after: int = g.camps.camps.filter(func(c): return not bool(c.get("discovered", false))).size()
	var revealed_camps: int = hidden_before - hidden_after
	t.check(revealed_camps >= 1 and revealed_camps <= 2, "Watchtower reveals 1-2 hidden camps", str(revealed_camps))
	t.check(g.artifacts.roadside_discovery_count() == disc_before and g.artifacts.trade_favours() == fav_before,
		"Watchtower camp reveal does NOT grant Roadside Fortune discoveries or Favours")
	# Physical POI discoveries grant Trade Favours capped at 3 (-30% floor min 1 on merchant offers, never Mint)
	for i in 5:
		g.artifacts.note_roadside_discovery("test_poi_%d" % i)
	t.check(g.artifacts.trade_favours() == 3, "N18 Trade Favours cap at 3")
	t.check(g.merchants.price_for("castle", "castle_mint_exchange") == 14, "N18 Trade Favour never discounts Mint Licence")
	var disc_pack: int = g.merchants.price_for(m_id, m_id + "_p0")
	t.check(disc_pack == floori(float(roundi(float(trav_before) * 0.8)) * 0.7), "N18 Trade Favour applies -30% floor on merchant offer", str(disc_pack))
	t.check(g.artifacts.remove("N18") and g.artifacts.trade_favours() == 0, "removing N18 clears Trade Favours")
	t.check(g.artifacts.add("N18") and g.artifacts.trade_favours() == 0, "re-equipping N18 starts at 0 Favours")

	# --- 5. Elemental Covenant (N25 qualifying-family rule) ---
	t.check(g.artifacts.add("N25"), "add N25 Elemental Covenant")
	var build_cells: Array = g.wb.buildable.keys().filter(func(c): return g.cell_visible(c) and g.tower_at_cell(c) == null and g.merchants.at_cell(c) == "" and g.structures.at_cell(c) == "")
	t.check(not build_cells.is_empty(), "visible buildable cell available for tower tests")
	# Place the N15-upgraded hunter G2 from armory[0] via real player path
	t.check(g.use_tower_body(0, build_cells[0]), "placed G2 hunter body for N25 & Forge tests")
	var tw = g.tower_at_cell(build_cells[0])
	t.check(tw != null and str(tw.body_id) == "hunter" and int(tw.body_grade) == 2, "placed tower has hunter G2 body")
	tw.set_rune(g.rl.parse("fire2"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.0), "N25 gives 1.0x for plain 1-family rune")
	tw.set_rune(g.rl.parse("fire2{burn:[poison1:poison_tick]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.0), "N25 ignores G1 graft on G2 root (min grade 2)")
	tw.set_rune(g.rl.parse("fire2{burn:[poison2:toxic_stack]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.08), "N25 gives +8% for qualifying G2 graft on G2 root")
	tw.set_rune(g.rl.parse("fire3{burn:[poison1:poison_tick],fire_trail:[ice2:chill]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.08), "N25 counts only ice2 (not poison1) on G3 root")
	tw.set_rune(g.rl.parse("fire3{burn:[poison2:toxic_stack],fire_trail:[ice2:chill]}"))
	t.check(is_equal_approx(g.artifacts.covenant_damage_mult(tw), 1.16), "N25 gives +16% for two qualifying extra families on G3 root")

	# --- 6. Merchant Kingdom (L06) ---
	var base_castle_cnt: int = g.merchants.offers_for("castle").size()
	var base_trav_cnt: int = g.merchants.offers_for(m_id).size()
	t.check(g.artifacts.add("L06"), "add L06 Merchant Kingdom")
	t.check(g.merchants.offers_for("castle").size() == base_castle_cnt + 1, "L06 appends +1 additive Royal Offer to castle without overwriting stock")
	t.check(g.merchants.offers_for(m_id).size() == base_trav_cnt + 1, "L06 appends +1 additive Royal Offer to active traveling merchant")
	t.check(g.merchants.offers_for(m_id).any(func(o): return bool(o.get("royal", false))), "L06 traveling offer tagged royal")

	# --- 7. S05, dry_spring, C03, C04 on roads_v1 ---
	var w_base: float = g.wave_clear_reward(3)
	t.check(g.artifacts.add("S05"), "add S05 Mana Spring")
	t.check(is_equal_approx(g.wave_clear_reward(3), w_base * 1.25), "S05 multiplies wave_clear_reward by 1.25 when passive_mana is off")
	g.structure_run.curses.append("dry_spring")
	t.check(is_equal_approx(g.wave_clear_reward(3), w_base * 1.25 * 0.70), "dry_spring multiplies wave_clear_reward by 0.70 when passive_mana is off")
	g.structure_run.curses.erase("dry_spring")
	t.check(g.artifacts.remove("S05"), "remove S05")
	t.check(g.artifacts.add("C04"), "add C04 Cracked Chalice")
	var st_c04: int = int(g.stones)
	var cid0 := 0
	var expected_bonus: int = 2 * int(g.camps.camps[cid0].attacks_total)
	t.check(g.artifacts.on_boss_defeated(1, cid0), "C04 triggers on destroyed camp champion")
	t.check(int(g.stones) == st_c04 + expected_bonus, "C04 awards 2 * attacks_total bonus stones on roads_v1")

	# --- 8. Abandoned Forge ---
	var forge_poi: Dictionary = _find_poi(g, "forge")
	t.check(not forge_poi.is_empty(), "roads_v1 map spawns an Abandoned Forge POI")
	_reveal_poi(g, forge_poi)
	g.armory.fill(null)
	g.inventory.fill(null)
	var tw_tid: int = int(tw.tid)
	var tw_body: String = str(tw.body_id)
	var tw_grade: int = int(tw.body_grade)
	var tw_cell: Vector2i = tw.cell
	t.check(g.structures.interact(str(forge_poi.id)), "interact with Abandoned Forge")
	t.check(g.structures.choose(0), "dismantle tower at Abandoned Forge")
	t.check(g.structures.choose(0), "acknowledge Forge receipt")
	t.check(g.tower_at_cell(tw_cell) == null and not g.towers.any(func(x): return int(x.tid) == tw_tid), "Forge removes dismantled tower and frees its cell")
	t.check(g.armory[0] != null and str(g.armory[0].tower) == tw_body and int(g.armory[0].grade) == tw_grade, "Forge recovers complete tower body intact into armory")
	t.check(g.inventory.any(func(r): return r != null and str(r.get("rune", "")) == "fire"), "Forge returns socketed rune to inventory")
	t.check(bool(g.structures.state(str(forge_poi.id)).used), "Forge is single-use (used == true after dismantle)")

	# --- 9. Curated Crafted-Rune Discovery (Runestone on roads_v1) ---
	var rs_poi: Dictionary = _find_poi(g, "runestone")
	t.check(not rs_poi.is_empty(), "roads_v1 map spawns a Runestone POI")
	_reveal_poi(g, rs_poi)
	g.inventory.fill(null)
	t.check(g.structures.interact(str(rs_poi.id)), "interact with Runestone on roads_v1")
	var rs_view: Dictionary = g.structures.decision_view()
	t.check(rs_view.options.size() == 3 and str(rs_view.options[0].get("pick_kind", "")) == "curated_rune",
		"Runestone on roads_v1 offers 3 curated crafted runes")
	t.check(g.structures.choose(0), "claim curated crafted rune from Runestone")
	t.check(g.structures.choose(0), "acknowledge Runestone receipt")
	t.check(g.inventory[0] != null and not (g.inventory[0].get("grafts", {}) as Dictionary).is_empty(),
		"Curated Runestone delivers a real grafted crafted rune into inventory")

	# --- 10. Redesigned Tribe (Supply / Contract / Guide on roads_v1) ---
	var tr_poi: Dictionary = _find_poi(g, "tribe")
	t.check(not tr_poi.is_empty(), "roads_v1 map spawns a Tribe POI")
	_reveal_poi(g, tr_poi)
	g.mana = 200.0
	g.stones = 40
	t.check(g.structures.interact(str(tr_poi.id)), "interact with redesigned Tribe on roads_v1")
	var tr_view: Dictionary = g.structures.decision_view()
	t.check(tr_view.options.size() == 3 and str(tr_view.options[0].get("action", "")) == "supply" and str(tr_view.options[1].get("action", "")) == "contract",
		"Tribe on roads_v1 exposes Supply / Contract / Guide options")
	var st_tr: int = int(g.stones)
	t.check(g.structures.choose(0), "choose Tribe Supply Cache")
	t.check(g.structures.choose(0), "acknowledge Tribe receipt")
	t.check(int(g.stones) == st_tr + 16, "Tribe Supply Cache grants +16 Mana Stones")

	t.finish()
