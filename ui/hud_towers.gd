extends RefCounted
## Shop class picker and passive descriptions; all surfaces reuse the existing Penpot skin.
const Towers := preload("res://scripts/towers.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
const HW := preload("res://ui/hud_widgets.gd")
const RV := preload("res://ui/rune_view.gd")
const Explain := preload("res://ui/effect_explain.gd")


static func shop(hud, parent: Control) -> void:
	parent.add_child(HW.title(T.t("towers")))
	var grid := GridContainer.new()
	grid.columns = 3
	for cls in Towers.data().classes:
		var cell := VBoxContainer.new()
		var sl := preload("res://ui/slot.gd").new(hud.game, "shop", -1, Vector2(84, 76))
		sl.name = "class_" + cls
		var body := {"tower": cls, "rarity": "common", "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}}
		sl.set_node(body)
		sl.on_click = func(_dbl): hud.game.buy_base_tower(cls)
		sl.tooltip_fn = func():
			var reason: String = hud.game.buy_base_tower_reason(cls)
			return preload("res://ui/merchant_skin.gd").body_tip(body) + "\n" + T.t("merchant_price", {"n": hud.game.tower_cost(), "currency": T.t("merchant_currency_stones")}) + ("\n" + T.t(reason) if reason != "" else "")
		hud.tower_shop_slots[cls] = sl
		cell.add_child(sl)
		# price chip like the rune singles: mana stone icon + amount, right under the slot
		var ch := HBoxContainer.new()
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		ch.add_theme_constant_override("separation", 3)
		ch.add_child(HW.icon("stone", 14))
		var price := S.label(str(hud.game.tower_cost()), 13, preload("res://ui/merchant_skin.gd").STONE, "bold")
		hud.tower_shop_prices[cls] = price
		ch.add_child(price)
		cell.add_child(ch)
		var title := S.label(T.t("tower_single_name", {"quality": T.t("rarity_common"), "class": T.t("class_" + cls)}), 12, S.TEXT_DIM)
		title.custom_minimum_size = Vector2(84, 32)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(title)
		grid.add_child(cell)
	parent.add_child(grid)



static func card_line(t) -> String:
	return "%s · %s\n%s" % [T.t("class_" + t.tower_class), T.t("rarity_" + t.rarity), preload("res://ui/merchant_skin.gd").body_stats({"rolls": t.rolls})]


static func passive_tip(item: Dictionary, tower = null) -> String:
	var id := str(item.passive)
	var ps := [item]
	var text := "[b]%s · %s[/b]\n" % [T.t("passive_" + id), T.t("passive_tier", {"n": int(item.tier)})]
	var vkey := "passive_value_" + id
	if id == "echo" and _values(ps, id).has("a"):
		vkey = "passive_value_echo_cycle"
	text += T.t(vkey, _display_values({"x": Towers.value(ps, id, "x") + 1.0} if id == "swift_decay" else _values(ps, id)))
	if tower == null:
		text += "\n" + T.t("passive_boosts", {"family": T.t("passive_family_" + id)})
	if T.has("passive_note_" + id):          # how it really works where that is not obvious (user, 2026-11-02)
		var nv := _values(ps, id)
		if id == "swift_decay":
			var x: float = Towers.value(ps, id, "x") + 1.0
			nv = {"x": snappedf(x, 0.01), "d": snappedf(1.0 / x, 0.01)}
		text += "\n[color=#C4BEB0]%s[/color]" % T.t("passive_note_" + id, _display_values(nv))
	if tower != null:
		text += "\n" + passive_context(item, tower.game.rl.compile_recipe(tower.rune) if tower.rune != null else {}, tower.game.rl, tower.passives, tower.tower_class)
	return text


## compiled must be the raw rune compiler result, before tower passives.
static func passive_context(item: Dictionary, compiled: Dictionary, rl,
		passives: Array = [], tower_class: String = "sharpshooter") -> String:
	return Explain.passive_context(item, compiled, rl, passives, tower_class)


static func _display_values(values: Dictionary) -> Dictionary:
	var result := values.duplicate()
	for key in result:
		if result[key] is int or result[key] is float:
			var number := float(result[key])
			var text := str(int(number)) if is_equal_approx(number, roundf(number)) else ("%.3f" % number).rstrip("0").rstrip(".")
			result[key] = text.replace(".", ",") if T.lang == "tr" else text
	return result


static func _values(ps: Array, id: String) -> Dictionary:
	var def: Dictionary = Towers.data().passives[id]
	var out := {}
	var i: int = ps[0].tier - 1
	match def.kind:
		"propagator": out = {"n": def.targets[i], "p": def.power[i]}
		"control", "life": out = {"m": def.mult[i]}
		"threshold": out = {"n": def.minus[i], "m": 1.0 + float(def.bonus[i])}
		"area": out = {"r": def.radius[i], "n": def.fragments[i]}
		"echo":
			var cyc: Array = def.get("cycle", {}).get(str(i + 1), [])
			out = {"n": def.every[i]} if cyc.is_empty() else {"n": "/".join(cyc.map(func(x): return str(int(x)))), "a": int(cyc[0]), "b": int(cyc[1])}
		"blood": out = {"p": float(def.per_kill[i]) * 100.0, "c": float(def.cap[i]) * 100.0}
		"momentum": out = {"m": def.mult[i], "s": def.ramp_s}
		"harvest": out = {"n": def.mana[i]}
	return out
