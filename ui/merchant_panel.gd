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
const Pools := preload("res://scripts/merchant_pools.gd")
const Packs := preload("res://scripts/packs.gd")
const OfferCard := preload("res://ui/offer_card.gd")
const PackView := preload("res://ui/pack_view.gd")

const INNER_W := 426.0
## User 2026-11-22: "the merchant looks cramped" — cards a little smaller, clearly more air between and around them.
const H_GAP := 14
const V_GAP := 16
const CARD_TRIES := [96.0, 90.0, 84.0, 78.0, 72.0, 66.0, 60.0]

var hud
var merchant_id := "castle"
var is_open := false
var title: Label
var lifetime: Label
var singles: Control
var offers: BoxContainer
var body_offers: GridContainer
var buttons: Dictionary = {}
var _stock_signature := ""
var _castle_sections: Array[Control] = []
var recruit_button: Button
var _recruit_holder: Control
var _identity_icon: TextureRect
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
var _shown_id := ""
var _rune_catalogue: Control
var _tower_catalogue: Control
var _layout_signature := ""
var _owned_towers_sec: VBoxContainer
var _owned_towers_head
var _owned_towers_slots: Array = []
var _bag_dock_wrap: VBoxContainer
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

	_prev = RU.icon_button("icon-prev", Vector2(44, 44), func(): cycle(-1), T.t("merchant_prev"))
	_prev.name = "PrevMerchant"
	header.add_child(_prev)

	_identity_icon = HW.icon("shop", 20)
	_identity_icon.visible = false
	header.add_child(_identity_icon)

	var well := PanelContainer.new()
	well.name = "MerchantHeaderWell"
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	well.custom_minimum_size = Vector2(0, 44)
	well.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#141520"), 10, Vector4(12, 4, 12, 4), 2))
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

	title = S.label("", 19, RU.INK, "head")
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.clip_text = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_clip.add_child(title)

	var time_box := HBoxContainer.new()
	time_box.name = "MerchantTimer"
	time_box.add_theme_constant_override("separation", 4)
	time_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hglass := RU.sigil_icon("hourglass", 16.0, RU.INK, RU.GROOVE, 2.4)
	time_box.add_child(hglass)
	lifetime = S.label("", 14, RU.INK, "bold")
	lifetime.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time_box.add_child(lifetime)
	wh.add_child(time_box)

	_next = RU.icon_button("icon-next", Vector2(44, 44), func(): cycle(1), T.t("merchant_next"))
	_next.name = "NextMerchant"
	header.add_child(_next)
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

	_tower_catalogue = _grid(product_sections.body, "Towers3x2", 4)
	singles = _tower_catalogue
	singles.set_meta("catalogue_kind", "body")
	_castle_sections.append(singles)
	product_grids.body = _grid(product_sections.body, "TowerSingles", 4)
	body_offers = product_grids.body

	for body_id in preload("res://ui/hud_towers.gd").open_bodies(hud.game):
		var item := {"tower": body_id, "grade": 1}
		var card := OfferCard.new()
		card.name = "body_" + body_id
		card.hud = hud
		card.setup(item, hud.game.body_price(body_id, 1))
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

	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(bottom_spacer)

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
	var recruit_pad := MarginContainer.new()
	recruit_pad.add_theme_constant_override("margin_top", 4)
	recruit_pad.add_theme_constant_override("margin_bottom", 4)
	recruit_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recruit_holder = HBoxContainer.new()
	_recruit_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	recruit_button = RU.action_cost_button(T.t("merchant_join"), "12", "rune/resource__icon__mana-stone", "gold", Vector2(232, 40), func():
		hud.game.merchants.recruit(merchant_id)
		refresh())
	_recruit_holder.add_child(recruit_button)
	recruit_pad.add_child(_recruit_holder)
	list.add_child(recruit_pad)

	resized.connect(_layout_stock)
	visibility_changed.connect(func():
		if not visible:
			hud.hide_tip(hud.tip_owner)
			if not hud.game.structures.is_open(): hud.game.merchants.leave(merchant_id))
	refresh()


func _section(kind: String, title_key: String, glyph := "prism") -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = "MerchantSection_" + kind
	section.set_meta("title_key", title_key)
	section.add_theme_constant_override("separation", 10)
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
	var castle := merchant_id == "castle"
	var rune_grid: GridContainer = _rune_catalogue.get_node("MerchantRunes7")
	var castle_runes := _live(rune_grid).size()
	# Exact 4-column × 100×150 Rune Language card grid (kit_v1.py:offer_grid & card_s);
	# Castle uses 5 columns when >8 runes so every card fits cleanly without scrolling.
	rune_grid.columns = 5 if (castle and castle_runes > 8) else 4
	rune_grid.add_theme_constant_override("h_separation", 8 if rune_grid.columns == 5 else H_GAP)
	rune_grid.add_theme_constant_override("v_separation", V_GAP)
	singles.columns = 4
	singles.add_theme_constant_override("h_separation", H_GAP)
	singles.add_theme_constant_override("v_separation", V_GAP)
	for g in [product_grids.rune, product_grids.body, product_grids.tower_pack, product_grids.rune_pack]:
		g.columns = 4
		g.add_theme_constant_override("h_separation", H_GAP)
		g.add_theme_constant_override("v_separation", V_GAP)
	var room: float = hud.ui_rect().size.y - V8.PANEL_TOP - 20.0 - 58.0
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
	var travel: Array = ids.filter(func(other): return other != "castle")
	var m: Dictionary = hud.game.merchants.traveling[id]
	var base: String = T.t(hud.game.merchants.identity(id).name_key) if m.has("archetype") else T.t("merchant_traveling")
	travel = travel.filter(func(other): return hud.game.merchants.traveling[other].get("archetype", "") == m.get("archetype", ""))
	return base if travel.size() < 2 else "%s %s" % [base, ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][mini(travel.find(id), 7)]]


func _sync_selector(ids: Array[String]) -> void:
	var many := ids.size() > 1
	_prev.disabled = not many
	_next.disabled = not many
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


func refresh() -> void:
	if hud == null or hud.game.merchants == null:
		return
	var ms = hud.game.merchants
	var ids := merchant_ids()
	if not ids.has(merchant_id):
		merchant_id = "castle"
		_stock_signature = ""
	_shown_id = merchant_id
	title.text = RU.upper_tr(_title_for(merchant_id, ids))
	_fit_title()
	_sync_selector(ids)

	var castle: bool = merchant_id == "castle"
	for section in _castle_sections:
		section.visible = castle and str(section.get_meta("catalogue_kind", "")) in Pools.definition("castle").catalogue
	var recruited: bool = ms.joined(merchant_id)
	var show_recruit: bool = not castle and not recruited and not ms.is_keeper(merchant_id)
	_recruit_holder.visible = show_recruit
	recruit_button.visible = show_recruit
	var recruit_why: String = ms.recruit_reason(merchant_id)
	RU.update_cost_button(recruit_button, T.t("merchant_join"), str(ms.recruit_cost()), true, recruit_why != "")
	recruit_button.tooltip_text = T.t(recruit_why) if recruit_why != "" else ""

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
	lifetime.tooltip_text = T.t("merchant_keeper_line") if ms.is_keeper(merchant_id) else ""
	var restock_val := str(ms.restock_in(merchant_id)) if (not castle and recruited) else ("1" if castle else "")
	if restock_val == "" and not castle and ms.traveling.has(merchant_id):
		var m_rec: Dictionary = ms.traveling[merchant_id]
		if m_rec.has("waves_left"):
			restock_val = str(maxi(1, int(m_rec.waves_left)))
		elif m_rec.has("leaves_wave"):
			restock_val = str(maxi(1, int(m_rec.leaves_wave) - int(hud.game.wave)))
		else:
			restock_val = str(maxi(1, int(ms.restock_in(merchant_id))))
	lifetime.text = T.t("merchant_keeper_short") if ms.is_keeper(merchant_id) else restock_val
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
			if offer.type == "artifact":
				button = HW.btn(preload("res://scripts/artifacts.gd").text(str(offer.artifact), "name") + "\n" + T.t("structure_stones_cost", {"n": ms.price_for(merchant_id, id)}), "btn", Vector2(130, 82), "", func(): ms.open_keeper(merchant_id))
				button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				button.tooltip_text = hud.game.artifacts.tooltip(str(offer.artifact))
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

	_layout_stock()
	_layout_stock.call_deferred()
	for rune_card in hud.shop_slots.values():
		rune_card._sync()
	for body_id in hud.tower_shop_slots:
		var reason: String = hud.game.buy_body_reason(body_id, 1)
		var card = hud.tower_shop_slots[body_id]
		if card.has_method("set_offer_state"):
			card.set_offer_state(false, _reason_text(reason, hud.game.body_price(body_id, 1)))
	for offer in stock:
		var button: Button = buttons[str(offer.id)]
		var reason: String = ms.offer_reason(merchant_id, str(offer.id))
		if offer.type == "artifact":
			button.disabled = reason != ""
			continue
		button.card_face.set_price(ms.price_for(merchant_id, str(offer.id)))
		button.disabled = reason != ""
		if button.has_method("set_offer_state"):
			button.set_offer_state(bool(offer.sold), _reason_text(reason, ms.price_for(merchant_id, str(offer.id))) if not offer.sold else "")
		var text: String = M.pack_name(offer.pack) if offer.type == "pack" else (hud.tip_for(offer.item) if offer.type == "rune" else M.body_tip(offer.item))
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
