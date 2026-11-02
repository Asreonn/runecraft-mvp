extends RefCounted
## Shop class picker and passive descriptions; all surfaces reuse the existing Penpot skin.
const Towers := preload("res://scripts/towers.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
const HW := preload("res://ui/hud_widgets.gd")
const RV := preload("res://ui/rune_view.gd")


static func shop(hud, parent: Control) -> void:
	parent.add_child(HW.title(T.t("towers")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for cls in Towers.data().classes:
		var b := HW.btn("", "btn", Vector2(0, 44), "class_" + cls, func():    # Penpot icon (rcui / icon_class_*)
			hud.game.chosen_class = cls
			hud.game.changed.emit())
		b.add_theme_constant_override("icon_max_width", 30)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.name = "class_" + cls
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = hud.game.chosen_class == cls
		b.tooltip_text = T.t("class_" + cls) + "\n" + T.t("class_desc_" + cls) + "\n" + T.t("summon_class_note")
		row.add_child(b)
	parent.add_child(row)
	var chosen := S.label(T.t("class_" + hud.game.chosen_class), 13, S.TEXT_DIM)
	parent.add_child(chosen)
	var game = hud.game
	chosen.set_meta("class", game.chosen_class)
	var ids: Array = Towers.data().classes.keys()
	var refresh := func():
		if chosen.get_meta("class") == game.chosen_class:
			return
		chosen.set_meta("class", game.chosen_class)
		chosen.text = T.t("class_" + game.chosen_class)
		for i in row.get_child_count():
			row.get_child(i).button_pressed = ids[i] == game.chosen_class
	game.changed.connect(refresh)
	hud.tree_exiting.connect(func(): game.changed.disconnect(refresh))
	var pack := HW.btn(T.t("passive_pack", {"n": int(Towers.data().passive_pack_mana)}), "btn", Vector2(0, 38), "mana", func(): hud.game.buy_passive_pack())
	parent.add_child(pack)


static func card_line(t) -> String:
	return T.t("tower_rolls", {"cls": T.t("class_" + t.tower_class), "rarity": T.t("rarity_" + t.rarity),
		"a": "%.2f" % float(t.rolls.get("attack", 1.0)), "p": "%.2f" % float(t.rolls.get("power", 1.0)), "r": "%.2f" % float(t.rolls.get("range_add", 0.0))})


static func passive_tip(item: Dictionary, tower = null) -> String:
	var id := str(item.passive)
	var ps := [item]
	var text := "[b]%s · %s[/b]\n" % [T.t("passive_" + id), T.t("passive_tier", {"n": int(item.tier)})]
	var vkey := "passive_value_" + id
	if id == "echo" and _values(ps, id).has("a"):
		vkey = "passive_value_echo_cycle"
	text += T.t(vkey, {"x": Towers.value(ps, id, "x") + 1.0} if id == "swift_decay" else _values(ps, id))
	text += "\n" + T.t("passive_boosts", {"family": T.t("passive_family_" + id)})
	if T.has("passive_note_" + id):          # how it really works where that is not obvious (user, 2026-11-02)
		var nv := _values(ps, id)
		if id == "swift_decay":
			var x: float = Towers.value(ps, id, "x") + 1.0
			nv = {"x": snappedf(x, 0.01), "d": snappedf(1.0 / x, 0.01)}
		text += "\n[color=#C4BEB0]%s[/color]" % T.t("passive_note_" + id, nv)
	if tower != null and not Towers.has_effect(tower.game.rl.compile_recipe(tower.rune) if tower.rune != null else {}, item):
		text += "\n[color=#FF8C83]%s[/color]" % T.t("passive_no_effect")
	return text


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
