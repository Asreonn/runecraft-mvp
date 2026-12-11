extends RefCounted
const Towers := preload("res://scripts/towers.gd")

func run(_game, t) -> void:
	var g = await t.fresh_game()
	t.context = "qol/craft"
	t.fill(g, true)
	t.craft_fixture(g)
	var before: Dictionary = g.serialize()
	var revisions := [g.store.inventory_version, g.store.craft_version]
	t.check(not g.do_craft() and g.serialize() == before, "full rune bag rejects craft atomically including fee")
	t.check(revisions == [g.store.inventory_version, g.store.craft_version], "failed craft leaves revisions unchanged")
	g.inventory[3] = null
	var expected: Dictionary = g.store.merged()
	var fee: int = g.craft_fee()
	var mana: float = g.mana
	t.check(g.do_craft() and g.inventory[3] == expected and g.craft.output == null, "craft goes directly to first free rune slot")
	t.check(g.mana == mana - fee and g.craft.base == null and g.craft.pending.is_empty(), "craft consumes inputs and charges once")
	# Drag returns and Cancel share the same atomic backend operations.
	g.inventory.fill(null)
	var child: Dictionary = t.node("ice", 2)
	child.pick = "chill"
	var donor: Dictionary = t.node("fire", 3, {"fire_trail": [child]})
	donor.pick = "fire_trail"
	g.craft = {"base": t.node("ice", 4), "pending": {"freeze": [donor]}, "output": null}
	t.check(g.store.can_remove_pending("freeze", 0) and not g.store.can_remove_pending("freeze", 1), "pending drag capacity helper validates index")
	t.check(g.craft_remove_pending("freeze", 0), "drag pending donor returns it")
	t.check(not g.inventory[0].has("pick") and g.inventory[0].grafts.fire_trail[0].pick == "chill", "returned donor is plain and retains nested selected branches")
	t.check(g.store.can_clear_table() and g.craft_clear() and g.inventory[1].rune == "ice", "drag base returns table contents")
	g.inventory.fill(null)
	g.craft = {"base": t.node("ice", 4), "pending": {"freeze": [donor.duplicate(true)]}, "output": null}
	t.check(g.craft_clear() and g.craft.pending.is_empty() and g.inventory.count(null) == g.INV_SIZE - 2, "Cancel returns every input once")
	g.craft = {"base": t.node("ice", 4), "pending": {"freeze": [donor.duplicate(true)]}, "output": null}
	t.fill(g, true)
	g.inventory[0] = null
	before = g.serialize()
	t.check(not g.store.can_clear_table() and not g.craft_clear() and g.serialize() == before, "Cancel short by one changes nothing")
	# Legacy saved output remains recoverable through the retained API.
	g.inventory.fill(null)
	g.craft = {"base": null, "pending": {}, "output": t.node("blood", 2)}
	t.check(g.store.output_to_slot(4) and g.inventory[4].rune == "blood" and g.craft.output == null, "legacy saved output supports explicit destination")
	g.craft.output = t.node("water", 2)
	t.check(g.store.take_output() and g.inventory[0].rune == "water", "legacy saved output supports take action")
	await _shopping(t)
	await _integrated_ui(t)
	await _output_bridge(t)
	t.finish()

func _shopping(t) -> void:
	var g = await t.fresh_game()
	t.context = "qol/shopping"
	g.inventory.fill(null)
	g.armory.fill(null)
	g.mana = 1e6
	g.stones = 1000000
	t.check(g.buy_rune("fire") and g.inventory[0].rune == "fire" and g.armory.count(null) == g.armory.size(), "single rune purchase reaches rune inventory")
	t.check(g.buy_body("hunter", 1) and Towers.is_body(g.armory[0]) and g.inventory.count(null) == g.inventory.size() - 1, "single body purchase reaches armory")
	# VN3-2b: the passive single product is gone; a body single reaches the armory in one purchase.
	var single := {"id": "qol_body", "type": "body", "item": {"tower": "sentinel", "grade": 1}, "price": 80, "currency": "stones", "sold": false}
	g.merchants.castle.offers = [single]
	var before_stones: int = g.stones
	var body_quote := ceili(float(g.body_price("sentinel", 1)) * 1.25)
	t.check(g.merchants.buy_offer("castle", "qol_body") and g.armory[1] == single.item.merged({"paid": body_quote}) and g.stones == before_stones - body_quote, "body single reaches armory at the current merchant quote")
	t.check(g.saves.check(g.serialize()) == "", "body single stock validates and persists")
	for size in ["small", "mega"]:
		g.armory.fill(null)
		var m = g.merchants
		m.castle.offers = [{"id": "qol_pack", "type": "pack", "pack": {"kind": "tower_any", "size": size, "quality": "common"}, "price": 80, "currency": "stones", "sold": false}]
		var stones: int = g.stones
		t.check(m.buy_offer("castle", "qol_pack") and g.stones == stones - 80, "pack pays once: " + size)
		var kept: int = 1 if size == "small" else 2
		t.check(m.reserved_slots() == kept and g.armory_free_slots() == int(g.armory_unlocked.tower) - kept, "paid choices reserve exact kept capacity: " + size)
		var before: Dictionary = g.serialize()
		t.check(not m.confirm_pack([0, 0]) and g.serialize() == before, "invalid selection preserves paid options: " + size)
		var indices: Array = [0] if kept == 1 else [0, 2]
		var selected := []
		for idx in indices:
			selected.append(m.pending.options[idx].duplicate(true))
		t.check(m.confirm_pack(indices) and m.pending.is_empty() and g.stones == stones - 80, "confirm delivers without second charge: " + size)
		for i in selected.size():
			t.check(g.armory[i] == selected[i].merged({"paid": 80 / kept}), "selected option arrives with its stake share: %s/%d" % [size, i])

func _integrated_ui(t) -> void:
	var g = await t.fresh_game()
	var hud = g.hud
	t.context = "qol/integrated_ui"
	g.inventory.fill(null)
	t.craft_fixture(g)
	var merged: Dictionary = g.store.merged()
	var mana: float = g.mana
	var fee: int = g.craft_fee()
	hud.table._craft()
	t.check(g.inventory[0] == merged and g.craft.output == null and g.mana == mana - fee, "UI craft commits immediately without animation timer or output click")
	g.inventory.fill(null)
	t.craft_fixture(g)
	hud.table.cancel_btn.pressed.emit()
	t.check(g.craft.base == null and g.craft.pending.is_empty() and g.inventory.count(null) == g.inventory.size() - 4, "Cancel button returns all four table inputs")
	g.inventory.fill(null)
	t.craft_fixture(g)
	var donor: Dictionary = g.craft.pending.fire_hit[0]
	var drag := {"src": "pending", "idx": {"ability": "fire_hit", "index": 0}, "node": donor}
	t.check(hud.craft_ui._can_drop_on_inv(drag), "UI accepts real pending donor drag")
	hud.craft_ui._drop_on_inv(3, drag)
	t.check(g.craft.pending.fire_hit.size() == 1 and g.inventory[0].rune == donor.rune, "UI pending drop calls return once")
	t.check(not hud.craft_ui._can_drop_on_inv(drag), "stale pending drag cannot remove next donor")
	var base_drag := {"src": "base", "idx": -1, "node": g.craft.base}
	t.check(hud.craft_ui._can_drop_on_inv(base_drag), "UI accepts base drag with room for all remaining inputs")
	hud.craft_ui._drop_on_inv(4, base_drag)
	t.check(g.craft.base == null and g.craft.pending.is_empty(), "UI base drag cancels remaining table")
	# Settings persist closure without changing the save or camera target.
	hud.select_tab("craft", false)
	var target: Vector3 = g.cam_rig._target
	var save_before: Dictionary = g.serialize()
	hud.set_panel_collapsed(true, false)
	var saved_settings = JSON.parse_string(FileAccess.get_file_as_string(g.SETTINGS_PATH))
	t.check(hud.panel_collapsed and saved_settings.panel_collapsed and g.serialize() == save_before, "collapse persists only in settings")
	t.check(g.cam_rig._target.is_equal_approx(target), "collapse never shifts the camera target")
	hud.select_tab("craft", false)
	t.check(not hud.panel_collapsed and not g.settings.panel_collapsed, "opening a required page expands and persists panel")
	# Verify ownership and semantic structure; headless checks make no pixel claims.
	t.check(hud.tip.get_parent() == hud.tip_layer and hud.tip_layer.get_parent() == hud and hud.tip_layer.layer > hud.layer, "tooltip belongs to independent higher HUD canvas")
	await t.process_frame
	await t.process_frame
	var viewport_rect: Rect2 = hud.ui_rect()
	t.check(hud.inv_slots.all(func(slot): return viewport_rect.encloses(slot.get_global_rect())), "all rune inventory slots fit headless viewport geometry")
	t.check(hud.pages.craft.get_global_rect().encloses(hud.table.craft_btn.get_global_rect()), "craft action fits the unscrolled Craft page")
	t.check(hud.pages.craft.get_global_rect().encloses(hud.table.cancel_btn.get_global_rect()), "Cancel action fits the unscrolled Craft page")
	var craft_scrolls: Array = hud.pages.craft.find_children("*", "ScrollContainer", true, false)
	t.check(craft_scrolls.all(func(node): return node == hud.craft_ui.inv_scroll)
		and hud.merchant_panel.find_children("*", "ScrollContainer", true, false).is_empty(), "only the inventory can scroll inside Craft and Merchant")
	var rune_cards_ok: bool = not hud.shop_slots.is_empty()
	for card in hud.shop_slots.values():
		rune_cards_ok = rune_cards_ok and hud.merchant_panel.is_ancestor_of(card) and not hud.pages.craft.is_ancestor_of(card)
	t.check(rune_cards_ok, "mana rune shop descendants belong to merchant")
	var tower_cards_ok: bool = not hud.tower_shop_slots.is_empty()
	for card in hud.tower_shop_slots.values():
		tower_cards_ok = tower_cards_ok and hud.merchant_panel.singles.is_ancestor_of(card) and not card.type_label.visible
	t.check(tower_cards_ok, "stone tower cards belong to merchant without helper type subtitles")
	var tr = preload("res://ui/i18n.gd")
	var skin = preload("res://ui/merchant_skin.gd")
	var old_lang: String = tr.lang
	var body := {"rolls": {"attack": 1.05, "power": 1.02, "range_add": 0.36}}
	tr.load_lang("en")
	var en: String = skin.body_stats(body)
	tr.load_lang("tr")
	var turkish: String = skin.body_stats(body)
	t.check(en.contains("1.05") and en.contains("1.02") and en.contains("+0.36") and en.contains("×"), "English stats expose meaningful multipliers and signed range")
	t.check(turkish.contains("1,05") and turkish.contains("1,02") and turkish.contains("+0,36") and turkish.contains("×") and turkish != en, "Turkish stats use localized labels and decimals")
	tr.load_lang(old_lang if old_lang != "" else "en")
	for path in ["res://tests/ui/run_ui.gd", "res://tools/persona_bot.gd", "res://tools/econ_bot.gd"]:
		var source = load(path)
		t.check(source is GDScript and source.can_instantiate(), "runtime source parses without starting renderer or bot: " + path)
	for size in ["small", "mega"]:
		await _ui_pack(g, t, size)

func _ui_pack(g, t, size: String) -> void:
	var m = g.merchants
	var stage = g.hud.pack_stage
	g.armory.fill(null)
	m.castle.offers = [{"id": "ui_pack_" + size, "type": "pack", "pack": {"kind": "tower_any", "size": size, "quality": "common"}, "price": 80, "currency": "stones", "sold": false}]
	var stones: int = g.stones
	t.check(m.buy_offer("castle", "ui_pack_" + size), "UI reveal fixture purchase: " + size)
	stage.sync()
	var escrow: Dictionary = m.pending.duplicate(true)
	stage._select(0)
	stage._select(-1)
	t.check(stage.selected.is_empty() and m.pending == escrow, "unrevealed and invalid UI selections preserve paid pack: " + size)
	stage.request_close()
	t.check(stage.discard_question.visible and m.pending == escrow and g.serialize().merchants.pending == escrow, "close asks before discard and save retains paid escrow: " + size)
	stage.discard_question.hide()
	# Real tween callbacks populate the reveal gate; do not forge revealed indices. Nothing turns by itself (user 9 Dec
	# 2026): the player's Space press, fast-forwarded through the real flips.
	await t.create_timer(0.2).timeout
	t.check(stage.revealed == 0, "cards stay face down until turned: " + size)
	stage.finish_ritual()
	t.check(stage.revealed == stage.cards.size(), "real reveal animation opens every selectable card: " + size)
	var chosen := [m.pending.options[0].duplicate(true)]
	if size == "mega":
		chosen.append(m.pending.options[2].duplicate(true))
	stage._select(0)
	if size == "mega":
		t.check(stage.selected == [0] and m.pending == escrow and g.serialize().merchants.pending == escrow, "partial UI selection keeps paid escrow and saves options")
		stage._select(999)
		t.check(stage.selected == [0] and m.pending == escrow, "invalid index does not disturb partial selection")
		stage._select(2)
	t.check(not m.pending.is_empty(), "the last required selection does not deliver by itself: " + size)
	stage._resolve_selected()       # the gold Keep button
	t.check(m.pending.is_empty() and not stage.visible and g.stones == stones - 80, "Keep delivers the chosen cards without a second charge: " + size)
	for i in chosen.size():
		t.check(g.armory[i] == chosen[i].merged({"paid": 80 / chosen.size()}), "UI selected card arrives with its stake share: %s/%d" % [size, i])

func _output_bridge(t) -> void:
	var g = await t.fresh_game()
	t.context = "qol/legacy_bot_bridge"
	g.inventory.fill(null)
	t.craft_fixture(g)
	t.check(g.do_craft(), "bot bridge crafts directly into inventory")
	var item = g.inventory[0]
	var before: Dictionary = g.serialize()
	t.check(g.take_output() and g.serialize() == before, "old dev take_output acknowledges already delivered item without mutation")
	t.check(g.output_to_slot(5) and is_same(g.inventory[5], item) and g.inventory[0] == null, "old bot output_to_slot moves exact delivered item")
	g.inventory[2] = t.node("water")
	before = g.serialize()
	t.check(g.output_to_slot(2) and g.serialize() == before, "occupied old output destination acknowledges inventory placement")
	var tower = t.build(g)
	if tower != null:
		t.check(g.socket_output(tower) and is_same(tower.rune, item) and g.inventory[5] == null, "old bot socket_output equips inventory-delivered craft exactly once")
		before = g.serialize()
		t.check(not g.take_output() and not g.output_to_slot(6) and not g.socket_output(tower) and g.serialize() == before, "stale delivered reference cannot duplicate or move equipped craft")
	# An equal dictionary is not the same owned object, so cannot revive a stale cursor.
	g.inventory[5] = item.duplicate(true)
	t.check(not g.take_output(), "equal recipe cannot revive stale output reference")
