extends Button
## Rune purchase adapter around the same card component used by loot surfaces.
const Card := preload("res://ui/card_v8.gd")
var hud
var node: Dictionary
var visual: Control
var price_label: Label
var tooltip_fn: Callable
var dim := false:
	set(value):
		dim = value
		disabled = value or locked
		_sync()
var locked := false:
	set(value):
		locked = value
		disabled = value or dim
		_sync()

func setup(item: Dictionary, cost: int) -> void:
	preload("res://ui/rune_ui.gd").attach_button_fx(self)
	focus_mode = Control.FOCUS_NONE
	node = item
	visual = Card.new()
	visual.setup(item, cost, "mana", true)
	custom_minimum_size = visual.base_size
	size = custom_minimum_size
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(visual)
	visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	price_label = visual.price_label
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): if tooltip_fn.is_valid(): hud.show_tip(tooltip_fn.call(), self))
	mouse_exited.connect(func(): hud.hide_tip(self))

func _sync() -> void:
	if visual == null or hud == null:
		return
	var cost: int = hud.game.castle_rune_price(str(node.rune), int(node.get("grade", 1)))
	var reason: String = "merchant_full" if hud.game.inv_free_slots() < 1 else ("merchant_mana" if hud.game.mana < cost else "")
	var text: String = preload("res://ui/i18n.gd").t("v8_need_more", {"n": ceili(cost - hud.game.mana)}) if reason == "merchant_mana" else (preload("res://ui/i18n.gd").t("v8_bag_full") if reason == "merchant_full" else "")
	visual.set_offer_state(false, text)

## D21: show this family at another grade (the card is rebuilt; the price label follows).
func set_grade(grade: int, cost: int) -> void:
	if visual != null:
		remove_child(visual)
		visual.queue_free()
	node = {"rune": node.rune, "grade": grade, "grafts": {}}
	visual = Card.new()
	visual.setup(node, cost, "mana", true)
	add_child(visual)
	visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	price_label = visual.price_label
	_sync()
