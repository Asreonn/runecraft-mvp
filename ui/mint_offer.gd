extends Button
## N10 Mint Licence offer in the castle shop's rune grid: one card_v8 "exchange" tile (mana -> 1 mana stone).
## Lives in the rune catalogue's empty cells, so the castle panel never grows (Claude design 2026-12-02).
const Card := preload("res://ui/card_v8.gd")
const T := preload("res://ui/i18n.gd")
var hud
var visual: Control
var _sig := ""


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	name = "MintExchange"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	preload("res://ui/rune_ui.gd").attach_button_fx(self)
	mouse_entered.connect(func(): if hud != null: hud.show_tip(T.t("merchant_mint_exchange"), self))
	mouse_exited.connect(func(): if hud != null: hud.hide_tip(self))


## offer: merchants._mint_offer() ({price, remaining}); cap: exchanges per wave; reason: merchants.offer_reason().
func sync(offer: Dictionary, cap: int, reason: String) -> void:
	var left: int = int(offer.get("remaining", 0))
	var price: int = int(offer.get("price", 0))
	var sig := var_to_str([left, cap, price, reason])
	if sig == _sig:
		return
	_sig = sig
	var size_now: Vector2 = custom_minimum_size
	if visual != null:
		remove_child(visual)
		visual.queue_free()
	visual = Card.new()
	visual.setup({"exchange": "mint", "title": "%s %d/%d" % [T.t("merchant_mint_title"), left, cap]}, price, "mana", true)
	add_child(visual)
	visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = size_now if size_now.x > 0.0 else visual.base_size
	if size_now.x > 0.0:
		visual.custom_minimum_size = size_now
	disabled = reason != ""
	var need := ""
	if left > 0 and reason == "merchant_mana" and hud != null:
		need = T.t("v8_need_more", {"n": ceili(float(price) - hud.game.mana)})
	visual.set_offer_state(left <= 0, need)
