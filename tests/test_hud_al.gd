extends RefCounted
## AL (2026-11-03): full-width top tabs, merchant selector (one merchant at a time, tab → castle), runes first,
## pack13 rune seal with one pick line, grade light behind runes.


func run(g, t) -> void:
	var hud = g.hud
	t.context = "al/tabs"
	var craft_tab: Control = hud.tabs.craft
	var shop_tab: Control = hud.tabs.shop
	hud.select_tab("craft", false)
	var panel: Rect2 = hud.right_panel.get_global_rect()
	var menu: Rect2 = hud.menu_button.get_global_rect()
	# HUD v3 + D2 (9 Dec): the tabs sit 8 px inside the 8 px frame groove (x = 16 px inside the panel's left edge),
	# equal width with 8 px gaps between tabs and before the menu key, all inside the band.
	var band: Rect2 = hud._top_keys().get_global_rect()
	t.check(absf(craft_tab.get_global_rect().position.x - (panel.position.x + 16.0)) <= 1.0 and is_equal_approx(band.position.x, panel.position.x), "first tab key sits 16 px inside the panel edge (8 px inside groove)")
	t.check(menu.position.x - shop_tab.get_global_rect().end.x >= 8.0 and band.encloses(shop_tab.get_global_rect()) and band.encloses(menu), "last tab key ends before the menu key, inside the band", str(shop_tab.get_global_rect()))
	t.check(is_equal_approx(craft_tab.size.x, shop_tab.size.x), "tabs share the width equally")
	t.check(craft_tab.get_node("HotkeyBadge").position.x + 20.0 <= craft_tab.size.x, "hotkey badge stays inside its tab")
	t.check(absf(band.end.x - menu.end.x - 16.0) <= 1.0 and absf(menu.position.y - band.position.y - 16.0) <= 1.0, "menu key sits 16 px inside the band like the tabs")

	t.context = "al/merchant"
	var mp = hud.merchant_panel
	var ms = g.merchants
	var castle_cell: Vector2i = g.map.castle
	ms.traveling["al_test"] = {"id": "al_test", "cell": [castle_cell.x, castle_cell.y], "discovered_wave": 0, "expires_wave": 999, "offers": ms.castle.offers.duplicate(true)}
	t.check(ms.active("al_test"), "fixture traveling merchant is active")
	hud.open_merchant("castle")
	t.check(mp.merchant_ids() == ["castle", "al_test"], "selector lists castle first, then discovered merchants", str(mp.merchant_ids()))
	var sw := mp.find_child("StallSwitcher", true, false) as Control
	t.check(sw != null and sw.visible and mp._switch_segs.size() == 2 and not mp._prev.visible and bool(mp._switch_segs[0].get_meta("hudv3_active", false)), "two merchants show the stall switcher, castle lit, no arrows (asrin 11 Dec)")
	var contents: VBoxContainer = mp._contents
	var _hdr_i := -1
	var _run_i := -1
	for _ci in contents.get_child_count():
		var _c: Node = contents.get_child(_ci)
		if _c.name == "MerchantSelector": _hdr_i = _ci
		if _run_i < 0 and _c.find_child("MerchantRunes7", true, false) != null: _run_i = _ci
	t.check(_hdr_i >= 0 and _run_i == _hdr_i + 1, "runes come first under the header", str([_hdr_i, _run_i]))
	mp.cycle(1)
	var RU := preload("res://ui/rune_ui.gd")
	t.check(mp.merchant_id == "al_test" and RU.upper_tr(mp.title.text).begins_with(RU.upper_tr(preload("res://ui/i18n.gd").t("merchant_traveling"))), "next arrow switches to the traveling merchant")
	t.check(not mp.singles.get_parent().visible, "castle-only sections hide for a traveling merchant")
	mp.cycle(1)
	t.check(mp.merchant_id == "castle", "selector wraps around to the castle")
	mp.cycle(-1)
	hud.tab_pressed("shop")
	t.check(mp.merchant_id == "castle" and hud.current_tab == "shop" and not hud.panel_collapsed, "Merchant tab always returns to the castle merchant")
	hud.tab_pressed("shop")
	t.check(hud.panel_collapsed, "pressing Merchant again on the castle closes the panel")
	ms.traveling.erase("al_test")
	hud.open_merchant("castle")
	t.check((not mp._prev.visible or (mp._prev.disabled and mp._next.disabled)) and not mp._switch_row.visible and mp.merchant_ids() == ["castle"], "a single merchant hides the stall switcher and arrows")

	t.context = "al/packs"
	t.check(mp.pack_cards().is_empty(), "castle merchant shows no packs (AV5)")
	# packs live at traveling merchants: a fixture merchant with two pack offers
	var pack_offers := [
		{"id": "al_pack_s", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "price": 8, "currency": "stones", "sold": false},
		{"id": "al_pack_m", "type": "pack", "pack": {"kind": "tower_any", "size": "mega", "quality": "rare"}, "price": 16, "currency": "stones", "sold": false}]
	ms.traveling["al_packs"] = {"id": "al_packs", "cell": [castle_cell.x, castle_cell.y], "discovered_wave": 0, "expires_wave": 999, "offers": pack_offers}
	hud.open_merchant("al_packs")
	var packs: Array = mp.pack_cards()
	t.check(packs.size() == 2, "traveling merchant shows its packs", str(packs.size()))
	for pack in packs:
		var face = pack.card_face
		t.check(face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile") and face.get_node("Layers/KindIcon").get_meta("chest") == "tower", "pack uses the HUD v3 tile with its 3D chest render")
		var pick: Label = face.find_child("PickLine", true, false)
		t.check(pick != null and pick.get_minimum_size().x <= pick.size.x + 0.5, "pick line fits its carved slot", pick.text if pick != null else "")
		t.check(face.title_label.get_minimum_size().x <= face.title_label.size.x + 0.5, "pack name fits its plaque", face.title_label.text)

	ms.traveling.erase("al_packs")
	hud.open_merchant("castle")
	t.context = "al/grade"
	var rune_card = hud.shop_slots.values()[0]
	# Rün Dili kiti (Argon, 20 Kas)
	var beads: TextureRect = rune_card.visual.find_child("GradeBeads", true, false)
	t.check(beads != null and beads.texture == preload("res://ui/f2d.gd").tex("hudv3.grade_strip", "g1"), "shop rune shows the native grade strip (Duet request 5)")
	t.check(beads != null and beads.size.aspect() == beads.texture.get_size().aspect(), "shop grade strip preserves the published aspect")
	# Duet rounds 13–14: 92 px slot frame and Roman numeral tab around the 72 px body.
	var kit := preload("res://ui/f2d.gd")
	var well: TextureRect = hud.card_ui._well
	var body: TextureRect = hud.card_ui._body
	var grade_tab: Control = hud.card_ui._grade_tab
	t.check(well.get_rect() == Rect2(8, 8, 92, 92) and body.get_rect() == well.get_rect().grow(-10.0), "tower frame keeps the 72px body centred in its 92px seat")
	t.check(grade_tab.get_rect() == Rect2(6, 8, 92, 92) and grade_tab.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and hud.sock_slot.get_rect() == Rect2(71, 62, 40, 40), "portrait grade tab and interactive socket use Duet's offsets")
	var tower = t.build(g)
	if not t.check(tower != null, "portrait test tower built"):
		t.finish()
		return
	tower.body_id = "sentinel"
	for grade in [5, 4, 3, 2, 1]:
		var state := "g%d_92" % grade
		var texture := kit.tex("hudv3.tower_slot", state)
		tower.body_grade = grade
		hud.card_ui.refresh(tower)
		t.check(texture != null and well.texture == texture and texture.get_size() == well.size,
			"tower portrait uses native hudv3.tower_slot/%s" % state)
		var body_tex := kit.tex("portrait.body72", "sentinel_g%d" % grade)
		t.check(body_tex != null and body.texture == body_tex and body_tex.get_size() == body.size
			and grade_tab.grade == grade, "tower portrait body and numeral follow grade %d" % grade)
	tower.body_id = ""
	hud.card_ui.refresh(tower)
	var default_frame := kit.tex("hudv3.tower_slot", "default_92")
	t.check(default_frame != null and well.texture == default_frame and default_frame.get_size() == well.size
		and grade_tab.grade == 0, "legacy tower restores the native ungraded frame and clears the numeral")
	t.finish()
