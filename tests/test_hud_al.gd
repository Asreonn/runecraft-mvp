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
	t.check(is_equal_approx(craft_tab.get_global_rect().position.x, panel.position.x), "first tab starts at the panel edge")
	t.check(absf(shop_tab.get_global_rect().end.x - (menu.position.x - hud.TAB_GAP)) <= 1.0, "last tab ends one gap before the menu button", str(shop_tab.get_global_rect()))
	t.check(is_equal_approx(craft_tab.size.x, shop_tab.size.x), "tabs share the width equally")
	t.check(craft_tab.get_node("HotkeyBadge").position.x + 20.0 <= craft_tab.size.x, "hotkey badge stays inside its tab")

	t.context = "al/merchant"
	var mp = hud.merchant_panel
	var ms = g.merchants
	var castle_cell: Vector2i = g.map.castle
	ms.traveling["al_test"] = {"id": "al_test", "cell": [castle_cell.x, castle_cell.y], "discovered_wave": 0, "expires_wave": 999, "offers": ms.castle.offers.duplicate(true)}
	t.check(ms.active("al_test"), "fixture traveling merchant is active")
	hud.open_merchant("castle")
	t.check(mp.merchant_ids() == ["castle", "al_test"], "selector lists castle first, then discovered merchants", str(mp.merchant_ids()))
	t.check(mp._prev.visible and mp._next.visible and mp._dots.get_child_count() == 2, "arrows and pager appear with two merchants")
	var contents: VBoxContainer = mp._contents
	t.check(contents.get_child(1).find_child("MerchantRunes7", true, false) != null, "runes come first under the header")
	mp.cycle(1)
	var RU := preload("res://ui/rune_ui.gd")
	t.check(mp.merchant_id == "al_test" and mp.title.text.begins_with(RU.upper_tr(preload("res://ui/i18n.gd").t("merchant_traveling"))), "next arrow switches to the traveling merchant")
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
	t.check((not mp._prev.visible or (mp._prev.disabled and mp._next.disabled)) and mp.merchant_ids() == ["castle"], "a single merchant disables/hides selector arrows")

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
		t.check(face.frame.texture == preload("res://ui/style_v8.gd").tex("rune/panel__card__normal") and face.get_node("Layers/KindIcon").texture == preload("res://ui/style_v8.gd").tex("rune/pack__pouch__" + str(pack.pack.quality)), "pack uses the Rune Language layered pack card")
		var pick: Label = face.find_child("PickLine", true, false)
		t.check(pick != null and pick.get_minimum_size().x <= pick.size.x + 0.5, "pick line fits its carved slot", pick.text if pick != null else "")
		t.check(face.title_label.get_minimum_size().x <= face.title_label.size.x + 0.5, "pack name fits its plaque", face.title_label.text)

	ms.traveling.erase("al_packs")
	hud.open_merchant("castle")
	t.context = "al/grade"
	var rune_card = hud.shop_slots.values()[0]
	# Rün Dili kiti (Argon, 20 Kas)
	var beads: TextureRect = rune_card.visual.find_child("GradeBeads", true, false)
	t.check(beads != null and beads.texture == preload("res://ui/style_v8.gd").tex("rune/card__grade-beads__g1"), "shop rune shows its Rün Dili grade beads")
	t.finish()
