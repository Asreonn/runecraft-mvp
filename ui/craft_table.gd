extends Control
## Crafting area (top of the Craft tab): the engraved magic circle with the base rune in the middle and one graft
## socket per ability of the base on the circle (locked abilities are shown sealed with their unlock grade), a
## Craft / Cancel row with the fee and a status line. Results go directly to inventory. The circle slowly turns;
## conduits light up for pending donors; crafting plays the ritual (ui/craft_ritual.gd) in this table.
## The earlier rune table, restored and polished (user, 2026-11-03: "this one was very good, it only needed polish"):
## the round engraved disc (Penpot rcui / craft_circle), square sockets on it that show their donor rune, and around
## every filled socket the donor's own small magic circle, its grafts' circles branching further out, smaller each step.

const S := preload("res://ui/style.gd")
const Slot := preload("res://ui/arena_slot_v8.gd")
const V8 := preload("res://ui/style_v8.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const UISkin := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const Fx := preload("res://ui/ui_fx.gd")

var picker                       # graft choice ring (ui/graft_ring.gd), opened on the circle when a donor lands
var game
var hud
var base_slot
var craft_btn: Button
var cancel_btn: Button
var legacy_take_btn: Button
var status: RichTextLabel
var ab_slots: Array = []         # [{slot, ability, label, ang, locked}]
var selected_ability := ""
var spin := 0.0
var spin_speed := 0.18
var charge := 0.0                # 0..1+ set by the craft ritual: spins the disc up
var punch := 0.0                 # 0..1 disc punch on the ritual burst, decays here
# Restored round table. Nested branches are fitted together into the 552×400 arena.
## The arena centre / button row follow the table height (user, 2026-11-05: "centre the room above the craft buttons";
## the table takes all the height the bags below leave): see _layout().
var CIRCLE_C := Vector2(276, 200)
const DISC_D := 250.0
const SLOT_R := 94.0
const AB := 50.0                  # ability socket size
const SAT_D := 140.0              # donor circle centre distance from the arena centre
var ROW_Y := 362.0
var nested_circles: Array = []  # cached visual branches; full recipe remains in the inspector
var nested_fit := 1.0
var nested_offset := Vector2.ZERO
var satellites: Array = []      # [{ability, slot, node}] pending donors, for the craft pull and the graft sparks
var feedback_layer: Control
var fresh_links: Dictionary = {}
var branch_obstacles: Array[Rect2] = []


func _init(g, h) -> void:
	game = g
	hud = h
	custom_minimum_size = Vector2(552, 340)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	resized.connect(_layout)
	feedback_layer = Control.new()
	feedback_layer.name = "CraftFeedbackV8"
	feedback_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feedback_layer)
	mouse_filter = Control.MOUSE_FILTER_PASS
	base_slot = Slot.new(game, "base", -1, Vector2(64, 64))
	base_slot.arena_kind = "host"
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
	V8.skin_button(cancel_btn, "stone")
	V8.skin_screen_button(cancel_btn, "cancel_penpot")
	cancel_btn.text = T.t("cancel")
	cancel_btn.add_theme_font_override("font", S.font("bold"))
	cancel_btn.pressed.connect(func():
		if picker.visible:
			picker.cancel()
		else:
			game.craft_clear())
	add_child(cancel_btn)
	# Only old saves may still contain an output. Keep it recoverable without an output socket.
	legacy_take_btn = Button.new()
	V8.skin_button(legacy_take_btn, "stone")
	legacy_take_btn.text = T.t("take_back")
	legacy_take_btn.pressed.connect(func(): game.take_output())
	add_child(legacy_take_btn)
	craft_btn = Button.new()
	V8.skin_button(craft_btn, "gold")
	V8.skin_screen_button(craft_btn, "craft_penpot")
	craft_btn.add_theme_font_override("font", S.font("bold"))
	craft_btn.add_theme_font_size_override("font_size", 16)
	craft_btn.icon = UISkin.tex("icon_mana")
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		craft_btn.add_theme_color_override(state, Color.WHITE)
	craft_btn.expand_icon = true
	craft_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	craft_btn.add_theme_constant_override("icon_max_width", 18)
	craft_btn.add_theme_constant_override("h_separation", 6)
	craft_btn.custom_minimum_size = Vector2(132, 42)
	craft_btn.pressed.connect(_craft)
	add_child(craft_btn)
	status = RichTextLabel.new()
	status.name = "RecipeV8"
	status.bbcode_enabled = true
	status.scroll_active = false
	status.mouse_filter = Control.MOUSE_FILTER_PASS
	hud.tips.bind_keywords(status)
	status.add_theme_font_override("normal_font", S.font("medium"))
	status.add_theme_font_size_override("normal_font_size", 12)
	status.add_theme_color_override("default_color", V8.DIM)
	add_child(status)
	picker = preload("res://ui/graft_ring.gd").new(game, self)
	picker.centre = CIRCLE_C
	add_child(picker)


func rebuild() -> void:
	for a in ab_slots:
		a.slot.queue_free()
		a.label.queue_free()
	ab_slots.clear()
	satellites.clear()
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
			var ang := -PI * 0.5 + TAU * float(i) / float(n)
			var s = Slot.new(game, "graft_add", i, Vector2(AB, AB))
			s.arena_kind = "ability"
			s.glyph = V8.tex("icon_ab_" + str(a.id))
			s.glyph_tint = _rune_col(b)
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
			s.dim = false
			if s.node != null and s.node.has("pick"):
				s.picked_glyph = V8.tex("icon_ab_" + str(s.node.pick))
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
			var l := S.label(txt, 13, S.TEXT_MUTED if locked else S.TEXT, "medium")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size = Vector2(132, 22)
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.add_theme_constant_override("outline_size", 2)
			l.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.9))
			add_child(l)
			ab_slots.append({"slot": s, "ability": a, "label": l, "ang": ang, "locked": locked})
			if not pend.is_empty():
				satellites.append({"ability": a.id, "slot": s, "node": pend.back()})
	move_child(feedback_layer, get_child_count() - 1)
	move_child(picker, get_child_count() - 1)
	_ring_visibility()
	update_cost()
	_layout()
	_build_nested()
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
	queue_redraw()


## A choice was grafted: the socket it went to pops and sparks fly from the ring centre to it.
func ring_grafted(ability_id: String, _at: Vector2) -> void:
	fresh_links[ability_id] = {"remaining": 1.3, "next": 0.0}
	for a in ab_slots:
		if a.ability.id == ability_id:
			Fx.pop(a.slot, 0.16)
			Fx.land(feedback_layer, _socket_centre(a.slot), _rune_col(a.slot.node), 70.0)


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
	var ready := false
	if picker != null and picker.visible:
		cancel_btn.disabled = false
		status.text = Keywords.format(picker.status_text())
		craft_btn.disabled = true
		return
	if game.craft.output != null:
		why = T.t("status_take_output")
	elif b == null:
		why = ""
	elif game.craft.pending.is_empty():
		why = ""
	elif game.inv_free_slots() == 0:
		why = T.t("msg_inv_full")
	elif game.mana < fee:
		why = T.t("status_need_mana", {"n": fee})
	else:
		var k := 0
		for ab in game.craft.pending:
			k += game.craft.pending[ab].size()
		why = T.t("status_ready", {"n": k})
		ready = true
	var recipe: Array[String] = []
	if b != null:
		recipe.append(game.rl.node_label(b))
		for ability_id in game.craft.pending:
			for donor in game.craft.pending[ability_id]:
				recipe.append("%s → %s" % [game.rl.node_label(donor), game.rl.ability_name(b.rune, ability_id)])
	# User, 2026-11-05: "remove the recipe line" — the table shows only a short reason when crafting is blocked;
	# the full recipe stays in the tooltip.
	status.text = ""                     # user, 2026-11-05: no text above the craft buttons; reasons stay in tooltips
	status.tooltip_text = " · ".join(recipe) + ("\n" + why if why != "" else "")
	if b != null:
		status.tooltip_text += "\n" + game.rl.rune_summary(game.store.merged())
	craft_btn.disabled = b == null or game.craft.pending.is_empty() or game.craft.output != null or game.inv_free_slots() == 0 or game.mana < fee
	craft_btn.tooltip_text = why if craft_btn.disabled else ""



func _slot_tip(a: Dictionary, locked: bool) -> String:
	var b = game.craft.base
	var t := "[b][color=#ECE6D6]%s[/color][/b]\n" % game.rl.ability_name(b.rune, a.id)
	if locked:
		return t + "[color=#8C877D]%s[/color]" % T.t("tip_ability_locked", {"g": int(a.grade)})
	t += "[color=#C4BEB0]%s[/color]\n" % game.rl.ability_text(b.rune, a.id, int(b.grade))
	t += game.rl.ability_story(b, a.id) + "\n"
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
	# Buttons on the table's bottom edge; the arena (top label ≈ 140 px above the centre, disc 125 below) is
	# centred in the room left above them.
	ROW_Y = maxf(300.0, size.y - 50.0)
	CIRCLE_C.y = roundf(140.0 + (ROW_Y - 8.0 - 265.0) * 0.5)
	queue_redraw()
	if picker != null:
		picker.position = Vector2.ZERO
		picker.size = Vector2(552, 400)
		picker.centre = CIRCLE_C
	if base_slot != null:
		base_slot.position = CIRCLE_C - Vector2(32, 32)
		base_slot.size = Vector2(64, 64)
	for a in ab_slots:
		var point: Vector2 = CIRCLE_C + Vector2.from_angle(a.ang) * SLOT_R
		a.slot.position = point - Vector2(AB, AB) * 0.5
		a.slot.size = Vector2(AB, AB)
		a.label.size = Vector2(132, 24)
		var radial := Vector2.from_angle(a.ang)
		# Names belong to the HOST ability. Put them next to the large socket, never under a satellite.
		var label_centre := point + Vector2(0, -44 if radial.y < -0.6 else 43)
		a.label.position = (label_centre - Vector2(66, 12)).round()

	if craft_btn != null:
		craft_btn.position = Vector2(0, ROW_Y)
		craft_btn.size = Vector2(384, 50)
	if cancel_btn != null:
		cancel_btn.position = Vector2(396, ROW_Y)
		cancel_btn.size = Vector2(156, 50)
	if legacy_take_btn != null:
		legacy_take_btn.position = Vector2(396, ROW_Y - 40)
		legacy_take_btn.size = Vector2(156, 32)
	if status != null:
		status.position = Vector2(0, 338)
		status.size = Vector2(552, 32)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func _pop(control: Control) -> void:
	if not is_instance_valid(control):
		return
	control.pivot_offset = control.size * 0.5
	var tween := create_tween()
	control.scale = Vector2(1.12, 1.12)
	tween.tween_property(control, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _craft() -> void:
	# Commit before animating. A failed craft never consumes input, and the animation
	# cannot accidentally commit a new recipe changed by another input path.
	var destination: int = game.first_free_inv()
	var host: Dictionary = game.craft.base.duplicate(true) if game.craft.base != null else {}
	var donors: Array = []
	var ghosts: Array = []
	for satellite in satellites:
		donors.append({"node": satellite.node, "at": _socket_centre(satellite.slot)})
	for a in ab_slots:
		if a.slot.stack_pending > 0:
			continue
		var filled = a.slot.node
		ghosts.append({"at": _socket_centre(a.slot), "glyph": a.slot.glyph, "tint": a.slot.glyph_tint,
			"rune_key": "rune_%s_g%d" % [filled.rune, clampi(int(filled.grade), 1, 5)] if filled != null and filled.has("rune") else ""})
	if not game.do_craft():
		update_cost()
		return
	charge = 0.0
	hud.sel_inv = destination
	hud.struct_src = "inv"
	hud._struct_sig = ""
	for old in feedback_layer.get_children():
		if old.name == "CraftRitual": old.queue_free()
	var sequence := preload("res://ui/craft_ritual.gd").new()
	feedback_layer.add_child(sequence)
	var slot: Control = hud.inv_slots[destination]
	var target: Vector2 = get_global_transform().affine_inverse() * slot.get_global_rect().get_center()
	var made: Dictionary = game.inventory[destination].duplicate(true)
	sequence.table = self
	sequence.arrival_slot = slot
	sequence.on_land = func():
		if is_instance_valid(slot):
			Fx.pop(slot, 0.18)
			Fx.land(feedback_layer, get_global_transform().affine_inverse() * slot.get_global_rect().get_center(), Fx.grade_light(int(made.get("grade", 1))), 60.0)
	sequence.play(host, donors, made, CIRCLE_C, target, ghosts)


func _rune_col(node) -> Color:
	return S.TRIM_LIGHT if node == null else S.FAMILY_TINT.get(str(node.rune), Color(game.rune_colors(node.rune).glow))


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	spin += dt * spin_speed
	base_slot.visual_lift = sin(spin * 2.0) * 1.5
	base_slot.queue_redraw()
	spin_speed = 0.18 + charge * 5.5         # the ritual spins the disc up, it settles back by itself
	punch = maxf(0.0, punch - dt * 4.0)
	queue_redraw()                           # the disc and the donor circles turn
	for ability_id in fresh_links.keys():
		var state: Dictionary = fresh_links[ability_id]
		state.remaining -= dt
		state.next -= dt
		if state.remaining <= 0.0:
			fresh_links.erase(ability_id)
			continue
		if state.next <= 0.0:
			for satellite in satellites:
				if satellite.ability == ability_id:
					Fx.bolt(feedback_layer, _socket_centre(satellite.slot), CIRCLE_C, _rune_col(satellite.node), 0.5, 0.0, 16.0, "GraftSpark")
			state.next = 0.42


func _socket_centre(slot: Control) -> Vector2:
	return slot.position + slot.size * 0.5


## Cache the complete visible branch, including grafts under legacy unpicked abilities.
## Subpixel branches remain available in the inspector, without a fixed two-level truncation.
func _build_nested() -> void:
	nested_circles.clear()
	branch_obstacles.clear()
	for a in ab_slots:
		if not a.locked and a.slot.node != null and game.rl.node_size(a.slot.node) > 1:
			var centre := _branch_anchor(a.ang)
			branch_obstacles.append(Rect2(centre - Vector2(49, 49), Vector2(98, 98)))
	for a in ab_slots:
		# A leaf is already visible as the donor rune in the large socket. Its empty circle only adds noise.
		if not a.locked and a.slot.node != null and game.rl.node_size(a.slot.node) > 1:
			var centre := _branch_anchor(a.ang)
			_append_nested(centre, a.slot.node, 38.0, (centre - CIRCLE_C).angle(), 1, _socket_centre(a.slot))

	nested_fit = 1.0
	nested_offset = Vector2.ZERO
	var bounds := Rect2(CIRCLE_C - Vector2.ONE * DISC_D * 0.5, Vector2.ONE * DISC_D)
	for circle in nested_circles:
		bounds = bounds.merge(Rect2(circle.centre - Vector2.ONE * circle.radius * 1.25, Vector2.ONE * circle.radius * 2.5))
	# Keep the host and its interaction targets fixed; fit only the visual branch tips if unusually broad.
	if bounds.size.x > 540.0 or bounds.size.y > 388.0:
		nested_fit = minf(540.0 / bounds.size.x, 388.0 / bounds.size.y)
	var fitted := Rect2(CIRCLE_C + (bounds.position - CIRCLE_C) * nested_fit, bounds.size * nested_fit)
	nested_offset = Vector2(clampf(0.0, 6.0 - fitted.position.x, 546.0 - fitted.end.x), clampf(0.0, 6.0 - fitted.position.y, 394.0 - fitted.end.y))


func _append_nested(c: Vector2, node: Dictionary, radius: float, angle: float, level: int, origin: Vector2) -> void:
	if radius < 4.0 or nested_circles.size() >= 160 or not game.spec.runes.has(node.rune):
		return
	var abilities: Array = game.spec.runes[node.rune].abilities
	var pick: String = str(node.get("pick", ""))
	var chosen := 0
	for i in abilities.size():
		if abilities[i].id == pick:
			chosen = i
	var markers: Array = []
	var circle := {"centre": c, "node": node, "radius": radius, "level": level, "origin": origin, "markers": markers}
	nested_circles.append(circle)
	for i in abilities.size():
		var ability: Dictionary = abilities[i]
		var a: float = angle + TAU * float(i - chosen) / float(abilities.size())
		var point := c + Vector2.from_angle(a) * radius
		var locked: bool = int(ability.grade) > int(node.grade)
		var lit: bool = not locked and (pick == "" or pick == ability.id)
		var kids: Array = node.get("grafts", {}).get(ability.id, [])
		markers.append({"point": point, "locked": locked, "lit": lit, "id": ability.id, "child": kids.back() if not kids.is_empty() else null})
		var children: Array = node.get("grafts", {}).get(ability.id, [])
		if not lit:
			continue
		for k in children.size():
			var child = children[k]
			if not child is Dictionary:
				continue
			var branch_angle: float = a + (float(k) - float(children.size() - 1) * 0.5) * 0.65
			if game.rl.node_size(child) <= 1:
				continue # the rune appears directly in this ability's marker below
			var next_radius := radius * 0.52
			var child_centre := _child_anchor(c, radius, next_radius, branch_angle)
			_append_nested(child_centre, child, next_radius, (child_centre - c).angle(), level + 1, point)


func _branch_anchor(angle: float) -> Vector2:
	var radial := Vector2.from_angle(angle)
	if radial.y < -0.6:
		return Vector2(420, 65)
	if radial.x > 0.4 and radial.y < 0.2:
		return Vector2(486, 180)
	if radial.x < -0.4 and radial.y < 0.2:
		return Vector2(66, 180)
	return Vector2(420 if radial.x >= 0 else 132, 332)


func _child_anchor(parent: Vector2, parent_radius: float, radius: float, angle: float) -> Vector2:
	var distance := (parent_radius + radius) * 1.25 + 8.0
	var fallback := parent
	var best := INF
	for offset: float in [0.0, PI / 4, -PI / 4, PI / 2, -PI / 2, PI * 0.75, -PI * 0.75, PI]:
		var point := parent + Vector2.from_angle(angle + offset) * distance
		var rect := Rect2(point - Vector2.ONE * radius * 1.25, Vector2.ONE * radius * 2.5)
		if not Rect2(6, 6, 540, 388).encloses(rect):
			continue
		var cost := absf(offset)
		for obstacle in branch_obstacles:
			if not obstacle.has_point(parent) and obstacle.grow(4).intersects(rect):
				cost += 100.0
		if cost < best:
			best = cost
			fallback = point
	return fallback


func _nested_point(point: Vector2) -> Vector2:
	return CIRCLE_C + (point - CIRCLE_C) * nested_fit + nested_offset


func _draw() -> void:
	# All circle, rune and square artwork is from the existing Penpot exports.
	var disc := Vector2.ONE * DISC_D * (1.0 + punch * 0.05)
	draw_set_transform(CIRCLE_C, spin * 0.35)
	draw_texture_rect(UISkin.tex("craft_circle"), Rect2(-disc * 0.5, disc), false)
	draw_set_transform(CIRCLE_C, -spin * 0.5)
	var inner := Vector2.ONE * 176.0
	draw_texture_rect(UISkin.tex("vfx_ring"), Rect2(-inner * 0.5, inner), false, Color(0.55, 0.78, 0.82, 0.16))
	draw_set_transform(Vector2.ZERO)
	if picker != null and picker.visible:
		return
	for a in ab_slots:
		if a.locked:
			continue
		var point := _socket_centre(a.slot)
		var start := CIRCLE_C.lerp(point, 0.42)
		var end := point.lerp(CIRCLE_C, 0.36)
		draw_line(start, end, V8.GROOVE, 4.0, true)
		draw_line(start, end, Color(_rune_col(a.slot.node), 0.65 if a.slot.stack_pending > 0 else 0.25), 1.5, true)
	for circle in nested_circles:
		var centre := _nested_point(circle.centre)
		var origin: Vector2 = circle.origin if circle.level == 1 else _nested_point(circle.origin)
		var radius: float = circle.radius * nested_fit
		var col := _rune_col(circle.node)
		var direction := (centre - origin).normalized()
		var start := origin + direction * (AB * 0.5 if circle.level == 1 else radius * 0.6)
		var end := centre - direction * radius * 1.25
		draw_line(start, end, V8.GROOVE, 3.0, true)
		draw_line(start, end, Color(col, 0.55), 1.0, true)
		draw_set_transform(centre, spin * (0.3 if int(circle.level) % 2 else -0.3))
		var extent := Vector2.ONE * radius * 2.5
		draw_texture_rect(UISkin.tex("craft_circle"), Rect2(-extent * 0.5, extent), false, col.lightened(0.45))
		draw_set_transform(Vector2.ZERO)
		var icon_size := Vector2.ONE * radius * 0.8
		draw_texture_rect(UISkin.tex("rune_%s_g%d" % [circle.node.rune, clampi(int(circle.node.grade), 1, 5)]), Rect2(centre - icon_size * 0.5, icon_size), false)
		for marker in circle.markers:
			var box_size := Vector2.ONE * maxf(12.0, radius * 0.5)
			var rect := Rect2(_nested_point(marker.point) - box_size * 0.5, box_size)
			var key := "slot5_locked" if marker.locked else ("slot5_selected" if marker.lit else "slot5_normal")
			draw_texture_rect(UISkin.tex(key), rect, false, Color.WHITE if marker.lit else Color(0.6, 0.6, 0.6, 0.8))
			if marker.child != null:
				draw_texture_rect(UISkin.tex("rune_%s_g%d" % [marker.child.rune, clampi(int(marker.child.grade), 1, 5)]), rect.grow(-1), false)
			elif radius >= 20.0:
				draw_texture_rect(V8.tex("icon_ab_" + str(marker.id)), rect.grow(-2.0), false, Color(col, 1.0 if marker.lit else 0.35))
