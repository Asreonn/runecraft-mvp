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
const Slot := preload("res://ui/arena_slot_v8.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const Describe := preload("res://scripts/rune_describe.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")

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
var hovered_pick := ""
var rows: Array = []             # [{ability, slot, label, locked, ang}]
var centre_slot
var close_btn: Button
var root_transfer_btn: Button
var from := Vector2.ZERO         # centre of the socket the donor was dropped on (the ring grows from there)
var open_t := 1.0
var spin := 0.0


func _init(g, tbl = null) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = g
	table = tbl
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	if has_meta(&"ui_frame_usec"):
		remove_meta(&"ui_frame_usec")
	set_process(false)
	confirmed.connect(_confirm_pick)


## Opens the ring for dropping inventory rune `idx` on the base's ability `slot`. False if that cannot be grafted.
func open_for(slot: String, idx: int, from_pos = null) -> bool:
	if game.craft.base == null or idx < 0 or idx >= game.inventory.size():
		return false
	var d = game.inventory[idx]
	if d == null or d.has("tower"):
		return false
	if not game.store.graft_slots_open(game.store.merged(), {slot: []}):
		return false
	_clear()
	ability = slot
	inventory_index = idx
	donor = d
	host = game.craft.base
	selected_pick = ""
	from = from_pos if from_pos is Vector2 else centre
	centre_slot = Slot.new(game, "pick", -1, Vector2(64, 64))
	centre_slot.arena_kind = "host"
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
		if not locked:
			s.mouse_entered.connect(func():
				hovered_pick = id
				if table != null: table.update_cost())
			s.mouse_exited.connect(func():
				if hovered_pick == id:
					hovered_pick = ""
					if table != null: table.update_cost())
		add_child(s)
		var txt: String = game.rl.ability_name(donor.rune, id) if not locked else T.t("grade_short", {"g": int(a.grade)})
		var l := S.label(txt, 13, S.TEXT_MUTED if locked else S.TRIM_LIGHT, "bold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(132, 24)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.add_theme_constant_override("outline_size", 2)
		l.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.95))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		rows.append({"ability": id, "slot": s, "label": l, "locked": locked, "ang": -PI * 0.5 + TAU * float(i) / maxf(all.size(), 1)})
	close_btn = Button.new()
	V8.skin_button(close_btn, "stone")
	close_btn.text = T.t("cancel")
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.custom_minimum_size = Vector2(96, 34)
	close_btn.size = Vector2(96, 34)
	close_btn.tooltip_text = T.t("pick_cancel")
	close_btn.pressed.connect(cancel)
	add_child(close_btn)
	close_btn.visible = table == null # the table has the sole Cancel action while this ring is open
	if offers_root_transfer(game.rl.spec, host, donor, ability):
		_add_root_transfer_button()
	open_t = 0.0
	visible = true
	set_process(true)
	grab_focus()
	_layout()
	if table != null:
		table.ring_changed()
	return true


static func offers_root_transfer(spec: Dictionary, base: Dictionary, source: Dictionary, slot: String) -> bool:
	return source.get("rune") == base.rune and RuneModes.is_g1_pick(spec, base.rune, slot)


func _add_root_transfer_button() -> void:
	root_transfer_btn = Button.new()
	root_transfer_btn.name = "RootTransfer"
	V8.skin_button(root_transfer_btn, "stone")
	root_transfer_btn.focus_mode = Control.FOCUS_ALL
	root_transfer_btn.add_theme_font_size_override("font_size", 13)
	root_transfer_btn.custom_minimum_size = Vector2(184, 30)
	root_transfer_btn.text = game.rl._t("v4_root_transfer_opt")
	root_transfer_btn.pressed.connect(_confirm_root_transfer)
	add_child(root_transfer_btn)
	_update_root_transfer_button()


func _update_root_transfer_button() -> void:
	var check: Dictionary = game.can_root_replace(donor)
	var tip: String
	if check.ok:
		if not game.store.root_replacement_returns_fit(inventory_index):
			tip = T.t("msg_inv_full")
			check.ok = false
		else:
			var fee: int = game.craft_fee_for(host, donor, {})
			tip = "[%s]\n%s" % [game.rl._t("v4_mode_root"),
				game.rl._t("v4_root_transfer_desc", {"src": game.rl.node_label(donor), "dst": game.rl.node_label(host)})]
			tip += "\n" + T.t("pick_fee", {"n": fee})
	else:
		match check.get("code", ""):
			"root_grade_too_low":
				tip = game.rl._t("v4_root_need_grade", {"need": check.need, "have": check.have})
			"root_family_mismatch":
				tip = game.rl._t("v4_root_family_mismatch")
			"root_cycle":
				tip = game.rl._t("v4_root_cycle")
			_:
				tip = str(check.get("reason", T.t("incompatible")))
	root_transfer_btn.disabled = not check.ok
	root_transfer_btn.tooltip_text = tip


func _confirm_root_transfer() -> void:
	if not _is_current() or not is_instance_valid(root_transfer_btn) or root_transfer_btn.disabled:
		return
	var index := inventory_index
	close()
	game.craft_set_root_replacement(index)


func _is_current() -> bool:
	return inventory_index >= 0 and inventory_index < game.inventory.size() \
		and is_same(game.craft.base, host) and is_same(game.inventory[inventory_index], donor)


func select_pick(pick: String) -> void:
	if not _is_current() or not game.store.pick_valid(donor, pick):
		return
	selected_pick = pick
	for r in rows:
		r.slot.selected = r.ability == pick
		r.slot.queue_redraw()
	if table != null:
		table.ring_changed()


func _confirm_pick() -> void:
	# reject a stale ring (the inventory or the table rune changed through another input path)
	if selected_pick == "" or not _is_current():
		return
	var pick := selected_pick
	var split: Array = game.store.pick_split(donor, pick)
	if split[1].size() > game.store.free_slots(inventory_index):
		game.notify_key("msg_inv_full", T.t("msg_inv_full"))
		return
	var preview := Describe.craft_mode_summary(game.rl, game.store.merged(), ability, split[0], pick)
	if not preview.ok:
		game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": preview.reason}))
		return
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
	if has_meta(&"ui_frame_usec"):
		remove_meta(&"ui_frame_usec")
	set_process(false)
	selected_pick = ""
	hovered_pick = ""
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
		close_btn.hide()
		close_btn.queue_free()
	close_btn = null
	if is_instance_valid(root_transfer_btn):
		root_transfer_btn.hide()
		root_transfer_btn.queue_free()
	root_transfer_btn = null


func projected_fee() -> int:
	if donor == null or host == null or ability.is_empty():
		return 0
	var pick := hovered_pick if hovered_pick != "" else selected_pick
	if pick == "":
		for r in rows:
			if not r.locked:
				pick = str(r.ability)
				break
	if pick == "":
		return 0
	var split: Array = game.store.pick_split(donor, pick)
	var projected: Dictionary = game.craft.pending.duplicate()
	projected[ability] = projected.get(ability, []) + [split[0]]
	return int(game.craft_fee_for(host, game.craft.get("root_replacement"), projected))


## Status line of the craft table while the ring is open.
func status_text() -> String:
	var head := "%s → %s" % [game.rl.node_label(donor), game.rl.ability_name(host.rune, ability)]
	if selected_pick != "":
		return head + "\n" + game.rl.ability_name(donor.rune, selected_pick)
	return head + "\n" + T.t("pick_title")


func _tip(pick: String, locked: bool, grade: int) -> String:
	var t := "[b][color=#ECE6D6]%s[/color][/b]  [color=#8C877D]%s[/color]\n" % [game.rl.ability_name(donor.rune, pick), T.t("grade_short", {"g": grade})]
	if locked:
		var native := RuneModes.is_g1_pick(game.rl.spec, donor.rune, pick)
		return t + "[lb]%s[rb]\n[color=#8C877D]%s[/color]" % [game.rl._t("v4_mode_native" if native else "v4_mode_mechanic"),
			T.t("pick_locked", {"g": grade})]
	return t + _preview_text(pick)


func _preview_text(pick: String) -> String:
	if donor == null or host == null or ability.is_empty():
		return ""
	if inventory_index >= 0 and not _is_current():
		return ""
	var split: Array = game.store.pick_split(donor, pick)
	var receiver: Dictionary = game.store.merged() if inventory_index >= 0 and game.craft.base != null else host
	var preview := Describe.craft_mode_summary(game.rl, receiver, ability, split[0], pick)
	var lines := [
		"[b][lb]%s[rb][/b] %s" % [preview.badge, preview.summary if preview.ok else preview.reason],
		"[color=#9FD3FF]%s[/color] %s" % [T.t("graft_conversion"), game.rl.slot_trigger(host.rune, ability)],
	]
	if preview.ok:
		var carrier: String = game.rl.spec.runes[host.rune].ability_by_id[ability].carrier
		lines.append(game.rl.picked_export_preview(split[0], pick, carrier, receiver, ability))
	var back: Array = split[1]
	if not back.is_empty():
		var names := []
		for n in back:
			names.append(game.rl.node_label(n))
		lines.append("[color=#F2C14E]%s[/color]" % T.t("pick_returns", {"list": ", ".join(names)}))
		if inventory_index >= 0 and back.size() > game.store.free_slots(inventory_index):
			lines.append("[color=#FF8C83]%s[/color]" % T.t("msg_inv_full"))
	var projected: Dictionary = game.craft.pending.duplicate()
	projected[ability] = projected.get(ability, []) + [split[0]]
	var fee: int = game.craft_fee_for(host, game.craft.get("root_replacement"), projected)
	lines.append("[b][color=#9FD6FF]%s[/color][/b]" % T.t("pick_fee", {"n": fee}))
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
		var lp := p + Vector2(-66, CH * 0.5 + 5.0 if below else -CH * 0.5 - 29.0)
		lp.x = clampf(lp.x, 0.0, size.x - 132.0)
		r.label.position = lp.round()
		r.label.modulate.a = ki
	if is_instance_valid(close_btn):
		close_btn.position = Vector2(centre.x - 48, centre.y + R + 26)
		close_btn.modulate.a = k
	if is_instance_valid(root_transfer_btn):
		var y := centre.y + R + 46.0
		if close_btn.visible:
			y = maxf(y, close_btn.position.y + close_btn.size.y + 12.0)
		root_transfer_btn.position = Vector2(centre.x - root_transfer_btn.size.x * 0.5, y).round()
		root_transfer_btn.modulate.a = k


static func _ease(x: float) -> float:
	var t := clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + 2.2 * t * t * t + 1.2 * t * t        # ease-out with a small overshoot


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	spin += dt
	if open_t < 1.0:
		open_t = minf(1.0, open_t + dt / OPEN_S)
		_layout()
	# a ring whose donor or table rune changed elsewhere closes itself
	if not _is_current():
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
			if is_instance_valid(root_transfer_btn) and root_transfer_btn.has_focus():
				_confirm_root_transfer()
				get_viewport().set_input_as_handled()
				return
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
			grab_focus()
		_:
			return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var amount: float = _ease(open_t)
	var centre_at: Vector2 = from.lerp(centre, amount)
	# Every ornament is a Penpot texture. The only drawn primitives are the permitted
	# two-pixel graft links laid over a five-pixel carved groove.
	draw_set_transform(centre_at, -spin * TAU / 90.0, Vector2.ONE * amount)
	draw_texture_rect(UISkin.tex("craft_circle"), Rect2(Vector2(-110, -110), Vector2(220, 220)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if from.distance_to(centre) > 4.0:
		draw_line(from, centre_at, Color("#1A1820"), 5.0, true)
		draw_line(from, centre_at, Color(Color("#E2B26A"), amount), 2.0, true)
	for row: Dictionary in rows:
		if row.locked:
			continue
		var point: Vector2 = row.slot.position + Vector2(CH, CH) * 0.5
		var start: Vector2 = centre_at.lerp(point, 0.42)
		var end: Vector2 = centre_at.lerp(point, 0.7)
		draw_line(start, end, Color("#1A1820"), 5.0, true)
		draw_line(start, end, Color(Color("#E2B26A"), amount * (1.0 if row.ability == selected_pick else 0.55)), 2.0, true)
