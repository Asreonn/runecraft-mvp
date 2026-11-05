extends Control
## Shared Penpot v8 card face. Coordinates are the authoritative 1x component layers.
const V8 := preload("res://ui/style_v8.gd")
const S := preload("res://ui/style.gd")
const UI := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const Towers := preload("res://scripts/towers.gd")
const QUALITIES := ["common", "uncommon", "rare", "epic", "legendary"]

var item: Dictionary = {}
var kind: String = "tower"
var base_size: Vector2 = Vector2(176, 202)
var frame: TextureRect
var highlight: TextureRect
var backlight: TextureRect           # soft rarity glow behind the card (additive), brighter on hover
var _hover := false
var _selected := false
var _glow_t := 0.0
var price_label: Label
var price_seat: Control
var title_label: Label
var overlay: Control
var _layers: Control
var _currency: String = "stones"
var _offer_signature: String = ""

func setup(value: Dictionary, cost: int = 0, currency: String = "stones", show_price: bool = true) -> void:
	item = value.duplicate(true)
	_currency = currency
	kind = "passive" if item.has("passive") else ("tower" if item.has("tower") else ("rune" if item.has("rune") else "pack"))
	# v15 layered cards (user, 2026-11-05): tower and passive share one narrow size so four fit a row
	base_size = {"tower": Vector2(132, 180), "passive": Vector2(132, 180), "pack": Vector2(129, 196), "rune": Vector2(64, 88)}[kind]
	custom_minimum_size = base_size
	size = base_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers = Control.new()
	_layers.name = "Layers"
	_layers.size = base_size
	_layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layers)
	var quality: String = quality_of(item)
	var tier := clampi(int(item.get("tier", 1)), 1, 5)
	var texture_key: String = {"tower": "tower15_window", "passive": "passive15_window", "pack": "pack15_body_" + quality, "rune": "slot15_bg"}[kind]
	set_meta("card_type", kind)
	set_meta("texture_key", texture_key)
	# back light (user, 2026-11-04: "add back light vfx, selected, hover to the cards"): Penpot rcui / card13_backlight,
	# tinted with the rarity colour, additive, 1.5x behind the card; rarer cards glow more, rare+ breathe slowly
	backlight = _picture("card13_backlight", -base_size * 0.25, base_size * 1.5, "BackLight")
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	backlight.material = additive
	backlight.set_meta("decor_overflow", true)   # a glow may spill past its panel; layout checks skip it
	backlight.modulate = Color(V8.RARITY.get(quality, V8.RARITY.common), _glow_base())
	frame = _picture(texture_key, Vector2.ZERO, base_size, "Frame")
	# Penpot v15 layers, bottom to top: window / body → light → (content in the per-kind builders) → frame → rim → badges
	match kind:
		"tower":
			_picture("tower15_glow_" + quality, Vector2.ZERO, base_size, "Glow")
			_picture("tower15_frame", Vector2.ZERO, base_size, "Stone")
			_picture("tower15_rim_" + quality, Vector2.ZERO, base_size, "Rim")
			_picture("gem15_" + quality, Vector2(base_size.x * 0.5 - 8, 4), Vector2(16, 16), "Gem")
		"passive":
			_picture("passive15_glow_%d" % tier, Vector2.ZERO, base_size, "Glow")
			_picture("passive15_frame", Vector2.ZERO, base_size, "Stone")
			_picture("passive15_rim_%d" % tier, Vector2.ZERO, base_size, "Rim")
			_picture("medallion15_%d" % tier, Vector2(base_size.x * 0.5 - 32, 12), Vector2(64, 64), "Medallion")
			_picture("gem15_" + quality, Vector2(base_size.x * 0.5 - 7, 68), Vector2(14, 14), "Gem")
		"pack":
			_picture("pack15_ring_" + quality, Vector2(base_size.x * 0.5 - 56, 6), Vector2(112, 112), "Ring")
			_picture("pack15_plaque_" + quality, Vector2(base_size.x * 0.5 - 44, 143), Vector2(88, 18), "Plaque")
			_picture("pack15_frame_" + quality, Vector2.ZERO, base_size, "Rim")
		"rune":
			_picture("slot15_glow_g%d" % clampi(int(item.get("grade", 1)), 1, 5), Vector2.ZERO, Vector2(64, 64), "GradeLight")
	match kind:
		"tower": _tower(quality)
		"passive": _passive(quality)
		"pack": _pack(quality)
		"rune": _rune()
	var at: Vector2 = {"tower": Vector2(36, 157), "passive": Vector2(36, 157), "pack": Vector2(34.5, 168), "rune": Vector2(7, 64)}[kind]
	var seat_size: Vector2 = {"tower": Vector2(60, 20), "passive": Vector2(60, 20), "pack": Vector2(60, 20), "rune": Vector2(50, 18)}[kind]
	_picture("seat15", at, seat_size, "SeatArt")           # the cost badge is its own Penpot layer, centred in the band
	price_seat = Control.new()
	price_seat.name = "PriceSeat"
	price_seat.position = at
	price_seat.size = seat_size
	price_seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers.add_child(price_seat)
	var currency_icon: TextureRect = TextureRect.new()
	currency_icon.texture = UI.tex("icon_stone" if currency == "stones" else "icon_mana")
	currency_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	currency_icon.position = Vector2(6, 4)
	currency_icon.size = Vector2.ONE * (12 if kind == "rune" else 14)
	currency_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_seat.add_child(currency_icon)
	price_label = S.label(str(cost), 12 if kind == "rune" else 13, V8.STONE_INK if currency == "stones" else V8.MANA_INK, "bold")
	price_label.position = Vector2(22, 1)
	price_label.size = Vector2(seat_size.x - 26, seat_size.y - 2)
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_seat.add_child(price_label)
	price_label.set_meta("card", self)       # outside price updates go through set_price (keeps the group centred)
	set_price(cost)
	price_seat.visible = show_price
	# selected = the card's own rim lights up (Penpot rim follows the silhouette); hover shows the same rim faintly
	highlight = _picture("card13_rim_" + kind, Vector2.ZERO, base_size, "SelectedHighlight")
	highlight.visible = false
	overlay = Control.new()
	overlay.name = "OfferOverlay"
	overlay.size = base_size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layers.add_child(overlay)
	resized.connect(_layout)
	_layout()

func set_price(cost: int) -> void:
	price_label.text = str(cost)
	_centre_price()

## Icon + number are centred together in the seat (user, 2026-11-04: "fix the price spot's alignment"); before, the icon
## sat on the left edge and the number was centred in what was left.
func _centre_price() -> void:
	if price_seat == null or price_label == null or price_seat.get_child_count() < 2:
		return
	var icon: Control = price_seat.get_child(0)
	var font: Font = price_label.get_theme_font("font")
	var fs: int = price_label.get_theme_font_size("font_size")
	var text_w: float = font.get_string_size(price_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var gap := 4.0
	var group: float = icon.size.x + gap + text_w
	var x0: float = roundf((price_seat.size.x - group) * 0.5)
	icon.position = Vector2(x0, roundf((price_seat.size.y - icon.size.y) * 0.5))
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	price_label.position = Vector2(x0 + icon.size.x + gap, 0)
	price_label.size = Vector2(maxf(text_w + 2.0, 8.0), price_seat.size.y)
	_fit(price_label, 12 if kind == "rune" else 13, price_label.size.x)

static func quality_of(value: Dictionary) -> String:
	if value.has("passive"):
		return QUALITIES[clampi(int(value.get("tier", 1)) - 1, 0, 4)]
	return str(value.get("rarity", value.get("quality", "common")))

static func colour(quality: String) -> Color:
	return V8.RARITY.get(quality, V8.INK)

func _tower(quality: String) -> void:
	# v15 narrow tower card: emblem, name and the three stats centred in the window; cost in the bottom band
	_picture("icon_cl_" + str(item.tower), Vector2(base_size.x * 0.5 - 14, 32), Vector2(28, 28), "ClassEmblem").modulate = colour(quality)
	var rolls: Dictionary = item.get("rolls", {})
	var cls: Dictionary = Towers.data().classes.get(str(item.tower), {})
	title_label = _label(T.t("class_" + str(item.tower)), Vector2(10, 64), Vector2(base_size.x - 20, 20), 13, V8.INK, true)
	_stat("v8_stat_attack", "%.2f×" % (float(rolls.get("attack", 1.0)) * float(cls.get("attack", 1.0))), Vector2(14, 88), base_size.x - 28)
	_stat("v8_stat_power", "%.2f×" % (float(rolls.get("power", 1.0)) * float(cls.get("power", 1.0))), Vector2(14, 103), base_size.x - 28)
	_stat("v8_stat_range", "%+.2f" % (float(rolls.get("range_add", 0.0)) + float(cls.get("range_add", 0.0))), Vector2(14, 118), base_size.x - 28)

func _passive(quality: String) -> void:
	# v15 passive card: icon in the medallion, name and effect rows under it; cost in the bottom band
	_picture("icon_pa_" + str(item.passive), Vector2(base_size.x * 0.5 - 15, 29), Vector2(30, 30), "PassiveIcon")
	title_label = _label(T.t("passive_" + str(item.passive)), Vector2(10, 86), Vector2(base_size.x - 20, 20), 13, V8.INK, true)
	var rows: Array = passive_rows(item)
	for i: int in mini(2, rows.size()):
		_stat(str(rows[i][0]), str(rows[i][1]), Vector2(14, 108 + i * 15), base_size.x - 28)

static func passive_rows(value: Dictionary) -> Array:
	var d: Dictionary = Towers.data().passives[str(value.passive)]
	var i: int = clampi(int(value.tier) - 1, 0, 4)
	match str(d.kind):
		"tick": return [["v8_effect_tick", "%.2f×" % (1.0 + float(d.x[i]))]]
		"propagator": return [["v8_effect_targets", "+%d" % int(d.targets[i])], ["v8_stat_power", "%.2f×" % float(d.power[i])]]
		"control": return [["v8_effect_control", "%.2f×" % float(d.mult[i])]]
		"threshold": return [["v8_effect_threshold", "−%d" % int(d.minus[i])], ["v8_stat_power", "%.2f×" % (1.0 + float(d.bonus[i]))]]
		"area": return [["v8_effect_radius", "+%.2f" % float(d.radius[i])], ["v9_effect_spread", "+%d" % int(d.fragments[i])]]
		"life": return [["v8_effect_life", "%.2f×" % float(d.mult[i])]]
		"echo":
			var cycle: Array = d.get("cycle", {}).get(str(i + 1), [int(d.every[i])])
			return [["v8_effect_cycle", "/".join(cycle.map(func(n: Variant) -> String: return str(int(n))))]]
		"blood": return [["v8_effect_kill", "+%.1f%%" % (float(d.per_kill[i]) * 100.0)], ["v8_effect_cap", "%d%%" % int(float(d.cap[i]) * 100.0)]]
		"momentum": return [["v8_stat_power", "%.2f×" % float(d.mult[i])], ["v8_effect_ramp", T.t("v8_seconds", {"n": d.ramp_s})]]
		"harvest": return [["v8_effect_mana", "+%.1f" % float(d.mana[i])]]
	return []

func _pack(quality: String) -> void:
	# v15 pack: kind icon in the ring (a faint silhouette behind it when two are picked; the pair is centred as one),
	# one bead per option under the ring, a small "pick K of N" line clear of beads and plaque, the name on the plaque
	var kept: int = int(item.get("kept", 1))
	var shown: int = int(item.get("shown", 2))
	var off := 3.0 if kept > 1 else 0.0
	if kept > 1:
		var sil := _picture("icon_pk_" + str(item.kind), Vector2(44.5 + off, 42 - off), Vector2(40, 40), "KindSilhouette")
		sil.modulate = Color(colour(quality), 0.32)
	_picture("icon_pk_" + str(item.kind), Vector2(44.5 - off, 42 + off), Vector2(40, 40), "KindIcon").modulate = colour(quality)
	for k in shown:
		_picture("bead15_" + quality, Vector2(base_size.x * 0.5 - 6 + (k - (shown - 1) * 0.5) * 15.0, 112), Vector2(12, 12), "Bead%d" % k)
	var pick: Label = _label(T.t("v8_pack_pick", {"k": kept, "n": shown}), Vector2(14, 126), Vector2(base_size.x - 28, 13), 9, V8.DIM)
	pick.name = "PickLine"
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label = _label(T.t("pack_kind_" + str(item.kind)), Vector2(base_size.x * 0.5 - 44, 143), Vector2(88, 18), 12, V8.INK, true)

func _rune() -> void:
	# v15 rune card: slot15 background + grade light (both the full 64 cell) → rune → the single-stone card frame on top
	_picture("rune_%s_g%d" % [item.rune, int(item.get("grade", 1))], Vector2(11, 9), Vector2(42, 42), "RuneIcon")
	_picture("rune15_card_frame", Vector2.ZERO, base_size, "FrameTop")

func _stat(key: String, value: String, at: Vector2, width: float) -> void:
	_label(T.t(key), at, Vector2(width * 0.68, 15), 10, V8.DIM)
	var label: Label = _label(value.replace(".", ",") if T.lang == "tr" else value, at + Vector2(width * 0.62, 0), Vector2(width * 0.38, 15), 10, V8.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _label(text: String, at: Vector2, extent: Vector2, font_size: int, tint: Color, display: bool = false) -> Label:
	var label: Label = S.label(text, font_size, tint, "head" if display else "bold")
	# clip before sizing: a Label sized first keeps its full-text minimum width and spills out of its plaque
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
	var picture: TextureRect = TextureRect.new()
	picture.name = node_name
	picture.texture = V8.tex(key)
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
	var host := get_parent()
	if host is BaseButton:                 # interactive faces (merchant, ritual, offers) react to hover
		host.mouse_entered.connect(func() -> void: set_hover(true))
		host.mouse_exited.connect(func() -> void: set_hover(false))
	pivot_offset = size * 0.5
	_refresh_states()

func set_hover(value: bool) -> void:
	if _hover == value:
		return
	_hover = value
	pivot_offset = size * 0.5
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE * (1.03 if value else 1.0), 0.12)
	_refresh_states()

## Glow strength by rarity: common barely, legendary clearly (decision: rare light is subtle and well made).
func _glow_base() -> float:
	return [0.14, 0.2, 0.28, 0.36, 0.46][QUALITIES.find(quality_of(item)) if QUALITIES.has(quality_of(item)) else 0]

func _refresh_states() -> void:
	if highlight != null:
		highlight.visible = _selected or _hover
		highlight.modulate.a = 1.0 if _selected else 0.45
	set_process(backlight != null and (_hover or _selected or QUALITIES.find(quality_of(item)) >= 2))
	if backlight != null and not is_processing():
		backlight.modulate.a = _glow_base()

func _process(dt: float) -> void:
	if backlight == null:
		return
	_glow_t += dt
	var breathe := 0.0 if QUALITIES.find(quality_of(item)) < 2 else 0.25 * sin(_glow_t * 1.6)
	var lift := 1.7 if _hover else (1.35 if _selected else 1.0)
	backlight.modulate.a = clampf(_glow_base() * lift * (1.0 + breathe), 0.0, 0.9)

func set_offer_state(sold: bool, reason: String = "") -> void:
	var signature: String = var_to_str([sold, reason])
	if signature == _offer_signature:
		return
	_offer_signature = signature
	for old: Node in overlay.get_children():
		overlay.remove_child(old)
		old.queue_free()
	if not sold and reason == "":
		return
	var dim: ColorRect = ColorRect.new()
	# blocked: a light veil so the stats stay readable (user, 2026-11-04: "the texts faded badly"); sold: darker
	dim.color = Color(V8.SCRIM, 0.55 if sold else 0.3)
	dim.size = base_size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	if sold:
		var stamp: TextureRect = TextureRect.new()
		stamp.name = "SoldStamp"
		stamp.texture = V8.tex("stamp8_sold")
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.size = Vector2(minf(156, base_size.x - 8), 64)
		stamp.position = (base_size - stamp.size) * 0.5
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(stamp)
		var sold_text: Label = S.label(T.t("v8_sold"), 16, V8.SOLD_INK, "head")
		sold_text.size = Vector2(stamp.size.x - 24, 30)
		sold_text.position = (base_size - sold_text.size) * 0.5
		sold_text.pivot_offset = sold_text.size * 0.5
		sold_text.rotation = deg_to_rad(-12)
		sold_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		overlay.add_child(sold_text)
	else:
		# lock + reason as ONE dark plaque over the card's picture (emblem / sigil / rune), never over the stats
		# (user, 2026-11-04: "the lock and 'need 4 more' are badly aligned over the stats")
		var centre: Vector2 = {"tower": Vector2(88, 54), "passive": Vector2(75, 50), "pack": Vector2(64.5, 62), "rune": Vector2(32, 30)}[kind]
		var small: bool = base_size.x < 100
		var plaque := Panel.new()
		plaque.name = "BlockedPlaque"
		plaque.add_theme_stylebox_override("panel", V8.box("seat8", 6))
		plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaque.size = Vector2(base_size.x - 12, 34) if small else Vector2(base_size.x - 28, 26)
		plaque.position = (centre - plaque.size * 0.5).round()
		overlay.add_child(plaque)
		var lock_icon: TextureRect = TextureRect.new()
		lock_icon.name = "BlockedLock"
		lock_icon.texture = UI.tex("icon_lock")
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.size = Vector2(12, 12) if small else Vector2(16, 16)
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaque.add_child(lock_icon)
		var why: Label = S.label(reason, 9 if small else 11, V8.BLOCKED_INK, "bold")
		why.clip_text = true
		why.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plaque.add_child(why)
		if small:   # rune tile: lock on top, reason under it
			lock_icon.position = Vector2((plaque.size.x - 12) * 0.5, 3)
			why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			why.position = Vector2(2, 15)
			why.size = Vector2(plaque.size.x - 4, 16)
			_fit(why, 9, why.size.x)
		else:       # one line: lock + reason, centred as a group
			_fit(why, 11, plaque.size.x - 34)
			var font: Font = why.get_theme_font("font")
			var tw: float = font.get_string_size(reason, HORIZONTAL_ALIGNMENT_LEFT, -1, why.get_theme_font_size("font_size")).x
			var group: float = minf(16.0 + 5.0 + tw, plaque.size.x - 12.0)
			var x0: float = roundf((plaque.size.x - group) * 0.5)
			lock_icon.position = Vector2(x0, (plaque.size.y - 16) * 0.5)
			why.position = Vector2(x0 + 21, 0)
			why.size = Vector2(group - 21, plaque.size.y)

## Shrinks the font (down to 8 px) until the text fits the plaque width, so long names stay whole instead of trimmed.
func _fit(label: Label, font_size: int, width: float) -> void:
	var font: Font = label.get_theme_font("font")
	var fitted := font_size
	while fitted > 8 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > width - 4.0:
		fitted -= 1
	label.add_theme_font_size_override("font_size", fitted)

func _layout() -> void:
	if _layers != null:
		_layers.scale = size / base_size
