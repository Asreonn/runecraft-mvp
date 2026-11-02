extends Control
## A right-side overlay. Camera targets and every other HUD anchor stay untouched.
const S := preload("res://ui/style.gd")
const UI := preload("res://ui/skin.gd")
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
var body_offers: VBoxContainer
var buttons: Dictionary = {}
var _stock_signature := ""
var _slide: Tween

func setup(h) -> void:
	hud = h
	name = "MerchantPanel"
	anchor_left = 1.0; anchor_right = 1.0
	anchor_top = 0.0; anchor_bottom = 1.0
	offset_left = 16; offset_right = M.WIDTH + 16
	offset_top = 68; offset_bottom = -16
	mouse_filter = Control.MOUSE_FILTER_STOP
	var art := PanelContainer.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.add_theme_stylebox_override("panel", M.panel_box())
	add_child(art)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 8)
	art.add_child(contents)
	var header := HBoxContainer.new()
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", M.header_box())
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.custom_minimum_size = Vector2(0, 56)
	title = S.label("", 18, S.TEXT, "head")
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate.add_child(title)
	header.add_child(plate)
	header.add_child(HW.btn("", "btn", Vector2(42, 42), "close", close_panel))
	contents.add_child(header)
	lifetime = S.label("", 13, S.GOLD)
	contents.add_child(lifetime)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contents.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	list.add_child(M.section(T.t("merchant_singles")))
	singles = VBoxContainer.new()
	singles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(singles)
	for cls in Towers.data().classes:
		var item := {"tower": cls, "rarity": "common", "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}}
		var card := OfferCard.new()
		card.name = "class_" + str(cls)
		card.hud = hud
		card.setup(item, hud.game.tower_cost(), true)
		card.on_click = func(_dbl):
			var before: Array = hud.game.armory.duplicate()
			if hud.game.buy_base_tower(cls):
				var bought: Dictionary = item
				for i in hud.game.armory.size():
					if before[i] == null and hud.game.armory[i] != null:
						bought = hud.game.armory[i]
						break
				hud.animate_purchase(bought, card)
		card.tooltip_fn = func():
			var reason: String = hud.game.buy_base_tower_reason(cls)
			return M.body_tip(item) + ("\n" + T.t(reason) if reason != "" else "")
		hud.tower_shop_slots[cls] = card
		hud.tower_shop_prices[cls] = card.price_label
		singles.add_child(card)
	body_offers = VBoxContainer.new()
	list.add_child(body_offers)
	list.add_child(M.section(T.t("merchant_packs")))
	offers = GridContainer.new()
	offers.columns = 2
	offers.add_theme_constant_override("h_separation", 12)
	offers.add_theme_constant_override("v_separation", 10)
	list.add_child(offers)
	visibility_changed.connect(func(): if not visible: hud.hide_tip(hud.tip_owner))

func open_panel(id := "castle") -> void:
	merchant_id = id
	is_open = true
	visible = true
	_stock_signature = ""
	refresh()
	_slide_to(-M.WIDTH - 16.0, -16.0)

func close_panel() -> void:
	is_open = false
	hud.hide_tip(hud.tip_owner)
	_slide_to(16.0, M.WIDTH + 16.0)

func _slide_to(left: float, right: float) -> void:
	if _slide != null and _slide.is_running():
		_slide.kill()
	_slide = create_tween().set_parallel(true)
	_slide.tween_property(self, "offset_left", left, M.SLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide.tween_property(self, "offset_right", right, M.SLIDE_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func refresh() -> void:
	if hud == null or hud.game.merchants == null:
		return
	var ms = hud.game.merchants
	title.text = T.t("merchant_castle" if merchant_id == "castle" else "merchant_traveling")
	singles.visible = merchant_id == "castle"
	lifetime.visible = merchant_id != "castle"
	if merchant_id != "castle":
		lifetime.text = T.t("merchant_leaves", {"n": ms.remaining_waves(merchant_id)})
	var stock: Array = ms.offers_for(merchant_id)
	var sig := var_to_str(stock)
	if sig != _stock_signature:
		_stock_signature = sig
		for parent in [offers, body_offers]:
			for old in parent.get_children():
				parent.remove_child(old)
				old.queue_free()
		buttons.clear()
		for offer in stock:
			var id := str(offer.id)
			var b: Button
			if offer.type == "pack":
				var tablet := PackView.new()
				tablet.hud = hud
				tablet.setup(offer.pack, int(offer.price), Packs.data().sizes[offer.pack.size])
				tablet.currency = str(offer.currency)
				b = tablet
				offers.add_child(b)
			else:
				var card := OfferCard.new()
				card.hud = hud
				card.setup(offer.item, int(offer.price))
				b = card
				body_offers.add_child(card)
			b.pressed.connect(func():
				var destination: int = hud.game.armory.find(null)
				if ms.buy_offer(merchant_id, id):
					if offer.type != "pack":
						hud.animate_purchase(hud.game.armory[destination], b)
					hud.pack_stage.sync()
					refresh())
			buttons[id] = b
	for offer in stock:
		var b: Button = buttons[str(offer.id)]
		var reason: String = ms.offer_reason(merchant_id, str(offer.id))
		b.disabled = reason != ""
		var tip := M.pack_name(offer.pack) if offer.type == "pack" else (M.body_tip(offer.item) if offer.item.has("tower") else preload("res://ui/hud_towers.gd").passive_tip(offer.item))
		tip += "\n" + T.t("merchant_price", {"n": int(offer.price), "currency": T.t("merchant_currency_" + str(offer.currency))})
		if reason != "":
			tip += "\n" + T.t(reason)
		b.set("tooltip_fn", func(): return tip)
		b.tooltip_text = ""
