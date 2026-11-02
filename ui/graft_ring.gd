extends Control
## Graft choice ring (user, 2026-11-02: "no popup in the middle of the screen: when I drop a rune on a graft socket
## around the rune, a new ring appears around the rune and I choose there, without leaving the craft table").
## Lives inside the craft table over its engraved circle. The dropped donor sits in the middle; its abilities sit on
## a ring around it: open ones can be chosen, locked ones are sealed with their unlock grade. Hover = what this
## ability adds in this socket (trigger, export, returned runes, fee). Click = graft it. Esc / right-click / ✕ =
## cancel (the donor stays in the inventory). Keys: ←/→ select, Enter confirm.
## Pieces are existing Penpot exports (craft_circle, slots, grade lights, icon_close); nothing is a popup window.

signal confirmed

const S := preload("res://ui/style.gd")
const Slot := preload("res://ui/slot.gd")
const UISkin := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")

const R := 84.0                  # ring radius (same circle as the ability sockets)
const CH := 46.0                 # choice socket
const OPEN_S := 0.24             # open animation

var game
var table                        # craft table (null in tests that build the ring alone)
var centre := Vector2(112, 116)
var ability := ""
var inventory_index := -1
var donor: Dictionary
var host: Dictionary
var selected_pick := ""
var rows: Array = []             # [{ability, slot, label, locked, ang}]
var centre_slot
var close_btn: Button
var from := Vector2.ZERO         # centre of the socket the donor was dropped on (the ring grows from there)
var open_t := 1.0
var spin := 0.0


func _init(g, tbl = null) -> void:
	game = g
	table = tbl
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	set_process(false)
	confirmed.connect(_confirm_pick)


## Opens the ring for dropping inventory rune `idx` on the base's ability `slot`. False if that cannot be grafted.
func open_for(slot: String, idx: int, from_pos = null) -> bool:
	if game.craft.base == null or idx < 0 or idx >= game.inventory.size():
		return false
	var d = game.inventory[idx]
	if d == null or d.has("passive"):
		return false
	var host_open := false
	for a in game.spec.runes[game.craft.base.rune].abilities:
		if a.id == slot and int(a.grade) <= int(game.craft.base.grade):
			host_open = true
	if not host_open:
		return false
	_clear()
	ability = slot
	inventory_index = idx
	donor = d
	host = game.craft.base
	selected_pick = ""
	from = from_pos if from_pos is Vector2 else centre
	centre_slot = Slot.new(game, "pick", -1, Vector2(64, 64))
	centre_slot.set_node(donor)
	centre_slot.tooltip_fn = func(): return game.hud.tip_for(donor) if game.hud else ""
	add_child(centre_slot)
	var all: Array = game.spec.runes[donor.rune].abilities
	for i in all.size():
		var a: Dictionary = all[i]
		var locked: bool = int(a.grade) > int(donor.grade)
		var s = Slot.new(game, "pick", i, Vector2(CH, CH))
		s.glyph = UISkin.tex("icon_ab_" + str(a.id))      # the ability's own icon in its family colour (Penpot icons v8)
		s.glyph_tint = S.FAMILY_TINT.get(str(donor.rune), S.ICON_FG)
		s.locked = locked
		s.hint = ""
		var id := str(a.id)
		s.on_click = func(_dbl):
			if locked:
				return
			select_pick(id)
			if selected_pick == id:
				_confirm_pick()
		s.tooltip_fn = func(): return _tip(id, locked, int(a.grade))
		add_child(s)
		var txt: String = game.rl.ability_name(donor.rune, id) if not locked else T.t("grade_short", {"g": int(a.grade)})
		var l := S.label(txt, 11, S.TEXT_MUTED if locked else S.TRIM_LIGHT, "bold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(92, 16)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.add_theme_constant_override("outline_size", 4)
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.95))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		rows.append({"ability": id, "slot": s, "label": l, "locked": locked, "ang": -PI * 0.5 + TAU * float(i) / maxf(all.size(), 1)})
	close_btn = Button.new()
	UISkin.button(close_btn, "btn_bad")
	close_btn.text = T.t("cancel")
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.custom_minimum_size = Vector2(96, 34)
	close_btn.size = Vector2(96, 34)
	close_btn.tooltip_text = T.t("pick_cancel")
	close_btn.pressed.connect(cancel)
	add_child(close_btn)
	open_t = 0.0
	visible = true
	set_process(true)
	grab_focus()
	_layout()
	if table != null:
		table.ring_changed()
	return true


func select_pick(pick: String) -> void:
	if not game.store.pick_valid(donor, pick):
		return
	var back: Array = game.store.pick_returns(donor, pick)
	if back.size() > game.store.free_slots() + 1:
		game.notify(T.t("msg_inv_full"))
		return
	selected_pick = pick
	for r in rows:
		r.slot.selected = r.ability == pick
		r.slot.queue_redraw()
	if table != null:
		table.ring_changed()


func _confirm_pick() -> void:
	# reject a stale ring (the inventory or the table rune changed through another input path)
	if selected_pick == "" or inventory_index < 0 or inventory_index >= game.inventory.size() or not is_same(game.craft.base, host) or not is_same(game.inventory[inventory_index], donor):
		return
	var pick := selected_pick
	var at: Vector2 = from
	close()
	if game.craft_add(ability, inventory_index, pick) and table != null:
		table.ring_grafted(ability, at)


func cancel() -> void:
	close()


func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	selected_pick = ""
	_clear()
	if game.hud and game.hud.tip_owner != null and not is_instance_valid(game.hud.tip_owner):
		game.hud.tip_owner = null
	if table != null:
		table.ring_changed()


func _clear() -> void:
	for r in rows:
		if game.hud:
			game.hud.hide_tip(r.slot)
		r.slot.queue_free()
		r.label.queue_free()
	rows.clear()
	if is_instance_valid(centre_slot):
		if game.hud:
			game.hud.hide_tip(centre_slot)
		centre_slot.queue_free()
	centre_slot = null
	if is_instance_valid(close_btn):
		close_btn.queue_free()
	close_btn = null


## Status line of the craft table while the ring is open.
func status_text() -> String:
	var head := "%s → %s" % [game.rl.node_label(donor), game.rl.ability_name(host.rune, ability)]
	if selected_pick != "":
		return head + "\n" + game.rl.ability_name(donor.rune, selected_pick)
	return head + "\n" + T.t("pick_title")


func _tip(pick: String, locked: bool, grade: int) -> String:
	var t := "[b][color=#ECE6D6]%s[/color][/b]  [color=#8C877D]%s[/color]\n" % [game.rl.ability_name(donor.rune, pick), T.t("grade_short", {"g": grade})]
	if locked:
		return t + "[color=#8C877D]%s[/color]" % T.t("pick_locked", {"g": grade})
	return t + _preview_text(pick)


func _preview_text(pick: String) -> String:
	var carrier := ""
	for a in game.spec.runes[host.rune].abilities:
		if a.id == ability:
			carrier = str(a.carrier)
	var lines := [game.rl.ability_desc(donor.rune, pick, int(donor.grade)), "[color=#C4BEB0]%s[/color]" % game.rl.slot_trigger(donor.rune, pick), T.t("graft_conversion"), game.rl.slot_trigger(host.rune, ability), game.rl.picked_export_preview(donor, pick, carrier)]
	var split: Array = game.store.pick_split(donor, pick)
	var back: Array = split[1]
	if not back.is_empty():
		var names := []
		for n in back:
			names.append(game.rl.node_label(n))
		lines.append("[color=#F2C14E]%s[/color]" % T.t("pick_returns", {"list": ", ".join(names)}))
		if back.size() > game.store.free_slots() + 1:
			lines.append("[color=#FF8C83]%s[/color]" % T.t("msg_inv_full"))
	var n: int = game.rl.node_size(game.store.merged()) if not game.craft.pending.is_empty() else game.rl.node_size(host)
	lines.append("[color=#8C877D]%s[/color]" % T.t("pick_fee", {"n": roundi(game.rl.graft_fee(n + game.rl.node_size(split[0])))}))
	return "\n".join(lines)


func _layout() -> void:
	var k := _ease(open_t)
	if is_instance_valid(centre_slot):
		var c: Vector2 = from.lerp(centre, k)
		centre_slot.position = (c - Vector2(32, 32)).round()
		centre_slot.scale = Vector2.ONE * lerpf(0.6, 1.0, k)
		centre_slot.pivot_offset = Vector2(32, 32)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var ki := _ease(clampf(open_t * 1.25 - 0.06 * i, 0.0, 1.0))
		var p: Vector2 = centre + Vector2(cos(r.ang), sin(r.ang)) * R * ki
		r.slot.position = (p - Vector2(CH, CH) * 0.5).round()
		r.slot.modulate.a = ki
		var below: bool = sin(r.ang) > -0.2
		var lp := p + Vector2(-46, CH * 0.5 + 1.0 if below else -CH * 0.5 - 17.0)
		lp.x = clampf(lp.x, 0.0, size.x - 92.0)
		r.label.position = lp.round()
		r.label.modulate.a = ki
	if is_instance_valid(close_btn):
		close_btn.position = Vector2(centre.x - 48, centre.y + R + 26)
		close_btn.modulate.a = k


static func _ease(x: float) -> float:
	var t := clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * t * t * t + 1.2 * t * t        # ease-out with a small overshoot


func _process(dt: float) -> void:
	spin += dt
	if open_t < 1.0:
		open_t = minf(1.0, open_t + dt / OPEN_S)
		_layout()
	# a ring whose donor or table rune changed elsewhere closes itself
	if inventory_index >= game.inventory.size() or not is_same(game.inventory[inventory_index], donor) or not is_same(game.craft.base, host):
		close()
		return
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_RIGHT or (ev.button_index == MOUSE_BUTTON_LEFT and (ev.position - centre).length() > R + CH):
			cancel()
			accept_event()


func _input(ev: InputEvent) -> void:
	if not visible or not (ev is InputEventKey) or not ev.pressed:
		return
	match ev.keycode:
		KEY_ESCAPE:
			cancel()
		KEY_ENTER, KEY_KP_ENTER:
			if selected_pick != "":
				_confirm_pick()
		KEY_LEFT, KEY_RIGHT:
			var open := rows.filter(func(r): return not r.locked)
			if open.is_empty():
				return
			var i := -1
			for j in open.size():
				if open[j].ability == selected_pick:
					i = j
			i = posmod(i + (1 if ev.keycode == KEY_RIGHT else -1), open.size()) if i >= 0 else 0
			select_pick(open[i].ability)
		_:
			return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var k := _ease(open_t)
	var col: Color = S.FAMILY_TINT.get(str(donor.get("rune", "")), S.RUNE)
	var c: Vector2 = from.lerp(centre, k)
	# the donor's own disc: dark stone well + the engraved circle turning the other way, lit in the donor colour
	draw_circle(c, (R + CH * 0.5 + 6.0) * k, Color(0.06, 0.06, 0.08, 0.86 * k))
	draw_set_transform(c, -spin * 0.5, Vector2.ONE * k)
	var d := (R + CH * 0.5) * 2.0
	draw_texture_rect(UISkin.tex("craft_circle"), Rect2(Vector2(-d, -d) * 0.5, Vector2(d, d)), false, Color(1, 1, 1, 0.9))   # the arena's own circle
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(c, (R + CH * 0.5 + 4.0) * k, 0.0, TAU, 64, Color(col, 0.55 + 0.25 * sin(spin * 3.0)), 2.0, true)
	# conduit from the socket the rune was dropped on
	if from.distance_to(centre) > 4.0:
		draw_line(from, c, Color(col, 0.35 * k), 2.0, true)
	# spokes to the open choices; the selected one burns
	for r in rows:
		if r.locked:
			continue
		var p: Vector2 = r.slot.position + Vector2(CH, CH) * 0.5
		var sel: bool = r.ability == selected_pick
		draw_line(c.lerp(p, 0.42), c.lerp(p, 0.7), Color(S.BEVEL_DARK, 0.9 * k), 4.0, true)
		draw_line(c.lerp(p, 0.42), c.lerp(p, 0.7), Color(col, (0.9 if sel else 0.35) * k), 2.0 if sel else 1.0, true)
