extends Control
## Crafting area (top of the Craft tab): the engraved magic circle with the base rune in the middle and one graft
## socket per ability of the base on the circle (locked abilities are shown sealed with their unlock grade), a
## Craft / Cancel row with the fee and a status line. Results go directly to inventory. The circle slowly turns;
## conduits light up for pending donors; crafting plays the converge + flash animation.
## Sockets are square Penpot exports; nothing round is drawn behind them (the circle is the only round element).

const S := preload("res://ui/style.gd")
const Slot := preload("res://ui/slot.gd")
const UISkin := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")

var picker                       # graft choice ring (ui/graft_ring.gd), opened on the circle when a donor lands
var game
var hud
var base_slot
var craft_btn: Button
var cancel_btn: Button
var legacy_take_btn: Button
var status: Label
var ab_slots: Array = []         # [{slot, ability, label, ang, locked}]
var selected_ability := ""
var spin := 0.0
var spin_speed := 0.18
var charge := 0.0                # 0..1 craft animation
var flash := 0.0
var sparks: Array = []
# Rune arena (user, 2026-11-02: "the craft area is a runic arena; the deeper it goes, the more magic circles"):
# the circle uses the whole width; every filled socket gets its donor's own satellite circle outside it; the output,
# the Craft button and the status sit in one row under the circle.
const CIRCLE_C := Vector2(194, 168)
const DISC_D := 196.0
const SLOT_R := 76.0
const AB := 42.0                 # ability socket size
const SAT_D := 124.0             # satellite circle centre distance from the arena centre
const ROW_Y := 320.0             # output / Craft / status row


func _init(g, h) -> void:
	game = g
	hud = h
	custom_minimum_size = Vector2(360, 410)
	mouse_filter = Control.MOUSE_FILTER_PASS
	base_slot = Slot.new(game, "base", -1, Vector2(58, 58))
	base_slot.hint = "+"
	base_slot.can_drop = func(d): return d.src == "inv" and not d.node.has("passive") and not d.node.has("tower")
	base_slot.on_drop = func(d): game.craft_set_base(d.idx); _pop(base_slot)
	base_slot.on_click = func(_dbl):
		if hud.sel_inv >= 0:
			game.craft_set_base(hud.sel_inv); hud.sel_inv = -1; _pop(base_slot)
		hud.show_structure_of("base")
	base_slot.tooltip_fn = func(): return hud.tip_for(game.craft.base) if game.craft.base != null else T.t("tip_base_empty")
	base_slot.drop_hint = func(_d): return T.t("drop_set_base") if game.craft.base == null else T.t("drop_replace_base")
	add_child(base_slot)
	cancel_btn = Button.new()
	UISkin.button(cancel_btn, "btn_bad")
	cancel_btn.text = T.t("cancel")
	cancel_btn.add_theme_font_override("font", S.font("bold"))
	cancel_btn.pressed.connect(func():
		if picker.visible:
			picker.cancel()
		game.craft_clear())
	add_child(cancel_btn)
	# Only old saves may still contain an output. Keep it recoverable without an output socket.
	legacy_take_btn = Button.new()
	UISkin.button(legacy_take_btn, "btn")
	legacy_take_btn.text = T.t("take_back")
	legacy_take_btn.pressed.connect(func(): game.take_output())
	add_child(legacy_take_btn)
	craft_btn = Button.new()
	UISkin.button(craft_btn, "btn_gold")
	craft_btn.add_theme_font_override("font", S.font("bold"))
	craft_btn.add_theme_font_size_override("font_size", 16)
	craft_btn.icon = UISkin.tex("icon_mana")
	craft_btn.expand_icon = true
	craft_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	craft_btn.add_theme_constant_override("icon_max_width", 18)
	craft_btn.add_theme_constant_override("h_separation", 6)
	craft_btn.custom_minimum_size = Vector2(132, 42)
	craft_btn.pressed.connect(_craft)
	add_child(craft_btn)
	status = S.label("", 12, S.TEXT_MUTED, "medium")
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status)
	picker = preload("res://ui/graft_ring.gd").new(game, self)
	picker.centre = CIRCLE_C
	add_child(picker)


func rebuild() -> void:
	for a in ab_slots:
		a.slot.queue_free()
		a.label.queue_free()
	ab_slots.clear()
	var b = game.craft.base
	base_slot.set_node(b)
	if b == null:
		selected_ability = ""
	else:
		var all: Array = game.spec.runes[b.rune].abilities
		var n := all.size()
		for i in n:
			var a: Dictionary = all[i]
			var locked: bool = int(a.grade) > int(b.grade)
			var ang := -PI * 0.5 + TAU * float(i) / maxf(n, 1)
			var s = Slot.new(game, "graft_add", i, Vector2(AB, AB))
			var existing: Array = b.grafts.get(a.id, [])
			var pend: Array = game.craft.pending.get(a.id, [])
			if not pend.is_empty():
				s.kind = "pending"
				s.index = {"ability": a.id, "index": pend.size() - 1}
			elif not existing.is_empty():
				s.kind = "graft"
				s.index = {"ability": a.id, "index": existing.size() - 1}
			s.locked = locked
			s.stack_existing = existing.size()
			s.stack_pending = pend.size()
			s.set_node(pend.back() if not pend.is_empty() else (existing.back() if not existing.is_empty() else null), a.id == selected_ability)
			s.dim = pend.is_empty() and not existing.is_empty()
			s.hint = "" if locked else "+"
			s.can_drop = func(d): return not locked and d.src == "inv" and game.graft_check(a.id, d.node)[0]
			s.on_drop = func(d): selected_ability = a.id; picker.open_for(a.id, d.idx, s.position + Vector2(AB, AB) * 0.5)
			s.on_click = func(_dbl):
				if locked:
					return
				if hud.sel_inv >= 0:
					picker.open_for(a.id, hud.sel_inv, s.position + Vector2(AB, AB) * 0.5); hud.sel_inv = -1
				selected_ability = a.id if selected_ability != a.id else ""
				hud.show_structure_of("base", a.id)
			s.tooltip_fn = func(): return _slot_tip(a, locked)
			s.drop_hint = func(d):
				if locked:
					return T.t("drop_locked", {"g": int(a.grade)})
				var res: Array = game.graft_check(a.id, d.node) if d.src == "inv" else [false, []]
				return T.t("drop_graft", {"ability": game.rl.ability_name(b.rune, a.id)}) if res[0] else ("✗ " + (str(res[1][0]) if res[1].size() > 0 else T.t("incompatible")))
			add_child(s)
			var txt: String = game.rl.ability_name(b.rune, a.id)
			if locked:
				txt = T.t("grade_short", {"g": int(a.grade)})
			var l := S.label(txt, 11, S.TEXT_MUTED if locked else S.TEXT_DIM, "bold")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size = Vector2(92, 0)
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.add_theme_constant_override("outline_size", 4)
			l.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.9))
			add_child(l)
			ab_slots.append({"slot": s, "ability": a, "label": l, "ang": ang, "locked": locked})
	move_child(picker, get_child_count() - 1)
	_ring_visibility()
	update_cost()
	_layout()
	queue_redraw()


## The choice ring replaces the ability ring while it is open (the base rune and its sockets step back).
func ring_changed() -> void:
	_ring_visibility()
	update_cost()
	queue_redraw()


func _ring_visibility() -> void:
	var open: bool = picker != null and picker.visible
	base_slot.visible = not open
	for a in ab_slots:
		a.slot.visible = not open
		a.label.visible = not open


## A choice was grafted: the socket it went to pops and sparks fly from the ring centre to it.
func ring_grafted(ability_id: String, at: Vector2) -> void:
	for a in ab_slots:
		if a.ability.id == ability_id:
			_pop(a.slot)
	for k in 8:
		sparks.append({"from": CIRCLE_C, "to": at, "t": -k * 0.03, "c": S.RUNE})


## Mana crossing the cached fee changes the status only, never recreates ability slots.
func update_cost() -> void:
	var b = game.craft.base
	var fee: int = game.craft_fee()
	craft_btn.text = (T.t("craft") + "  %d" % fee) if fee > 0 else T.t("craft")
	craft_btn.icon = UISkin.tex("icon_mana") if fee > 0 else null
	cancel_btn.disabled = not game.store.can_clear_table()
	cancel_btn.tooltip_text = T.t("msg_inv_full") if b != null and cancel_btn.disabled else T.t("drop_clear_table")
	legacy_take_btn.visible = game.craft.output != null
	legacy_take_btn.disabled = game.inv_free_slots() == 0
	var why := ""
	if picker != null and picker.visible:
		status.text = picker.status_text()
		status.add_theme_color_override("font_color", S.TEXT_DIM)
		craft_btn.disabled = true
		return
	if game.craft.output != null:
		why = T.t("status_take_output")
	elif b == null:
		why = T.t("status_need_base")
	elif game.craft.pending.is_empty():
		why = T.t("status_need_graft")
	elif game.inv_free_slots() == 0:
		why = T.t("msg_inv_full")
	elif game.mana < fee:
		why = T.t("status_need_mana", {"n": fee})
	else:
		var k := 0
		for ab in game.craft.pending:
			k += game.craft.pending[ab].size()
		why = T.t("status_ready", {"n": k})
	status.text = why
	status.add_theme_color_override("font_color", S.BAD if game.mana < fee and b != null and not game.craft.pending.is_empty() else S.TEXT_MUTED)
	craft_btn.disabled = b == null or game.craft.pending.is_empty() or game.craft.output != null or game.inv_free_slots() == 0 or game.mana < fee
	craft_btn.tooltip_text = why if craft_btn.disabled else ""



func _slot_tip(a: Dictionary, locked: bool) -> String:
	var b = game.craft.base
	var t := "[b][color=#ECE6D6]%s[/color][/b]\n" % game.rl.ability_name(b.rune, a.id)
	if locked:
		return t + "[color=#8C877D]%s[/color]" % T.t("tip_ability_locked", {"g": int(a.grade)})
	t += "[color=#C4BEB0]%s[/color]\n" % game.rl.ability_text(b.rune, a.id, int(b.grade))
	t += "[color=#8C877D]%s[/color]\n" % game.rl.carrier_name(a.carrier)
	var existing: Array = b.grafts.get(a.id, [])
	var pend: Array = game.craft.pending.get(a.id, [])
	if existing.is_empty() and pend.is_empty():
		t += T.t("tip_ability_empty")
	for d in existing:
		t += "• %s [color=#8C877D](%s)[/color]\n" % [game.rl.node_label(d), T.t("grafted")]
	for d in pend:
		t += "• %s [color=#9FD3FF](%s)[/color]\n" % [game.rl.node_label(d), T.t("pending")]
	return t.strip_edges()


func _layout() -> void:
	if picker != null:
		picker.position = Vector2(CIRCLE_C.x - 150.0, 0.0)
		picker.size = Vector2(300.0, ROW_Y - 4.0)
		picker.centre = CIRCLE_C - picker.position
	base_slot.position = (CIRCLE_C - base_slot.size * 0.5).round()
	for a in ab_slots:
		var p: Vector2 = CIRCLE_C + Vector2(cos(a.ang), sin(a.ang)) * SLOT_R
		a.slot.position = (p - Vector2(AB, AB) * 0.5).round()
		# the label goes beside the socket, on the side away from its satellite circle
		a.label.size = Vector2(92, 16)
		var below: bool = sin(a.ang) > -0.2
		var filled: bool = a.slot.node != null and not a.locked
		var lp: Vector2
		if filled:                                          # under the donor's satellite circle
			var q: Vector2 = CIRCLE_C + Vector2(cos(a.ang), sin(a.ang)) * SAT_D
			# upper satellites: label beside them (their grafts grow upward); lower ones: label underneath
			lp = q + (Vector2(-NEST_R[1] - 96.0, -8.0) if sin(a.ang) < -0.6 else Vector2(-46, NEST_R[1] + 4.0))
		else:
			lp = p + Vector2(-46, AB * 0.5 + 1.0 if below else -AB * 0.5 - 17.0)
		lp.x = clampf(lp.x, 0.0, size.x - 92.0 if size.x > 0.0 else 296.0)
		a.label.position = lp.round()
	craft_btn.position = Vector2(4, ROW_Y + 4)
	craft_btn.size = Vector2(174, 42)
	cancel_btn.position = Vector2(186, ROW_Y + 4)
	cancel_btn.size = Vector2(108, 42)
	legacy_take_btn.position = Vector2(298, ROW_Y + 4)
	legacy_take_btn.size = Vector2(86, 42)
	status.position = Vector2(4, ROW_Y + 52)
	status.size = Vector2(maxf(120.0, (size.x if size.x > 0.0 else 388.0) - 8.0), 36)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func _pop(c: Control) -> void:
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size * 0.5
	var tw := create_tween()
	c.scale = Vector2(1.18, 1.18)
	tw.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _craft() -> void:
	# Commit first; an animation must never hold the paid inputs or apply to a later recipe.
	var destination: int = game.inventory.find(null)
	if not game.do_craft():
		update_cost()
		return
	flash = 1.0
	charge = 0.0
	spin_speed = 0.18
	hud.sel_inv = destination
	hud.struct_src = "inv"
	hud._struct_sig = ""
	hud.animate_purchase(game.inventory[destination], base_slot)
	hud.burst_at(base_slot.get_global_rect().get_center(), S.RUNE)


const NEST_R := [0.0, 23.0, 9.0]      # circle radius per nesting level (1: donor around its socket, 2: its grafts)
const NEST_BOX := [0.0, 12.0, 4.0]


## Draws `node`'s rune circle around `c`: level 1 = the donor in a base socket (a satellite circle with its abilities
## as boxes, the picked one lit, locked ones dark); level 2 = a graft of that donor (a small circle with its rune icon
## and its abilities as dots). Visual only.
func _nested(c: Vector2, node: Dictionary, level: int, out_ang: float) -> void:
	if level >= NEST_R.size() or not game.spec.runes.has(node.rune):
		return
	var abilities: Array = game.spec.runes[node.rune].abilities
	var col := _rune_col(node)
	var r: float = NEST_R[level]
	var bs: float = NEST_BOX[level]
	var turn := spin * (0.5 if level == 1 else -0.9)
	# the same magic circle as the arena (dark stone disc, rim, ring of rune ticks, inner circle, hexagram), drawn as
	# vectors so it stays crisp when small, lit in the donor colour (user, 2026-11-02: "keep the middle circle's style")
	var R0 := r + 7.0
	draw_circle(c, R0, Color(0.09, 0.09, 0.11, 0.97))
	draw_arc(c, R0, 0.0, TAU, 48, Color(S.BEVEL_DARK, 1.0), 3.0, true)
	draw_arc(c, R0 - 1.5, 0.0, TAU, 48, Color(0.35, 0.35, 0.4, 0.9), 1.0, true)
	var glow := Color(col, 0.75)
	var ticks := 16 if level == 1 else 10
	for t in ticks:
		var ta := turn + TAU * float(t) / float(ticks)
		var u := Vector2(cos(ta), sin(ta))
		var w := Vector2(-u.y, u.x) * (1.4 if t % 2 == 0 else -1.0)
		draw_line(c + u * (R0 - 5.0), c + u * (R0 - 2.5) + w, glow, 1.0, true)
	draw_arc(c, R0 - 6.5, 0.0, TAU, 40, Color(col, 0.4), 1.0, true)
	draw_arc(c, r * 0.55, 0.0, TAU, 32, Color(col, 0.35), 1.0, true)
	for k in 2:                                              # hexagram: two triangles turning against the ring
		var pts := PackedVector2Array()
		for j in 4:
			var aa := -turn * 0.7 + PI * float(k) / 3.0 + TAU * float(j) / 3.0 - PI * 0.5
			pts.append(c + Vector2(cos(aa), sin(aa)) * (R0 - 7.0))
		draw_polyline(pts, Color(col, 0.3), 1.0, true)
	var icon := 18.0 if level == 1 else 12.0
	draw_texture_rect(UISkin.tex("rune_%s_g%d" % [node.rune, clampi(int(node.grade), 1, 5)]), Rect2(c - Vector2(icon, icon) * 0.5, Vector2(icon, icon)), false)
	var pick := str(node.get("pick", ""))
	var n := abilities.size()
	var pi := 0                                              # the picked ability faces outward: the chain grows away
	for i in n:
		if abilities[i].id == pick:
			pi = i
	for i in n:
		var ab: Dictionary = abilities[i]
		var ang: float = out_ang + TAU * float(i - pi) / float(n)
		var p := c + Vector2(cos(ang), sin(ang)) * r
		var locked: bool = int(ab.grade) > int(node.grade)
		var lit: bool = pick == "" or pick == ab.id          # legacy nodes export every open ability
		if level >= 2:                                       # small circle: abilities are dots
			draw_circle(p, bs * 0.5, Color(col, 0.9) if lit and not locked else Color(S.TRIM_DARK, 0.7))
			continue
		var rect := Rect2(p - Vector2(bs, bs) * 0.5, Vector2(bs, bs))
		draw_rect(rect, Color(0.07, 0.07, 0.09, 0.95))
		if locked:
			draw_rect(rect, Color(S.TRIM_DARK, 0.7), false, 1.0)
			continue
		draw_rect(rect.grow(-2.0), Color(col, 0.9 if lit else 0.16))
		draw_rect(rect, Color(col if lit else S.TRIM_DARK, 0.95), false, 1.0)
		var kids: Array = node.get("grafts", {}).get(ab.id, [])
		if not lit or kids.is_empty():
			continue
		# this ability's grafts: one small circle each, further out from the box
		var dir := (p - c).normalized()
		for k in kids.size():
			var kid = kids[k]
			if not (kid is Dictionary):
				continue
			var ka := dir.angle() + (float(k) - (kids.size() - 1) * 0.5) * 0.55
			var kc: Vector2 = p + Vector2(cos(ka), sin(ka)) * (bs * 0.5 + NEST_R[level + 1] + 5.0)
			draw_line(p + (kc - p).normalized() * bs * 0.5, kc - (kc - p).normalized() * NEST_R[level + 1], Color(col, 0.55), 1.0, true)
			_nested(kc, kid, level + 1, ka)


func _rune_col(node) -> Color:
	if node == null:
		return S.TRIM_LIGHT
	return S.FAMILY_TINT.get(str(node.rune), Color(game.rune_colors(node.rune).glow))   # = Penpot rune.* tokens


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	spin += dt * spin_speed
	flash = maxf(0.0, flash - dt * 2.0)
	for sp in sparks.duplicate():
		sp.t += dt * 1.6
		if sp.t >= 1.0:
			sparks.erase(sp)
	queue_redraw()


func _draw() -> void:
	var c := CIRCLE_C
	var pend := 0
	for a in ab_slots:
		pend += a.slot.stack_pending
	var glow: float = clampf(0.25 + 0.15 * pend + charge * 0.8 + flash, 0.0, 1.6)
	var rune := S.RUNE
	# engraved stone disc: Penpot export (rcui / craft_circle), slowly turning; its glyph light follows the charge
	draw_set_transform(c, spin * 0.35, Vector2.ONE)
	draw_texture_rect(UISkin.tex("craft_circle"), Rect2(Vector2(-DISC_D, -DISC_D) * 0.5, Vector2(DISC_D, DISC_D)), false, Color(1, 1, 1, 0.75 + 0.25 * minf(glow, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# conduits from the ability sockets to the centre (between the sockets, never through them)
	for a in ab_slots:
		if a.locked:
			continue
		var sp: Vector2 = a.slot.position + Vector2(AB, AB) * 0.5
		var has_p: bool = a.slot.stack_pending > 0
		var col := _rune_col(a.slot.node) if a.slot.node != null else Color(rune, 0.4)
		var p0 := sp.lerp(c, 0.36)
		var p1 := c.lerp(sp, 0.42)
		draw_line(p0, p1, Color(S.BEVEL_DARK, 0.9), 4.0, true)
		draw_line(p0, p1, Color(col, 0.25 + (0.5 if has_p else 0.0) + charge * 0.4), 2.0 if has_p else 1.0, true)
		if has_p:
			var u := fmod(spin * 2.0 + float(ab_slots.find(a)) * 0.3, 1.0)
			var q := p0.lerp(p1, u)
			draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color(col, 0.9))
	# nested rune circles (user, 2026-11-02: "the deeper it goes, the more magic circles"): around every filled
	# socket the donor's own circle with its abilities as small boxes, the picked one lit; that ability's grafts sit
	# on an even smaller circle around it. Visual only: the big sockets stay the interactive parts.
	if picker == null or not picker.visible:
		for a in ab_slots:
			if a.locked or a.slot.node == null:
				continue
			var sp: Vector2 = a.slot.position + Vector2(AB, AB) * 0.5
			var q: Vector2 = CIRCLE_C + Vector2(cos(a.ang), sin(a.ang)) * SAT_D
			var col := _rune_col(a.slot.node)
			draw_line(sp + (q - sp).normalized() * AB * 0.5, q - (q - sp).normalized() * NEST_R[1], Color(col, 0.45), 1.5, true)
			_nested(q, a.slot.node, 1, a.ang)
	# crafting flash (only while the craft plays)
	if charge > 0.0 or flash > 0.0:
		draw_texture_rect(UISkin.tex("vfx_ring"), Rect2(c - Vector2(60, 60) * (1.0 + charge), Vector2(120, 120) * (1.0 + charge)), false, Color(rune, 0.5 * (charge + flash)))
	for sp in sparks:
		if sp.t < 0.0:
			continue
		var u: float = sp.t
		var p: Vector2 = (sp.from as Vector2).lerp(sp.to, u * u)
		var sz := 8.0 * (1.0 - u) + 3.0
		draw_texture_rect(UISkin.tex("vfx_spark"), Rect2(p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(sp.c, 1.0 - u))
