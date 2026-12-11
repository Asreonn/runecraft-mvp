extends Control
## Unified Rune Language (Rün Dili) purchase/offer/reveal card (100×150 base, 4-column merchant grid in 426px).
## Matches kit_v1.py:card_s (summary_r8_2_tuccar.png & summary_r8_8_kule_mimari.png):
## - 64×64 octagonal socket with rarity backlight (neutral for runes) + grade beads on collar
## - Top-rim rarity keystone diamond on tower & pack cards
## - Auto-fitted Cinzel title + bottom 80×22 recessed gold/blood/sold price plaque.

const V8 := preload("res://ui/style_v8.gd")
const S := preload("res://ui/style.gd")
const UI := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const RU := preload("res://ui/rune_ui.gd")
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
const RuneIcon := preload("res://ui/rune_icon.gd")


class TowerOfferSlot extends Control:
	const RuneIcon := preload("res://ui/rune_icon.gd")
	var offer: Dictionary = {}

	func _draw() -> void:
		RuneIcon.draw(self, Rect2(Vector2.ZERO, size), offer, null, false, 0.0, Callable(), Rect2(Vector2.ZERO, size))
const QUALITIES := ["common", "uncommon", "rare", "epic", "legendary"]

var item: Dictionary = {}
var kind: String = "tower"
var base_size: Vector2 = Vector2(98, 134)
const Kit := preload("res://ui/f2d.gd")
const Tokens := preload("res://ui/tokens.gd")
## HUD v3 offer tile (COMPONENT_CATALOG "Merchant tiles, fixed", user 29 Nov): one fixed 98×134 tile everywhere —
## factory hudv3.tile frame (default / hover / selected / sold), rarity halo + keystone, the item render centred at
## (49, 44), the name in bone, and the factory hudv3.price well (default / poor) with the currency and number.
const CENTER := Vector2(49, 44)
const CHEST_BY_QUALITY := {"common": "satchel", "uncommon": "crate", "rare": "supply", "epic": "merchant", "legendary": "sealed"}
var frame: TextureRect
var highlight: TextureRect
var backlight: TextureRect
var _hover := false
var _selected := false
var _glow_t := 0.0
var price_label: Label
var price_seat: Control
var _price_bg: Panel
var title_label: Label
var overlay: Control
var _layers: Control
var _currency: String = "stones"
var _offer_signature: String = ""
var _sold := false
var _blocked_reason := ""
var _show_price := true


class RarityKeystone extends Control:
	var gem_color := Color("#C9C4D0")

	func _init(col: Color) -> void:
		gem_color = col
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var ox := 8.8
		var oy := 6.6
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -oy - 1.8), c + Vector2(ox + 1.8, 0),
			c + Vector2(0, oy + 1.8), c + Vector2(-ox - 1.8, 0)
		]), Color("#141520"))
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -oy), c + Vector2(ox, 0),
			c + Vector2(0, oy), c + Vector2(-ox, 0)
		]), gem_color)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -oy + 1.4), c + Vector2(ox * 0.62, -0.8),
			c + Vector2(0, 0.8), c + Vector2(-ox * 0.62, -0.8)
		]), gem_color.lightened(0.45))


func setup(value: Dictionary, cost: int = 0, currency: String = "stones", show_price: bool = true) -> void:
	item = value.duplicate(true)
	_currency = currency
	_show_price = show_price
	kind = "tower" if item.has("tower") else ("rune" if item.has("rune") else ("exchange" if item.has("exchange") else ("artifact" if item.has("artifact") else "pack")))
	base_size = Vector2(98, 134)
	custom_minimum_size = base_size
	size = base_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers = Control.new()
	_layers.name = "Layers"
	_layers.size = base_size
	_layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layers)

	var quality: String = quality_of(item)
	var texture_key := "hudv3.tile"
	set_meta("card_type", kind)
	set_meta("texture_key", texture_key)

	# Subtle rarity backlight behind tower/pack cards (additive, never on runes)
	backlight = TextureRect.new()
	backlight.name = "BackLight"
	backlight.texture = RU.soft_glow_tex()
	backlight.position = CENTER - Vector2(44, 44)
	backlight.size = Vector2(88, 88)
	backlight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backlight.stretch_mode = TextureRect.STRETCH_SCALE
	backlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers.add_child(backlight)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	backlight.material = additive
	backlight.set_meta("decor_overflow", true)
	backlight.modulate = Color(V8.RARITY.get(quality, V8.RARITY.common), 0.0 if kind == "rune" else _glow_base())

	frame = _picture("", Vector2.ZERO, base_size, "Frame")
	frame.texture = Kit.tex("hudv3.tile", "default")
	_layers.move_child(frame, 0)

	match kind:
		"tower": _tower(quality)
		"pack": _pack(quality)
		"rune": _rune()
		"exchange": _exchange()
		"artifact": _artifact(quality)

	# Top-rim rarity keystone diamond on tower & pack cards (kit_v1.py:3005)
	if kind != "rune" and kind != "exchange":
		var ks := RarityKeystone.new(colour(quality))
		ks.name = "RarityKeystone"
		ks.position = Vector2(base_size.x * 0.5 - 12.0, -7.0)
		ks.size = Vector2(24.0, 18.0)
		ks.set_meta("decor_overflow", true)
		_layers.add_child(ks)

	# Price well (factory hudv3.price): currency icon left, number right in the currency's colour
	var at := Vector2(6, 102)
	var seat_size := Vector2(86, 26)
	_price_bg = Panel.new()
	_price_bg.name = "PriceBg"
	_price_bg.position = at
	_price_bg.size = seat_size
	_price_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_bg.add_theme_stylebox_override("panel", Kit.box("hudv3.price", "default"))
	_layers.add_child(_price_bg)

	price_seat = Control.new()
	price_seat.name = "PriceSeat"
	price_seat.position = at
	price_seat.size = seat_size
	price_seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers.add_child(price_seat)

	var currency_icon := TextureRect.new()
	var ic_key := "rune/resource__icon__mana-stone" if currency == "stones" else "rune/resource__icon__mana"
	currency_icon.texture = UI.tex(ic_key)
	currency_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	currency_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	currency_icon.position = Vector2(6, 4)
	currency_icon.size = Vector2(18, 18)
	currency_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_seat.add_child(currency_icon)

	price_label = Label.new()
	price_label.text = str(cost)
	price_label.add_theme_font_override("font", Tokens.font("batch_d.type.number"))
	price_label.add_theme_font_size_override("font_size", 15)
	price_label.add_theme_color_override("font_color", _price_ink(false))
	price_label.position = Vector2(26, 0)
	price_label.size = Vector2(seat_size.x - 33, seat_size.y)
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_seat.add_child(price_label)
	price_label.set_meta("card", self)
	set_price(cost)
	price_seat.visible = show_price
	_price_bg.visible = show_price
	if not show_price and item.get("curse") is Dictionary:
		_add_curse(item.curse)

	# Selection rim: the frame itself switches to the gold "selected" face; kept as an always-hidden alias node
	highlight = _picture("", Vector2.ZERO, base_size, "SelectedHighlight")
	highlight.visible = false

	overlay = Control.new()
	overlay.name = "OfferOverlay"
	overlay.size = base_size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers.add_child(overlay)
	resized.connect(_layout)
	_layout()


func _add_curse(curse: Dictionary) -> void:
	var id := str(curse.get("id", ""))
	if id.is_empty() or id == "thin_stock": return
	var tint := Tokens.color("color.red.300")
	var rim := Panel.new()
	rim.name = "CurseRim"
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.size = base_size
	var border := StyleBoxFlat.new()
	border.draw_center = false
	border.border_color = Tokens.color("color.red.700")
	border.set_border_width_all(2)
	border.set_corner_radius_all(6)
	rim.add_theme_stylebox_override("panel", border)
	_layers.add_child(rim)
	var sigil := _picture("", Vector2(10, 10), Vector2(15, 15), "CurseSigil")
	sigil.texture = Kit.icon_tight("ui", "skull", tint, 1)
	sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var label := _label(T.t(str(curse.get("name_key", "ev3_curse_%s_name" % id))),
		Vector2(8, 102), Vector2(base_size.x - 16, 22), 12, tint)
	label.name = "CurseName"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func set_price(cost: int) -> void:
	if _sold:
		return
	price_label.text = str(cost)
	_centre_price()


func _centre_price() -> void:
	if price_seat == null or price_label == null or price_seat.get_child_count() < 1:
		return
	var icon: Control = price_seat.get_child(0)
	if icon.visible:
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price_label.position = Vector2(26, 0)
		price_label.size = Vector2(price_seat.size.x - 33, price_seat.size.y)
	else:
		price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price_label.position = Vector2(4, 0)
		price_label.size = Vector2(price_seat.size.x - 8, price_seat.size.y)
	_fit(price_label, 15, price_label.size.x)


func _price_ink(poor: bool) -> Color:
	if poor:
		return Tokens.color("color.red.300")
	return Tokens.color("color.text.manastone" if _currency == "stones" else "color.text.mana")


static func quality_of(value: Dictionary) -> String:
	if Towers.is_v2_body(value):
		return Bodies.rarity(str(value.tower))
	return str(value.get("rarity", value.get("quality", "common")))


static func colour(quality: String) -> Color:
	return V8.RARITY.get(quality, V8.INK)


func _add_grade_beads(grade: int, y_pos: float) -> void:
	var g := clampi(grade, 1, 5)
	_picture("rune/card__grade-beads__g%d" % g, Vector2(base_size.x * 0.5 - 22, y_pos), Vector2(44, 20), "GradeBeads")


func _tower(quality: String) -> void:
	# Top octagonal rarity-lit tower socket + glyph + grade beads + centered title (summary_r8_8_kule_mimari.png)
	var tower_slot := TowerOfferSlot.new()
	tower_slot.name = "TowerSlot"
	tower_slot.position = CENTER - Vector2(32, 34)
	tower_slot.size = Vector2(64, 64)
	tower_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tower_slot.offer = item
	_layers.add_child(tower_slot)
	var disp_name: String
	if Towers.is_v2_body(item):
		var id := str(item.tower)
		disp_name = preload("res://ui/hud_towers.gd").body_name(id)
	else:
		disp_name = T.t("class_" + str(item.tower))
	title_label = _title(disp_name)


func _pack(quality: String) -> void:
	# Top octagonal socket with pouch or stone die + centered pack/die name (summary_r8_2_tuccar.png, summary_r8_8_kule_mimari.png)
	var die: bool = str(item.get("size", "")) == "die"
	var kept: int = int(item.get("kept", 1))
	var shown: int = int(item.get("shown", 2))
	var shadow := _picture("", Vector2(CENTER.x - 28, CENTER.y + 20), Vector2(56, 12), "ChestShadow")
	shadow.texture = RU.soft_glow_tex()
	shadow.modulate = Color(0, 0, 0, 0.55)
	if die:
		var die_key := "rune/pack__die__idle" if RU.has_rune_tex("pack__die__idle") else "die16"
		var die_face := _picture(die_key, CENTER - Vector2(30, 32), Vector2(60, 60), "DieFace")
		die_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		var chest := "tower" if _is_tower_pack() else str(CHEST_BY_QUALITY.get(quality, "satchel"))
		var p_pic := _picture("", CENTER - Vector2(36, 40), Vector2(72, 72), "KindIcon")
		p_pic.texture = Kit.tex("render.chest72", chest)   # published at exactly 72 px: drawn 1:1
		p_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		p_pic.set_meta("chest", chest)
	var sz_key := str(item.get("size", "small"))
	var plaque: String
	if die:
		plaque = T.t("v8_die_name_rune" if str(item.kind) == "rune_any" else "v8_die_name_tower")
	elif sz_key in ["small", "large", "mega"]:
		plaque = T.t("pack_size_" + sz_key)
	else:
		# V2 ratio pack (2to1..5to2): crisp tier title matching summary_r8_2 / summary_r8_8, with pick ratio cleanly below
		plaque = T.t("pack_size_mega" if shown >= 4 else ("pack_size_large" if shown >= 3 else "pack_size_small"))
	if not die and shown > 1:
		var pick: Label = _label("%d→%d" % [shown, kept], Vector2(base_size.x - 40, 8), Vector2(32, 14), 11, Tokens.color("color.text.secondary"))
		pick.name = "PickLine"
		pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_label = _title(plaque)


func _is_tower_pack() -> bool:
	var Packs := preload("res://scripts/packs.gd")
	var k := str(item.get("kind", ""))
	return Packs.data().kinds.has(k) and str(Packs.data().kinds[k].get("type", "")) == "tower"


## The tile name: mixed case, bone, bold 14, fitted to the tile width.
func _title(text: String) -> Label:
	var l := _label(text, Vector2(5, 78), Vector2(base_size.x - 10, 22), 14, Tokens.color("color.bone.50"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## N10 Mint Licence (Claude design 2026-12-02): a currency exchange shares the rune tile — the same empty socket well
## holding the mana-stone resource icon, the title carries the exchanges left this wave ("Mint 3/4"). No rarity, no beads.
func _exchange() -> void:
	_picture("rune/slot__inventory__empty", CENTER - Vector2(32, 36), Vector2(64, 66), "RuneSlot")
	var ic := _picture("rune/resource__icon__mana-stone", CENTER - Vector2(20, 26), Vector2(40, 40), "ExchangeIcon")
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_label = _title(str(item.get("title", "")))


func _rune() -> void:
	# Top octagonal neutral rune socket (spotless empty well, zero overlapping cube) + real 3D voxel rune + white grade beads
	var g := clampi(int(item.get("grade", 1)), 1, 5)
	_picture("rune/slot__inventory__empty", CENTER - Vector2(32, 36), Vector2(64, 66), "RuneSlot")
	var rpic := _picture("rune_%s_g%d" % [item.rune, g], CENTER - Vector2(24, 30), Vector2(48, 48), "RuneIcon")
	rpic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_add_grade_beads(g, 60.0)
	var rname := T.rune_name(str(item.rune))   # cached with the locale (was a JSON parse per card)
	title_label = _title(rname)


## Artifact cards (artifact packs, 9 Dec 2026): the belt's own hexagonal rarity socket with the artifact sigil + name.
func _artifact(quality: String) -> void:
	var Arts := preload("res://scripts/artifacts.gd")
	var aid := str(item.artifact)
	var relic: Dictionary = Arts.data().get("artifacts", {}).get(aid, {})
	var sock = preload("res://ui/relic_socket.gd").new()
	sock.name = "RelicSocket"
	sock.position = CENTER - Vector2(32, 34)
	sock.size = Vector2(64, 64)
	sock.setup(quality, UI.tex(str(relic.get("icon", ""))) if relic.has("icon") else null)
	_layers.add_child(sock)
	var key := str(relic.get("name_key", "artifact_%s_name" % aid))
	title_label = _title(T.t(key) if T.has(key) else aid)


func _label(text: String, at: Vector2, extent: Vector2, font_size: int, tint: Color, display: bool = false) -> Label:
	var label: Label = S.label(text, font_size, tint, "head" if display else "bold")
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fit(label, font_size, extent.x)
	label.position = at
	label.size = extent
	if display:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_layers.add_child(label)
	return label


func _picture(key: String, at: Vector2, extent: Vector2, node_name: String) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = node_name
	picture.texture = V8.tex(key) if key != "" else null
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.position = at
	picture.size = extent
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers.add_child(picture)
	return picture


func set_selected(value: bool) -> void:
	_selected = value
	_refresh_states()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var host := get_parent()
	if host is BaseButton:
		host.mouse_entered.connect(func() -> void: set_hover(true))
		host.mouse_exited.connect(func() -> void: set_hover(false))
	pivot_offset = size * 0.5
	_refresh_states()


func set_hover(value: bool) -> void:
	if _hover == value:
		return
	_hover = value
	if has_meta("card_hover_tw"):
		var prev = get_meta("card_hover_tw")
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
	if RU.reduced_motion:
		scale = Vector2.ONE
	else:
		pivot_offset = size * 0.5
		var tw := create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		set_meta("card_hover_tw", tw)
		tw.tween_property(self, "scale", Vector2.ONE * (1.03 if value else 1.0), 0.11)
	_refresh_states()


func _glow_base() -> float:
	if kind == "rune":
		return 0.0
	return [0.08, 0.16, 0.24, 0.34, 0.44][QUALITIES.find(quality_of(item)) if QUALITIES.has(quality_of(item)) else 0]


func _refresh_states() -> void:
	if frame != null and not _sold:
		frame.texture = Kit.tex("hudv3.tile", "selected" if _selected else ("hover" if _hover else "default"))
	if highlight != null:
		highlight.visible = _selected
	set_process(not RU.reduced_motion and backlight != null and kind != "rune" and (_hover or _selected or QUALITIES.find(quality_of(item)) >= 2))
	if backlight != null and not is_processing():
		var lift := 1.4 if _hover else (1.2 if _selected else 1.0)
		backlight.modulate.a = clampf(_glow_base() * lift, 0.0, 0.85)


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	if backlight == null:
		return
	_glow_t += dt
	var breathe := 0.0 if QUALITIES.find(quality_of(item)) < 2 else 0.22 * sin(_glow_t * 1.6)
	var lift := 1.6 if _hover else (1.3 if _selected else 1.0)
	backlight.modulate.a = clampf(_glow_base() * lift * (1.0 + breathe), 0.0, 0.85)


func set_offer_state(sold: bool, reason: String = "") -> void:
	var signature: String = var_to_str([sold, reason])
	if signature == _offer_signature:
		return
	_offer_signature = signature
	_sold = sold
	_blocked_reason = reason
	for old: Node in overlay.get_children():
		overlay.remove_child(old)
		old.queue_free()
	var icon: Control = price_seat.get_child(0) if price_seat != null and price_seat.get_child_count() > 0 else null
	if sold:
		if frame != null: frame.texture = Kit.tex("hudv3.tile", "sold")
		if _price_bg != null:
			_price_bg.add_theme_stylebox_override("panel", Kit.box("hudv3.price", "default"))
		if icon != null: icon.visible = false
		if price_label != null:
			price_label.text = RU.upper_tr(T.t("v8_sold"))
			price_label.add_theme_color_override("font_color", RU.TEXT_DIM)
			_centre_price()
		var dim := ColorRect.new()
		dim.color = Color(Color("#1B1D2A"), 0.56)
		dim.position = CENTER - Vector2(34, 36)
		dim.size = Vector2(68, 70)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(dim)
		return

	if icon != null: icon.visible = true
	if reason != "":
		# Unaffordable / blocked: blood-red price plaque (matching summary_r8_2_tuccar.png ATEŞ 1400 / summary_r8_8 CELLAT 1480)
		if _price_bg != null:
			_price_bg.add_theme_stylebox_override("panel", Kit.box("hudv3.price", "poor"))
		if price_label != null:
			price_label.add_theme_color_override("font_color", _price_ink(true))
			_centre_price()
		# Keep hidden/readable reason label inside overlay for tests that inspect missing-currency text
		var why := S.label(reason, 9, V8.BLOCKED_INK, "bold")
		why.name = "BlockedReason"
		why.visible = false
		overlay.add_child(why)
	else:
		if _price_bg != null:
			_price_bg.add_theme_stylebox_override("panel", Kit.box("hudv3.price", "default"))
		if price_label != null:
			price_label.add_theme_color_override("font_color", _price_ink(false))
			_centre_price()
	_refresh_states()


func _fit(label: Label, font_size: int, width: float) -> void:
	var font: Font = label.get_theme_font("font")
	var fitted := font_size
	while fitted > 8 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > width - 2.0:
		fitted -= 1
	label.add_theme_font_size_override("font_size", fitted)


func _layout() -> void:
	if _layers != null:
		_layers.scale = size / base_size
