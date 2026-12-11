extends Button
## The same v8 pack component is used by the storefront and the opened-pack ritual.
const S := preload("res://ui/style.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
const V8 := preload("res://ui/style_v8.gd")
const CardV8 := preload("res://ui/card_v8.gd")
var hud
var tooltip_fn: Callable
var pack: Dictionary = {}
var price: int = 0
var currency: String = "stones":
	set(value):
		currency = value
		if card_face != null:
			card_face.price_seat.get_child(0).texture = preload("res://ui/skin.gd").tex("icon_stone" if value == "stones" else "icon_mana")
			card_face.price_label.add_theme_color_override("font_color", V8.STONE_INK if value == "stones" else V8.MANA_INK)
var shown: int = 2
var kept: int = 1
var caption: Label
var type_label: Label
var card_face: Control

func setup(value: Dictionary, cost: int, counts: Dictionary) -> void:
	preload("res://ui/rune_ui.gd").attach_button_fx(self)
	focus_mode = Control.FOCUS_NONE   # mouse cards: never keep keyboard focus (keys must reach the game, AO8)
	pack = value.duplicate(true)
	price = cost
	shown = int(counts.get("shown", 2))
	kept = int(counts.get("kept", 1))
	custom_minimum_size = Vector2(100, 146)
	size = custom_minimum_size
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	card_face = CardV8.new()
	card_face.name = "CardFace"
	var shown_pack: Dictionary = pack.duplicate(true)
	shown_pack.shown = shown
	shown_pack.kept = kept
	card_face.setup(shown_pack, cost, currency)
	add_child(card_face)
	card_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption = card_face.title_label
	type_label = S.label(T.t("offer_type_pack"), 12)
	type_label.hide()
	add_child(type_label)
	set_meta("card_type", "pack")
	set_meta("texture_key", "pack13_" + str(pack.quality))
	mouse_entered.connect(func() -> void:
		var text: String = str(tooltip_fn.call()) if tooltip_fn.is_valid() else M.pack_name(pack)
		if hud != null:
			tooltip_text = ""
			hud.show_tip(text, self)
		else: tooltip_text = text)
	mouse_exited.connect(_hide_tip)
	visibility_changed.connect(func() -> void:
		if not visible: _hide_tip())
	tree_exiting.connect(_hide_tip)

func set_offer_state(sold: bool, reason: String = "") -> void:
	card_face.set_offer_state(sold, reason)
	disabled = sold or reason != ""

func _hide_tip() -> void:
	if hud != null: hud.hide_tip(self)
