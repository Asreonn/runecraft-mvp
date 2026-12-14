extends RefCounted
## Verification invariants for Run v3 playtest 9 Dec UI overhaul (D1–D12, H1–H25).

const T := preload("res://ui/i18n.gd")
const Kit := preload("res://ui/f2d.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const M := preload("res://ui/merchant_skin.gd")
const Bodies := preload("res://scripts/bodies.gd")
const DamageLedger := preload("res://scripts/damage_ledger.gd")
const WorldGen := preload("res://scripts/world/world_gen.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const V3Transition := preload("res://ui/v3_transition.gd")


func run(game, t) -> void:
	T.load_lang("tr")
	_test_d5_chests(t)
	_test_d6_tooltips(t)
	_test_d8_keywords(t)
	_test_d9_ledger_labels(game, t)
	_test_d10_deterministic_worker_map(t)
	await _test_v3_hud_and_panels(game, t)
	t.finish()


static func _test_d5_chests(t) -> void:
	var expected := {
		"rune_small_common": Vector2(48, 40),
		"tower_big_rare": Vector2(56, 44),
		"rune_mega_legendary": Vector2(64, 48),
		"tower_small_uncommon": Vector2(48, 40),
		"tower_mega_epic": Vector2(64, 48),
	}
	for state in expected:
		var tex := Kit.tex("merchant.chest", state)
		t.check(tex != null, "D5 chest texture exists: " + state)
		t.check(Kit.size("merchant.chest", state) == expected[state], "D5 chest 1:1 size matches spec: " + state)


static func _test_d6_tooltips(t) -> void:
	for lang in ["tr", "en"]:
		T.load_lang(lang)
		for bid in Bodies.attacker_ids():
			var item := {"tower": bid, "grade": 2}
			var line := M.body_mechanic_line(bid, 2)
			var tip := M.body_tip(item)
			t.check(not line.contains("{"), "D6 no unresolved placeholder in " + bid + " (" + lang + "): " + line)
			t.check(not line.begins_with(M.body_name(item) + ":"), "D6 no mechanic name repetition in " + bid + " (" + lang + ")")
			t.check(not tip.contains(T.t("body_use")), "D6 no body_use advice line in " + bid + " (" + lang + ")")
			t.check(_has_digit(line), "D6 concrete numbers in " + bid + " (" + lang + "): " + line)
	T.load_lang("tr")


static func _has_digit(s: String) -> bool:
	for ch in s:
		if ch >= "0" and ch <= "9":
			return true
	return false


static func _test_d8_keywords(t) -> void:
	var g := Keywords.glossary()
	for kid in ["tier", "seal_fast_swarm", "seal_shield_escort", "seal_double_champion", "seal_no_terrain", "seal_night", "seal_bazaar_closed", "seal_castle15", "faith"]:
		t.check(g.has(kid), "D8 keyword registered: " + kid)
		T.load_lang("tr")
		t.check(Keywords.definition(kid) != "", "D8 TR keyword def non-empty: " + kid)
		T.load_lang("en")
		t.check(Keywords.definition(kid) != "", "D8 EN keyword def non-empty: " + kid)
	T.load_lang("tr")
	var fmt := Keywords.format("Düşman gücü: Kademe 3. Hızlı Sürü ve Arazisiz.")
	t.check(fmt.contains("url=kw:tier") and fmt.contains("url=kw:seal_fast_swarm") and fmt.contains("url=kw:seal_no_terrain"), "D8 keywords linked for Alt nesting")


static func _test_d9_ledger_labels(g, t) -> void:
	T.load_lang("tr")
	var trail_lbl := DamageLedger.ability_label(g, "r.poison3.poison.v3_trail")
	t.check(trail_lbl.name.begins_with("↳ ") and trail_lbl.name.contains("eser") and not trail_lbl.name.contains("v3_trail") and not trail_lbl.name.contains("r."),
		"D9 trail artifact child named cleanly: " + str(trail_lbl.name))
	t.check(str(trail_lbl.parent_uid) == "r.poison3.poison", "D9 trail child links to single parent level")
	var spec_lbl := DamageLedger.ability_label(g, "spec.ash")
	t.check(not spec_lbl.name.contains("spec."), "D9 spec.ash has no raw id: " + str(spec_lbl.name))
	var body_lbl := DamageLedger.ability_label(g, "body.pierce")
	t.check(not body_lbl.name.contains("body."), "D9 body.pierce has no raw id: " + str(body_lbl.name))
	var art_lbl := DamageLedger.ability_label(g, "artifact.V3_POISON_TRAIL")
	t.check(not art_lbl.name.contains("artifact.") and not art_lbl.name.contains("V3_"), "D9 artifact uid has no raw id: " + str(art_lbl.name))


static func _test_d10_deterministic_worker_map(t) -> void:
	var mods := {
		"run_v3": true,
		"roads_v1": true,
		"structure_spread_v1": true,
		"layout_v4": true,
		"v3_map": {"kind": "normal", "index": 1, "biome": "mountain", "elements_open": ["rune_spring", "mana_crystal"], "seal_mods": []},
	}
	var sync_map: Dictionary = WorldGen.generate(4242, 64, 64, 6, true, mods.duplicate(true), 1)
	var worker := Thread.new()
	var fn := WorldGen.generate.bind(4242, 64, 64, 6, true, mods.duplicate(true), 1)
	var ok := worker.start(fn)
	t.check(ok == OK, "D10 worker thread starts")
	var async_map: Dictionary = worker.wait_to_finish()
	t.check(var_to_bytes(sync_map) == var_to_bytes(async_map), "D10 same seed produces byte-identical map on worker thread")


static func _test_v3_hud_and_panels(g, t) -> void:
	T.load_lang("tr")
	g.campaign.run.modifiers["run_v3"] = true
	g.merchants.v3_on_map_start(2)
	await t.process_frame
	# D1: Wave button group centered on top bar centre
	var st = g.hud.status
	var medal_cx: float = st.wave_medal_ref.position.x + st.wave_medal_ref.size.x * 0.5
	st.double_btn.visible = true
	st._layout_wave_buttons()
	var grp_left: float = g.hud.next_row.position.x
	var grp_right: float = st.double_btn.position.x + st.double_btn.size.x
	t.check(absf((grp_left + grp_right) * 0.5 - medal_cx) <= 1.0, "D1 Start + DoubleWave group centred on wave medallion")
	st.double_btn.visible = false
	st._layout_wave_buttons()
	var single_cx: float = g.hud.next_row.position.x + g.hud.next_row.size.x * 0.5
	t.check(absf(single_cx - medal_cx) <= 1.0, "D1 Start alone centred on wave medallion")
	# D2: Tab geometry
	var tab_c: Button = g.hud.tabs["craft"]
	var tab_s: Button = g.hud.tabs["shop"]
	t.check(is_equal_approx(tab_c.size.x, tab_s.size.x), "D2 Craft and Merchant tabs have equal width")
	t.check(is_equal_approx(tab_s.position.x - (tab_c.position.x + tab_c.size.x), 8.0), "D2 8 px gap between tabs")
	t.check(is_equal_approx(g.hud.menu_button.position.x - (tab_s.position.x + tab_s.size.x), 8.0), "D2 8 px gap before menu button")
	# D3/D4: v3 merchant Castle page
	g.hud.select_tab("shop", false, true)
	g.hud.merchant_panel.refresh()
	t.check(g.hud.merchant_panel._v3_box.find_child("V3StallGrid", true, false) != null, "D4 v3 stall grid built")
	t.check(g.hud.merchant_panel._v3_box.find_child("V3ExchangeRow", true, false) == null, "v4: the castle has no exchange row (the money changer has it)")
	# D8: Seal view contract
	g.structures.open_seal()
	var sview: Dictionary = g.structures.decision_view()
	t.check(bool(sview.get("is_seal", false)) and not bool(sview.get("cancel", true)), "D8 seal panel is non-closable (no X)")
	t.check((sview.get("options", []) as Array).size() == 3, "D8 seal panel has 3 cards (Seals v2: calm / trial / doom)")
	for opt: Dictionary in sview.get("options", []):
		t.check(not str(opt.get("label", "")).contains("+0"), "D8 no 'Kademe +0' label")
		t.check(not str(opt.get("desc", "")).contains("+%0"), "D8 no 'Ödül +%0' line")
		t.check(str(opt.get("map_line", "")) != "", "D8 map kind + camp count present")
	g.structures._close()
	# D10: V3Transition steps & animation tick
	var tr_ui := V3Transition.new()
	t.root.add_child(tr_ui)
	tr_ui.open(2, {"tier_add": 1, "mods": ["fast_swarm"]}, RunV3.biome_def("mountain"))
	tr_ui.set_map(g.map)
	tr_ui.set_progress(0.35, "b")
	tr_ui.set_progress(0.70, "c")
	tr_ui.set_progress(1.0, "d")
	tr_ui._process(0.05)
	t.check(tr_ui.step_count() >= 4 and tr_ui._pulse_t > 0.0 and tr_ui._shown > 0.0, "D10 transition has >=4 steps and advances animation")
	tr_ui.queue_free()
	g.campaign.run.modifiers.erase("run_v3")
