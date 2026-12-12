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

const ARENA_W := 426.0
const HOST_S := 70.0   # 30 Nov: smaller centre rune (= craft_graph_layout host_d)
const AB := 46.0
const AB_LOCKED := 42.0
const SLOT_R := 118.0
## Graft arcs (asrin 11 Dec, duet polish round 7): the runes grafted onto each ability read as arcs on a band outside
## the outermost ring, their own grafts on a thinner band outside that. The layout keeps ARC_BAND px free on every side.
const ARC_BAND := 24.0
# Single inset diamond in the Penpot G1 bead export.
const COLLAR_BEAD_REGION := Rect2(78, 32, 20, 20)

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
			var ab_glyph: Texture2D = V8.tex("icon_ab_" + str(a.id))
			s.glyph = ab_glyph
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
			if s.node != null and s.node.has("pick"):
				s.picked_glyph = V8.tex("icon_ab_" + str(s.node.pick))
				s.picked_tint = _rune_col(s.node)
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
	CIRCLE_C = graph_layout.center
	slot_r = float(graph_layout.slot_r)

	if picker != null:
		picker.position = Vector2.ZERO
		picker.size = Vector2(w, ROW_Y)
		picker.centre = CIRCLE_C
	if base_slot != null:
		var hd := float(graph_layout.host_d)
		base_slot.position = (CIRCLE_C - Vector2(hd, hd) * 0.5).round()
		base_slot.size = Vector2(hd, hd)

	var root_slots: Array = graph_layout.root_slots
	for i in mini(ab_slots.size(), root_slots.size()):
		var a: Dictionary = ab_slots[i]
		var rs: Dictionary = root_slots[i]
		a.ang = float(rs.ang)
		a.collar_r = float(rs.collar_r)
		var s_sz := float(rs.size)
		a.slot.position = (rs.center - Vector2(s_sz, s_sz) * 0.5).round()
		a.slot.size = Vector2(s_sz, s_sz)

	# Mirror layout satellites for hover/click hitboxes & compatibility
	_sat_hitboxes.clear()
	nested_circles.clear()
	for nd in graph_layout.nodes:
		_sat_hitboxes.append({
			"center": nd.center,
			"r": float(nd.r),
			"node": nd.node,
			"ability": str(nd.host_ability),
			"root_ability": str(nd.root_ability),
			"uid": str(nd.uid),
			"donor": nd.donor,
			"pick": str(nd.pick),
			"depth": int(nd.depth),
			"hidden_children": int(nd.hidden_children),
			"is_open_pip": bool(nd.is_open_pip),
		})
	for arc in graph_layout.arcs:
		nested_circles.append(arc)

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


## Radius of the outermost ring: the circle art, the ability collars and every satellite socket.
## One mechanic pip: a small stone octagon with the mechanic's icon in its rune's colour (muted with a lock when locked).
func _draw_pip(c: Vector2, sz: float, glyph: Texture2D, tint: Color, locked := false, selected := false) -> void:
	var r := Rect2(c - Vector2(sz, sz) * 0.5, Vector2(sz, sz))
	var o := r.grow(1.5)
	RU.draw_oct_poly(self, o, o.size.x * Icon.OUTER_CHAMFER, Tokens.color("color.ink.900"))
	var rim := RU.GOLD if selected else (Color("#4A4655") if locked else Color(tint, 0.85))
	RU.draw_oct_poly(self, r, r.size.x * Icon.OUTER_CHAMFER, RU.WELL, rim, 2.0 if selected else 1.4)
	if glyph != null:
		var gs := roundf(sz * 0.76)   # asrin 12 Dec 11:27: icons were too small to read
		draw_texture_rect(glyph, Rect2(c - Vector2(gs, gs) * 0.5, Vector2(gs, gs)), false, Color(S.TEXT_MUTED, 0.42) if locked else tint)
	if locked:
		var lp := clampf(sz * 0.42, 7.0, 11.0)
		RU.draw_sigil(self, "lock", c + Vector2(sz * 0.12, sz * 0.12), lp, Color("#B8B2C4"), Tokens.color("color.ink.900"), 1.6)


## Round 17 (asrin 12 Dec 11:10): a rune that carries grafts gets a ring in the old orbit-arc style around its collar,
## but only where a graft sits: one short arc per grafted mechanic, pointing at the rune grafted there, with that
## mechanic's icon on it. Mechanics without a graft show nothing. Returns the rings that have at least one graft.
func _graft_orbits() -> Array:
	var rings: Dictionary = {}   # parent key -> {c, r, rune, segs: [{ang, aid, key}]}
	var host_rune := str(graph_tree.get("base", {}).get("rune", "")) if graph_tree.get("base") is Dictionary else ""
	var host_half := float(graph_layout.get("host_d", HOST_S)) * 0.5
	rings["host"] = {"c": CIRCLE_C, "r": host_half + 11.0, "edge": host_half, "ps": 24.0, "rune": host_rune, "segs": []}
	var root_slots: Array = graph_layout.get("root_slots", [])
	for i in mini(ab_slots.size(), root_slots.size()):
		var a: Dictionary = ab_slots[i]
		var rs: Dictionary = root_slots[i]
		if bool(a.locked) or a.slot.node == null or not a.slot.node.has("rune"):
			continue
		var pc: Vector2 = _socket_centre(a.slot)
		rings.host.segs.append({"ang": (pc - CIRCLE_C).angle(), "aid": str(a.ability.id), "key": "root:" + str(a.ability.id),
			"gap": pc.distance_to(CIRCLE_C) - float(a.collar_r), "pending": int(a.slot.stack_pending) > 0,
			"lit_uid": str(rs.primary.uid) if rs.get("primary") != null else ""})
		if rs.get("primary") != null:
			rings[str(rs.primary.uid)] = {"c": pc, "r": float(a.collar_r) + 10.0, "edge": float(a.collar_r), "ps": 22.0,
				"rune": str(a.slot.node.rune), "segs": []}
	var nodes: Array = graph_layout.get("nodes", [])
	for nd in nodes:
		if nd.node != null:
			rings[str(nd.uid)] = {"c": nd.center, "r": float(nd.r) + 8.0, "edge": float(nd.r), "ps": 17.0, "rune": str(nd.rune), "segs": []}
	for nd in nodes:
		if bool(nd.is_open_pip) or str(nd.host_ability) == "" or not rings.has(str(nd.parent_uid)):
			continue
		var pr: Dictionary = rings[str(nd.parent_uid)]
		var off: Vector2 = (nd.center as Vector2) - (pr.c as Vector2)
		pr.segs.append({"ang": off.angle(), "aid": str(nd.host_ability), "key": str(nd.uid), "gap": off.length() - float(nd.r),
			"pending": str(nd.status) == "pending", "lit_uid": str(nd.uid)})
	# Each ring sits between its rune's collar and the nearest rune grafted on it, so an icon never covers either.
	var out: Array = []
	for k in rings:
		var ring: Dictionary = rings[k]
		if (ring.segs as Array).is_empty():
			continue
		var ps := float(ring.ps)
		var r := float(ring.r)
		for sg in ring.segs:
			r = minf(r, float(sg.gap) - ps * 0.5 - 2.0)
		ring.r = maxf(r, float(ring.edge) + ps * 0.25)
		out.append(ring)
	return out


## Draws each rune's graft ring and its icons; returns {segment key: {c, s}} for the connectors.
## Polish (asrin 12 Dec 11:24): a faint whole ring so each rune reads as a circle, the grafted mechanics as bold arcs
## in the original orbit-arc style with a soft glow under their icon; pending grafts breathe; hovering a grafted rune
## lights the icon it hangs from.
func _draw_graft_orbits(orbits: Array) -> Dictionary:
	var ink := Tokens.color("color.ink.900")
	var pips: Dictionary = {}
	var pulse := 0.6 + 0.4 * sin(spin * 9.0)
	for ring in orbits:
		var c: Vector2 = ring.c
		var r := float(ring.r)
		var col := _rune_col_by_name(str(ring.rune))
		var steps := maxi(24, int(r * 0.9))
		draw_arc(c, r, 0.0, TAU, steps, Color(ink, 0.35), 3.0, true)
		draw_arc(c, r, 0.0, TAU, steps, Color(col, 0.28), 1.2, true)
		var ps := float(ring.ps)
		var half := clampf((ps * 1.5) / r, deg_to_rad(22.0), deg_to_rad(48.0))
		if c == CIRCLE_C:
			# asrin 12 Dec 11:30: the centre rune's seats sit close to it and their arcs open across their whole share
			half = PI / float(maxi(1, ab_slots.size())) - deg_to_rad(5.0)
		else:
			var gap_min := TAU
			for i in ring.segs.size():
				for j in range(i + 1, ring.segs.size()):
					gap_min = minf(gap_min, absf(angle_difference(float(ring.segs[i].ang), float(ring.segs[j].ang))))
			half = maxf(deg_to_rad(8.0), minf(half, gap_min * 0.5 - deg_to_rad(4.0)))
		for sg in ring.segs:
			var ang := float(sg.ang)
			var body := Color(col, pulse) if bool(sg.pending) else col
			# the original orbit arc: ink edge, dark bed, the rune's colour on top, a thin light rim outside
			draw_arc(c, r, ang - half, ang + half, 18, ink, 10.0, true)
			draw_arc(c, r, ang - half, ang + half, 18, Color("#1B1D2A"), 6.0, true)
			draw_arc(c, r, ang - half, ang + half, 18, body, 3.4, true)
			draw_arc(c, r + 2.6, ang - half * 0.8, ang + half * 0.8, 14, Color(Tokens.color("color.stone.50"), 0.30), 1.0, true)
	for ring in orbits:
		var c2: Vector2 = ring.c
		var col2 := _rune_col_by_name(str(ring.rune))
		var ps2 := float(ring.ps)
		for sg in ring.segs:
			var pc := (c2 + Vector2.from_angle(float(sg.ang)) * float(ring.r)).round()
			var lit_uid := str(sg.lit_uid)
			var hov: bool = lit_uid != "" and _hover_edge_uid != "" and (_hover_edge_uid == lit_uid or _hover_edge_uid.begins_with(lit_uid + "/"))
			var sel: bool = hov or (c2 == CIRCLE_C and str(sg.aid) == selected_ability)
			RU.draw_soft_glow(self, pc, Vector2.ONE * ps2, col2, 0.22 if hov else 0.14)
			_draw_pip(pc, ps2, V8.tex("icon_ab_" + str(sg.aid)), col2, false, sel)
			pips[str(sg.key)] = {"c": pc, "s": ps2}
	return pips


func _draw() -> void:
	var empty: bool = game.craft.base == null
	var radius := slot_r + 10.0
	var aspect := float(graph_layout.get("x_aspect", 1.0))
	var turn := Transform2D(spin * 0.12, Vector2.ZERO).scaled(Vector2(aspect, 1.0)).translated(CIRCLE_C)
	draw_set_transform_matrix(turn)
	var circle_half := Vector2.ONE * radius
	draw_texture_rect(UISkin.tex("craft_circle"), Rect2(-circle_half, circle_half * 2.0), false,
		Color(1.0, 1.0, 1.0, 0.58 if empty else 0.70))   # polish: the altar art steps back once a rune is on it
	draw_set_transform_matrix(Transform2D.IDENTITY)

	if picker != null and picker.visible:
		return

	# 4. Spokes host -> root ability sockets (the original craft table look)
	var orbits := _graft_orbits()
	var host_ring_r := float(graph_layout.get("host_d", HOST_S)) * 0.5 + 11.0
	var pulse := 0.75 + 0.25 * sin(spin * 9.0)
	for a in ab_slots:
		var point := _socket_centre(a.slot)
		var dir := (point - CIRCLE_C).normalized()
		var filled: bool = not a.locked and a.slot.node != null and a.slot.node.has("rune")
		var start := CIRCLE_C + dir * (host_ring_r if filled else HOST_S * 0.5)
		var end := point - dir * float(a.collar_r)
		if start.distance_to(end) > 2.0:
			var col := Color("#4A4655") if a.locked else (_rune_col(a.slot.node) if filled else Color("#7FE3F0", 0.40))
			if filled and a.slot.stack_pending > 0:
				col = Color(col, pulse)
			draw_line(start, end, Color("#141520"), 7.0 if filled else 5.0, true)
			draw_line(start, end, col, 3.0 if filled else 1.8, true)

	# 5. Grafted-mechanic arcs on each rune's own ring (round 17): only mechanics that carry a graft show
	var pips := _draw_graft_orbits(orbits)

	# 6. Smooth curved connectors from the grafted mechanic's icon to the rune grafted there, all depths
	for edge in graph_layout.get("edges", []):
		var is_lit: bool = _hover_edge_uid != "" and (str(edge.child_uid) == _hover_edge_uid or _hover_edge_uid.begins_with(str(edge.child_uid) + "/"))
		var kcol := RU.GOLD if is_lit else _rune_col_by_name(str(edge.rune))
		if str(edge.get("status", "")) == "pending" and not is_lit:
			kcol = Color(kcol, pulse)
		var lw := 2.4 if is_lit else (1.8 if int(edge.depth) == 2 else 1.5)
		var p0: Vector2 = edge.from
		var p1: Vector2 = edge.to
		var ctrl: Vector2 = edge.ctrl
		var pip = pips.get(str(edge.child_uid))
		if pip != null:
			var d := p1 - (pip.c as Vector2)
			if d.length() > float(pip.s) * 0.5 + 3.0:
				p0 = (pip.c as Vector2) + d.normalized() * (float(pip.s) * 0.5 + 1.5)
				ctrl = (p0 + p1) * 0.5
		_draw_quad_curve(p0, ctrl, p1, Color("#141520"), lw + 3.0, kcol, lw)

	# 7. Nested satellite nodes (unified grade-styled octagonal sockets sharing one exact center)
	var f_badge := S.font("bold")
	for nd in graph_layout.get("nodes", []):
		var pt := _ease_pos(str(nd.uid), nd.center).round()
		var half := float(nd.r)
		var outer_r := Rect2(pt - Vector2(half + 1.5, half + 1.5), Vector2((half + 1.5) * 2.0, (half + 1.5) * 2.0))
		var inner_r := Rect2(pt - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
		var rim_r := inner_r.grow(-1.5)
		var is_hov: bool = _hovered_sat != null and str(_hovered_sat.uid) == str(nd.uid)
		RU.draw_oct_poly(self, outer_r, outer_r.size.x * Icon.OUTER_CHAMFER, Color("#141520"))
		RU.draw_oct_poly(self, inner_r, inner_r.size.x * Icon.OUTER_CHAMFER, RU.FIELD_LIT)
		if nd.node != null:
			var ng := clampi(int(nd.grade), 1, 5)
			var sat_rim := Color("#FFF7D6") if is_hov else (RU.RUNE if int(nd.hidden_children) > 0 else Icon.grade_bevel_color(ng).lerp(Color("#7A8298"), 0.45 if ng == 1 else 0.15))
			RU.draw_oct_poly(self, rim_r, rim_r.size.x * Icon.OUTER_CHAMFER, Color(0, 0, 0, 0), sat_rim, 2.0 if is_hov else 1.5)
			var sock_d := roundf(half * 1.52)
			var sock_r := Rect2(pt - Vector2(sock_d, sock_d) * 0.5, Vector2(sock_d, sock_d))
			Icon.draw_rune_socket(self, sock_r, nd.node, false, 1.0 if is_hov else 0.0, Icon.RUNE_ICON_RATIO, half >= 14.0)
			# "+N" clickable expansion pill when deeper branches continue past compact readability floor
			var hid := int(nd.hidden_children)
			if hid > 0:
				var btxt := "+%d" % hid
				var btw := f_badge.get_string_size(btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
				var br := Rect2(pt.x + half - btw * 0.5 - 5.0, pt.y - half - 4.0, btw + 8.0, 14.0)
				RU.draw_oct_poly(self, br, 3.0, Color("#141520"))
				RU.draw_oct_poly(self, br.grow(-1.0), 2.5, Color("#1B283A"), RU.RUNE, 1.0)
				draw_string(f_badge, Vector2(br.position.x + 4.0, br.position.y + 10.5), btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, RU.RUNE)
		else:
			var open_rim := Color("#7FE3F0", 0.90) if is_hov else Color("#6C768F", 0.85)
			RU.draw_oct_poly(self, rim_r, rim_r.size.x * Icon.OUTER_CHAMFER, Color("#161824"), open_rim, 1.6)
			RU.draw_sigil(self, "plus", pt - Vector2(6.5, 6.5), 13.0, Color("#8896AE"), Color("#141520"), 2.4)

	# 8. Symmetrical parallel-walled octagonal stone collars around every root ability socket
	#    (exact 0.184 chamfer matching the Penpot socket inside + subtle grade rim + 4 diagonal corner pips)
	for a in ab_slots:
		var pt: Vector2 = _socket_centre(a.slot)
		var cr: float = float(a.collar_r)
		var slot_half: float = float((a.slot as Control).size.x) * 0.5
		if a.locked:
			var out_r := Rect2(pt - Vector2(cr + 1.5, cr + 1.5), Vector2((cr + 1.5) * 2.0, (cr + 1.5) * 2.0))
			var col_r := Rect2(pt - Vector2(cr, cr), Vector2(cr * 2.0, cr * 2.0))
			RU.draw_oct_poly(self, out_r, out_r.size.x * Icon.OUTER_CHAMFER, Color("#141520"))
			RU.draw_oct_poly(self, col_r, col_r.size.x * Icon.OUTER_CHAMFER, RU.FIELD_ALT)
		else:
			var has_rune: bool = a.slot.node != null and a.slot.node.has("rune")
			var rg := clampi(int(a.slot.node.get("grade", 1)), 1, 5) if has_rune else 1
			if has_rune and rg >= 2:
				RU.draw_soft_glow(self, pt, Vector2.ONE * (cr * 1.18), Icon.grade_glow_color(rg), 0.10 + 0.05 * float(rg - 1))
			var out_r := Rect2(pt - Vector2(cr + 2.0, cr + 2.0), Vector2((cr + 2.0) * 2.0, (cr + 2.0) * 2.0))
			var col_r := Rect2(pt - Vector2(cr, cr), Vector2(cr * 2.0, cr * 2.0))
			RU.draw_oct_poly(self, out_r, out_r.size.x * Icon.OUTER_CHAMFER, Color("#141520"))
			RU.draw_oct_poly(self, col_r, col_r.size.x * Icon.OUTER_CHAMFER, RU.FIELD_LIT)
			# Subtle inset collar bevel echoing the inserted rune's grade (never overwhelming)
			var trim_r := col_r.grow(-2.2)
			var trim_col := Color("#464C64", 0.50) if (not has_rune or rg == 1) else Color(Icon.grade_bevel_color(rg), 0.36 + 0.11 * float(rg - 2))
			RU.draw_oct_poly(self, trim_r, trim_r.size.x * Icon.OUTER_CHAMFER, Color(0, 0, 0, 0), trim_col, 1.4)
			if has_rune:
				# 4 symmetrical family-colored diamonds centered exactly on the 4 diagonal collar chamfers
				# (zero collision with bottom grade beads or spokes; perfect 4-fold/8-fold alignment!)
				var fam_col := _rune_col(a.slot.node)
				var bead := UISkin.tex("rune/card__grade-beads__g1")
				var diag_d: float = (1.0 - Icon.OUTER_CHAMFER) * ((slot_half + cr) * 0.5)
				for sgn in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
					var dp: Vector2 = pt + sgn * diag_d
					draw_texture_rect_region(bead, Rect2(dp - Vector2(3, 3), Vector2(6, 6)), COLLAR_BEAD_REGION, fam_col)
			if str(a.ability.id) == selected_ability:
				var sel_r := col_r.grow(-0.5)
				RU.draw_oct_poly(self, sel_r, sel_r.size.x * Icon.OUTER_CHAMFER, Color(0, 0, 0, 0), RU.GOLD, 2.2)
