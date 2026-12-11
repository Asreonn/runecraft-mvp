extends Button
## Merchant and tooltip item wrapper around the shared, authoritative v8 card face.
const S := preload("res://ui/style.gd")
const M := preload("res://ui/merchant_skin.gd")
const T := preload("res://ui/i18n.gd")
const CardV8 := preload("res://ui/card_v8.gd")
var item: Dictionary = {}
var hud
var type_label: Label
var price_label: Label
var on_click: Callable
var tooltip_fn: Callable
var card_face: Control
var dim: bool = false:
	set(value):
		dim = value
		disabled = dim or locked
var locked: bool = false:
	set(value):
		locked = value
		disabled = dim or locked

func setup(value: Dictionary, cost: int, base: bool = false, currency: String = "stones") -> void:
	preload("res://ui/rune_ui.gd").attach_button_fx(self)
	focus_mode = Control.FOCUS_NONE   # mouse cards: never keep keyboard focus (keys must reach the game, AO8)
	item = value.duplicate(true)
	card_face = CardV8.new()
	card_face.name = "CardFace"
	card_face.setup(item, cost, currency)
	custom_minimum_size = card_face.base_size
	size = custom_minimum_size
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(card_face)
	card_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	price_label = card_face.price_label
	# Kept as a hidden API alias for older tooling. v8 communicates category by silhouette.
	type_label = S.label(T.t("offer_type_tower" if base else "offer_type_body"), 12)
	type_label.name = "LegacyTypeLabel"
	type_label.hide()
	add_child(type_label)
	set_meta("card_type", card_face.kind)
	set_meta("texture_key", card_face.get_meta("texture_key"))
	pressed.connect(func() -> void:
		if on_click.is_valid(): on_click.call(false))
	mouse_entered.connect(_show_tip)
	mouse_exited.connect(_hide_tip)
	visibility_changed.connect(func() -> void:
		if not visible: _hide_tip())
	tree_exiting.connect(_hide_tip)

func set_offer_state(sold: bool, reason: String = "") -> void:
	card_face.set_offer_state(sold, reason)
	disabled = sold or reason != ""

func _show_tip() -> void:
	if hud != null and item.has("tower"):
		tooltip_text = ""
		var extra := ""
		if card_face != null and card_face.get("_blocked_reason") != null and str(card_face._blocked_reason) != "":
			extra = str(card_face._blocked_reason)
		hud.tips.show_body_tip(item, self, extra)
		return
	if not tooltip_fn.is_valid(): return
	var text: String = str(tooltip_fn.call())
	if hud != null:
		tooltip_text = ""
		hud.show_tip(text, self)
	else:
		tooltip_text = text.replace("[b]", "").replace("[/b]", "")

func _hide_tip() -> void:
	if hud != null: hud.hide_tip(self)
