extends Control
## The two skill trees in ONE composition (ST3, 2026-11-23; docs/design/skill_trees_v3.md): one centre, the
## Specialization (Uzmanlık) build web growing UP, the permanent Grace (Lütuf) unlocks growing DOWN. Two economies on
## one top bar: player level / XP / Grace points / completion % on the left, HRP allocated / budget on the right.
## Every number and line of text comes from the engine (scripts/meta/tree_engine.gd, build_mods.gd, tree_text.gd):
## a node's card shows what it does, to whom, the exact requirement, why it is locked, what it conflicts with and the
## build's values now → after; refusals are shown, never silently applied. Pan (drag), zoom (wheel / + − / F fit),
## arrows pan, Enter acts on the selected node, Delete refunds it. Art: Penpot UI kit textures + rendered rune icons.
## While unspent Grace points exist the top-bar count pulses once per view open (ST3 level notice companion).

signal changed
signal back_requested

const S := preload("res://ui/style.gd")
const RU := preload("res://ui/rune_ui.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const UISkin := preload("res://ui/skin.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")
const Prog := preload("res://scripts/meta/progression.gd")
const TT := preload("res://scripts/meta/tree_text.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const Motion := preload("res://ui/ui_motion.gd")

const TOP_H := 64.0
const XS := 1.35          # horizontal stretch: two half-discs fill a wide screen (display only, data stays circular)
const CARD_W := 380.0
const R_TIER := {"small": 15.0, "notable": 21.0, "keystone": 28.0}
const SEC_COL := {"dot": Color("#E0773A"), "area": Color("#D9A441"), "control": Color("#6FC3E8"), "crit": Color("#F06A5A"),
	"towers": Color("#C9C3D0"), "chain": Color("#8FA8FF"), "graft": Color("#9ED46A"), "mana": Color("#7FE3F0"),
	"merchant": Color("#F2C14E"), "artifacts": Color("#C69CFF"), "runes": Color("#E0773A"), "towers_g": Color("#C9C3D0"),
	"features": Color("#7FE3F0"), "merchants": Color("#F2C14E")}

var account
var web_canvas: Control
var zoom := 0.6
var pan := Vector2.ZERO
var _pos: Dictionary = {}          # key "g:ID" / "s:ID" -> world Vector2
var _state: Dictionary = {}        # key -> state string
var _hover := ""
var _sel := ""
var _drag := false
var _drag_moved := false
var _drag_start := Vector2.ZERO
var _pan_start := Vector2.ZERO
var _notice := ""
var _notice_t := 0.0
var _gp_pulsed := false       # ST3: the Grace point count pulses once per open while points are unspent

var _top: HBoxContainer
var _lv_lbl: Label
var _xp_bar: Control
var _xp_lbl: Label
var _gp_lbl: Label
var _done_lbl: Label
var _hrp_lbl: Label
var _lock_lbl: Label
var _reset_btn: Button
var _end_btn: Button
var _card: PanelContainer
var _card_body: VBoxContainer
var _tip: PanelContainer
var _tip_body: VBoxContainer


func setup(acc) -> void:
	account = acc
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ST3: the Grace point pulse happens once per view open, never on every refresh
	visibility_changed.connect(func():
		if not visible:
			_gp_pulsed = false)
	for tree in ["spec", "grace"]:
		for n in STree.nodes(tree):
			var p: Array = n.ui.pos
			_pos[_key(tree, str(n.id))] = Vector2(float(p[0]), float(p[1]))
	_build_ui()
	refresh()


static func _key(tree: String, id: String) -> String:
	return ("s:" if tree == "spec" else "g:") + id


static func _split(key: String) -> Array:
	return ["spec" if key.begins_with("s:") else "grace", key.substr(2)]


# ------------------------------------------------------------------ UI

func _build_ui() -> void:
	web_canvas = Control.new()
	web_canvas.name = "TreeCanvas"
	web_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	web_canvas.offset_top = TOP_H
	web_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	web_canvas.focus_mode = Control.FOCUS_ALL
	web_canvas.clip_contents = true
	web_canvas.draw.connect(func(): _draw_canvas(web_canvas))
	web_canvas.gui_input.connect(_on_input)
	web_canvas.mouse_exited.connect(func():
		_hover = ""
		_tip.visible = false
		web_canvas.queue_redraw())
	add_child(web_canvas)

	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", RU.flat_box(RU.WELL, RU.GROOVE, 0, Vector4.ZERO, 0))
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = TOP_H
	add_child(bar)
	_top = HBoxContainer.new()
	_top.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top.offset_left = 16
	_top.offset_right = -16
	_top.add_theme_constant_override("separation", 14)
	bar.add_child(_top)
	var back := RU.icon_button("icon-prev", Vector2(40, 40), func(): back_requested.emit(), T.t("back"))
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(back)
	# Grace side: level, XP, points, completion
	_lv_lbl = S.label("", 20, RU.GOLD, "head")
	_lv_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_lv_lbl)
	var xpv := VBoxContainer.new()
	xpv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xpv.add_theme_constant_override("separation", 2)
	_xp_lbl = S.label("", 12, RU.TEXT_DIM, "medium")
	xpv.add_child(_xp_lbl)
	_xp_bar = RU.segmented_bar(0.0, RU.GOLD, 10, Vector2(220, 12))
	xpv.add_child(_xp_bar)
	_top.add_child(xpv)
	_gp_lbl = S.label("", 15, RU.INK, "bold")
	_gp_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_gp_lbl)
	_done_lbl = S.label("", 13, RU.TEXT_DIM, "medium")
	_done_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_done_lbl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_child(sp)
	_lock_lbl = S.label("", 13, RU.BAD, "bold")
	_lock_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_lock_lbl)
	_end_btn = HW.btn(RU.upper_tr(T.t("st3_end_run")), "btn", Vector2(150, 36), "", _end_run)
	_end_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_end_btn)
	_hrp_lbl = S.label("", 15, RU.RUNE, "bold")
	_hrp_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_hrp_lbl)
	_reset_btn = HW.btn(RU.upper_tr(T.t("st3_reset_all")), "btn", Vector2(170, 36), "", func():
		var r: Dictionary = STree.reset(account, "")
		_after_action(r))
	_reset_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_reset_btn)
	var fit := HW.btn(RU.upper_tr(T.t("st3_fit")), "btn", Vector2(96, 36), "", fit_view)
	fit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(fit)

	_card = PanelContainer.new()
	_card.name = "NodeCard"
	_card.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD, RU.GROOVE, 8, Vector4(16, 14, 16, 14), 2))
	_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_card.offset_left = -CARD_W - 16
	_card.offset_right = -16
	_card.offset_top = TOP_H + 16
	_card.visible = false
	add_child(_card)
	_card_body = VBoxContainer.new()
	_card_body.add_theme_constant_override("separation", 6)
	_card.add_child(_card_body)

	_tip = PanelContainer.new()
	_tip.name = "NodeTip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, RU.GROOVE, 6, Vector4(12, 10, 12, 10), 2))
	_tip.visible = false
	add_child(_tip)
	_tip_body = VBoxContainer.new()
	_tip_body.add_theme_constant_override("separation", 3)
	_tip_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_child(_tip_body)


func _profile() -> Dictionary:
	return account.selected_profile()


## Recompute every node state, the top bar and the open card.
func refresh() -> void:
	if account == null:
		return
	_state.clear()
	var p := _profile()
	for n in STree.nodes("spec"):
		_state[_key("spec", str(n.id))] = STree.spec_state(account, p, str(n.id)).state
	for n in STree.nodes("grace"):
		_state[_key("grace", str(n.id))] = STree.grace_state(account, str(n.id)).state
	var info: Dictionary = Prog.level_info(Prog.total_kills(account))
	_lv_lbl.text = RU.upper_tr(T.t("st3_level", {"n": int(info.level)}))
	if int(info.need) > 0:
		_xp_lbl.text = T.t("st3_xp", {"a": int(info.into), "b": int(info.need), "next": int(info.level) + 1})
	else:
		_xp_lbl.text = T.t("st3_xp_max")
	var frac: float = float(info.into) / float(maxi(1, int(info.need))) if int(info.need) > 0 else 1.0
	_xp_bar.set("ratio", frac)
	_gp_lbl.text = T.t("st3_grace_points", {"n": STree.grace_available(account)})
	# ST3: unspent Grace points make the top-bar count pulse once per view open (the existing Motion tween)
	if STree.grace_available(account) > 0 and is_visible_in_tree() and not _gp_pulsed:
		_gp_pulsed = true
		Motion.pulse(_gp_lbl, RU.GOLD)
	_done_lbl.text = T.t("st3_completion", {"n": roundi(STree.grace_completion(account) * 100.0)})
	var ids := STree.spec_ids(p)
	_hrp_lbl.text = T.t("st3_hrp_budget", {"a": STree.spec_used(ids), "b": STree.spec_budget(account), "earned": account.earned()})
	var lock := STree.edit_lock(account)
	_lock_lbl.text = TT.reason(lock) if lock != "" else ""
	_end_btn.visible = lock != ""
	_reset_btn.disabled = lock != "" or ids.size() <= 1
	_reset_btn.tooltip_text = TT.reason(lock) if lock != "" else ""
	_update_card()
	web_canvas.queue_redraw()


func fit_view() -> void:
	var r := Rect2()
	var first := true
	for k in _pos:
		var p: Vector2 = Vector2(_pos[k].x * XS, _pos[k].y)
		if first: r = Rect2(p, Vector2.ZERO); first = false
		else: r = r.expand(p)
	r = r.grow(70.0)
	var sz := web_canvas.size
	if sz.x < 10.0:
		sz = get_viewport_rect().size - Vector2(0, TOP_H)
	# screen room for the branch titles outside the outermost stones (they never get clamped into the fans)
	zoom = clampf(minf((sz.x - 120.0) / r.size.x, (sz.y - 110.0) / r.size.y), 0.2, 2.5)
	pan = sz * 0.5 - r.get_center() * zoom
	web_canvas.queue_redraw()


func set_zoom(z: float, pivot: Vector2) -> void:
	var w := (pivot - pan) / zoom
	zoom = clampf(z, 0.2, 2.8)
	pan = pivot - w * zoom
	web_canvas.queue_redraw()


## Open one half from the centre at a readable zoom: "spec" (the centre near the bottom, the web above) or "grace"
## (the centre near the top, the unlocks below); pan / zoom from there.
func focus_half(which: String) -> void:
	var sz := web_canvas.size
	if sz.x < 10.0:
		sz = get_viewport_rect().size - Vector2(0, TOP_H)
	zoom = 0.62
	var cx := (sz.x - CARD_W * 0.5) * 0.5
	pan = Vector2(cx, sz.y - 70.0) if which == "spec" else Vector2(cx, 70.0)
	web_canvas.queue_redraw()


func _to_screen(w: Vector2) -> Vector2:
	return pan + Vector2(w.x * XS, w.y) * zoom


func _radius(key: String) -> float:
	var sp := _split(key)
	var n: Dictionary = STree.node(sp[0], sp[1])
	var r: float
	if sp[0] == "spec":
		r = 34.0 if bool(n.get("start_open", false)) else float(R_TIER.get(str(n.tier), 15.0))
	else:
		r = 34.0 if str(n.id) == "G00" else (17.0 if bool(n.start_open) else 19.0)
	return maxf(5.0, r * minf(zoom, 1.6))


func _hit(sp: Vector2) -> String:
	var best := ""
	var bd := 1e9
	for k in _pos:
		if k == "g:G00":
			continue                               # one shared centre stone (the Specialization root)
		var d: float = _to_screen(_pos[k]).distance_to(sp)
		if d <= _radius(k) + 4.0 and d < bd:
			bd = d
			best = k
	return best


# ------------------------------------------------------------------ input / actions

func _on_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_zoom(zoom * 1.12, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_zoom(zoom / 1.12, mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag = true
				_drag_moved = false
				_drag_start = mb.position
				_pan_start = pan
				web_canvas.grab_focus()
			else:
				_drag = false
				if not _drag_moved:
					var k := _hit(mb.position)
					if k != "" and k == _sel and mb.double_click:
						act(k)
					elif k != "":
						_select(k)
						if mb.double_click: act(k)
					else:
						_select("")
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var k := _hit(mb.position)
			if k.begins_with("s:"):
				_select(k)
				refund(k)
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if _drag:
			if mm.position.distance_to(_drag_start) > 4.0: _drag_moved = true
			pan = _pan_start + (mm.position - _drag_start)
			web_canvas.queue_redraw()
		var h := _hit(mm.position)
		if h != _hover:
			_hover = h
			_update_tip()
			web_canvas.queue_redraw()
		if _tip.visible:
			_place_tip(mm.position)
	elif ev is InputEventKey and ev.pressed:
		var step := 60.0
		match (ev as InputEventKey).keycode:
			KEY_LEFT: pan.x += step
			KEY_RIGHT: pan.x -= step
			KEY_UP: pan.y += step
			KEY_DOWN: pan.y -= step
			KEY_EQUAL, KEY_KP_ADD, KEY_PLUS: set_zoom(zoom * 1.15, web_canvas.size * 0.5)
			KEY_MINUS, KEY_KP_SUBTRACT: set_zoom(zoom / 1.15, web_canvas.size * 0.5)
			KEY_F: fit_view()
			KEY_ENTER, KEY_KP_ENTER: if _sel != "": act(_sel)
			KEY_DELETE, KEY_BACKSPACE: if _sel.begins_with("s:"): refund(_sel)
			KEY_ESCAPE: _select("")
		web_canvas.queue_redraw()
		web_canvas.accept_event()


func _select(k: String) -> void:
	_sel = k
	_update_card()
	web_canvas.queue_redraw()


## The node's main action: buy (Grace) or allocate (Specialization). Returns the engine result.
func act(k: String) -> Dictionary:
	var sp := _split(k)
	var r: Dictionary
	if sp[0] == "grace":
		r = STree.grace_purchase(account, sp[1])
	elif sp[1] in STree.spec_ids(_profile()):
		r = STree.refund(account, "", sp[1])
	else:
		r = STree.allocate(account, "", sp[1])
	_after_action(r)
	return r


func refund(k: String, with_dependents := false) -> Dictionary:
	var sp := _split(k)
	if sp[0] != "spec":
		return {"ok": false}
	var r: Dictionary = STree.refund(account, "", sp[1], with_dependents)
	_after_action(r)
	return r


func _after_action(r: Dictionary) -> void:
	_notice = "" if bool(r.get("ok", false)) else TT.reason(str(r.get("reason", "")), r.get("args", {}))
	_notice_t = 3.0 if _notice != "" else 0.0
	refresh()
	changed.emit()


## Abandon the saved run (its kills are credited once) so the build can be changed. The save file is set aside as a
## backup (never deleted).
func _end_run() -> void:
	var path := "user://runecraft_save.json"
	if FileAccess.file_exists(path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		Prog.settle_saved_blob(account, d, "abandoned")
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path("user://runecraft_save.abandoned-%d.json" % Time.get_unix_time_from_system()))
	if Prog.active_run(account) != "":
		account.data.active_run = {}
		account.save()
	refresh()
	changed.emit()


func _process(dt: float) -> void:
	if _notice_t > 0.0:
		_notice_t -= dt
		if _notice_t <= 0.0:
			_notice = ""
		web_canvas.queue_redraw()


# ------------------------------------------------------------------ card + tooltip (same text source)

func _lines_for(k: String, full: bool) -> Array:
	var sp := _split(k)
	var tree: String = sp[0]
	var id: String = sp[1]
	var n: Dictionary = STree.node(tree, id)
	var out: Array = []         # [text, size, color, kind]
	out.append([RU.upper_tr(TT.name_of(id)), 17, RU.INK, "head"])
	var sub := T.t("st3_tree_" + tree)
	if tree == "spec":
		sub += " · " + T.t("st3_tier_" + str(n.tier)) + " · " + T.t("st3_cost_hrp", {"n": int(n.cost)})
	elif bool(n.start_open):
		sub += " · " + T.t("st3_start_open")
	else:
		sub += " · " + T.t("st3_cost_gp", {"n": int(n.cost)})
	out.append([sub, 12, RU.TEXT_DIM, "bold"])
	for l in TT.lines(tree, id):
		out.append(["• " + l, 14, RU.INK, "medium"])
	for l in TT.requirement_lines(tree, id):
		out.append([l, 12, RU.GOLD_DIM if tree == "grace" else RU.TEXT_DIM, "medium"])
	var st: String = _state.get(k, "")
	if tree == "grace":
		var gs: Dictionary = STree.grace_state(account, id)
		if gs.state == "owned":
			out.append([T.t("st3_owned_" + str(gs.args.get("how", "bought"))), 12, RU.GOOD, "bold"])
		elif gs.state == "available":
			if not full: out.append([T.t("st3_hint_buy"), 12, RU.RUNE, "bold"])
		else:
			out.append([TT.reason(str(gs.reason), gs.args), 12, RU.BAD, "bold"])
	else:
		var p := _profile()
		var ids := STree.spec_ids(p)
		if id in ids and id != STree.root("spec"):
			var rf: Dictionary = STree.can_refund(account, p, id)
			if rf.ok:
				if not full: out.append([T.t("st3_hint_refund"), 12, RU.TEXT_MUTED, "bold"])
				if full: out += _preview(ids, ids.filter(func(x): return x != id))
			else:
				out.append([TT.reason(str(rf.reason), rf.args), 12, RU.BAD, "bold"])
		elif st == "available":
			if not full: out.append([T.t("st3_hint_alloc"), 12, RU.RUNE, "bold"])
			if full: out += _preview(ids, ids + [id])
		elif st != "active":
			var ca: Dictionary = STree.can_allocate(account, p, id)
			out.append([TT.reason(str(ca.reason), ca.args), 12, RU.BAD, "bold"])
	return out


## "now → after" lines of the stats a change touches (same BuildMods math as the run).
func _preview(before: Array, after: Array) -> Array:
	var out: Array = []
	var m0 = BuildMods.from_ids(before)
	var m1 = BuildMods.from_ids(after)
	var d0: Dictionary = STree.derived(account, before)
	var d1: Dictionary = STree.derived(account, after)
	for k in ["artifact_slots", "legendary_capacity", "tower_limit"]:
		if d0[k] != d1[k]:
			out.append([T.t("st3_pv_" + k, {"a": _lim(d0[k]), "b": _lim(d1[k])}), 12, RU.GOLD, "medium"])
	if d0.excluded_tags != d1.excluded_tags:
		out.append([T.t("st3_pv_excluded", {"v": ", ".join((d1.excluded_tags as Array).map(func(x): return T.t("st3_w_tag_" + str(x))))}), 12, RU.BAD, "medium"])
	var stats := {}
	for e in m0.entries + m1.entries:
		stats[str(e.stat) + "|" + JSON.stringify(e.get("filter", {}))] = e
	for key in stats:
		var e: Dictionary = stats[key]
		var st := str(e.stat)
		if st in ["artifact_slots", "legendary_capacity", "tower_limit", "rune_pool_exclude", "graft_crit"]:
			continue
		var base := 0.0 if st in ["crit_chance", "crit_mult", "crit_dot", "shop_first_discount", "shop_rerolls", "shop_offer_lock", "shop_quality", "threshold_reduce", "dot_max_stacks", "chain_bounces", "body_targets", "range", "artifact_luck"] else 1.0
		var f: Dictionary = e.get("filter", {})
		var a: float = m0.value(st, base, f)
		var b: float = m1.value(st, base, f)
		if is_equal_approx(a, b):
			continue
		var fmt := func(v: float) -> String: return ("×%.2f" % v) if base == 1.0 else ("%+.2f" % v if absf(v - roundf(v)) > 0.001 else "%+d" % roundi(v))
		out.append([T.t("st3_pv_stat", {"stat": T.t("st3_s_" + st) + TT.filter_text(f), "a": fmt.call(a), "b": fmt.call(b)}), 12, RU.RUNE, "medium"])
	return out


static func _lim(v: Variant) -> String:
	return "—" if int(v) < 0 else str(int(v))


func _fill(box: VBoxContainer, rows: Array, width: float) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	for r in rows:
		var l := S.label(str(r[0]), int(r[1]), r[2], str(r[3]))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = width
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)


func _update_card() -> void:
	if _card == null:
		return
	if _sel == "":
		_card.visible = false
		return
	_fill(_card_body, _lines_for(_sel, true), CARD_W - 32.0)
	var sp := _split(_sel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var st: String = _state.get(_sel, "")
	if sp[0] == "grace":
		var b := HW.btn(RU.upper_tr(T.t("st3_buy")), "btn_gold", Vector2(170, 38), "", func(): act(_sel))
		b.disabled = st != "available"
		row.add_child(b)
	elif sp[1] != STree.root("spec"):
		var ids := STree.spec_ids(_profile())
		if sp[1] in ids:
			var rb := HW.btn(RU.upper_tr(T.t("st3_refund")), "btn", Vector2(150, 38), "", func(): refund(_sel))
			var rf: Dictionary = STree.can_refund(account, _profile(), sp[1])
			rb.disabled = not rf.ok
			row.add_child(rb)
			if not rf.ok and str(rf.reason) == "st3_err_refund_orphans":
				var rd := HW.btn(RU.upper_tr(T.t("st3_refund_branch", {"n": (rf.blockers as Array).size() + 1})), "btn", Vector2(190, 38), "", func(): refund(_sel, true))
				rd.disabled = not STree.can_refund(account, _profile(), sp[1], true).ok
				row.add_child(rd)
		else:
			var ab := HW.btn(RU.upper_tr(T.t("st3_alloc")), "btn_gold", Vector2(170, 38), "", func(): act(_sel))
			ab.disabled = st != "available"
			row.add_child(ab)
	if row.get_child_count() > 0:
		_card_body.add_child(row)
	_card.visible = true
	_card.reset_size()


func _update_tip() -> void:
	if _hover == "" or _hover == _sel:
		_tip.visible = false
		return
	_fill(_tip_body, _lines_for(_hover, false), 300.0)
	_tip.visible = true
	_tip.reset_size()


func _place_tip(mp: Vector2) -> void:
	var sz := _tip.get_combined_minimum_size()
	var p := mp + Vector2(22, TOP_H + 14)
	var vp := size
	if p.x + sz.x > vp.x - 8.0: p.x = mp.x - sz.x - 18.0
	if p.y + sz.y > vp.y - 8.0: p.y = vp.y - sz.y - 8.0
	_tip.position = p


# ------------------------------------------------------------------ drawing

func _draw_canvas(ci: Control) -> void:
	var rect := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(rect, RU.WELL)
	var c0 := _to_screen(Vector2.ZERO)
	RU.draw_soft_glow(ci, c0 + Vector2(0, -260 * zoom), Vector2(900, 520) * zoom, Color("#5670A8"), 0.07)
	RU.draw_soft_glow(ci, c0 + Vector2(0, 240 * zoom), Vector2(900, 480) * zoom, Color("#F2C14E"), 0.05)
	# divider: Specialization above, Grace below
	ci.draw_line(Vector2(0, c0.y), Vector2(ci.size.x, c0.y), Color("#4A4655", 0.45), 1.5)
	var hf: Font = S.font("head")
	ci.draw_string(hf, Vector2(18, c0.y - 10), RU.upper_tr(T.t("st3_tree_spec")) + "  ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(RU.RUNE, 0.85))
	ci.draw_string(hf, Vector2(18, c0.y + 24), RU.upper_tr(T.t("st3_tree_grace")) + "  ↓", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(RU.GOLD, 0.85))
	# edges
	for tree in ["spec", "grace"]:
		for n in STree.nodes(tree):
			var pre: Array = n.prerequisites
			for i in pre.size():
				# Grace prerequisites are any-of: the first is the drawn branch, the others thin dashed alternatives
				_edge(ci, _key(tree, str(n.id)), _key(tree, str(pre[i])), tree == "grace" and i > 0)
	for e in STree.data("spec").get("bridges", []):
		_edge(ci, _key("spec", str(e[0])), _key("spec", str(e[1])), true)
	# exclusive pairs: red dashed hint between keystones of a group
	var groups := {}
	for n in STree.nodes("spec"):
		var g := str(n.get("excludes", ""))
		if g != "": groups[g] = groups.get(g, []) + [str(n.id)]
	for g in groups:
		var ids: Array = groups[g]
		for i in range(1, ids.size()):
			var a := _to_screen(_pos[_key("spec", ids[0])])
			var b := _to_screen(_pos[_key("spec", ids[i])])
			ci.draw_dashed_line(a, b, Color("#B83C30", 0.7), 1.6, 6.0)
	# nodes
	for k in _pos:
		if k != "g:G00":
			_stone(ci, k)
	# Labels never overlap: every drawn text claims its screen rect (stones first, then branch titles, then names by
	# priority: hovered / selected, keystone, notable, the rest); a name that would collide waits for zoom or hover.
	var taken: Array = []
	for k in _pos:
		var r0 := _radius(k)
		taken.append(Rect2(_to_screen(_pos[k]) - Vector2(r0, r0), Vector2(r0, r0) * 2.0))
	_titles(ci, "spec", STree.data("spec").branches, "st3_sector_", taken)
	_titles(ci, "grace", STree.data("grace").branches, "st3_branch_", taken)
	var font: Font = S.font("medium")
	var order: Array = []
	for k in _pos:
		if k == "g:G00":
			continue
		var sp := _split(k)
		var tier := str(STree.node(sp[0], sp[1]).get("tier", ""))
		var show: bool = k == _hover or k == _sel or zoom >= 1.05
		if sp[0] == "spec":
			show = show or (tier == "keystone" and zoom >= 0.3) or (tier == "notable" and zoom >= 0.5)
		else:
			show = show or zoom >= 0.55
		if show:
			var pri: int = 0 if (k == _hover or k == _sel) else int({"keystone": 1, "notable": 2}.get(tier, 3))
			order.append([pri, k])
	order.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and str(a[1]) < str(b[1])))
	for row in order:
		var k: String = row[1]
		var c := _to_screen(_pos[k])
		var txt := TT.name_of(_split(k)[1])
		var fs := 12 if zoom < 1.1 else 14
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		var y := c.y + _radius(k) + 14.0
		var lr := Rect2(Vector2(c.x - w * 0.5 - 2.0, y - fs), Vector2(w + 4.0, fs + 4.0))
		if int(row[0]) > 0 and _hits_any(lr, taken):
			continue
		taken.append(lr)
		ci.draw_string_outline(font, Vector2(c.x - w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, RU.GROOVE)
		ci.draw_string(font, Vector2(c.x - w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, RU.INK if _state.get(k, "") in ["active", "owned", "available"] else RU.TEXT_MUTED)
	if _notice != "":
		var w2 := font.get_string_size(_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var box := Rect2(Vector2((ci.size.x - w2) * 0.5 - 14, ci.size.y - 54), Vector2(w2 + 28, 36))
		RU.draw_oct_poly(ci, box, 8.0, Color("#3A1E24"), RU.BAD, 1.5)
		ci.draw_string(font, box.position + Vector2(14, 24), _notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, RU.INK)


func _edge(ci: CanvasItem, ka: String, kb: String, bridge := false) -> void:
	if not _pos.has(ka) or not _pos.has(kb):
		return
	var a := _to_screen(_pos[ka])
	var b := _to_screen(_pos[kb])
	var sa: String = _state.get(ka, "")
	var sb: String = _state.get(kb, "")
	var on := func(s): return s in ["active", "owned"]
	var col := Color("#363B52")
	var w := 2.0
	if on.call(sa) and on.call(sb):
		col = RU.GOLD
		w = 3.2
	elif (on.call(sa) and sb == "available") or (on.call(sb) and sa == "available"):
		col = Color(RU.RUNE, 0.75)
		w = 2.4
	if bridge:
		ci.draw_dashed_line(a, b, col, w, 7.0)
	else:
		ci.draw_line(a, b, RU.GROOVE, w + 2.5, true)
		ci.draw_line(a, b, col, w, true)


static func _hits_any(r: Rect2, rects: Array) -> bool:
	for o in rects:
		if r.intersects(o):
			return true
	return false


func _titles(ci: CanvasItem, tree: String, branches: Array, prefix: String, taken: Array) -> void:
	var font: Font = S.font("head")
	for br in branches:
		var far := Vector2.ZERO
		var best := -1.0
		var sum := Vector2.ZERO
		var far_k := ""
		for n in STree.nodes(tree):
			if str(n.branch) != str(br): continue
			var p: Vector2 = _pos[_key(tree, str(n.id))]
			sum += p
			if p.length() > best:
				best = p.length()
				far = p
				far_k = _key(tree, str(n.id))
		if best < 0.0: continue
		var txt := RU.upper_tr(T.t(prefix + str(br)))
		var fs := 15
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		# outward along the branch's mean direction, a fixed screen distance past its outermost stone (zoom-proof);
		# nudged further out while it would sit on a stone or another title
		var dir := sum.normalized() if sum.length() > 0.001 else far.normalized()
		var base := _to_screen(far) + dir * (_radius(far_k) + 22.0)
		var pos := base + Vector2(0.0, 6.0 if dir.y > 0.0 else 0.0)
		for step in 8:
			var trc := Rect2(pos - Vector2(w * 0.5 + 2.0, fs), Vector2(w + 4.0, fs + 6.0))
			if not _hits_any(trc, taken):
				break
			pos += dir * 14.0
		# a title belongs to the visible end of its fan: when that end is off-canvas (zoomed in) the title is not drawn,
		# and a title never sits on another title or a stone
		var cs: Vector2 = (ci as Control).size if ci is Control else Vector2(1920, 1080)
		var trc2 := Rect2(pos - Vector2(w * 0.5 + 2.0, fs), Vector2(w + 4.0, fs + 6.0))
		if not Rect2(Vector2(4, 4), cs - Vector2(8, 8)).encloses(trc2) or _hits_any(trc2, taken):
			continue
		taken.append(Rect2(pos - Vector2(w * 0.5 + 2.0, fs), Vector2(w + 4.0, fs + 6.0)))
		var col: Color = SEC_COL.get(str(br) if not (tree == "grace" and str(br) == "towers") else "towers_g", RU.INK)
		ci.draw_string_outline(font, pos - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, RU.GROOVE)
		ci.draw_string(font, pos - Vector2(w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _stone(ci: CanvasItem, k: String) -> void:
	var sp := _split(k)
	var n: Dictionary = STree.node(sp[0], sp[1])
	var c := _to_screen(_pos[k])
	var r := _radius(k)
	if c.x < -60 or c.y < -60 or c.x > web_canvas.size.x + 60 or c.y > web_canvas.size.y + 60:
		return
	var st: String = _state.get(k, "")
	var lit: bool = st in ["active", "owned"]
	if lit:
		RU.draw_soft_glow(ci, c, Vector2.ONE * (r * 2.1), RU.GOLD, 0.36)
	elif st == "available":
		RU.draw_soft_glow(ci, c, Vector2.ONE * (r * 2.0), RU.RUNE, 0.30)
	var box := Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
	var ch := r * 0.56
	var keystone: bool = sp[0] == "spec" and str(n.get("tier", "")) == "keystone"
	if keystone:
		var ob := box.grow(6.0)
		RU.draw_oct_poly(ci, ob.grow(1.5), ob.size.x * 0.29, RU.GROOVE)
		RU.draw_oct_poly(ci, ob, ob.size.x * 0.29, Color("#C9A35A") if lit else Color("#5A6074"))
	var collar := Color("#C9C3D0") if lit or st == "available" else (Color("#5E4048") if st == "blocked" else Color("#35394E"))
	RU.draw_oct_poly(ci, box.grow(1.6), ch + 1.0, RU.GROOVE)
	RU.draw_oct_poly(ci, box, ch, collar)
	var ir := r - maxf(3.0, r * 0.2)
	RU.draw_oct_poly(ci, Rect2(c - Vector2(ir, ir), Vector2(ir * 2.0, ir * 2.0)), ir * 0.5, Color("#232534"), RU.GROOVE, 1.1)
	var centre: bool = k == "s:S00"
	var tex: Texture2D = UISkin.tex("rune/meta__emblem") if centre else UISkin.tex(TT.icon(sp[0], sp[1]))
	if tex != null:
		var isz := ir * 1.55
		var mod := Color.WHITE if lit else (Color(0.85, 0.95, 1.0) if st == "available" else Color(0.45, 0.47, 0.55, 0.85))
		ci.draw_texture_rect(tex, Rect2(c - Vector2(isz, isz) * 0.5, Vector2(isz, isz)), false, mod)
	if lit:
		RU.draw_oct_poly(ci, box.grow(-2.5), ch * 0.85, Color(0, 0, 0, 0), RU.GOLD, 1.8)
	elif st == "available":
		RU.draw_oct_poly(ci, box.grow(-2.5), ch * 0.85, Color(0, 0, 0, 0), RU.RUNE, 1.8)
	elif st == "blocked":
		var q := maxf(9.0, r * 0.7)
		var pr := Rect2(c + Vector2(r * 0.62, r * 0.62) - Vector2(q, q) * 0.5, Vector2(q, q))
		RU.draw_oct_poly(ci, pr.grow(1.3), q * 0.3, RU.GROOVE)
		RU.draw_oct_poly(ci, pr, q * 0.3, Color("#B83C30"))
	if k == _sel:
		RU.draw_oct_poly(ci, box.grow(5.0), ch + 2.0, Color(0, 0, 0, 0), Color.WHITE, 2.4)
	elif k == _hover:
		RU.draw_oct_poly(ci, box.grow(4.0), ch + 1.5, Color(0, 0, 0, 0), Color(RU.RUNE, 0.9), 1.8)
