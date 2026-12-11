extends RefCounted
## N10 Mint Licence in the castle shop (Claude design 2026-12-02): one exchange tile in the castle rune grid
## ("Mint left/max", mana price). Regression for the panel crash Neon's review found (mint offer drawn as an item card).


func run(_game, t) -> void:
	var game = await t.fresh_director()
	game.hud.open_merchant("castle")
	var panel = game.hud.merchant_panel
	t.check(not panel.mint_button.visible, "no Mint tile without the Mint Licence")
	t.check(game.artifacts.add("N10"), "equip Mint Licence")
	panel.refresh()
	t.check(panel.mint_button.visible, "Mint tile shows in the castle shop with N10")
	t.check(panel.mint_button.get_parent().name == "MerchantRunes7", "Mint tile sits in the castle rune grid (panel keeps its height)")
	t.check(panel.buttons.get("castle_mint_exchange") == panel.mint_button, "Mint offer is the tile, not a stock card")
	var cap := 4
	t.check(panel.mint_button.visual.title_label.text.ends_with("4/4"), "title shows exchanges left: %s" % panel.mint_button.visual.title_label.text)
	t.check(panel.mint_button.visual.price_label.text == "14", "first exchange costs 14 mana")
	game.mana = 500.0
	panel.refresh()
	var stones0: int = game.stones
	panel.mint_button.pressed.emit()
	t.check(game.stones == stones0 + 1 and is_equal_approx(game.mana, 486.0), "tile exchanges 14 mana for 1 stone")
	t.check(panel.mint_button.visual.title_label.text.ends_with("3/%d" % cap) and panel.mint_button.visual.price_label.text == "15", "count and price step after one exchange")
	for _i in 3:
		panel.mint_button.pressed.emit()
	t.check(game.stones == stones0 + 4 and panel.mint_button.disabled, "fourth exchange used; tile disabled")
	t.check(panel.mint_button.visual.title_label.text.ends_with("0/4"), "sold out shows 0/4")
	game.mana = 0.0
	game.artifacts.map_state.erase("mint_last_wave")
	panel.refresh()
	t.check(panel.mint_button.disabled, "not enough mana disables the tile")
	t.finish()
