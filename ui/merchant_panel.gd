extends Control
## Rune Language (Rün Dili) Merchant panel inside the 472px right panel (426px inner width).
## Matches summary_r8_2_tuccar.png (Rün Taciri) & summary_r8_8_kule_mimari.png (Kule Mimarı):
## - Header bar: [<-] icon-prev | pager dots | Cinzel merchant title | hourglass waves / level | [->] icon-next
## - Carved section headings: RÜNLER, KULELER, PAKETLER, ESERLER
## - 4-column grid of tall 100×146 purchase cards (card_v8.gd) scaling smoothly if Castle has many items
## - Bottom KATIL [stone cost] gold primary action button for traveling merchants.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const HW := preload("res://ui/hud_widgets.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
const UISkin := preload("res://ui/skin.gd")
const Pools := preload("res://scripts/merchant_pools.gd")
const Packs := preload("res://scripts/packs.gd")
const OfferCard := preload("res://ui/offer_card.gd")
const PackView := preload("res://ui/pack_view.gd")

const INNER_W := 426.0
## User 2026-11-22: "the merchant looks cramped" — cards a little smaller, clearly more air between and around them.
const H_GAP := 11   # HUD v3: 4 × 98 + 3 × 11 = 425 ≤ INNER_W
const V_GAP := 6
const CARD_TRIES := [98.0]   # HUD v3 (user 29 Nov): one fixed tile size, no shrink-to-fit

var hud
var merchant_id := "castle"
var is_open := false
var title: Label
var lifetime: Label
var singles: Control
var _v3_box: VBoxContainer
var _v3_sig := ""
var _v3_replace_pending: Dictionary = {}  # {merchant_id, product_id, name} when stall is full
var _v3_pulse_cards: Array[Control] = []
var _v3_pulse_t := 0.0
var offers: BoxContainer
var body_offers: GridContainer
var buttons: Dictionary = {}
var _stock_signature := ""
var _castle_sections: Array[Control] = []
var recruit_button: Button
var _recruit_holder: Control
var _recruit_pad: MarginContainer
var _bottom_spacer: Control
var _level_chip: Control
var _level_label: Label
var product_sections: Dictionary = {}
var product_grids: Dictionary = {}
var _contents: VBoxContainer
var _prev: Button
var _next: Button
var _dots: HBoxContainer
var _title_clip: Control
var _level_blocks: Array = []
var _awning: TextureRect
var _awning_spacer: Control
## Stall switcher (round 7, asrin 11 Dec): one joined control, a segment per open stall, in place of prev / next.
const STALL_ICON := {"castle": "castle", "rune_trader": "gem", "tower_architect": "hammer", "relic_dealer": "crown", "gambler": "scales"}
const SWITCH_MAX := 7
var _switch_row: Control
var _switch_track: Panel
var _switch_segs: Array[Button] = []
var _switch_sig := ""


## 30 Nov (user: "the awning must sit exactly on the panel's top geometry — now it looks thrown there"): the awning
## hangs inside the right panel's frame — 8 px in from its top and sides (clear of the 45° chamfers, the frame stays
## visible) — and the header starts just under it.
func _seat_awning() -> void:
	if _awning == null or hud == null or not is_instance_valid(hud.right_panel):
		return
	var frame: Rect2 = hud.right_panel.get_global_rect()
	_awning.global_position = frame.position + Vector2(8, 8)
	if _awning_spacer != null and _awning_spacer.get_parent() != null:
		var top: float = _awning_spacer.get_global_rect().position.y if _awning_spacer.visible else _contents.get_global_rect().position.y
		var need := (frame.position.y + 8.0 + 28.0 + 4.0) - top
		var sep := float(_contents.get_theme_constant("separation"))
		_awning_spacer.visible = need > 0.5
		_awning_spacer.custom_minimum_size.y = maxf(0.0, need - sep)
var _stall_pic: TextureRect

const STALLS := {"priest": "priest", "blacksmith": "blacksmith", "money_changer": "money_changer",
	"tower_merchant": "tower_architect", "rune_merchant": "rune_trader", "runesmith": "rune_trader", "charm_seller": "rune_trader", "castle": "castle", "tower_smith": "tower_architect",
	"smith": "tower_architect", "packer": "gambler", "keeper": "relic_dealer",
	"pack_trader": "gambler", "artifact_keeper": "relic_dealer", "rune_trader": "rune_trader",
	"tower_architect": "tower_architect", "relic_dealer": "relic_dealer", "gambler": "gambler"}


## The merchant's identity in the header: its own 3D stall render and the stall-coloured awning.
func _stall_kind(id: String) -> String:
	var kind := "castle"
	if id != "castle" and hud != null and hud.game != null:
		if preload("res://scripts/run_v3.gd").active(hud.game):
			var vm := _v3_find_merchant(id)
			if not vm.is_empty():
				kind = STALLS.get(str(vm.get("type", "")), "rune_trader")
		elif hud.game.merchants.traveling.has(id):
			kind = STALLS.get(str(hud.game.merchants.traveling[id].get("archetype", "")), "rune_trader")
	return kind


func _sync_stall(id: String) -> void:
	var kind := _stall_kind(id)
	# The v4 professions share the existing awning set but have individual GLBs.
	var awning := str({"priest": "relic_dealer", "blacksmith": "tower_architect", "money_changer": "rune_trader"}.get(kind, kind))
	if _awning != null:
		_awning.texture = preload("res://ui/f2d.gd").tex("hudv3.awning", awning)
	if _stall_pic != null:
		var portrait := preload("res://ui/f2d.gd").tex("render.stall64", kind)
		_stall_pic.texture = portrait if portrait != null else preload("res://ui/f2d.gd").tex("render.stall64", awning)
var _shown_id := ""
var _rune_catalogue: Control
var _tower_catalogue: Control
var _layout_signature := ""
var _owned_towers_sec: VBoxContainer
var _owned_towers_head
var _owned_towers_slots: Array = []
var _bag_dock_wrap: VBoxContainer
var mint_button: Button              # N10 Mint Licence: an exchange tile in the castle rune grid (ui/mint_offer.gd)
var _bag_secs: Dictionary = {}       # "rune"|"tower"|"artifact" -> {sec, head, slots, rows}


func setup(h) -> void:
	hud = h
	name = "MerchantPanel"
	custom_minimum_size = Vector2(INNER_W, 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var list := VBoxContainer.new()
	_contents = list
	list.minimum_size_changed.connect(update_minimum_size)
	list.name = "MerchantContents"
	list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	list.offset_left = 4.0
	list.offset_right = -4.0
	list.add_theme_constant_override("separation", 20)
	add_child(list)

	# Exact kit_v1.py:3062-3074 header bar:
	# [44×44 icon-prev] | recessed FIELD_LIT header well ([3 level blocks] TITLE [hourglass N]) | [44×44 icon-next]
	var header := HBoxContainer.new()
	header.name = "MerchantSelector"
	header.custom_minimum_size.y = 44
	header.add_theme_constant_override("separation", 8)

	# HUD v3 merchant header: the stall's striped awning across the panel top (factory hudv3.awning, stall colour),
	# then [stall render well][Eczar title + leaves chip][prev / next carved keys].
	var V3 := preload("res://ui/hudv3_parts.gd")
	_awning = preload("res://ui/f2d_controls.gd").picture(preload("res://ui/f2d.gd").tex("hudv3.awning", "castle"), Vector2(456, 28))
	_awning.name = "MerchantAwning"
	_awning.set_meta("decor_overflow", true)   # placed inside the right panel's frame (_seat_awning), not the page box
	add_child(_awning)
	_awning_spacer = Control.new()
	_awning_spacer.name = "AwningSpacer"
	_awning_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.custom_minimum_size.y = 64
	var stall_well := V3.well(Rect2(0, 0, 64, 64))
	stall_well.custom_minimum_size = Vector2(64, 64)
	header.add_child(stall_well)
	_stall_pic = preload("res://ui/f2d_controls.gd").picture(preload("res://ui/f2d.gd").tex("render.stall64", "castle"), Vector2(64, 64))
	_stall_pic.position = Vector2.ZERO      # 30 Nov: sits inside its well (it broke out into the awning)
	_stall_pic.set_meta("decor_overflow", true)   # the render breaks out of its well by design
	stall_well.add_child(_stall_pic)
	_prev = V3.key(Rect2(0, 0, 36, 36), "", "chev_l")
	_prev.pressed.connect(func(): cycle(-1))
	_prev.tooltip_text = T.t("merchant_prev")
	_prev.name = "PrevMerchant"
	_prev.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var well := PanelContainer.new()
	well.name = "MerchantHeaderWell"
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	well.custom_minimum_size = Vector2(0, 44)
	well.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	header.add_child(well)

	var wh := HBoxContainer.new()
	wh.add_theme_constant_override("separation", 8)
	wh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(wh)

	# Left inside well: 3 gold/dark level squares (kit_v1.py:3069-3070)
	_level_chip = HBoxContainer.new()
	_level_chip.name = "MerchantLevel"
	_level_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_level_chip.add_theme_constant_override("separation", 4)
	_level_blocks.clear()
	for i in 3:
		var blk := Panel.new()
		blk.custom_minimum_size = Vector2(10, 10)
		blk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blk.add_theme_stylebox_override("panel", RU.flat_box(Color("#363B52"), Color("#141520"), 2, Vector4.ZERO, 1))
		_level_chip.add_child(blk)
		_level_blocks.append(blk)
	_level_label = S.label("", 12, RU.INK, "bold")
	_level_label.visible = false
	_level_chip.add_child(_level_label)
	wh.add_child(_level_chip)

	_dots = HBoxContainer.new()
	_dots.name = "Pager"
	_dots.visible = false
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh.add_child(_dots)

	_title_clip = Control.new()
	_title_clip.name = "TitleSlide"
	_title_clip.clip_contents = true
	_title_clip.set_meta("audit_allow_clip", true)
	_title_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_clip.custom_minimum_size = Vector2(100, 34)
	_title_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wh.add_child(_title_clip)

	title = S.label("", 26, Color("#F4EEDC"), "head")
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.clip_text = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_clip.add_child(title)

	var time_box := HBoxContainer.new()
	time_box.name = "MerchantTimer"
	time_box.add_theme_constant_override("separation", 4)
	time_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hglass := RU.sigil_icon("hourglass", 16.0, Color("#F2C14E"), RU.GROOVE, 2.4)
	time_box.add_child(hglass)
	lifetime = S.label("", 15, Color("#E6E0CF"), "bold")
	lifetime.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time_box.add_child(lifetime)
	wh.add_child(time_box)

	header.add_child(_prev)
	_next = V3.key(Rect2(0, 0, 36, 36), "", "chev_r")
	_next.pressed.connect(func(): cycle(1))
	_next.tooltip_text = T.t("merchant_next")
	_next.name = "NextMerchant"
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_next)
	list.add_child(_awning_spacer)
	_switch_row = Control.new()
	_switch_row.name = "StallSwitcher"
	_switch_row.custom_minimum_size = Vector2(0, V3.SEG_H + V3.SEG_PAD * 2.0)
	_switch_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_switch_row.visible = false
	_switch_track = V3.segment_track("StallTrack", Vector2.ZERO, 1)
	_switch_row.add_child(_switch_track)
	list.add_child(_switch_row)
	list.add_child(header)

	# Four content categories (crisp vector staves, never black-background vfx__glyph PNGs)
	for kind in ["rune", "body", "artifact"]:
		var title_k := "runes" if kind == "rune" else ("merchant_artifacts" if kind == "artifact" else "v8_armory_tower")
		var glyph := "prism" if kind == "rune" else ("harvest" if kind == "artifact" else "sentinel")
		var section := _section(kind, title_k, glyph)
		list.add_child(section)

	product_grids.artifact = _grid(product_sections.artifact, "ArtifactOffers", 3)
	_rune_catalogue = hud.pages_ui.rune_shop()
	_rune_catalogue.get_child(0).hide()
	product_sections.rune.add_child(_rune_catalogue)
	_rune_catalogue.set_meta("catalogue_kind", "rune")
	_castle_sections.append(_rune_catalogue)
	product_grids.rune = _grid(product_sections.rune, "RuneSingles", 4)
	# N10 Mint Licence: one-way mana -> mana stone, drawn as one more tile in the castle rune grid (its last row has
	# free cells), so the castle panel keeps its height.
	mint_button = preload("res://ui/mint_offer.gd").new()
	mint_button.hud = hud
	mint_button.visible = false
	mint_button.pressed.connect(func():
		if hud.game.merchants.buy_offer("castle", "castle_mint_exchange"):
			hud.burst_at(mint_button.get_global_rect().get_center(), RU.GOLD)
			refresh())
	_rune_catalogue.get_node("MerchantRunes7").add_child(mint_button)

	_tower_catalogue = _grid(product_sections.body, "Towers3x2", 4)
	singles = _tower_catalogue
	singles.set_meta("catalogue_kind", "body")
	_castle_sections.append(singles)
	product_grids.body = _grid(product_sections.body, "TowerSingles", 4)
	body_offers = product_grids.body

	_v3_box = VBoxContainer.new()                     # run v3 bazaar (D3–D6): castle stall, chests, exchange, or travelling merchant page
	_v3_box.name = "BazaarV3"
	_v3_box.add_theme_constant_override("separation", 10)
	list.add_child(_v3_box)
	_v3_box.visible = preload("res://scripts/run_v3.gd").active(hud.game)   # old runs: no extra row in the layout
	var bodies: Array = [] if preload("res://scripts/run_v3.gd").active(hud.game) else preload("res://ui/hud_towers.gd").open_bodies(hud.game)
	for body_id in bodies:
		var item := {"tower": body_id, "grade": 1}
		var card := OfferCard.new()
		card.name = "body_" + body_id
		card.hud = hud
		card.setup(item, hud.game.castle_body_price(body_id, 1))
		card.on_click = func(_dbl):
			var destination: int = hud.game.armory.find(null)
			if hud.game.buy_body(body_id, 1):
				hud.animate_purchase(hud.game.armory[destination], card)
		card.tooltip_fn = func():
			var reason: String = hud.game.buy_body_reason(body_id, 1)
			return M.body_tip(item) + ("\n" + T.t(reason) if reason != "" else "")
		hud.tower_shop_slots[body_id] = card
		hud.tower_shop_prices[body_id] = card.price_label
		singles.add_child(card)

	offers = VBoxContainer.new()
	offers.name = "PackCategories"
	offers.add_theme_constant_override("separation", 10)
	list.add_child(offers)
	for kind in ["tower_pack", "rune_pack"]:
		var section := _section(kind, "merchant_" + kind + "s", "harvest")
		offers.add_child(section)
		product_grids[kind] = _grid(section, kind, 4)

	_bottom_spacer = Control.new()
	_bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(_bottom_spacer)

	# Round 6c Bag Dock (kit_v1.py:3149-3165): shows whole live player bag sections (Rünlerin / Kulelerin / Eserlerin)
	# whenever vertical room permits above KATIL — zero fake stock, zero half-empty voids on sparse merchants!
	_bag_dock_wrap = VBoxContainer.new()
	_bag_dock_wrap.name = "MerchantBagDock"
	_bag_dock_wrap.add_theme_constant_override("separation", 12)
	list.add_child(_bag_dock_wrap)
	var SlotCls := preload("res://ui/slot.gd")
	for spec in [
		["rune", "merchant_your_runes", "prism", 24],
		["tower", "merchant_your_towers", "sentinel", 16],
		["artifact", "merchant_your_artifacts", "harvest", 16],
	]:
		var bkind: String = spec[0]
		var sec := VBoxContainer.new()
		sec.name = "MerchantOwnedTowers" if bkind == "tower" else ("MerchantBag_" + bkind)
		sec.add_theme_constant_override("separation", 6)
		sec.visible = false
		var head = RU.section_head(T.t(spec[1]), "0 / %d" % int(spec[3]), spec[2], 15)
		sec.add_child(head)
		var bgrid := preload("res://ui/even_grid.gd").new()
		bgrid.columns = 8
		bgrid.gap = 6.0
		bgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sec.add_child(bgrid)
		var sls: Array = []
		for k in int(spec[3]):
			var sl = SlotCls.new(hud.game, "merchant_preview", k, Vector2(48, 48))
			sl.mouse_filter = Control.MOUSE_FILTER_PASS
			bgrid.add_child(sl)
			sls.append(sl)
		_bag_dock_wrap.add_child(sec)
		_bag_secs[bkind] = {"sec": sec, "head": head, "slots": sls, "cap": int(spec[3]), "title_key": spec[1], "est_h": 30.0 + float(int(spec[3]) / 8) * 54.0 - 6.0}
	_owned_towers_sec = _bag_secs["tower"].sec
	_owned_towers_head = _bag_secs["tower"].head
	_owned_towers_slots = _bag_secs["tower"].slots

	# Bottom centered KATIL [stone cost] button (exact 232×40 kit_v1.py:2971) with clean breathing room
	_recruit_pad = MarginContainer.new()
	_recruit_pad.add_theme_constant_override("margin_top", 4)
	_recruit_pad.add_theme_constant_override("margin_bottom", 4)
	_recruit_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recruit_holder = HBoxContainer.new()
	_recruit_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	recruit_button = RU.action_cost_button(T.t("merchant_join"), "12", "rune/resource__icon__mana-stone", "gold", Vector2(232, 40), func():
		hud.game.merchants.recruit(merchant_id)
		refresh())
	_recruit_holder.add_child(recruit_button)
	_recruit_pad.add_child(_recruit_holder)
	list.add_child(_recruit_pad)

	resized.connect(_layout_stock)
	visibility_changed.connect(func():
		if not visible:
			hud.hide_tip(hud.tip_owner)
			if not hud.game.structures.is_open() and (hud.game.intros == null or not hud.game.intros.holding()):
				hud.game.merchants.leave(merchant_id))
	refresh()


func _section(kind: String, title_key: String, glyph := "prism") -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = "MerchantSection_" + kind
	section.set_meta("title_key", title_key)
	section.add_theme_constant_override("separation", 6)
	var head = RU.section_head(T.t(title_key), "", glyph, 15)
	head.name = "RuneHead"
	section.add_child(head)
	# Hidden label alias for legacy tests/tools reading Heading
	var heading := HW.title(T.t(title_key), 14)
	heading.name = "Heading"
	heading.visible = false
	section.add_child(heading)
	product_sections[kind] = section
	return section


func _grid(section: Control, grid_name: String, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = grid_name
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", H_GAP)
	grid.add_theme_constant_override("v_separation", V_GAP)
	section.add_child(grid)
	return grid


func pack_cards() -> Array:
	return _live(product_grids.tower_pack) + _live(product_grids.rune_pack)


func _live(grid: Node) -> Array:
	return grid.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())


func visible_sections() -> Array[String]:
	var result: Array[String] = []
	for kind in ["rune", "body", "tower_pack", "rune_pack", "artifact"]:
		if product_sections[kind].visible:
			result.append(kind)
	return result


func _layout_stock() -> void:
	if hud == null or product_grids.is_empty() or offers == null:
		return
	var rune_grid: GridContainer = _rune_catalogue.get_node("MerchantRunes7")
	# Exact 4-column × 100×150 Rune Language card grid (kit_v1.py:offer_grid & card_s);
	# Castle uses 5 columns when >8 runes so every card fits cleanly without scrolling.
	rune_grid.columns = 4
	rune_grid.add_theme_constant_override("h_separation", H_GAP)
	rune_grid.add_theme_constant_override("v_separation", V_GAP)
	singles.columns = 4
	singles.add_theme_constant_override("h_separation", H_GAP)
	singles.add_theme_constant_override("v_separation", V_GAP)
	for g in [product_grids.rune, product_grids.body, product_grids.tower_pack, product_grids.rune_pack]:
		g.columns = 4
		g.add_theme_constant_override("h_separation", H_GAP)
		g.add_theme_constant_override("v_separation", V_GAP)
	var shop: Control = hud.pages.shop
	var room: float = hud.ui_rect().size.y - V8.PANEL_TOP - 24.0 - shop.offset_top + shop.offset_bottom
	# Measure offers cleanly BEFORE attaching Round 6c bag dock sections so offers keep full 100×150 card scale
	if _bag_dock_wrap != null:
		for k in _bag_secs:
			_bag_secs[k].sec.visible = false
		_bag_dock_wrap.visible = false
	var width: float = CARD_TRIES[0]
	for w in CARD_TRIES:
		width = w
		var gap: float = float(rune_grid.get_theme_constant("h_separation"))
		var rw: float = minf(w, floorf((INNER_W - gap * (rune_grid.columns - 1)) / rune_grid.columns))
		_size_cards(w, rw)
		if _contents.get_combined_minimum_size().y <= room:
			break
	# Older stock pages use the roomy 20 px spacing when possible. Keep the awning's clearance
	# in the measurement and use the existing 6 px compact gap if the switcher makes the page too tall.
	if not preload("res://scripts/run_v3.gd").active(hud.game):
		_contents.add_theme_constant_override("separation", 20)
		_seat_awning()
		if _contents.get_combined_minimum_size().y > room:
			_contents.add_theme_constant_override("separation", 6)
			_seat_awning()
	set_meta("card_width", width)
	_sync_bag_dock(room)
	_clamp_width.call_deferred()
	hud._fit_panel.call_deferred()


func _size_cards(w: float, rune_w := -1.0) -> void:
	var rw := w if rune_w < 0.0 else rune_w
	for g in [product_grids.rune, product_grids.body, product_grids.tower_pack, product_grids.rune_pack, singles]:
		var items := _live(g)
		if items.is_empty(): continue
		for card in items:
			var face: Control = card.get("card_face")
			if face == null: continue
			var natural: Vector2 = face.base_size
			var s: Vector2 = (natural * (w / natural.x)).round()
			card.custom_minimum_size = s
			card.size = s
			face.custom_minimum_size = s
	for rcard in _live(_rune_catalogue.get_node("MerchantRunes7")):
		var v: Control = rcard.get("visual")
		if v == null: continue
		var natural: Vector2 = v.base_size
		var s: Vector2 = (natural * (rw / natural.x)).round()
		rcard.custom_minimum_size = s
		rcard.size = s
		v.custom_minimum_size = s


func _sync_bag_dock(room: float) -> void:
	if _bag_dock_wrap == null or hud == null or hud.game == null:
		return
	# N7 (user play-test, 29 Nov: "tüccar ekranında alttaki kuleler görünüyor — kaldır") + merchant v3: the merchant shows
	# only its stock; the player's own runes / towers / artifacts live in the Craft panel.
	for k in _bag_secs:
		_bag_secs[k].sec.visible = false
	_bag_dock_wrap.visible = false
	if true:
		return
	var castle := merchant_id == "castle"
	var order: Array = []
	if castle:
		order = ["tower", "rune"]
	elif product_sections.body.visible or product_sections.tower_pack.visible:
		order = ["tower", "rune", "artifact"]
	elif product_sections.artifact.visible:
		order = ["artifact", "rune", "tower"]
	else:
		order = ["rune", "tower", "artifact"]
	# Hide all sections first, measure exact base height of header + offers + bottom button
	for k in _bag_secs:
		_bag_secs[k].sec.visible = false
	_bag_dock_wrap.visible = false
	var base_h := _contents.get_combined_minimum_size().y
	var used := base_h
	var shown_any := false
	for idx in order.size():
		var k: String = order[idx]
		var info: Dictionary = _bag_secs[k]
		var add_h: float = float(info.est_h) + 12.0
		if used + add_h <= room - 4.0:
			_bag_dock_wrap.move_child(info.sec, idx)
			info.sec.visible = true
			_populate_bag_section(k, info)
			used += add_h
			shown_any = true
		else:
			break
	_bag_dock_wrap.visible = shown_any


func _populate_bag_section(bkind: String, info: Dictionary) -> void:
	var g = hud.game
	var slots: Array = info.slots
	var head = info.head
	var title_txt := T.t(str(info.title_key))
	if bkind == "rune":
		var used := 0
		for r in g.inventory:
			if r != null: used += 1
		var cap: int = mini(slots.size(), g.inventory.size())
		head.set_values(title_txt, "%d / %d" % [used, slots.size()])
		for k in slots.size():
			var sl = slots[k]
			var item = g.inventory[k] if k < cap else null
			sl.locked = k >= cap
			sl.set_node(item)
			sl.tooltip_fn = (func(): return hud.tips.tip_for(item)) if item != null else Callable()
	elif bkind == "tower":
		var owned_list: Array = []
		for item in g.armory:
			if item != null and item.has("tower"):
				owned_list.append(item)
		var open_cap: int = maxi(owned_list.size(), g.armory_limit("tower"))
		head.set_values(title_txt, "%d / 16" % owned_list.size())
		for k in slots.size():
			var sl = slots[k]
			if k < owned_list.size():
				var item_ref = owned_list[k]
				sl.locked = false
				sl.set_node(item_ref)
				sl.tooltip_fn = func(): return hud.tips.tip_for(item_ref)
			else:
				sl.locked = k >= open_cap
				sl.set_node(null)
				sl.tooltip_fn = Callable()
	elif bkind == "artifact":
		var owned_ids: Array = g.artifacts.ids() if g.artifacts != null else []
		var open_cap: int = g.artifacts.slot_limit() if g.artifacts != null else 8
		head.set_values(title_txt, "%d / 16" % owned_ids.size())
		for k in slots.size():
			var sl = slots[k]
			if k < owned_ids.size():
				var aid := str(owned_ids[k])
				sl.locked = false
				sl.set_node({"artifact": aid})
				sl.tooltip_fn = func(): return g.artifacts.tooltip(aid)
			else:
				sl.locked = k >= open_cap
				sl.set_node(null)
				sl.tooltip_fn = Callable()


func _fit_title() -> void:
	if title == null:
		return
	var font := title.get_theme_font("font")
	var avail := maxf(_title_clip.size.x, 168.0) - 4.0
	var fs := 19
	while fs > 12 and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > avail:
		fs -= 1
	title.add_theme_font_size_override("font_size", fs)


func _clamp_width() -> void:
	if is_instance_valid(_contents):
		var w: float = maxf(200.0, (size.x if size.x > 0.0 else INNER_W) - 8.0)
		_contents.position.x = 4.0
		_contents.size = Vector2(w, maxf(size.y, _contents.get_combined_minimum_size().y))
		offers.size.x = w


func merchant_ids() -> Array[String]:
	var ids: Array[String] = ["castle"]
	if hud == null or hud.game.merchants == null:
		return ids
	if preload("res://scripts/run_v3.gd").active(hud.game):
		for m: Dictionary in hud.game.merchants.v3_merchants():
			ids.append(str(m.id))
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


func _v3_find_merchant(id: String) -> Dictionary:
	if hud == null or hud.game == null or hud.game.merchants == null:
		return {}
	for m: Dictionary in hud.game.merchants.v3_merchants():
		if str(m.get("id", "")) == id:
			return m
	return {}


func v3_in_replace_mode() -> bool:
	return not _v3_replace_pending.is_empty()


func v3_cancel_replace() -> void:
	if _v3_replace_pending.is_empty():
		return
	_v3_replace_pending.clear()
	_v3_sig = ""
	refresh()


func v3_enter_replace(mid: String, pid: String, prod_name: String) -> void:
	_v3_replace_pending = {"merchant_id": mid, "product_id": pid, "name": prod_name}
	_v3_sig = ""
	if merchant_id != "castle":
		show_merchant("castle", -1)
	else:
		refresh()


func _process(dt: float) -> void:
	if _v3_pulse_cards.is_empty():
		set_process(false)
		return
	_v3_pulse_t += dt
	var glow := 0.5 + 0.5 * sin(_v3_pulse_t * 5.2)
	var tint := Color(1.0 + 0.22 * glow, 1.0 + 0.14 * glow, 1.0 - 0.08 * glow, 1.0)
	for c in _v3_pulse_cards:
		if is_instance_valid(c):
			c.modulate = tint


func cycle(step: int) -> void:
	var ids := merchant_ids()
	if ids.size() < 2:
		return
	show_merchant(ids[posmod(ids.find(merchant_id) + step, ids.size())], step)


func show_merchant(id: String, direction := 0) -> void:
	if id == merchant_id and _shown_id == id:
		if direction == 0: preload("res://ui/ui_motion.gd").open(_contents, false)
		return
	if merchant_id != id: hud.game.merchants.leave(merchant_id)
	merchant_id = id
	_stock_signature = ""
	refresh()
	preload("res://ui/ui_motion.gd").open(_contents, direction != 0)
	hud._fit_panel()


func _title_for(id: String, ids: Array[String]) -> String:
	if id == "castle":
		return T.t("merchant_castle")
	if preload("res://scripts/run_v3.gd").active(hud.game):
		var vm := _v3_find_merchant(id)
		return T.t(str(vm.get("name_key", "merchant_traveling"))) if not vm.is_empty() else T.t("merchant_traveling")
	var travel: Array = ids.filter(func(other): return other != "castle")
	var m: Dictionary = hud.game.merchants.traveling[id]
	var base: String = T.t(hud.game.merchants.identity(id).name_key) if m.has("archetype") else T.t("merchant_traveling")
	travel = travel.filter(func(other): return hud.game.merchants.traveling[other].get("archetype", "") == m.get("archetype", ""))
	return base if travel.size() < 2 else "%s %s" % [base, ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][mini(travel.find(id), 7)]]


func _sync_selector(ids: Array[String]) -> void:
	var many := ids.size() > 1
	_prev.disabled = not many
	_next.disabled = not many
	_sync_switcher(ids)
	if _dots.get_child_count() != ids.size():
		for old in _dots.get_children():
			_dots.remove_child(old)
			old.queue_free()
		for i in ids.size():
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(7, 7)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_dots.add_child(pip)
	var at := ids.find(merchant_id)
	for i in _dots.get_child_count():
		_dots.get_child(i).color = RU.GOLD if i == at else Color("#4A4F66")


func _sync_switcher(ids: Array[String]) -> void:
	if _switch_track == null:
		return
	var V3 := preload("res://ui/hudv3_parts.gd")
	var fits := ids.size() <= SWITCH_MAX
	_prev.visible = not fits        # the carved keys only come back when there are more stalls than segments
	_next.visible = not fits
	var sig := ",".join(ids) + "|" + T.lang
	if sig != _switch_sig:
		_switch_sig = sig
		for old in _switch_track.get_children():
			_switch_track.remove_child(old)
			old.queue_free()
		_switch_segs.clear()
		var n := mini(ids.size(), SWITCH_MAX)
		for i in n:
			var id: String = ids[i]
			var b := V3.segment(i, "", str(STALL_ICON.get(_stall_kind(id), "gem")))
			b.name = "Stall_" + id
			b.tooltip_text = _title_for(id, ids)
			b.pressed.connect(func() -> void:
				var order := merchant_ids()
				show_merchant(id, signi(order.find(id) - order.find(merchant_id))))
			_switch_track.add_child(b)
			_switch_segs.append(b)
		_switch_track.size = V3.segment_track_size(maxi(1, n))
		_switch_track.position = Vector2(roundf((INNER_W - _switch_track.size.x) * 0.5), 0.0)
	_switch_row.visible = ids.size() > 1
	for i in _switch_segs.size():
		V3.set_active(_switch_segs[i], i < ids.size() and ids[i] == merchant_id)


## Run v3 merchant (Claude design D3–D6, 2026-12-09):
## - Castle page: Runes (existing 4-col grid) → Castle Stall (4-col CardV8 cards + dim empty slots + hover "−" badge +
##   pulsing replace mode when full) → Chests (3-col 2D Factory merchant.chest cards) → Exchange bar at the bottom.
## - Travelling merchant page: own header/awning/portrait + 2-col wide cards with explicit "Buy" + "Add to stall" buttons.
## - No castle repair (H22), no text-glyph buttons (▣ ♥ ⇄), no right-click-only actions, no scrollbars.
func _v3_rebuild() -> void:
	var g = hud.game
	if _v3_box == null or not preload("res://scripts/run_v3.gd").active(g):
		return
	var sig := JSON.stringify([merchant_id, g.merchants.v3_catalogue(), g.merchants.v3_showcase(), g.merchants.v3_merchants(),
		g.merchants.v3_capacity(), g.stones, roundi(g.mana), _v3_replace_pending, T.lang])
	if sig == _v3_sig:
		return
	_v3_sig = sig
	_v3_pulse_cards.clear()
	set_process(false)
	for c in _v3_box.get_children():
		_v3_box.remove_child(c)
		c.queue_free()
	if merchant_id == "castle":
		_v3_build_castle_page(g)
	else:
		_v3_build_travel_page(g, _v3_find_merchant(merchant_id))


func _v3_build_castle_page(g) -> void:
	var V3 := preload("res://ui/hudv3_parts.gd")
	var Kit := preload("res://ui/f2d.gd")
	var Tokens := preload("res://ui/tokens.gd")
	var cat: Array = g.merchants.v3_catalogue()
	# v4: the castle towers have 8 places (4 at the start, one more each new map), MERCHANTS_V4 §1
	var cap: int = int(preload("res://scripts/bazaar_v3.gd").config().castle.tower_limit)
	var stall_items: Array = []
	var pack_lines: Array = []
	var exchange_line: Dictionary = {}
	var occupied_count := 0
	for line: Dictionary in cat:
		var ltype := str(line.get("type", ""))
		var item: Dictionary = line.get("item", {})
		if ltype == "exchange":
			exchange_line = line
			occupied_count += 1
			continue
		if ltype == "consumable" and str(item.get("kind", "")) == "castle_repair":
			continue  # H22: castle repair removed
		occupied_count += 1
		if ltype == "pack":
			pack_lines.append(line)
		else:
			stall_items.append(line)

	# In-place replace banner when stall is full (D3)
	if not _v3_replace_pending.is_empty():
		var rep_bar := PanelContainer.new()
		rep_bar.name = "ReplaceModeBanner"
		rep_bar.add_theme_stylebox_override("panel", Kit.box("hudv3.toast", "warning"))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		rep_bar.add_child(rh)
		var rlbl := S.label(T.t("bz3_replace_banner", {"name": str(_v3_replace_pending.get("name", ""))}), 13, Tokens.color("color.gold.100"), "bold")
		rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rlbl.clip_text = true
		rlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rh.add_child(rlbl)
		var rx := V3.close_button(v3_cancel_replace, T.t("close"))
		rx.name = "ReplaceCancelX"
		rx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rh.add_child(rx)
		_v3_box.add_child(rep_bar)

	# 1) Castle Stall (Towers / stall products) — 4 columns, CardV8 tile face + dim empty slots
	var rune_count := 0
	if _rune_catalogue != null:
		var rg: Node = _rune_catalogue.get_node_or_null("MerchantRunes7")
		if rg != null:
			for rc in rg.get_children():
				if rc.visible and rc != mint_button:
					rune_count += 1
	var rune_rows := ceili(float(rune_count) / 4.0)
	var empty_slots := maxi(0, cap - occupied_count)
	var max_cells := 8 if (hud.ui_rect().size.y <= 1120.0) else 12
	var shown_empty := mini(empty_slots, maxi(0, max_cells - stall_items.size()))
	var stall_rows := ceili(float(stall_items.size() + shown_empty) / 4.0)
	var replacing := not _v3_replace_pending.is_empty()
	var compact_chests := rune_rows >= 3 or (rune_rows >= 2 and (stall_rows >= 2 or replacing))
	var compact_stall := rune_rows >= 4 or (rune_rows >= 3 and stall_rows >= 2)
	if is_instance_valid(_contents):
		_contents.add_theme_constant_override("separation", 6 if compact_stall else 10)
	_v3_box.add_theme_constant_override("separation", 6 if compact_stall else 8)

	var stall_head = RU.section_head(T.t("bz4_castle_towers"), "%d / %d" % [occupied_count, cap], "sentinel", 14 if compact_stall else 15)
	stall_head.name = "StallHead"
	_v3_box.add_child(stall_head)
	var stall_grid := GridContainer.new()
	stall_grid.name = "V3StallGrid"
	stall_grid.columns = 4
	stall_grid.add_theme_constant_override("h_separation", H_GAP)
	stall_grid.add_theme_constant_override("v_separation", 4 if compact_stall else V_GAP)
	_v3_box.add_child(stall_grid)

	for line: Dictionary in stall_items:
		var card := _v3_stall_card(g, line, replacing, compact_stall)
		stall_grid.add_child(card)
		if replacing:
			_v3_pulse_cards.append(card)

	# Empty stall capacity shown as dim empty card frames (never overflow panel: cap empty cards cleanly)
	for _ei in shown_empty:
		stall_grid.add_child(_v3_empty_slot_card(compact_stall))

	# 2) Chests section (3 columns, height 134 px = same as rune cards per D4.4; compact row on overflow per D4.6)
	var chests: Array = []
	for i in g.merchants.v3_showcase().size():
		var sc: Dictionary = g.merchants.v3_showcase()[i]
		if bool(sc.get("sold", false)):
			continue
		chests.append({"source": "showcase", "index": i, "data": sc})
	for line: Dictionary in pack_lines:
		chests.append({"source": "line", "line": line})

	if not chests.is_empty():
		var chest_head = RU.section_head(T.t("bz3_chests_title"), "", "harvest", 14 if compact_stall else 15)
		chest_head.name = "ChestsHead"
		_v3_box.add_child(chest_head)
		var chest_grid := GridContainer.new()
		chest_grid.name = "V3ChestsGrid"
		chest_grid.columns = 3
		chest_grid.add_theme_constant_override("h_separation", 12)
		chest_grid.add_theme_constant_override("v_separation", 6)
		_v3_box.add_child(chest_grid)
		# D4.6: keep chests on one row (up to 3) if vertical space is tight so nothing scrolls
		var max_chests := 3 if (compact_chests or stall_items.size() + shown_empty > 4) else 6
		for ci in mini(chests.size(), max_chests):
			var entry: Dictionary = chests[ci]
			var cc := _v3_chest_card(g, entry, replacing and entry.source == "line", compact_chests)
			chest_grid.add_child(cc)
			if replacing and entry.source == "line":
				_v3_pulse_cards.append(cc)

	# 3) Exchange row at the bottom of the Castle Stall page (D3: out of the grid!)
	if not exchange_line.is_empty():
		_v3_box.add_child(_v3_exchange_row(g, exchange_line))

	if not _v3_pulse_cards.is_empty():
		_v3_pulse_t = 0.0
		set_process(true)


func _v3_stall_card(g, line: Dictionary, replacing: bool, compact := false) -> Control:
	var Kit := preload("res://ui/f2d.gd")
	var Tokens := preload("res://ui/tokens.gd")
	var id := str(line.get("id", ""))
	var ltype := str(line.get("type", ""))
	var item: Dictionary = line.get("item", {})
	var price := int(line.get("price", 0))
	var currency := str(line.get("currency", "stones"))
	var stock := int(line.get("stock", 1))
	# stock -1 = unlimited (castle towers, bazaar_v3 catalogue); only 0 is sold out.
	var sold_out := stock == 0
	var poor := (int(g.stones) < price) if currency == "stones" else (float(g.mana) < float(price))
	var card_h := 82.0 if compact else 134.0

	var holder := Control.new()
	holder.name = "StallCard_" + id
	holder.custom_minimum_size = Vector2(98, card_h)
	holder.size = Vector2(98, card_h)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS

	var card: Control
	if compact and (item.has("tower") or item.has("rune")):
		# D4.6 overflow compact card (nine-sliced 1:1 hudv3.tile, never scaled)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.disabled = (sold_out or poor) and not replacing
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var fstate := "sold" if sold_out else ("selected" if replacing else ("hover" if st == "hover" else "default"))
			var sb := StyleBoxTexture.new()
			sb.texture = Kit.tex("hudv3.tile", fstate)
			for side in 4:
				sb.set_texture_margin(side, 12.0)
			sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
			sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
			btn.add_theme_stylebox_override(st, sb)
		RU.attach_button_fx(btn)
		var slot_ic := preload("res://ui/card_v8.gd").TowerOfferSlot.new()
		slot_ic.offer = item
		slot_ic.position = Vector2(29, 5)
		slot_ic.size = Vector2(40, 40)
		slot_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(slot_ic)
		var nm := S.label(_v3_name(item, ltype), 11, Tokens.color("color.bone.50"), "bold")
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.position = Vector2(4, 46)
		nm.size = Vector2(90, 14)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(nm)
		var pl := Label.new()
		pl.text = RU.upper_tr(T.t("v8_sold")) if sold_out else RU.fmt_int(price)
		pl.add_theme_font_override("font", Tokens.font("batch_d.type.number"))
		pl.add_theme_font_size_override("font_size", 13)
		pl.add_theme_color_override("font_color", Tokens.color("color.red.300") if (poor and not sold_out) else (Tokens.color("color.text.manastone") if currency == "stones" else Tokens.color("color.text.mana")))
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.position = Vector2(6, 61)
		pl.size = Vector2(86, 16)
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(pl)
		btn.mouse_entered.connect(func():
			if item.has("tower"):
				hud.tips.show_body_tip(item, btn)
			else:
				hud.show_tip(hud.tip_for(item), btn))
		btn.mouse_exited.connect(func(): hud.hide_tip(btn))
		btn.pressed.connect(func():
			if replacing:
				_v3_commit_replace(g, id)
				return
			var dest: int = g.armory.find(null) if item.has("tower") else g.first_free_inv()
			if g.merchants.v3_buy_line(id):
				var delivered = (g.armory[dest] if item.has("tower") else g.inventory[dest]) if dest >= 0 else null
				if delivered != null:
					hud.animate_purchase(delivered, btn)
				refresh())
		card = btn
	elif item.has("tower") or item.has("rune"):
		var oc := OfferCard.new()
		oc.hud = hud
		oc.setup(item, price, false, currency)
		oc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var reason := ""
		if not replacing:
			if sold_out:
				oc.set_offer_state(true)
			elif poor:
				reason = _reason_text("merchant_stones" if currency == "stones" else "merchant_mana", price)
				oc.set_offer_state(false, reason)
		else:
			oc.card_face.set_selected(true)
		oc.on_click = func(_dbl):
			if replacing:
				_v3_commit_replace(g, id)
				return
			var dest: int = g.armory.find(null) if item.has("tower") else g.first_free_inv()
			if g.merchants.v3_buy_line(id):
				var delivered = (g.armory[dest] if item.has("tower") else g.inventory[dest]) if dest >= 0 else null
				if delivered != null:
					hud.animate_purchase(delivered, oc)
				refresh()
		if item.has("rune"):
			oc.tooltip_fn = func(): return hud.tip_for(item)
		card = oc
	else:
		# Non-tower/non-rune stall line (e.g. graft coupon or artifact)
		var btn := _v3_misc_card(g, item, ltype, price, currency, sold_out, poor, replacing, func():
			if replacing:
				_v3_commit_replace(g, id)
				return
			if g.merchants.v3_buy_line(id):
				hud.flash_tab("craft")
				refresh())
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card = btn
	holder.add_child(card)

	return holder


func _v3_empty_slot_card(compact := false) -> Control:
	var Kit := preload("res://ui/f2d.gd")
	var h := 82.0 if compact else 134.0
	var slot := Control.new()
	slot.name = "EmptyStallSlot"
	slot.custom_minimum_size = Vector2(98, h)
	slot.size = Vector2(98, h)
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := Panel.new()
	var sb := StyleBoxTexture.new()
	sb.texture = Kit.tex("hudv3.tile", "default")
	for side in 4:
		sb.set_texture_margin(side, 12.0)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	frame.add_theme_stylebox_override("panel", sb)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.modulate = Color(1.0, 1.0, 1.0, 0.28)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(frame)
	slot.mouse_entered.connect(func(): hud.show_tip(T.t("bz3_empty_slot"), slot))
	slot.mouse_exited.connect(func(): hud.hide_tip(slot))
	return slot


func _v3_chest_meta(item_or_sc: Dictionary) -> Dictionary:
	var raw_kind := str(item_or_sc.get("kind", "body"))
	var kind := "rune" if raw_kind == "rune" else ("artifact" if raw_kind == "artifact" else "tower")
	var raw_sz := str(item_or_sc.get("size", "small"))
	var tier := "mega" if raw_sz == "mega" else ("big" if raw_sz in ["large", "big"] else "small")
	var bazaar := preload("res://scripts/bazaar_v3.gd")
	var spec: Dictionary = bazaar.pack_definition(raw_kind, raw_sz)
	var rarity := str(item_or_sc.get("rarity", spec.get("rarity", "common")))
	if not M.QUALITIES.has(rarity):
		rarity = "common"
	var shown := int(item_or_sc.get("shown", spec.get("shown", 4)))
	var kept := int(item_or_sc.get("kept", spec.get("kept", 1)))
	var curse_chance: float = bazaar.pack_curse_chance(spec, raw_sz)
	var band: PackedStringArray = []
	var weights: Dictionary = spec.get("rarity_weights", {})
	for quality in M.QUALITIES:
		if float(weights.get(quality, 0)) > 0.0:
			band.append(T.t("rarity_" + quality))
	var tex_state := "%s_%s_%s" % [kind, tier, rarity]
	var render_state := "%s_%s" % [kind, {"small": "s", "big": "l", "mega": "m"}.get(tier, "s")]   # 3D chests v4
	var chest_name := T.t({"rune": "bz3_chest_rune", "artifact": "bz3_chest_artifact",
		"gamble": "bz4_gamble_name"}.get(raw_kind, "bz3_chest_tower"))
	return {"kind": kind, "tier": tier, "rarity": rarity, "shown": shown, "kept": kept,
		"curse_chance": curse_chance, "band": band, "tex_state": tex_state, "render_state": render_state, "name": chest_name}


func _v3_chest_tip(meta: Dictionary) -> String:
	var Tokens := preload("res://ui/tokens.gd")
	var rcol := M.colour(str(meta.rarity)).to_html(false)
	var out := "[font_size=%d][b][i][color=#%s]%s[/color][/i][/b][/font_size]" % [
		Tokens.font_size("card_title"), Tokens.color("color.bone.50").to_html(false), str(meta.name)]
	out += "\n" + T.t("bz3_chest_pick", {"shown": int(meta.shown), "kept": int(meta.kept)})
	if not meta.band.is_empty():
		out += " · [color=#%s]%s[/color]" % [
			rcol, T.t("bz3_chest_min_rarity", {"band": " / ".join(meta.band)})]
	if float(meta.curse_chance) > 0.0:
		out += "\n[color=#FF9EA8]%s[/color]" % T.t("bz3_chest_curse", {"pct": roundi(float(meta.curse_chance) * 100.0)})
	return out


func _v3_chest_card(g, entry: Dictionary, replacing: bool, compact := false) -> Control:
	var Kit := preload("res://ui/f2d.gd")
	var Tokens := preload("res://ui/tokens.gd")
	var is_line := str(entry.source) == "line"
	var src: Dictionary = entry.line.item if is_line else entry.data
	var price := int(entry.line.price) if is_line else int(entry.data.get("price", 0))
	var currency := str(entry.line.get("currency", "stones")) if is_line else "stones"
	var sold_out := (int(entry.line.get("stock", 1)) == 0) if is_line else bool(entry.data.get("sold", false))
	var poor := (int(g.stones) < price) if currency == "stones" else (float(g.mana) < float(price))
	var meta := _v3_chest_meta(src)
	var card_h := 58.0 if compact else 134.0

	var holder := Control.new()
	holder.name = "ChestCard_" + str(meta.tex_state)
	holder.custom_minimum_size = Vector2(134, card_h)
	holder.size = Vector2(134, card_h)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.disabled = (sold_out or poor) and not replacing
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var fstate := "sold" if sold_out else ("selected" if replacing else ("hover" if st == "hover" else "default"))
		var sb := StyleBoxTexture.new()
		sb.texture = Kit.tex("hudv3.tile", fstate)
		for side in 4:
			sb.set_texture_margin(side, 12.0)
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		btn.add_theme_stylebox_override(st, sb)
	RU.attach_button_fx(btn)
	holder.add_child(btn)

	# user 9 Dec 2026: the chest's own 3D render (chests v4, 56 px published 1:1 — never scaled)
	var ctex := Kit.tex("render.chest56", str(meta.render_state))
	var csz := Kit.size("render.chest56", str(meta.render_state))
	var pic := TextureRect.new()
	pic.name = "ChestArt"
	pic.texture = ctex
	pic.stretch_mode = TextureRect.STRETCH_KEEP
	pic.size = csz
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(pic)

	if compact:
		pic.position = Vector2(6.0, roundf((card_h - csz.y) * 0.5))
		var rx := 6.0 + csz.x + 4.0
		var rw := maxf(46.0, 128.0 - rx)
		var nm := S.label(str(meta.name), 11, Tokens.color("color.bone.50"), "bold")
		nm.position = Vector2(rx, 8)
		nm.size = Vector2(rw, 16)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(nm)
		var sub := S.label("%d→%d" % [int(meta.shown), int(meta.kept)], 10, Tokens.color("color.text.secondary"), "medium")
		sub.position = Vector2(rx, 24)
		sub.size = Vector2(rw, 14)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sub)
		var pl := Label.new()
		pl.text = RU.upper_tr(T.t("v8_sold")) if sold_out else RU.fmt_int(price)
		pl.add_theme_font_override("font", Tokens.font("batch_d.type.number"))
		pl.add_theme_font_size_override("font_size", 13)
		pl.add_theme_color_override("font_color", Tokens.color("color.red.300") if (poor and not sold_out) else Tokens.color("color.text.manastone"))
		pl.position = Vector2(rx, 38)
		pl.size = Vector2(rw, 16)
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(pl)
	else:
		pic.position = Vector2(roundf((134.0 - csz.x) * 0.5), roundf(34.0 - csz.y * 0.5))
		# round 7 (asrin 11 Dec): the chest sits in a soft glow of its rarity (factory hudv3.loot_glow, 1:1)
		if str(meta.rarity) != "common":
			var glow := TextureRect.new()
			glow.name = "ChestGlow"
			glow.texture = Kit.tex("hudv3.loot_glow", "tile_" + str(meta.rarity))
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			glow.set_meta("decor_overflow", true)
			if glow.texture != null:
				glow.size = glow.texture.get_size()
				glow.position = (pic.position + csz * 0.5 - glow.size * 0.5).round()
			btn.add_child(glow)
			btn.move_child(glow, pic.get_index())
		# Name
		var nm := S.label(str(meta.name), 13, Tokens.color("color.bone.50"), "bold")
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.position = Vector2(6, 62)
		nm.size = Vector2(122, 18)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(nm)

		# Content line ("4 kart → 1 seç")
		var sub := S.label(T.t("bz3_chest_pick", {"shown": int(meta.shown), "kept": int(meta.kept)}), 11, Tokens.color("color.text.secondary"), "medium")
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.position = Vector2(6, 80)
		sub.size = Vector2(122, 16)
		sub.clip_text = true
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sub)

		# Price well (hudv3.price)
		var pbg := Panel.new()
		pbg.position = Vector2(16, 102)
		pbg.size = Vector2(102, 26)
		pbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pbg.add_theme_stylebox_override("panel", Kit.box("hudv3.price", "poor" if (poor and not sold_out) else "default"))
		btn.add_child(pbg)
		var cic := TextureRect.new()
		cic.texture = UISkin.tex("rune/resource__icon__mana-stone" if currency == "stones" else "rune/resource__icon__mana")
		cic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cic.position = Vector2(8, 4)
		cic.size = Vector2(18, 18)
		cic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pbg.add_child(cic)
		var pl := Label.new()
		pl.text = RU.upper_tr(T.t("v8_sold")) if sold_out else RU.fmt_int(price)
		pl.add_theme_font_override("font", Tokens.font("batch_d.type.number"))
		pl.add_theme_font_size_override("font_size", 15)
		pl.add_theme_color_override("font_color", Tokens.color("color.red.300") if (poor and not sold_out) else Tokens.color("color.text.manastone"))
		pl.position = Vector2(28, 0)
		pl.size = Vector2(66, 26)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pbg.add_child(pl)

	btn.mouse_entered.connect(func(): hud.show_tip(_v3_chest_tip(meta), btn))
	btn.mouse_exited.connect(func(): hud.hide_tip(btn))
	btn.pressed.connect(func():
		if replacing and is_line:
			_v3_commit_replace(g, str(entry.line.id))
			return
		if is_line:
			if g.merchants.v3_buy_line(str(entry.line.id)):
				hud.pack_stage.sync()
				refresh()
		else:
			var res: Dictionary = g.merchants.v3_buy_showcase(int(entry.index))
			if bool(res.get("ok", false)):
				hud.pack_stage.sync()
				refresh())

	return holder


func _v3_misc_card(g, item: Dictionary, ltype: String, price: int, currency: String, sold_out: bool, poor: bool,
		replacing: bool, on_press: Callable) -> Button:
	var Kit := preload("res://ui/f2d.gd")
	var Tokens := preload("res://ui/tokens.gd")
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(98, 134)
	btn.disabled = (sold_out or poor) and not replacing
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var fstate := "sold" if sold_out else ("selected" if replacing else ("hover" if st == "hover" else "default"))
		var sb := StyleBoxTexture.new()
		sb.texture = Kit.tex("hudv3.tile", fstate)
		for side in 4:
			sb.set_texture_margin(side, 12.0)
		btn.add_theme_stylebox_override(st, sb)
	RU.attach_button_fx(btn)
	var icon_tex: Texture2D
	var tip_str := _v3_name(item, ltype)
	if item.has("artifact"):
		var aid := str(item.artifact)
		var adef: Dictionary = preload("res://scripts/artifacts.gd").catalog().get(aid, {})
		var rs := preload("res://ui/relic_socket.gd").new()
		rs.position = Vector2(21, 14)
		rs.size = Vector2(56, 56)
		rs.setup(str(adef.get("rarity", "common")), preload("res://ui/skin.gd").tex(str(adef.get("icon", "icon_lock"))))
		rs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(rs)
		tip_str = g.artifacts.tooltip(aid)
	else:
		icon_tex = Kit.icon_tight("ui", "scales" if ltype == "exchange" else "hammer", Tokens.color("color.gold.200"), 2)
		var ic := TextureRect.new()
		ic.texture = icon_tex
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.position = Vector2(29, 24)
		ic.size = Vector2(40, 40)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ic)
	var nm := S.label(_v3_name(item, ltype), 12, Tokens.color("color.bone.50"), "bold")
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.position = Vector2(5, 78)
	nm.size = Vector2(88, 20)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(nm)
	var pbg := Panel.new()
	pbg.position = Vector2(6, 102)
	pbg.size = Vector2(86, 26)
	pbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbg.add_theme_stylebox_override("panel", Kit.box("hudv3.price", "poor" if (poor and not sold_out) else "default"))
	btn.add_child(pbg)
	var cic := TextureRect.new()
	cic.texture = UISkin.tex("rune/resource__icon__mana-stone" if currency == "stones" else "rune/resource__icon__mana")
	cic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cic.position = Vector2(6, 4)
	cic.size = Vector2(18, 18)
	cic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbg.add_child(cic)
	var pl := Label.new()
	pl.text = RU.upper_tr(T.t("v8_sold")) if sold_out else RU.fmt_int(price)
	pl.add_theme_font_override("font", Tokens.font("batch_d.type.number"))
	pl.add_theme_font_size_override("font_size", 15)
	pl.add_theme_color_override("font_color", Tokens.color("color.red.300") if (poor and not sold_out) else Tokens.color("color.text.manastone" if currency == "stones" else "color.text.mana"))
	pl.position = Vector2(26, 0)
	pl.size = Vector2(53, 26)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbg.add_child(pl)
	btn.mouse_entered.connect(func(): hud.show_tip(tip_str, btn))
	btn.mouse_exited.connect(func(): hud.hide_tip(btn))
	btn.pressed.connect(on_press)
	return btn


func _v3_exchange_row(g, exchange_line: Dictionary) -> Control:
	var V3 := preload("res://ui/hudv3_parts.gd")
	var Kit := preload("res://ui/f2d.gd")
	var Tokens := preload("res://ui/tokens.gd")
	var ex_id := str(exchange_line.get("id", ""))
	var mana_cost := int(exchange_line.get("price", 14))
	var stones_out := int(preload("res://scripts/bazaar_v3.gd").cfg().get("prices", {}).get("exchange", {}).get("stones_out", 1))
	var has_stock := int(exchange_line.get("stock", 1)) != 0
	var can_buy := has_stock and float(g.mana) >= float(mana_cost)

	var bar := PanelContainer.new()
	bar.name = "V3ExchangeRow"
	bar.add_theme_stylebox_override("panel", Kit.box("hudv3.well"))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hb)

	var m_ic := TextureRect.new()
	m_ic.texture = UISkin.tex("rune/resource__icon__mana")
	m_ic.custom_minimum_size = Vector2(18, 18)
	m_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(m_ic)
	hb.add_child(S.label(RU.fmt_int(mana_cost), 15, Tokens.color("color.text.mana") if can_buy else Tokens.color("color.red.300"), "bold"))
	hb.add_child(S.label("→", 15, Tokens.color("color.text.secondary"), "bold"))
	var s_ic := TextureRect.new()
	s_ic.texture = UISkin.tex("rune/resource__icon__mana-stone")
	s_ic.custom_minimum_size = Vector2(18, 18)
	s_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	s_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(s_ic)
	hb.add_child(S.label(RU.fmt_int(stones_out), 15, Tokens.color("color.text.manastone"), "bold"))

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)

	var btn := V3.button(T.t("bz3_exchange_btn"), "secondary", Vector2(104, 32))
	btn.name = "V3ExchangeBtn"
	btn.add_theme_font_size_override("font_size", 14)
	btn.disabled = not can_buy
	btn.pressed.connect(func():
		var ok: bool = g.merchants.v3_exchange() if g.merchants.has_method("v3_exchange") else g.merchants.v3_buy_line(ex_id)
		if ok:
			hud.burst_at(btn.get_global_rect().get_center(), RU.GOLD)
			_v3_sig = ""
			refresh())
	hb.add_child(btn)
	return bar


func _v3_build_travel_page(g, m: Dictionary) -> void:
	if m.is_empty():
		return
	_v3_box.add_child(_v4_merchant_head(g, m))
	var grid := GridContainer.new()
	grid.name = "V3TravelGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	_v3_box.add_child(grid)
	for p: Dictionary in m.get("products", []):
		if str(p.get("line_type", "")) == "consumable" and str(p.get("item", {}).get("kind", "")) == "castle_repair":
			continue  # H22: castle repair removed
		grid.add_child(_v3_travel_card(g, m, p))


## Merchants v4 (MERCHANTS_V4 §2): the merchant's own trait, and "Add to castle" for the whole merchant (a resident stays,
## restocks every map and sells without the visitor premium). A full castle asks which resident leaves.
func _v4_merchant_head(g, m: Dictionary) -> Control:
	var V3 := preload("res://ui/hudv3_parts.gd")
	var Tokens := preload("res://ui/tokens.gd")
	var mid := str(m.get("id", ""))
	var row := HBoxContainer.new()
	row.name = "V4MerchantHead"
	row.add_theme_constant_override("separation", 8)
	var trait_txt := ""
	if int(m.get("rate", 0)) > 0:
		trait_txt = T.t("bz4_rate", {"n": int(m.rate)})
	elif int(m.get("heal", 0)) > 0:
		trait_txt = T.t("bz4_heal_name", {"n": int(m.heal)})
	var lbl := S.label(trait_txt, 13, Tokens.color("color.gold.100"), "bold")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	if bool(m.get("resident", false)):
		row.add_child(S.label(T.t("bz4_resident"), 13, Tokens.color("color.bone.50"), "bold"))
		return row
	# User 13 Dec 2026: no "add to castle" before the faith tree opens a castle place, and no add (no replace
	# prompt either) while every place is taken.
	var cap := int(g.merchants.v3_capacity())
	if cap <= 0:
		return row
	var residents: int = g.merchants.v3_merchants().filter(func(r): return bool(r.get("resident", false))).size()
	var price := int(m.get("open_price", 0))
	var btn := V3.button("%s · %s" % [T.t("bz4_add_castle"), T.t("bz3_free") if price <= 0 else RU.fmt_int(price)], "secondary", Vector2(0, 30))
	btn.name = "V4AddCastle"
	btn.icon = null if price <= 0 else UISkin.tex("rune/resource__icon__mana-stone")
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	btn.expand_icon = true
	btn.add_theme_constant_override("icon_max_width", 14)
	btn.disabled = int(g.stones) < price or residents >= cap
	btn.pressed.connect(func():
		g.merchants.v3_add_to_castle(mid)
		_v3_sig = ""
		refresh())
	row.add_child(btn)
	if str(_v3_replace_pending.get("merchant_id", "")) != mid:
		return row
	var box := VBoxContainer.new()
	box.add_child(row)
	box.add_child(S.label(T.t("bz4_replace_pick", {"name": T.t(str(m.get("name_key", "")))}), 12, Tokens.color("color.gold.100"), "bold"))
	var pick := HBoxContainer.new()
	pick.add_theme_constant_override("separation", 6)
	for r: Dictionary in g.merchants.v3_merchants():
		if not bool(r.get("resident", false)):
			continue
		var rid := str(r.id)
		var b := V3.button(T.t(str(r.get("name_key", ""))), "secondary", Vector2(0, 28))
		b.name = "V4Replace_" + rid
		b.pressed.connect(func():
			g.merchants.v3_add_to_castle(mid, rid)
			_v3_replace_pending.clear()
			_v3_sig = ""
			refresh())
		pick.add_child(b)
	pick.add_child(V3.close_button(v3_cancel_replace, T.t("close")))
	box.add_child(pick)
	return box


func _v3_travel_card(g, m: Dictionary, p: Dictionary) -> Control:
	var V3 := preload("res://ui/hudv3_parts.gd")
	var Kit := preload("res://ui/f2d.gd")
	var Tokens := preload("res://ui/tokens.gd")
	var mid := str(m.get("id", ""))
	var pid := str(p.get("id", ""))
	var ltype := str(p.get("line_type", ""))
	var item: Dictionary = p.get("item", {})
	var buy_price := int(p.get("buy_price", 0))
	var open_price := int(p.get("open_price", 0))
	var currency := str(p.get("currency", "stones"))
	var sold := bool(p.get("sold", false))
	var opened := bool(p.get("opened", false))
	var once_only := true                      # v4: merchants, not products, are added to the castle (_v4_merchant_head)

	var card := PanelContainer.new()
	card.name = "TravelProduct_" + pid
	card.custom_minimum_size = Vector2(204, 152)
	var sb: StyleBox = Kit.box("hudv3.well").duplicate()
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		sb.set_content_margin(side, 10.0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		sb.set_content_margin(side, 8.0)
	card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	# Top visual + title/meta row (hover opens full D6 tower card / rich tooltip)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	vb.add_child(top)

	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(64, 60)
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(icon_box)

	var title_txt := _v3_name(item, ltype)
	var sub_txt := ""
	var sub_col := Tokens.color("color.text.secondary")
	var tip_cb: Callable

	if item.has("tower"):
		var slot := preload("res://ui/card_v8.gd").TowerOfferSlot.new()
		slot.offer = item
		slot.position = Vector2(2, 0)
		slot.size = Vector2(60, 60)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_box.add_child(slot)
		var rar := preload("res://scripts/bodies.gd").rarity(str(item.tower)) if preload("res://scripts/towers.gd").is_v2_body(item) else str(item.get("rarity", "common"))
		sub_txt = "%s · G%d" % [T.t("rarity_" + rar), int(item.get("grade", 1))]
		sub_col = M.colour(rar)
		tip_cb = func(): hud.tips.show_body_tip(item, top)
	elif item.has("rune"):
		var rg := clampi(int(item.get("grade", 1)), 1, 5)
		var rbg := TextureRect.new()
		rbg.texture = V8.tex("rune/slot__inventory__empty")
		rbg.position = Vector2(2, 0)
		rbg.size = Vector2(60, 60)
		rbg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_box.add_child(rbg)
		var rpic := TextureRect.new()
		rpic.texture = V8.tex("rune_%s_g%d" % [str(item.rune), rg])
		rpic.position = Vector2(8, 6)
		rpic.size = Vector2(48, 48)
		rpic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		rpic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_box.add_child(rpic)
		sub_txt = "G%d" % rg
		tip_cb = func(): hud.show_tip(hud.tip_for(item), top)
	elif ltype == "pack":
		var meta := _v3_chest_meta(item)
		title_txt = str(meta.name)
		sub_txt = T.t("bz3_chest_pick", {"shown": int(meta.shown), "kept": int(meta.kept)})
		sub_col = M.colour(str(meta.rarity))
		var csz := Kit.size("render.chest56", str(meta.render_state))
		var cpic := TextureRect.new()
		cpic.texture = Kit.tex("render.chest56", str(meta.render_state))
		cpic.stretch_mode = TextureRect.STRETCH_KEEP
		cpic.position = Vector2(roundf((64.0 - csz.x) * 0.5), roundf((60.0 - csz.y) * 0.5))
		cpic.size = csz
		cpic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_box.add_child(cpic)
		tip_cb = func(): hud.show_tip(_v3_chest_tip(meta), top)
	elif item.has("artifact"):
		var aid := str(item.artifact)
		var adef: Dictionary = preload("res://scripts/artifacts.gd").catalog().get(aid, {})
		var arar := str(adef.get("rarity", "common"))
		var rs := preload("res://ui/relic_socket.gd").new()
		rs.position = Vector2(5, 3)
		rs.size = Vector2(54, 54)
		rs.setup(arar, preload("res://ui/skin.gd").tex(str(adef.get("icon", "icon_lock"))))
		rs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_box.add_child(rs)
		sub_txt = T.t("rarity_" + arar)
		sub_col = M.colour(arar)
		tip_cb = func(): hud.show_tip(g.artifacts.tooltip(aid), top)
	else:
		var ic := TextureRect.new()
		ic.texture = Kit.icon_tight("ui", "hammer", Tokens.color("color.gold.200"), 2)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.position = Vector2(12, 10)
		ic.size = Vector2(40, 40)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_box.add_child(ic)
		tip_cb = func(): hud.show_tip(title_txt, top)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 2)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(text_col)
	var nm := S.label(title_txt, 14, Tokens.color("color.bone.50"), "bold")
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text_col.add_child(nm)
	if sub_txt != "":
		var sl := S.label(sub_txt, 11, sub_col, "bold")
		sl.clip_text = true
		sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text_col.add_child(sl)

	top.mouse_entered.connect(func(): if tip_cb.is_valid(): tip_cb.call())
	top.mouse_exited.connect(func(): hud.hide_tip(top))

	# Two explicit action buttons (D3: "Al · 18" gold + "Tezgâha ekle · 30" stone; no hidden right-click)
	var buy_afford := (int(g.stones) >= buy_price) if currency == "stones" else (float(g.mana) >= float(buy_price))
	var buy_btn := V3.button(RU.upper_tr(T.t("v8_sold")) if sold else ("%s · %s" % [T.t("bz3_buy"), RU.fmt_int(buy_price)]), "primary", Vector2(0, 30))
	buy_btn.name = "TravelBuy"
	buy_btn.add_theme_font_size_override("font_size", 13)
	buy_btn.icon = null if sold else UISkin.tex("rune/resource__icon__mana-stone" if currency == "stones" else "rune/resource__icon__mana")
	buy_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	buy_btn.expand_icon = true
	buy_btn.add_theme_constant_override("icon_max_width", 14)
	buy_btn.disabled = sold or not buy_afford
	buy_btn.pressed.connect(func():
		var dest: int = g.armory.find(null) if item.has("tower") else g.first_free_inv()
		if g.merchants.v3_buy_once(mid, pid):
			if ltype == "pack":
				hud.pack_stage.sync()
			elif dest >= 0 and (item.has("tower") or item.has("rune")):
				var delivered = g.armory[dest] if item.has("tower") else g.inventory[dest]
				if delivered != null:
					hud.animate_purchase(delivered, buy_btn)
			_v3_sig = ""
			refresh())
	vb.add_child(buy_btn)

	if not once_only:
		var add_afford := int(g.stones) >= open_price
		var add_txt := T.t("bz3_in_stall") if opened else ("%s · %s" % [T.t("bz3_add_to_stall"), T.t("bz3_free") if open_price <= 0 else RU.fmt_int(open_price)])
		var add_btn := V3.button(add_txt, "secondary", Vector2(0, 30))
		add_btn.name = "TravelAddStall"
		add_btn.add_theme_font_size_override("font_size", 12)
		add_btn.icon = null if opened or open_price <= 0 else UISkin.tex("rune/resource__icon__mana-stone")
		add_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_btn.expand_icon = true
		add_btn.add_theme_constant_override("icon_max_width", 14)
		add_btn.disabled = opened or not add_afford
		add_btn.pressed.connect(func():
			var res: Dictionary
			if g.merchants.has_method("v3_add_to_stall"):
				res = g.merchants.v3_add_to_stall(mid, pid)
			else:
				res = g.merchants.v3_open_trade(mid, pid)
			if bool(res.get("need_replace", false)) or bool(res.get("need_remove", false)):
				v3_enter_replace(mid, pid, title_txt)
			else:
				_v3_sig = ""
				refresh())
		vb.add_child(add_btn)
	return card


func _v3_commit_replace(g, replace_line_id: String) -> void:
	if _v3_replace_pending.is_empty():
		return
	var mid := str(_v3_replace_pending.get("merchant_id", ""))
	var pid := str(_v3_replace_pending.get("product_id", ""))
	if g.merchants.has_method("v3_add_to_stall"):
		g.merchants.v3_add_to_stall(mid, pid, replace_line_id)
	else:
		if g.merchants.v3_remove_line(replace_line_id):
			g.merchants.v3_open_trade(mid, pid)
	_v3_replace_pending.clear()
	_v3_sig = ""
	refresh()


func _v3_name(item: Dictionary, line_type: String) -> String:
	if item.has("tower"): return preload("res://ui/hud_towers.gd").body_name(str(item.tower))
	if item.has("artifact"): return T.t("artifact_%s_name" % str(item.artifact))
	if item.has("rune"): return T.rune_name(str(item.rune)) + " G%d" % int(item.get("grade", 1))
	match line_type:
		"pack":
			match str(item.get("kind", "body")):
				"rune": return T.t("bz3_chest_rune")
				"artifact": return T.t("bz3_chest_artifact")
				"gamble": return T.t("bz4_gamble_name")
			return T.t("bz3_chest_tower")
		"exchange": return T.t("bz4_exchange_name", {"n": int(item.get("rate", 0))}) if item.has("rate") else T.t("bz3_exchange_name")
		"heal": return T.t("bz4_heal_name", {"n": int(item.get("amount", 0))})
		"dismantle": return T.t("bz4_dismantle_name")
		"consumable": return T.t("bz3_%s_name" % str(item.get("kind", "")))
	return line_type


func refresh() -> void:
	_seat_awning.call_deferred()
	if hud == null or hud.game.merchants == null:
		return
	var ms = hud.game.merchants
	var ids := merchant_ids()
	if not ids.has(merchant_id):
		merchant_id = "castle"
		_stock_signature = ""
	_shown_id = merchant_id
	_sync_stall(merchant_id)
	title.text = _title_for(merchant_id, ids)
	_fit_title()
	_sync_selector(ids)

	var castle: bool = merchant_id == "castle"
	if preload("res://scripts/run_v3.gd").active(hud.game):
		_contents.add_theme_constant_override("separation", 10)
		_recruit_holder.visible = false
		recruit_button.visible = false
		_recruit_pad.hide()
		_bottom_spacer.hide()
		_level_chip.visible = false
		lifetime.get_parent().visible = false
		product_sections.rune.visible = castle
		_rune_catalogue.visible = castle
		product_grids.rune.visible = false
		product_sections.body.visible = false
		product_sections.artifact.visible = false
		offers.visible = false
		mint_button.visible = false
		_v3_box.visible = true
		_v3_rebuild()
		_layout_stock()
		_layout_stock.call_deferred()
		if castle:
			for rune_card in hud.shop_slots.values():
				rune_card._sync()
		return
	_v3_box.visible = false
	for section in _castle_sections:
		section.visible = castle and str(section.get_meta("catalogue_kind", "")) in Pools.definition("castle").catalogue
	var recruited: bool = ms.joined(merchant_id)
	var show_recruit: bool = not castle and not recruited and not ms.is_keeper(merchant_id)
	_recruit_holder.visible = show_recruit
	recruit_button.visible = show_recruit
	# The empty pad/spacer must not take panel height (castle fit at 1080p): they only exist to seat the recruit button.
	_recruit_pad.visible = show_recruit
	_bottom_spacer.visible = show_recruit
	var recruit_why: String = ms.recruit_reason(merchant_id)
	RU.update_cost_button(recruit_button, T.t("merchant_join"), str(ms.recruit_cost()), true, recruit_why != "")
	recruit_button.tooltip_text = T.t(recruit_why, {"n": ms.host_limit()}) if recruit_why != "" else ""

	var v2_ident: Dictionary = ms.traveling.get(merchant_id, {}).get("v2", {}) if merchant_id != "castle" else {}
	_level_chip.visible = not castle and v2_ident is Dictionary and not v2_ident.is_empty()
	if _level_chip.visible:
		var rarity: String = str(v2_ident.get("rarity", "common"))
		var lvl: int = clampi(int(v2_ident.get("level", 1)), 1, 5)
		var lit_blocks: int = clampi(lvl, 1, 3)
		for bi in _level_blocks.size():
			var b: Panel = _level_blocks[bi]
			b.add_theme_stylebox_override("panel", RU.flat_box(RU.GOLD if bi < lit_blocks else Color("#1D2030"), Color("#141520"), 2, Vector4.ZERO, 1))
		_level_label.text = T.t("merchant_level", {"n": lvl})
	var waves_left: int = ms.remaining_waves(merchant_id) if not castle and not recruited else 0
	var restock: int = ms.restock_in(merchant_id) if recruited else 0
	if ms.is_keeper(merchant_id):
		lifetime.text = T.t("merchant_keeper_short")
		lifetime.tooltip_text = T.t("merchant_keeper_line", {"n": waves_left})
	elif castle:
		lifetime.text = ""
		lifetime.tooltip_text = ""
	elif recruited:
		lifetime.text = str(restock)
		lifetime.tooltip_text = T.t("merchant_restock_in", {"n": restock})
	else:
		lifetime.text = str(waves_left)
		lifetime.tooltip_text = T.t("merchant_leaves", {"n": waves_left})
	lifetime.get_parent().visible = lifetime.text != ""

	var stock: Array = ms.offers_for(merchant_id)
	for kind in product_sections:
		var tk := str(product_sections[kind].get_meta("title_key"))
		product_sections[kind].get_node("Heading").text = T.t(tk)
		product_sections[kind].get_node("RuneHead").set_values(T.t(tk))
		product_sections[kind].visible = (castle and kind in Pools.definition("castle").catalogue) or stock.any(func(o): return Pools.section_for(o) == kind)
	for kind in product_grids:
		product_grids[kind].visible = stock.any(func(o): return str(o.type) == kind if kind in ["rune", "body", "artifact"] else Pools.section_for(o) == kind)
	offers.visible = product_sections.tower_pack.visible or product_sections.rune_pack.visible

	var signature := var_to_str([merchant_id, stock])
	if signature != _stock_signature:
		_stock_signature = signature
		for parent in product_grids.values():
			for old in parent.get_children():
				parent.remove_child(old)
				old.queue_free()
		buttons.clear()
		for offer in stock:
			var id := str(offer.id)
			var button: Button
			if offer.type == "mint_exchange":
				continue                     # drawn by _sync_mint(), not as a stock card
			if offer.type == "artifact":
				button = HW.btn(preload("res://scripts/artifacts.gd").text(str(offer.artifact), "name") + "\n" + T.t("structure_stones_cost", {"n": ms.price_for(merchant_id, id)}), "btn", Vector2(130, 82), "", func(): ms.open_keeper(merchant_id))
				button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				var art_id := str(offer.artifact)
				button.mouse_entered.connect(func(): hud.show_tip(str(button.get_meta("rich_tip", hud.game.artifacts.tooltip(art_id))), button))
				button.mouse_exited.connect(func(): hud.hide_tip(button))
				product_grids.artifact.add_child(button)
				buttons[id] = button
				continue
			if offer.type == "pack":
				var tablet := PackView.new()
				tablet.hud = hud
				tablet.setup(offer.pack, ms.price_for(merchant_id, id), ms.pack_counts(offer.pack))
				tablet.currency = str(offer.currency)
				button = tablet
				product_grids[Pools.section_for(offer)].add_child(button)
			else:
				var card := OfferCard.new()
				card.hud = hud
				card.setup(offer.item, ms.price_for(merchant_id, id), false, str(offer.currency))
				if offer.type == "rune" and str(offer.get("curated_id", "")) != "":
					var cname := preload("res://scripts/structures.gd").curated_name({"id": str(offer.curated_id)})
					card.card_face.title_label.text = cname
					card.card_face._fit(card.card_face.title_label, 14, card.card_face.title_label.size.x)
				button = card
				product_grids[str(offer.type)].add_child(button)
			button.gui_input.connect(func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and ms.reroll_ready(merchant_id):
					var tags: Array = ms.reroll_tags(merchant_id)
					var tag: String = str(tags[1 if ev.shift_pressed and tags.size() > 1 else 0]) if not tags.is_empty() else ""
					if ms.reroll_offer(merchant_id, id, tag):
						refresh())
			button.pressed.connect(func():
				var destination: int = hud.game.first_free_inv() if offer.type == "rune" else hud.game.armory.find(null)
				if ms.buy_offer(merchant_id, id):
					if offer.type != "pack":
						hud.animate_purchase(hud.game.inventory[destination] if offer.type == "rune" else hud.game.armory[destination], button)
					else:
						hud.flash_tab("craft")
					hud.pack_stage.sync()
					refresh())
			buttons[id] = button

	_sync_mint(stock)
	_layout_stock()
	_layout_stock.call_deferred()
	for rune_card in hud.shop_slots.values():
		rune_card._sync()
	for body_id in hud.tower_shop_slots:
		var reason: String = hud.game.buy_body_reason(body_id, 1)
		var card = hud.tower_shop_slots[body_id]
		var bprice: int = hud.game.castle_body_price(body_id, 1)
		if card.has_method("set_offer_state"):
			card.card_face.set_price(bprice)
			card.set_offer_state(false, _reason_text(reason, bprice))
	for offer in stock:
		var button: Button = buttons[str(offer.id)]
		var reason: String = ms.offer_reason(merchant_id, str(offer.id))
		if offer.type == "artifact":
			var aprice: int = ms.price_for(merchant_id, str(offer.id))
			button.text = preload("res://scripts/artifacts.gd").text(str(offer.artifact), "name") + "\n" + T.t("structure_stones_cost", {"n": aprice})
			var atip: String = hud.game.artifacts.tooltip(str(offer.artifact))
			if bool(offer.get("royal", false)):
				atip = "[b]" + T.t("merchant_royal_offer") + "[/b]\n" + atip
			button.set_meta("rich_tip", atip)
			button.tooltip_text = ""
			button.disabled = reason != ""
			continue
		if offer.type == "mint_exchange":
			continue                         # _sync_mint() owns its state
		button.card_face.set_price(ms.price_for(merchant_id, str(offer.id)))
		button.disabled = reason != ""
		if button.has_method("set_offer_state"):
			button.set_offer_state(bool(offer.sold), _reason_text(reason, ms.price_for(merchant_id, str(offer.id))) if not offer.sold else "")
		var text: String = M.pack_name(offer.pack) if offer.type == "pack" else (hud.tip_for(offer.item) if offer.type == "rune" else M.body_tip(offer.item))
		if bool(offer.get("royal", false)):
			text = "[b]" + T.t("merchant_royal_offer") + "[/b]\n" + text
		if reason != "":
			text += "\n" + T.t(reason)
		button.set("tooltip_fn", func(): return text)


func _reason_text(reason: String, cost: int) -> String:
	if reason == "merchant_mana":
		return T.t("v8_need_more", {"n": maxi(0, ceili(cost - hud.game.mana))})
	if reason == "merchant_stones":
		return T.t("v8_need_more", {"n": maxi(0, cost - hud.game.stones)})
	if reason == "merchant_pending":
		return T.t("v8_pack_open")
	return T.t(reason) if reason != "" else ""


func _get_minimum_size() -> Vector2:
	return _contents.get_combined_minimum_size() if is_instance_valid(_contents) else Vector2(INNER_W, 0)


func _sync_mint(stock: Array) -> void:
	var mint: Dictionary = {}
	for o in stock:
		if str(o.get("type", "")) == "mint_exchange":
			mint = o
	mint_button.visible = not mint.is_empty() and merchant_id == "castle"
	if not mint_button.visible:
		return
	var cap: int = int(hud.game.artifacts.param("N10", "max_per_wave", 4))
	mint_button.sync(mint, cap, hud.game.merchants.offer_reason("castle", str(mint.id)))
	buttons[str(mint.id)] = mint_button
