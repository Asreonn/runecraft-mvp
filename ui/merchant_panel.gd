extends Control
## Merchant content inside the shared v8 shell. No second panel or slide.
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const HW := preload("res://ui/hud_widgets.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
const Packs := preload("res://scripts/packs.gd")
const OfferCard := preload("res://ui/offer_card.gd")
const Towers := preload("res://scripts/towers.gd")
const PackView := preload("res://ui/pack_view.gd")
var hud
var merchant_id := "castle"
var is_open := false
var title: Label
var lifetime: Label
var singles: Control
var offers: GridContainer
var body_offers: GridContainer
var buttons: Dictionary = {}
var _stock_signature := ""
var _castle_sections: Array[Control] = []
var _contract_heading: Control
var recruit_button: Button
var _identity_icon: TextureRect
var _packs_section: Control
var product_sections: Dictionary = {}
var product_grids: Dictionary = {}
var _contents: VBoxContainer
var _prev: TextureButton
var _next: TextureButton
var _dots: HBoxContainer
var _title_clip: Control
var _shown_id := ""

func setup(h) -> void:
	hud = h
	name = "MerchantPanel"
	custom_minimum_size = Vector2(552, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list := VBoxContainer.new()
	_contents = list
	list.minimum_size_changed.connect(update_minimum_size)
	list.name = "MerchantContents"
	list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	list.add_theme_constant_override("separation", 14)
	add_child(list)
	# Discovered merchants share one header: ‹ Castle Merchant › with a pager. One merchant is shown at a time;
	# the top Merchant tab always returns to the castle (user, 2026-11-03).
	var header := HBoxContainer.new()
	header.name = "MerchantSelector"
	header.custom_minimum_size.y = 30
	header.add_theme_constant_override("separation", 6)
	_identity_icon = HW.icon("shop", 24)
	header.add_child(_identity_icon)
	_prev = _arrow(true)
	header.add_child(_prev)
	_title_clip = Control.new()
	_title_clip.name = "TitleSlide"
	_title_clip.clip_contents = true
	_title_clip.custom_minimum_size = Vector2(250, 30)
	_title_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_title_clip)
	title = S.label("", 18, V8.INK, "head")
	title.position = Vector2(0, -1)
	title.size = Vector2(250, 23)
	title.clip_text = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_clip.add_child(title)
	_dots = HBoxContainer.new()
	_dots.name = "Pager"
	_dots.position = Vector2(0, 22)
	_dots.size = Vector2(250, 8)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 5)
	_title_clip.add_child(_dots)
	_next = _arrow(false)
	header.add_child(_next)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)
	lifetime = S.label("", 11, V8.DIM)
	lifetime.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(lifetime)
	recruit_button = HW.btn(T.t("merchant_recruit"), "btn", Vector2(0, 28), "", func():
		hud.game.merchants.recruit(merchant_id)
		refresh())
	recruit_button.add_theme_font_size_override("font_size", 11)
	header.add_child(recruit_button)
	list.add_child(header)
	# runes first: they are bought most often (user, 2026-11-03)
	var runes: Control = hud.pages_ui.rune_shop()
	list.add_child(runes)
	_castle_sections.append(runes)
	var towers_section := VBoxContainer.new()
	towers_section.add_theme_constant_override("separation", 0)
	list.add_child(towers_section)
	_castle_sections.append(towers_section)
	var head := HW.title(T.t("v8_armory_tower"), 14)
	towers_section.add_child(head)
	singles = GridContainer.new()
	singles.name = "Towers3x2"
	singles.columns = 3
	singles.add_theme_constant_override("h_separation", 12)
	singles.add_theme_constant_override("v_separation", 12)
	towers_section.add_child(singles)
	for cls in Towers.data().classes:
		var item := {"tower": cls, "rarity": "common", "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}}
		var card := OfferCard.new()
		card.name = "class_" + str(cls)
		card.hud = hud
		card.setup(item, hud.game.tower_cost(), true)
		card.on_click = func(_dbl):
			var destination: int = hud.game.armory.find(null)
			if hud.game.buy_base_tower(cls):
				hud.animate_purchase(hud.game.armory[destination], card)
		card.tooltip_fn = func():
			var reason: String = hud.game.buy_base_tower_reason(cls)
			return M.body_tip(item) + ("\n" + T.t(reason) if reason != "" else "")
		hud.tower_shop_slots[cls] = card
		hud.tower_shop_prices[cls] = card.price_label
		singles.add_child(card)
	# Specialist sections use the same authoritative card face as the general store.
	for kind in ["rune", "body", "passive"]:
		var section := VBoxContainer.new()
		section.name = "MerchantSection_" + kind
		section.add_theme_constant_override("separation", 0)
		section.add_child(HW.title(T.t({"rune": "runes", "body": "merchant_singles", "passive": "merchant_passives"}[kind]), 14))
		var grid := GridContainer.new()
		grid.columns = 7 if kind == "rune" else 3
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		section.add_child(grid)
		list.add_child(section)
		product_sections[kind] = section
		product_grids[kind] = grid
	body_offers = product_grids.body
	_contract_heading = product_sections.body.get_child(0)
	var packs_section := VBoxContainer.new()
	_packs_section = packs_section
	packs_section.add_theme_constant_override("separation", 0)
	list.add_child(packs_section)
	packs_section.add_child(HW.title(T.t("merchant_packs"), 14))
	offers = GridContainer.new()
	offers.name = "Packs4"
	offers.columns = 4
	offers.add_theme_constant_override("h_separation", 12)
	offers.add_theme_constant_override("v_separation", 12)
	packs_section.add_child(offers)
	visibility_changed.connect(func(): if not visible: hud.hide_tip(hud.tip_owner))
	refresh()

func _arrow(back: bool) -> TextureButton:
	var arrow := TextureButton.new()
	arrow.name = "PrevMerchant" if back else "NextMerchant"
	arrow.texture_normal = V8.tex("icon_chev_right")
	arrow.flip_h = back
	arrow.ignore_texture_size = true
	arrow.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	arrow.custom_minimum_size = Vector2(24, 24)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.modulate = V8.INK
	arrow.mouse_entered.connect(func(): arrow.modulate = S.GOLD)
	arrow.mouse_exited.connect(func(): arrow.modulate = V8.INK)
	arrow.tooltip_text = T.t("merchant_prev" if back else "merchant_next")
	arrow.pressed.connect(func(): cycle(-1 if back else 1))
	return arrow


## Castle first, then every discovered merchant that is still here, in discovery order.
func merchant_ids() -> Array[String]:
	var ids: Array[String] = ["castle"]
	if hud == null or hud.game.merchants == null:
		return ids
	var ms = hud.game.merchants
	var found: Array = ms.traveling.keys().filter(func(id): return ms.active(str(id)))
	found.sort_custom(func(a, b):
		var wa := int(ms.traveling[a].discovered_wave)
		var wb := int(ms.traveling[b].discovered_wave)
		return wa < wb or wa == wb and str(a) < str(b))
	for id in found:
		ids.append(str(id))
	return ids


func cycle(step: int) -> void:
	var ids := merchant_ids()
	if ids.size() < 2:
		return
	show_merchant(ids[posmod(ids.find(merchant_id) + step, ids.size())], step)


func show_merchant(id: String, direction := 0) -> void:
	if id == merchant_id and _shown_id == id:
		return
	merchant_id = id
	_stock_signature = ""
	refresh()
	if direction != 0:
		title.position.x = 36.0 * signf(direction)
		title.modulate.a = 0.0
		var slide := create_tween().set_parallel(true)
		slide.tween_property(title, "position:x", 0.0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		slide.tween_property(title, "modulate:a", 1.0, 0.16)
		_contents.modulate.a = 0.55
		create_tween().tween_property(_contents, "modulate:a", 1.0, 0.18)
	hud._fit_panel()


func _title_for(id: String, ids: Array[String]) -> String:
	if id == "castle":
		return T.t("merchant_castle")
	var travel: Array = ids.filter(func(other): return other != "castle")
	var m: Dictionary = hud.game.merchants.traveling[id]
	var base: String = T.t(hud.game.merchants.identity(id).name_key) if m.has("archetype") else T.t("merchant_traveling")
	travel = travel.filter(func(other): return hud.game.merchants.traveling[other].get("archetype", "") == m.get("archetype", ""))
	return base if travel.size() < 2 else "%s %s" % [base, ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][mini(travel.find(id), 7)]]


func _sync_selector(ids: Array[String]) -> void:
	var many := ids.size() > 1
	_prev.visible = many
	_next.visible = many
	_dots.visible = many
	# a single merchant reads as a plain heading; with several, the name sits centred between the arrows
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if many else HORIZONTAL_ALIGNMENT_LEFT
	if _dots.get_child_count() != ids.size():
		for old in _dots.get_children():
			_dots.remove_child(old)
			old.queue_free()
		for i in ids.size():
			_dots.add_child(HW.tex_rect("vfx8_spark", Vector2(8, 8)))
	var at := ids.find(merchant_id)
	for i in _dots.get_child_count():
		_dots.get_child(i).modulate = S.GOLD if i == at else Color(S.TEXT_MUTED, 0.55)


func open_panel(id := "castle") -> void:
	hud.open_merchant(id)

func close_panel() -> void:
	hud.close_merchant()

func refresh() -> void:
	if hud == null or hud.game.merchants == null:
		return
	var ms = hud.game.merchants
	var ids := merchant_ids()
	if not ids.has(merchant_id):          # the merchant left: fall back to the castle
		merchant_id = "castle"
		_stock_signature = ""
	_shown_id = merchant_id
	title.text = _title_for(merchant_id, ids)
	_sync_selector(ids)
	var castle: bool = merchant_id == "castle"
	for section in _castle_sections:
		section.visible = castle
	var recruited: bool = ms.joined(merchant_id)
	recruit_button.visible = not castle and not recruited
	recruit_button.disabled = ms.recruit_reason(merchant_id) != ""
	_identity_icon.texture = V8.tex(str(ms.identity(merchant_id).icon))
	lifetime.text = T.t("v8_restock") if castle else T.t("merchant_restock_in", {"n": ms.restock_in(merchant_id)}) if recruited else ""
	var stock: Array = ms.offers_for(merchant_id)
	for kind in product_sections:
		product_sections[kind].visible = stock.any(func(o): return o.type == kind)
	_packs_section.visible = stock.any(func(o): return o.type == "pack")
	var signature := var_to_str([merchant_id, stock])
	if signature != _stock_signature:
		_stock_signature = signature
		for parent in [offers] + product_grids.values():
			for old in parent.get_children():
				parent.remove_child(old)
				old.queue_free()
		buttons.clear()
		for offer in stock:
			var id := str(offer.id)
			var button: Button
			if offer.type == "pack":
				var tablet := PackView.new()
				tablet.hud = hud
				tablet.setup(offer.pack, ms.price_for(merchant_id, id), Packs.data().sizes[offer.pack.size])
				tablet.currency = str(offer.currency)
				button = tablet
				offers.add_child(button)
			else:
				var card := OfferCard.new()
				card.hud = hud
				card.setup(offer.item, ms.price_for(merchant_id, id), false, str(offer.currency))
				button = card
				product_grids[str(offer.type)].add_child(button)
			button.pressed.connect(func():
				var destination: int = hud.game.inventory.find(null) if offer.type == "rune" else hud.game.armory.find(null)
				if ms.buy_offer(merchant_id, id):
					if offer.type != "pack":
						hud.animate_purchase(hud.game.inventory[destination] if offer.type == "rune" else hud.game.armory[destination], button)
					else:
						hud.flash_tab("craft")
					hud.pack_stage.sync()
					refresh())
			buttons[id] = button
	# Missing-currency counts change even while affordability remains false.
	for rune_card in hud.shop_slots.values():
		rune_card._sync()
	for cls in hud.tower_shop_slots:
		var reason: String = hud.game.buy_base_tower_reason(cls)
		var card = hud.tower_shop_slots[cls]
		if card.has_method("set_offer_state"):
			card.set_offer_state(false, _reason_text(reason, hud.game.tower_cost()))
	for offer in stock:
		var button: Button = buttons[str(offer.id)]
		var reason: String = ms.offer_reason(merchant_id, str(offer.id))
		button.card_face.set_price(ms.price_for(merchant_id, str(offer.id)))
		button.disabled = reason != ""
		if button.has_method("set_offer_state"):
			button.set_offer_state(bool(offer.sold), _reason_text(reason, ms.price_for(merchant_id, str(offer.id))) if not offer.sold else "")
		var text: String = M.pack_name(offer.pack) if offer.type == "pack" else (hud.tip_for(offer.item) if offer.type == "rune" else M.body_tip(offer.item) if offer.item.has("tower") else preload("res://ui/hud_towers.gd").passive_tip(offer.item))
		if reason != "":
			text += "\n" + T.t(reason)
		button.set("tooltip_fn", func(): return text)

func _reason_text(reason: String, cost: int) -> String:
	if reason == "merchant_mana":
		return T.t("v8_need_more", {"n": maxi(0, ceili(cost - hud.game.mana))})
	if reason == "merchant_stones":
		return T.t("v8_need_more", {"n": maxi(0, cost - hud.game.stones)})
	if reason == "merchant_pending": # short on the card; the tooltip keeps the full sentence
		return T.t("v8_pack_open")
	return T.t(reason) if reason != "" else ""

func _get_minimum_size() -> Vector2:
	return _contents.get_combined_minimum_size() if is_instance_valid(_contents) else Vector2(552, 0)
