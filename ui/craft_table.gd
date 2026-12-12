extends Control

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## Rune Language (Rün Dili) Adaptive Ritual Craft Arena (Compact Right-Panel View).
## Preserves the exact approved visual composition for simple & representative recipes (1-2 branches, depth <= 2)
## while upgrading to an adaptive hybrid radial-tree layout (via ui/craft_graph_layout.gd) for wide (3-5 branches)
## and deep (depth 3-4+) recipes — with zero recursion cap, global collision resolution, obstacle-aware labels,
## clean 3D voxel rune icons (zero legacy overlap), and one-click access to the Expanded Ritual Graph View.

const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/arena_slot_v8.gd")
const Icon := preload("res://ui/rune_icon.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const Fx := preload("res://ui/ui_fx.gd")
const T := preload("res://ui/i18n.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const GraphDraw := preload("res://ui/craft_graph_draw.gd")
const Layout := preload("res://ui/craft_graph_layout.gd")
const Tokens := preload("res://ui/tokens.gd")
const GraftRing := preload("res://ui/graft_ring.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
const Rings := preload("res://ui/craft_rings.gd")

const ARENA_W := 426.0
const HOST_S := 70.0   # 30 Nov: smaller centre rune (= craft_graph_layout host_d)
const AB := 46.0
const AB_LOCKED := 42.0
const SLOT_R := 118.0
## Margin kept around the audit layout (graph_layout). What is drawn comes from ui/craft_rings.gd (round 16).
const ARC_BAND := 24.0

var CIRCLE_C := Vector2(213.0, 184.0)
var ROW_Y := 386.0

var game
var hud
var base_slot
var ab_slots: Array = []          # [{slot, ability, glyph, label, label_text, ang, locked, collar_r}]
var satellites: Array = []        # [{ability, slot, node}] — pending root donors (consumed by craft_ritual.gd)
var nested_circles: Array = []    # legacy mirror kept populated for any tool inspecting nested_circles
var graph_tree: Dictionary = {}
var graph_layout: Dictionary = {}
var rings_geo: Dictionary = {}      # round 16: what is drawn (ui/craft_rings.gd); graph_layout stays for the audit
var label_rects: Array[Rect2] = []
var _sat_hitboxes: Array = []     # [{center, r, node, ability, uid, donor, hidden_children, depth}]
var _hovered_sat = null
var _selected_sat_uid := ""
var craft_btn: Button
var cancel_btn: Button
var legacy_take_btn: Button
var return_root_btn: Button
var expand_btn: Button
var _expand_badge: PanelContainer
var _expand_badge_lbl: Label
var status: RichTextLabel
var picker
var feedback_layer: Control
var spin := 0.0
var spin_speed := 0.14
var charge := 0.0
var punch := 0.0
var slot_r := 118.0
var selected_ability := ""
var fresh_links: Dictionary = {}

# Smooth node rearrangement animation state (interruptible & reduced-motion aware)
var _prev_pos: Dictionary = {}    # uid/ability_id -> Vector2
var _anim_pos: Dictionary = {}    # uid/ability_id -> Vector2 (current interpolated center)
var _anim_t := 1.0
var _hover_edge_uid := ""


func _init(g, h) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = g
	hud = h
	custom_minimum_size = Vector2(ARENA_W, 434.0)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	feedback_layer = Control.new()
	feedback_layer.name = "CraftFeedbackV8"
	feedback_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feedback_layer)
	mouse_filter = Control.MOUSE_FILTER_PASS

	base_slot = Slot.new(game, "base", -1, Vector2(HOST_S, HOST_S))
	base_slot.arena_kind = "host"
	base_slot.hint = "+"
	base_slot.can_drop = func(d): return d.src == "inv" and not d.node.has("tower")
	base_slot.on_drop = func(d): game.craft_set_base(d.idx); _pop(base_slot)
	base_slot.on_click = func(_dbl):
		if hud.sel_inv >= 0:
			game.craft_set_base(hud.sel_inv); hud.sel_inv = -1; _pop(base_slot)
		hud.show_structure_of("base")
	base_slot.tooltip_fn = _base_tip
	base_slot.drop_hint = func(_d): return T.t("drop_set_base") if game.craft.base == null else T.t("drop_replace_base")
	add_child(base_slot)

	# Unobtrusive top-right Expand Ritual Graph button (same Rune Language stone glyph button)
	expand_btn = RU.glyph_button("fit", "stone", Vector2(34, 34), func():
		if hud != null and hud.craft_expanded != null:
			hud.craft_expanded.open())
	expand_btn.name = "ExpandCraftGraphBtn"
	expand_btn.tooltip_text = T.t("craft_expand_tip")
	expand_btn.visible = false
	add_child(expand_btn)

	_expand_badge = PanelContainer.new()
	_expand_badge.name = "ExpandDepthBadge"
	_expand_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_expand_badge.add_theme_stylebox_override("panel", RU.flat_box(Color("#1A2233", 0.96), RU.RUNE, 5, Vector4(7, 3, 7, 3), 1))
	_expand_badge_lbl = S.label("", 10, RU.RUNE, "bold")
	_expand_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_expand_badge.add_child(_expand_badge_lbl)
	_expand_badge.visible = false
	add_child(_expand_badge)

	cancel_btn = Button.new()
	V8.skin_button(cancel_btn, "stone")
	V8.skin_screen_button(cancel_btn, "cancel_penpot")
	cancel_btn.text = T.t("cancel")
	cancel_btn.add_theme_font_override("font", S.font("head"))
	cancel_btn.add_theme_font_size_override("font_size", 15)
	cancel_btn.pressed.connect(func():
		if picker.visible:
			picker.cancel()
		else:
			game.craft_clear())
	add_child(cancel_btn)

	legacy_take_btn = Button.new()
	V8.skin_button(legacy_take_btn, "stone")
	legacy_take_btn.text = RU.upper_tr(T.t("take_back"))
	legacy_take_btn.pressed.connect(func(): game.take_output())
	add_child(legacy_take_btn)

	return_root_btn = Button.new()
	return_root_btn.name = "ReturnStagedRoot"
	V8.skin_button(return_root_btn, "stone")
	return_root_btn.text = "↶ " + T.t("take_back")
	return_root_btn.add_theme_font_size_override("font_size", 13)
	return_root_btn.pressed.connect(func(): game.craft_remove_root_replacement())
	return_root_btn.hide()
	add_child(return_root_btn)

	craft_btn = RU.action_cost_button(T.t("craft"), "0", "rune/resource__icon__mana", "gold", Vector2(232, 40), _craft)
	V8.skin_screen_button(craft_btn, "craft_penpot")
	add_child(craft_btn)

	status = RichTextLabel.new()
	status.name = "RecipeV8"
	status.bbcode_enabled = true
	status.scroll_active = false
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.visible = false
	hud.tips.bind_keywords(status)
	status.add_theme_font_override("normal_font", S.font("medium"))
	status.add_theme_font_size_override("normal_font_size", 12)
	status.add_theme_color_override("default_color", V8.DIM)
	add_child(status)

	picker = GraftRing.new(game, self)
	picker.centre = CIRCLE_C
	add_child(picker)


func rebuild() -> void:
	# Snapshot current centers for smooth rearrangement transition
	_prev_pos.clear()
	for a in ab_slots:
		if is_instance_valid(a.slot):
			_prev_pos["ab:" + str(a.ability.id)] = _socket_centre(a.slot)
	for hb in _sat_hitboxes:
		_prev_pos[str(hb.uid)] = hb.center

	for a in ab_slots:
		a.slot.queue_free()
		a.label.queue_free()
	ab_slots.clear()
	satellites.clear()
	_sat_hitboxes.clear()
	_hovered_sat = null

	var b = _graph_base()
	base_slot.set_node(b)
	graph_tree = Layout.extract_tree(game, b, game.craft.pending)

	if b == null:
		selected_ability = ""
		_selected_sat_uid = ""
	else:
		for br in graph_tree.branches:
			var a: Dictionary = br.ability
			var locked: bool = bool(br.locked)
			var s_sz := AB_LOCKED if locked else AB
			var s = Slot.new(game, "graft_add", int(br.index), Vector2(s_sz, s_sz))
			s.arena_kind = "ability"
			# asrin 12 Dec ("don't write the graft, show it"): the mechanic's icon moves to its own pip on the inner ring
			# (drawn in _draw), so the socket keeps only the graft: "+" when open, the grafted rune when filled.
			var ab_glyph: Texture2D = V8.tex("icon_ab_" + str(a.id))
			s.glyph = null
			s.glyph_tint = _rune_col(b)
			var existing: Array = b.grafts.get(a.id, [])
			var pend: Array = game.craft.pending.get(a.id, [])
			if not pend.is_empty():
				s.kind = "pending"
				s.index = {"ability": a.id, "index": pend.size() - 1}
			elif game.craft.get("root_replacement") == null and not game.craft.base.grafts.get(a.id, []).is_empty():
				s.kind = "graft"
				s.index = {"ability": a.id, "index": game.craft.base.grafts[a.id].size() - 1}
			s.locked = locked
			s.stack_existing = existing.size()
			s.stack_pending = pend.size()
			s.set_node(pend.back() if not pend.is_empty() else (existing.back() if not existing.is_empty() else null), a.id == selected_ability)
			s.dim = false
			# round 16: what the grafted rune brings is its lit arc on its own ring, so no corner badge here
			s.picked_glyph = null
			s.hint = "" if locked else "+"
			s.can_drop = func(d): return not locked and d.src == "inv" and _can_open_picker(b, a.id, d.node)
			s.on_drop = func(d): selected_ability = a.id; picker.open_for(a.id, d.idx, s.position + s.size * 0.5)
			s.on_click = func(dbl):
				if locked:
					_shake_slot(s)
					return
				if hud.sel_inv >= 0:
					if _can_open_picker(b, a.id, game.inventory[hud.sel_inv]):
						picker.open_for(a.id, hud.sel_inv, s.position + s.size * 0.5)
						hud.sel_inv = -1
						return
					else:
						_shake_slot(s)
						return
				if dbl and hud.craft_expanded != null:
					hud.craft_expanded.open(a.id)
					return
				selected_ability = a.id if selected_ability != a.id else ""
				hud.show_structure_of("base", a.id)
			s.tooltip_fn = func(): return _slot_tip(a, locked)
			s.drop_hint = func(d):
				if locked:
					return T.t("drop_locked", {"g": int(a.grade)})
				if d.src == "inv" and GraftRing.offers_root_transfer(game.rl.spec, b, d.node, a.id):
					return T.t("drop_graft", {"ability": game.rl.ability_name(b.rune, a.id)})
				var res: Array = game.graft_check(a.id, d.node) if d.src == "inv" else [false, []]
				return T.t("drop_graft", {"ability": game.rl.ability_name(b.rune, a.id)}) if res[0] else ("✗ " + (str(res[1][0]) if res[1].size() > 0 else T.t("incompatible")))
			add_child(s)
			var txt: String = game.rl.ability_name(b.rune, a.id)
			if locked:
				txt = T.t("grade_short", {"g": int(a.grade)})
			var plate := PanelContainer.new()
			plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plate.visible = false   # asrin 12 Dec: no mechanic names around the circle (kept only for the label audit)
			if locked:
				plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			else:
				plate.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#141520"), 5, Vector4(9, 3, 9, 3), 1))
			var l := S.label(txt, 12 if not locked else 13, RU.TEXT_DIM, "head" if locked else "medium")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			plate.add_child(l)
			add_child(plate)
			ab_slots.append({"slot": s, "ability": a, "glyph": ab_glyph, "label": plate, "label_text": l, "ang": 0.0, "locked": locked, "collar_r": 36.0})
			if not pend.is_empty():
				satellites.append({"ability": a.id, "slot": s, "node": pend.back()})

	# Keep all ability label plates above all ability sockets so a neighboring hex never occludes a label.
	for a in ab_slots:
		move_child(a.label, get_child_count() - 1)
	move_child(return_root_btn, get_child_count() - 1)
	move_child(expand_btn, get_child_count() - 1)
	move_child(_expand_badge, get_child_count() - 1)
	move_child(feedback_layer, get_child_count() - 1)
	move_child(picker, get_child_count() - 1)
	_ring_visibility()
	update_cost()
	_layout()
	# Start smooth rearrangement blend only if motion is enabled and previous positions existed
	_anim_t = 1.0 if (_reduced_motion() or _prev_pos.is_empty()) else 0.0
	queue_redraw()


func _graph_base():
	var base = game.craft.base
	if not base is Dictionary or not game.spec.runes.has(base.get("rune", "")):
		return null
	var prepared: Dictionary = game.craft.get("root_replacement") if game.craft.get("root_replacement") != null else base
	var root := RuneModes.effective_root(prepared)
	if is_same(root, prepared):
		return root
	var shown := root.duplicate()
	shown.grafts = RuneModes.collect_replacement_grafts(prepared)
	return shown


func _reduced_motion() -> bool:
	return RU.reduced_motion or (game != null and bool(game.settings.get("reduced_motion", false)))


func _shake_slot(slot: Control) -> void:
	RU.nudge_invalid(slot, 4.0)


func ring_changed() -> void:
	_ring_visibility()
	update_cost()
	_layout()
	queue_redraw()


func _ring_visibility() -> void:
	var open: bool = picker != null and picker.visible
	base_slot.visible = not open
	for a in ab_slots:
		a.slot.visible = not open
		a.label.visible = false   # asrin 12 Dec: the graft reads from the pips and arcs, not from names
	var show_exp: bool = (not open) and game.craft.base != null
	if expand_btn != null:
		expand_btn.visible = show_exp
	if _expand_badge != null:
		var deep: bool = show_exp and (int(graph_layout.get("hidden_total", 0)) > 0 or int(graph_tree.get("max_depth", 0)) >= 3 or int(graph_tree.get("active_branches", 0)) >= 3)
		_expand_badge.visible = deep
	return_root_btn.visible = not open and game.craft.get("root_replacement") != null
	status.visible = false   # 11 Dec (user): no recipe line under the circle; its text stays as the tooltip source
	queue_redraw()


func ring_grafted(ability_id: String, _at: Vector2) -> void:
	AudioDirector.emit_at(self, "craft.graft_socket")
	fresh_links[ability_id] = {"remaining": 1.3, "next": 0.0}
	for a in ab_slots:
		if a.ability.id == ability_id:
			Fx.pop(a.slot, 0.16)
			Fx.land(feedback_layer, _socket_centre(a.slot), _rune_col(a.slot.node), 70.0)


func _can_open_picker(base: Dictionary, ability: String, donor: Variant) -> bool:
	return donor is Dictionary and (GraftRing.offers_root_transfer(game.rl.spec, base, donor, ability)
		or game.graft_check(ability, donor)[0])


func _staged_root_text() -> String:
	var prepared = game.craft.get("root_replacement")
	if prepared == null or game.craft.base == null:
		return ""
	return game.rl._t("v4_root_staged", {"src": game.rl.node_label(prepared),
		"dst": game.rl.node_label(game.craft.base)})


func _base_tip() -> String:
	var base = game.craft.base
	if base == null:
		return T.t("tip_base_empty")
	var staged := _staged_root_text()
	var shown: Dictionary = game.store.merged() if not staged.is_empty() else base
	var tip: String = hud.tip_for(shown)
	return tip if staged.is_empty() else staged + "\n" + tip


func update_cost() -> void:
	var b = game.craft.base
	var has_root: bool = game.craft.get("root_replacement") != null
	var has_input: bool = has_root or not game.craft.pending.is_empty()
	var needed_slots := 1
	if b != null and has_root:
		needed_slots += game.store.replaced_base_items().size()
	var fits: bool = game.store.free_slots() >= needed_slots
	var fee: int = game.craft_fee()
	cancel_btn.disabled = not game.store.can_clear_table()
	cancel_btn.tooltip_text = T.t("msg_inv_full") if b != null and cancel_btn.disabled else T.t("drop_clear_table")
	legacy_take_btn.visible = game.craft.output != null
	legacy_take_btn.disabled = game.inv_free_slots() == 0
	return_root_btn.disabled = not game.store.can_remove_root_replacement()
	var why := ""
	if picker != null and picker.visible:
		cancel_btn.disabled = false
		status.text = Keywords.format(picker.status_text())
		var p_fee: int = picker.projected_fee() if picker.has_method("projected_fee") else fee
		var show_fee := maxi(fee, p_fee)
		RU.update_cost_button(craft_btn, T.t("craft"), RU.fmt_int(show_fee), show_fee > 0, true, show_fee > 0 and game.mana < show_fee)
		return
	if game.craft.output != null:
		why = T.t("status_take_output")
	elif b == null:
		why = ""
	elif not has_input:
		why = ""
	elif not fits:
		why = T.t("msg_inv_full")
	elif game.mana < fee:
		why = T.t("status_need_mana", {"n": fee})
	elif not has_root:
		var k := 0
		for ab in game.craft.pending:
			k += game.craft.pending[ab].size()
		why = T.t("status_ready", {"n": k})
	var recipe: Array[String] = []
	if b != null:
		recipe.append(game.rl.node_label(b))
		for ability_id in game.craft.pending:
			for donor in game.craft.pending[ability_id]:
				recipe.append("%s → %s" % [game.rl.node_label(donor), game.rl.ability_name(b.rune, ability_id)])
	var staged := _staged_root_text()
	status.visible = false   # 11 Dec (user): the line under the circle is gone (text and tooltip still kept)
	status.text = staged
	if has_root:
		recipe.append(staged)
		return_root_btn.tooltip_text = staged
		if return_root_btn.disabled:
			var reason := T.t("msg_inv_full") if game.store.free_slots() == 0 else T.t("incompatible")
			return_root_btn.tooltip_text += "\n" + reason
		var names: Array[String] = []
		for item in game.store.replaced_base_items():
			names.append(game.rl.node_label(item))
		if not names.is_empty():
			var returns := T.t("pick_returns", {"list": ", ".join(names)})
			status.text = "[color=#F2C14E]" + returns + "[/color]"
			recipe.append(returns)
			return_root_btn.tooltip_text += "\n" + returns
	status.tooltip_text = " · ".join(recipe) + ("\n" + why if why != "" else "")
	if b != null:
		status.tooltip_text += "\n" + game.rl.rune_summary(game.store.merged())
	var disabled_now: bool = b == null or not has_input or game.craft.output != null or not fits or game.mana < fee
	RU.update_cost_button(craft_btn, T.t("craft"), RU.fmt_int(fee), fee > 0, disabled_now, fee > 0 and game.mana < fee)
	craft_btn.tooltip_text = why if disabled_now else ""


func _slot_tip(a: Dictionary, locked: bool) -> String:
	var b = graph_tree.get("base")
	if b == null:
		b = _graph_base()
	if b == null:
		return ""
	var t := "[b][color=#ECE6D6]%s[/color][/b]\n" % game.rl.ability_name(b.rune, a.id)
	if locked:
		return t + "[color=#8C877D]%s[/color]" % T.t("tip_ability_locked", {"g": int(a.grade)})
	t += "[color=#C4BEB0]%s[/color]\n" % game.rl.ability_text(b.rune, a.id, int(b.grade))
	t += game.rl.ability_story(game.store.merged(), a.id) + "\n"
	var existing: Array = b.grafts.get(a.id, [])
	var pend: Array = game.craft.pending.get(a.id, [])
	if existing.is_empty() and pend.is_empty():
		t += T.t("tip_ability_empty")
	for d in existing:
		var pk := " · %s" % game.rl.ability_name(d.rune, str(d.pick)) if d.has("pick") and str(d.pick) != "" else ""
		t += "• %s%s [color=#8C877D](%s)[/color]\n" % [game.rl.node_label(d), pk, T.t("grafted")]
	for d in pend:
		var pk := " · %s" % game.rl.ability_name(d.rune, str(d.pick)) if d.has("pick") and str(d.pick) != "" else ""
		t += "• %s%s [color=#9FD3FF](%s)[/color]\n" % [game.rl.node_label(d), pk, T.t("pending")]
	return t.strip_edges()


func _sat_tip(hb: Dictionary) -> String:
	if hb.node == null:
		return T.t("tip_ability_empty")
	var parts: Array[String] = []
	var donor = hb.get("donor")
	if donor is Dictionary and not (donor.get("trail", []) as Array).is_empty():
		parts.append("[font_size=11][color=#8C877D]%s[/color][/font_size]" % " › ".join(donor.trail))
	var pk := str(hb.get("pick", ""))
	if pk != "" and hb.node.has("rune"):
		parts.append("[color=#7FE3F0]%s[/color]" % T.t("craft_selected_pick", {"ability": game.rl.ability_name(str(hb.node.rune), pk)}))
	parts.append(hud.tip_for(hb.node))
	if int(hb.get("hidden_children", 0)) > 0:
		parts.append("[color=#F2C14E]%s[/color]" % T.t("craft_depth_more", {"n": int(hb.hidden_children)}))
	return "\n".join(parts)


func _layout() -> void:
	var w := maxf(size.x, ARENA_W)
	var h := maxf(size.y, 280.0)
	var btn_h := 40.0
	ROW_Y = maxf(224.0, h - btn_h - 8.0)
	var arena_h := maxf(212.0, ROW_Y - 10.0)

	# Compute authoritative hybrid radial-tree layout from actual recipe tree
	if graph_tree.is_empty():
		graph_tree = Layout.extract_tree(game, _graph_base(), game.craft.pending)
	graph_layout = Layout.compute_layout(graph_tree, Vector2(w - ARC_BAND * 2.0, arena_h - ARC_BAND * 2.0), false)
	_shift_layout(graph_layout, Vector2(ARC_BAND, ARC_BAND))
	# Round 16 (asrin 12 Dec 10:58): each rune is a small circle with its mechanics as arcs on its ring; a grafted
	# rune hangs off its mechanic's arc and spreads its own mechanics the same way.
	rings_geo = Rings.compute(game.spec, graph_tree, Rect2(Vector2(4, 4), Vector2(w - 8.0, arena_h - 8.0)))
	var sc := float(rings_geo.scale)
	CIRCLE_C = rings_geo.center
	slot_r = Rings.lv(Rings.DIST, 1) * sc

	if picker != null:
		picker.position = Vector2.ZERO
		picker.size = Vector2(w, ROW_Y)
		picker.centre = CIRCLE_C
	if base_slot != null:
		var hd := roundf(Rings.lv(Rings.SIZE, 0) * sc)
		base_slot.position = (CIRCLE_C - Vector2(hd, hd) * 0.5).round()
		base_slot.size = Vector2(hd, hd)

	var roots: Array = rings_geo.roots
	for i in mini(ab_slots.size(), roots.size()):
		var a: Dictionary = ab_slots[i]
		var rs: Dictionary = roots[i]
		var s_sz := roundf(Rings.lv(Rings.SIZE, 1) * sc * (0.9 if bool(rs.locked) else 1.0))
		var rc: Vector2 = rs.c
		a.ang = (rc - CIRCLE_C).angle()
		a.collar_r = s_sz * 0.5
		a.slot.position = (rc - Vector2(s_sz, s_sz) * 0.5).round()
		a.slot.size = Vector2(s_sz, s_sz)

	# Hover/click hitboxes of the runes past the root sockets
	_sat_hitboxes.clear()
	nested_circles.clear()
	for nd in rings_geo.nodes:
		_sat_hitboxes.append(nd)

	# Obstacle-aware root ability labels
	_layout_labels(w, arena_h)

	# Top-right Expand button + optional depth pill (clears sockets & labels)
	if expand_btn != null:
		expand_btn.position = Vector2(w - 36.0, 2.0)
		expand_btn.size = Vector2(34.0, 34.0)
		var hidden_n := int(graph_layout.get("hidden_total", 0))
		var max_d := int(graph_tree.get("max_depth", 0))
		var act_b := int(graph_tree.get("active_branches", 0))
		var deep: bool = game.craft.base != null and (picker == null or not picker.visible) and (hidden_n > 0 or max_d >= 3 or act_b >= 3)
		expand_btn.visible = game.craft.base != null and (picker == null or not picker.visible)
		if _expand_badge != null:
			_expand_badge.visible = deep
			if deep:
				_expand_badge_lbl.text = "+%d" % hidden_n if hidden_n > 0 else ("D%d" % max_d if max_d >= 3 else "%dB" % act_b)
				_expand_badge.reset_size()
				var bs := _expand_badge.get_combined_minimum_size()
				_expand_badge.position = Vector2(expand_btn.position.x - bs.x - 4.0, expand_btn.position.y + roundf((34.0 - bs.y) * 0.5))
				_expand_badge.size = bs

	var gap := 26.0
	var cancel_w := 168.0
	var craft_w := clampf(w - cancel_w - gap, 180.0, 232.0)
	if craft_w + cancel_w + 12.0 > w:
		cancel_w = floorf((w - 12.0) * 0.40)
		craft_w = w - cancel_w - 12.0
	if craft_btn != null:
		craft_btn.position = Vector2(0, ROW_Y)
		craft_btn.size = Vector2(craft_w, btn_h)
	if cancel_btn != null:
		cancel_btn.position = Vector2(w - cancel_w, ROW_Y)
		cancel_btn.size = Vector2(cancel_w, btn_h)
	if legacy_take_btn != null:
		legacy_take_btn.position = Vector2(w - cancel_w, ROW_Y - 36)
		legacy_take_btn.size = Vector2(cancel_w, 32)
	if status != null:
		var status_h := 38.0
		status.position = Vector2(0, ROW_Y - status_h - 4.0)
		var return_width := 114.0 if game.craft.get("root_replacement") != null and not picker.visible else 0.0
		var take_width := cancel_w + 6.0 if legacy_take_btn.visible else 0.0
		if return_width > 0:
			return_root_btn.size = Vector2(return_width, 24)
			return_root_btn.position = Vector2(w - take_width - return_width, ROW_Y - return_root_btn.size.y - 8.0)
		status.size = Vector2(w - take_width - return_width - 4.0, status_h)
	queue_redraw()


func _layout_labels(w: float, arena_h: float) -> void:
	var specs: Array = []
	for a in ab_slots:
		var lbl: Label = a.label_text
		var fs := 13 if a.locked else 12
		var font := lbl.get_theme_font("font")
		var tw := font.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pw := ceilf(tw) + (12.0 if a.locked else 20.0)
		var ph := 24.0
		lbl.add_theme_font_size_override("font_size", fs)
		specs.append({"w": pw, "h": ph})
	var bounds := Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, arena_h - 4.0))
	label_rects = Layout.compute_label_rects(graph_layout, specs, bounds)
	for i in mini(ab_slots.size(), label_rects.size()):
		var plate: Control = ab_slots[i].label
		var lr := label_rects[i]
		plate.position = lr.position
		plate.size = lr.size


## Quality audit helper for automated Task 4 fixture validation.
func audit_graph() -> Dictionary:
	var w := maxf(size.x, ARENA_W)
	var arena_h := maxf(212.0, ROW_Y - 10.0)
	return Layout.audit_layout(graph_layout, label_rects, Rect2(Vector2.ZERO, Vector2(w, arena_h)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
	elif what == NOTIFICATION_MOUSE_EXIT and _hovered_sat != null:
		_hovered_sat = null
		_hover_edge_uid = ""
		hud.hide_tip(self)
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if picker != null and picker.visible:
		return
	if ev is InputEventMouseMotion:
		var found = null
		for hb in _sat_hitboxes:
			if ev.position.distance_to(hb.center) <= float(hb.r) + 3.0:
				found = hb
				break
		if found != _hovered_sat:
			_hovered_sat = found
			_hover_edge_uid = str(found.uid) if found != null else ""
			if found != null:
				hud.show_tip(_sat_tip(found), self)
				mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			else:
				hud.hide_tip(self)
				mouse_default_cursor_shape = Control.CURSOR_ARROW
			queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for hb in _sat_hitboxes:
			if ev.position.distance_to(hb.center) <= float(hb.r) + 3.0 and hb.node != null:
				_selected_sat_uid = str(hb.uid)
				if hud.craft_expanded != null:
					hud.craft_expanded.open(str(hb.uid))
				else:
					hud.inspect(game.craft.base if game.craft.base != null else hb.node)
				accept_event()
				return


func _pop(control: Control) -> void:
	Fx.pop(control, 0.12)


func _craft() -> void:
	var destination: int = game.first_free_inv()
	var host: Dictionary = game.craft.base.duplicate(true) if game.craft.base != null else {}
	var donors: Array = []
	if game.craft.get("root_replacement") != null:
		donors.append({"node": game.craft.root_replacement, "at": CIRCLE_C})
	var ghosts: Array = []
	for satellite in satellites:
		donors.append({"node": satellite.node, "at": _socket_centre(satellite.slot)})
	for a in ab_slots:
		if a.slot.stack_pending > 0:
			continue
		var filled = a.slot.node
		ghosts.append({"at": _socket_centre(a.slot), "glyph": a.glyph, "tint": a.slot.glyph_tint,
			"rune_key": "rune_%s_g%d" % [filled.rune, clampi(int(filled.grade), 1, 5)] if filled != null and filled.has("rune") else ""})
	if not game.do_craft():
		_shake_slot(craft_btn)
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


func _rune_col_by_name(rname: String) -> Color:
	if rname == "":
		return Color("#4A4655")
	return S.FAMILY_TINT.get(rname, Color(game.rune_colors(rname).glow))


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	if not is_visible_in_tree():
		return
	var rm := _reduced_motion()
	if not rm:
		spin += dt * spin_speed
		base_slot.visual_lift = sin(spin * 2.0) * 0.9
		base_slot.queue_redraw()
	else:
		base_slot.visual_lift = 0.0
	spin_speed = 0.14 + charge * 5.2
	punch = maxf(0.0, punch - dt * 4.0)
	if _anim_t < 1.0:
		_anim_t = minf(1.0, _anim_t + dt / 0.18)
	queue_redraw()
	for ability_id in fresh_links.keys():
		var state: Dictionary = fresh_links[ability_id]
		state.remaining -= dt
		state.next -= dt
		if state.remaining <= 0.0:
			fresh_links.erase(ability_id)
			continue
		if state.next <= 0.0 and not rm:
			for satellite in satellites:
				if satellite.ability == ability_id:
					Fx.bolt(feedback_layer, _socket_centre(satellite.slot), CIRCLE_C, _rune_col(satellite.node), 0.5, 0.0, 16.0, "GraftSpark")
			state.next = 0.42


func _socket_centre(slot: Control) -> Vector2:
	return slot.position + slot.size * 0.5


func _ease_pos(uid: String, target: Vector2) -> Vector2:
	if _anim_t >= 0.999 or not _prev_pos.has(uid):
		return target
	var t := 1.0 - pow(1.0 - _anim_t, 3.0)
	return (_prev_pos[uid] as Vector2).lerp(target, t)


func _draw_quad_curve(p0: Vector2, ctrl: Vector2, p1: Vector2, outer_col: Color, outer_w: float, inner_col: Color, inner_w: float) -> void:
	GraphDraw.draw_curve(self, p0, ctrl, p1, outer_col, outer_w, inner_col, inner_w)


## Moves every position of a layout computed in a smaller box (the arc band margin) into table coordinates.
static func _shift_layout(lay: Dictionary, off: Vector2) -> void:
	lay["center"] = (lay["center"] as Vector2) + off
	for rs in lay.get("root_slots", []):
		rs["center"] = (rs["center"] as Vector2) + off
	for nd in lay.get("nodes", []):
		nd["center"] = (nd["center"] as Vector2) + off
		if nd.has("parent_center"):
			nd["parent_center"] = (nd["parent_center"] as Vector2) + off
	for e in lay.get("edges", []):
		e["from"] = (e["from"] as Vector2) + off
		e["to"] = (e["to"] as Vector2) + off
		e["ctrl"] = (e["ctrl"] as Vector2) + off
	for a in lay.get("arcs", []):
		a["center"] = (a["center"] as Vector2) + off
	if lay.has("content_rect"):
		var cr: Rect2 = lay["content_rect"]
		lay["content_rect"] = Rect2(cr.position + off, cr.size)


## One mechanic pip: a small stone octagon with the mechanic's icon in its rune's colour (muted with a lock when locked).
func _draw_pip(c: Vector2, sz: float, glyph: Texture2D, tint: Color, locked := false, selected := false) -> void:
	var r := Rect2(c - Vector2(sz, sz) * 0.5, Vector2(sz, sz))
	var o := r.grow(1.5)
	RU.draw_oct_poly(self, o, o.size.x * Icon.OUTER_CHAMFER, Tokens.color("color.ink.900"))
	var rim := RU.GOLD if selected else (Color("#4A4655") if locked else Color(tint, 0.85))
	RU.draw_oct_poly(self, r, r.size.x * Icon.OUTER_CHAMFER, RU.WELL, rim, 2.0 if selected else 1.4)
	if glyph != null:
		var gs := roundf(sz * 0.64)
		draw_texture_rect(glyph, Rect2(c - Vector2(gs, gs) * 0.5, Vector2(gs, gs)), false, Color(S.TEXT_MUTED, 0.42) if locked else tint)
	if locked:
		var lp := clampf(sz * 0.42, 7.0, 11.0)
		RU.draw_sigil(self, "lock", c + Vector2(sz * 0.12, sz * 0.12), lp, Color("#B8B2C4"), Tokens.color("color.ink.900"), 1.6)


func _draw() -> void:
	var empty: bool = game.craft.base == null
	var sc := float(rings_geo.get("scale", 1.0))
	# The altar art turns slowly behind the rune in the middle, just past its ring.
	var radius := (Rings.lv(Rings.RING, 0) + 16.0) * sc
	var turn := Transform2D(spin * 0.12, Vector2.ZERO).translated(CIRCLE_C)
	draw_set_transform_matrix(turn)
	var circle_half := Vector2.ONE * radius
	draw_texture_rect(UISkin.tex("craft_circle"), Rect2(-circle_half, circle_half * 2.0), false,
		Color(1.0, 1.0, 1.0, 0.45 if empty else 0.70))
	draw_set_transform_matrix(Transform2D.IDENTITY)

	if picker != null and picker.visible or empty:
		return
	var ink := Tokens.color("color.ink.900")
	var pulse := 0.7 + 0.3 * sin(spin * 9.0)
	var rings: Array = rings_geo.get("rings", [])

	# 1. Stems: a grafted rune joined to the bead of the mechanic it sits on, in its own colour (pending ones pulse);
	#    an open mechanic of the rune on the altar gets a dim stem to its empty socket.
	for l in rings_geo.get("links", []):
		var col := _rune_col_by_name(str(l.rune))
		if str(l.status) == "pending":
			col = Color(col, pulse)
		var lw := maxf(1.5, (3.0 if int(l.d) == 1 else 2.2) * sc)
		draw_line(l.from, l.to, ink, lw + 3.0, true)
		draw_line(l.from, l.to, col, lw, true)
	if not rings.is_empty():
		var host: Dictionary = rings[0]
		for i in mini(ab_slots.size(), (host.arcs as Array).size()):
			var arc: Dictionary = host.arcs[i]
			if bool(arc.locked) or bool(arc.kid):
				continue
			var from := Rings.polar(CIRCLE_C, float(arc.mid), Rings.lv(Rings.RING, 0) * sc)
			var to := _socket_centre(ab_slots[i].slot)
			to -= (to - from).normalized() * float(ab_slots[i].collar_r)
			draw_line(from, to, ink, 5.0, true)
			draw_line(from, to, Tokens.color("color.night.800"), 2.0, true)

	# 2. Every rune's ring: one arc per mechanic in the rune's colour; the mechanic it brings (its pick) and the
	#    mechanics that carry a graft are full, the rest dim, locked ones dark.
	for r in rings:
		var col := _rune_col_by_name(str(r.rune))
		var rr := Rings.lv(Rings.RING, int(r.d)) * sc
		var aw := maxf(2.0, Rings.lv(Rings.ARC_W, int(r.d)) * sc)
		for arc in r.arcs:
			var body := Tokens.color("color.stone.700") if bool(arc.locked) else (col if (bool(arc.lit) or bool(arc.kid)) else Color(col, 0.5))
			_ring_arc(r.c, rr, float(arc.a0), float(arc.a1), aw, body)

	# 3. Runes past the root sockets (depth 2+), drawn here; the root ones are socket Controls above this canvas.
	for nd in rings_geo.get("nodes", []):
		var pt: Vector2 = (nd.center as Vector2).round()
		var half := float(nd.r)
		var rect := Rect2(pt - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
		var is_hov: bool = _hovered_sat != null and str(_hovered_sat.uid) == str(nd.uid)
		var o := rect.grow(1.5)
		RU.draw_oct_poly(self, o, o.size.x * Icon.OUTER_CHAMFER, ink)
		if nd.node != null:
			Icon.draw_rune_socket(self, rect, nd.node, false, 1.0 if is_hov else 0.0, Icon.RUNE_ICON_RATIO, half >= 14.0)

	# 4. Mechanic beads on every arc: the mechanic's icon, so the graft reads without a word.
	for r in rings:
		var col := _rune_col_by_name(str(r.rune))
		var rr := Rings.lv(Rings.RING, int(r.d)) * sc
		var bs := roundf(maxf(7.0, Rings.lv(Rings.BEAD, int(r.d)) * sc))
		for arc in r.arcs:
			var bc := Rings.polar(r.c, float(arc.mid), rr).round()
			var full: bool = bool(arc.lit) or bool(arc.kid)
			var sel: bool = int(r.d) == 0 and str(arc.aid) == selected_ability
			_draw_pip(bc, bs, V8.tex("icon_ab_" + str(arc.aid)), col if full else Color(col, 0.55), bool(arc.locked), sel)


## One arc of a rune's ring: ink edge, body.
func _ring_arc(c: Vector2, r: float, a0_deg: float, a1_deg: float, w: float, body: Color) -> void:
	var a0 := deg_to_rad(a0_deg)
	var a1 := deg_to_rad(a1_deg)
	var pts := maxi(6, int(ceil(absf(a1 - a0) * r / 4.0)))
	draw_arc(c, r, a0, a1, pts, Tokens.color("color.ink.900"), w + 3.0, true)
	draw_arc(c, r, a0, a1, pts, body, w, true)
