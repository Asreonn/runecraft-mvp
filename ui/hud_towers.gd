extends RefCounted
## Castle tower shelf and body descriptions; all surfaces reuse the existing Penpot skin.
## VN3-2b: the shelf sells the OPEN v2 bodies at G1 through game.buy_body (price game.body_price); the
## passive description surface went with the passive system.
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
const HW := preload("res://ui/hud_widgets.gd")


## Body display name: EN/TR straight from data/tower_bodies_v2.json.
static func body_name(body_id: String) -> String:
	var d: Dictionary = Bodies.def(body_id)
	return str(d.get(T.lang, d.get("en", body_id))) if not d.is_empty() else body_id


## The castle shelf (user 2026-11-24): a few random COMMON bodies of this run, at least two Attackers
## (scripts/bodies.gd castle_shelf, data tower_bodies_v2.json castle_shelf).
static func open_bodies(game) -> Array:
	return Bodies.castle_shelf(game)


static func shop(hud, parent: Control) -> void:
	parent.add_child(HW.title(T.t("towers")))
	var grid := GridContainer.new()
	grid.columns = 3
	for body_id in open_bodies(hud.game):
		var cell := VBoxContainer.new()
		var sl := preload("res://ui/slot.gd").new(hud.game, "shop", -1, Vector2(84, 76))
		sl.name = "body_" + body_id
		var item := {"tower": body_id, "grade": 1}
		sl.set_node(item)
		sl.on_click = func(_dbl): hud.game.buy_body(body_id, 1)
		sl.tooltip_fn = func():
			var reason: String = hud.game.buy_body_reason(body_id, 1)
			return preload("res://ui/merchant_skin.gd").body_tip(item) + "\n" + T.t("merchant_price", {"n": hud.game.body_price(body_id, 1), "currency": T.t("merchant_currency_stones")}) + ("\n" + T.t(reason) if reason != "" else "")
		hud.tower_shop_slots[body_id] = sl
		cell.add_child(sl)
		# price chip like the rune singles: mana stone icon + amount, right under the slot
		var ch := HBoxContainer.new()
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		ch.add_theme_constant_override("separation", 3)
		ch.add_child(HW.icon("stone", 14))
		var price := S.label(str(hud.game.body_price(body_id, 1)), 13, preload("res://ui/merchant_skin.gd").STONE, "bold")
		hud.tower_shop_prices[body_id] = price
		ch.add_child(price)
		cell.add_child(ch)
		var title := S.label(T.t("tower_single_body", {"name": body_name(body_id), "grade": "G1"}), 12, S.TEXT_DIM)
		title.custom_minimum_size = Vector2(84, 32)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(title)
		grid.add_child(cell)
	parent.add_child(grid)
