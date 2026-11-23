extends Control
## Full 143-node interactive radial Grace Tree (Lütuf Ağacı) + Right Detail Panel
## Exact Round-8 layout & rendering from kit_v1.py:3761-4523 (summary_r8_6_lutuf_agaci.png & summary_r8_11_lutuf_yakin.png):
## - Elliptic radial layout (r0=92, RX=610, RY=392) + 160-step overlap relaxation (zero node overlap, zero edge clip)
## - Crisp vector rune staves (ZERO black-background vfx__glyph textures!), Round-8 waiting pips on krp/exp stones
## - Obstacle-avoiding bisector sector plates, real mini octagonal nodes in legend, light-stone minimap,
##   2-line wrapped node labels on zoom with 2D collision avoidance, +/-/fit vector zoom keys.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const Grace := preload("res://scripts/meta/grace_tree.gd")
const RuneIcon := preload("res://ui/rune_icon.gd")
const RaritySlot := preload("res://ui/rarity_slot.gd")

const SECTIONS := [
	["3.1", "grace_sec_3_1", "resonance"],
	["3.2", "grace_sec_3_2", "prism"],
	["3.3", "grace_sec_3_3", "current"],
	["3.4", "grace_sec_3_4", "sentinel"],
	["3.5", "grace_sec_3_5", "marker"],
	["3.6", "grace_sec_3_6", "bell"],
	["3.7", "grace_sec_3_7", "harvest"],
	["3.8", "grace_sec_3_8", "executioner"],
]

signal changed

var account
var menu_host
var selected_id := "DT10"
var hovered_id := ""

# Layout caches (in world-space relative to origin (0,0))
var _nodes_by_id: Dictionary = {}
var _pos: Dictionary = {}          # id -> Vector4(x, y, ang, depth)
var _sectors: Dictionary = {}      # sec_key -> Vector2(a0, a1)
var _sec_step: Dictionary = {}     # sec_key -> radial step
var _sec_sigil: Dictionary = {}    # sec_key -> vector sigil name
var _sec_title_key: Dictionary = {}
var _children: Dictionary = {}     # id -> Array[String]
var _status_map: Dictionary = {}   # id -> owned | buyable | krp | exp | planned | closed

# Pan & zoom state
var zoom := 1.0
var pan := Vector2.ZERO
var _dragging := false
var _drag_moved := false
var _drag_start := Vector2.ZERO
var _pan_start := Vector2.ZERO
var _minimap_drag := false

var canvas_panel: Panel
var graph_ctrl: Control
var detail_panel: Panel
var detail_body: VBoxContainer
var _zoom_lbl: Label
var _legend_ctrl: Control
var _unlock_btn: Button
var _lintel_holder: Control
var _unlock_pulses: Array = []     # [{id: String, t: float, col: Color}]


class GraceCanvas extends Control:
	var owner_view

	func _init(v) -> void:
		owner_view = v
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		owner_view._draw_graph(self)

	func _gui_input(ev: InputEvent) -> void:
		owner_view._on_canvas_input(ev)


class GraceMiniNodeIcon extends Control:
	var st := "closed"
	var sigil := "prism"
	var is_root := false

	func _init(state := "closed", sg := "prism", sz := 28.0, root_hub := false) -> void:
		st = state
		sigil = sg
		is_root = root_hub
		custom_minimum_size = Vector2(sz, sz)
		size = Vector2(sz, sz)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		if is_root:
			RuneIcon.draw_rarity_frame(self, Rect2(c - Vector2.ONE * r, Vector2.ONE * (r * 2.0)), "legendary")
			draw_texture_rect(UISkin.tex("rune/resource__icon__krp-64"), Rect2(c - Vector2.ONE * (r * 0.72), Vector2.ONE * (r * 1.44)), false)
			return
		preload("res://ui/grace_tree_view.gd").draw_grace_stone(self, c, r, st, sigil, false, false)


class GraceLegendControl extends Control:
	var items: Array = []          # [[state, label], ...]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func rebuild() -> void:
		items = [
			["owned", T.t("grace_state_owned")],
			["buyable", T.t("grace_state_buyable")],
			["krp", T.t("grace_state_krp")],
			["exp", T.t("grace_state_exp_short")],
			["planned", T.t("grace_state_planned")],
		]
		var f := S.font("bold")
		var w := 24.0
		for it in items:
			w += 34.0 + f.get_string_size(str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		custom_minimum_size = Vector2(w, 44.0)
		size = custom_minimum_size
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		RU.draw_oct_poly(self, r, 10.0, Color("#141520"))
		RU.draw_oct_poly(self, r.grow(-2.0), 8.5, Color("#242636", 0.94), Color("#464B64", 0.7), 1.0)
		var f := S.font("bold")
		var xx := 16.0
		var cy := size.y * 0.5
		var cls := preload("res://ui/grace_tree_view.gd")
		for it in items:
			cls.draw_grace_stone(self, Vector2(xx + 12.0, cy), 12.0, str(it[0]), "prism", false, false)
			var lab := str(it[1])
			draw_string(f, Vector2(xx + 30.0, cy + 4.5), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RU.INK)
			xx += 34.0 + f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0


func setup(acc, host) -> void:
	account = acc
	menu_host = host
	name = "GraceTreeView"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_data_and_layout()
	_build_ui()
	set_process(false)
	refresh()


func _build_data_and_layout() -> void:
	var tree: Dictionary = Grace.tree()
	_nodes_by_id.clear()
	_children.clear()
	for s in SECTIONS:
		_sec_title_key[s[0]] = s[1]
		_sec_sigil[s[0]] = s[2]
	for n in tree.nodes:
		var id := str(n.id)
		_nodes_by_id[id] = n
		_children[id] = []
	for id in _nodes_by_id:
		var n: Dictionary = _nodes_by_id[id]
		for p in n.parents_all + n.parents_any:
			var pid := str(p)
			if _children.has(pid) and not id in _children[pid]:
				_children[pid].append(id)

	# Exact Round-8 elliptic radial layout + 160-step relaxation (kit_v1.py:3761-3849)
	var secs: Dictionary = {}
	for id in _nodes_by_id:
		if id == "D00":
			continue
		var sk := str(_nodes_by_id[id].section).substr(0, 3)
		if not secs.has(sk):
			secs[sk] = []
		secs[sk].append(id)

	var depth_cache: Dictionary = {}
	var rings: Dictionary = {}
	var dmax: Dictionary = {}
	for s in SECTIONS:
		var sk: String = s[0]
		rings[sk] = {}
		var md := 0
		for nid in secs.get(sk, []):
			var d: int = _compute_depth(nid, depth_cache)
			if not rings[sk].has(d):
				rings[sk][d] = []
			rings[sk][d].append(nid)
			md = maxi(md, d)
		dmax[sk] = md

	var r0 := 92.0
	var rx := 610.0
	var ry := 392.0
	var gap := deg_to_rad(2.5)
	var order: Array = []
	for s in SECTIONS:
		order.append(str(s[0]))
		_sec_step[str(s[0])] = 40.0

	_sectors.clear()
	for _it in 4:
		var need: Dictionary = {}
		var total := 0.0
		for sk in order:
			var mx := 0.2
			for d in rings[sk]:
				var v: Array = rings[sk][d]
				var spc := 30.0 if v.size() >= 4 else 42.0
				mx = maxf(mx, float(v.size()) * spc / (r0 + float(_sec_step[sk]) * float(d)))
			need[sk] = mx
			total += mx
		var ang_scale := (TAU - gap * float(order.size())) / maxf(total, 0.001)
		var a := -PI * 0.5 - float(need[order[0]]) * ang_scale * 0.5
		for sk in order:
			var span := float(need[sk]) * ang_scale
			_sectors[sk] = Vector2(a, a + span)
			var reach := 9999.0
			for t_frac in [0.0, 0.25, 0.5, 0.75, 1.0]:
				var aa: float = a + span * float(t_frac)
				var ca := cos(aa) / rx
				var sa := sin(aa) / ry
				reach = minf(reach, 1.0 / sqrt(ca * ca + sa * sa))
			_sec_step[sk] = clampf((reach - r0) / float(maxi(1, int(dmax[sk]))), 34.0, 72.0)
			a += span + gap

	_pos.clear()
	_pos["D00"] = Vector4(0.0, 0.0, 0.0, -1.0)
	for sk in order:
		var sec_v: Vector2 = _sectors[sk]
		var a0 := sec_v.x
		var span := sec_v.y - sec_v.x
		var dkeys: Array = rings[sk].keys()
		dkeys.sort()
		for d in dkeys:
			var v: Array = rings[sk][d]
			v.sort_custom(func(ia, ib):
				return _parent_ang(ia, sk, a0 + span * 0.5) < _parent_ang(ib, sk, a0 + span * 0.5))
			var r := r0 + float(_sec_step[sk]) * float(d)
			var crowded: bool = float(v.size()) * 40.0 / r > span
			for j in v.size():
				var nid: String = v[j]
				var ang := a0 + span * (float(j) + 0.5) / float(v.size())
				var stagger := (-13.0 if j % 2 == 0 else 13.0) if (crowded and v.size() >= 3) else 0.0
				var rr := r + stagger
				_pos[nid] = Vector4(rr * cos(ang), rr * sin(ang), ang, float(d))

	# 160-step overlap relaxation (kit_v1.py:3815-3848)
	var ids: Array[String] = []
	var rad: Dictionary = {}
	var cur: Dictionary = {}
	var p0: Dictionary = {}
	for id in _pos:
		rad[id] = 16.0 * (1.18 if int(_nodes_by_id[id].cost) >= 2 else 1.0)
		if id != "D00":
			ids.append(id)
			var pv: Vector4 = _pos[id]
			cur[id] = Vector2(pv.x, pv.y)
			p0[id] = Vector2(pv.x, pv.y)
	var n_ids := ids.size()
	for _step in 160:
		var forces: Dictionary = {}
		for id in ids:
			forces[id] = Vector2.ZERO
		for ai in n_ids:
			var ia := ids[ai]
			var pa: Vector2 = cur[ia]
			var ra: float = rad[ia]
			for bi in range(ai + 1, n_ids):
				var ib := ids[bi]
				var diff: Vector2 = pa - Vector2(cur[ib])
				var dmin: float = ra + float(rad[ib]) + 16.0
				var d2 := diff.length_squared()
				if d2 < dmin * dmin:
					var d := sqrt(d2) + 0.01
					var push := (diff / d) * ((dmin - d) * 0.5)
					forces[ia] += push
					forces[ib] -= push
			var dist0 := pa.length() + 0.01
			if dist0 < 58.0 + ra:
				forces[ia] += (pa / dist0) * (58.0 + ra - dist0)
		for id in ids:
			var f: Vector2 = forces[id] + (Vector2(p0[id]) - Vector2(cur[id])) * 0.03
			var np := Vector2(cur[id]) + Vector2(clampf(f.x, -5.0, 5.0), clampf(f.y, -5.0, 5.0))
			var e := Vector2(np.x / rx, np.y / ry).length()
			if e > 1.0:
				np /= e
			cur[id] = np
	for id in ids:
		var old: Vector4 = _pos[id]
		var np: Vector2 = cur[id]
		_pos[id] = Vector4(np.x, np.y, old.z, old.w)

	if not _nodes_by_id.has(selected_id):
		selected_id = "D00"


func _compute_depth(nid: String, depth_cache: Dictionary) -> int:
	if depth_cache.has(nid):
		return int(depth_cache[nid])
	var n: Dictionary = _nodes_by_id[nid]
	var best := -1
	for p in n.parents_all + n.parents_any:
		var pid := str(p)
		if pid != "D00" and _nodes_by_id.has(pid) and str(_nodes_by_id[pid].section) == str(n.section):
			best = maxi(best, _compute_depth(pid, depth_cache))
	var d := 0 if best < 0 else best + 1
	depth_cache[nid] = d
	return d


func _parent_ang(nid: String, sk: String, fallback: float) -> float:
	var n: Dictionary = _nodes_by_id[nid]
	var sum := 0.0
	var cnt := 0
	for p in n.parents_all + n.parents_any:
		var pid := str(p)
		if _pos.has(pid) and str(_nodes_by_id[pid].section).substr(0, 3) == sk:
			sum += float(_pos[pid].z)
			cnt += 1
	return sum / float(cnt) if cnt > 0 else fallback


func _build_ui() -> void:
	# Left graph panel frame (exact kit_v1.py:4489 rect x=24..1400, y=76..1048, hud8_meta_panel)
	canvas_panel = Panel.new()
	canvas_panel.name = "GraceGraphPanel"
	canvas_panel.add_theme_stylebox_override("panel", UISkin.box("hud8_meta_panel"))
	canvas_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(canvas_panel)

	graph_ctrl = GraceCanvas.new(self)
	graph_ctrl.set_meta("audit_allow_clip", true)
	graph_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	graph_ctrl.offset_left = 14
	graph_ctrl.offset_top = 14
	graph_ctrl.offset_right = -14
	graph_ctrl.offset_bottom = -26
	canvas_panel.add_child(graph_ctrl)

	# Overlapping top lintel "LÜTUF AĞACI"
	_lintel_holder = Control.new()
	_lintel_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lintel_holder)
	_lintel_holder.add_child(RU.lintel(T.t("mm_grace"), 384.0, 44.0, 22))

	# Bottom-right zoom controls (+ / − / fit vector stone buttons + % plate, kit_v1.py:4273-4278)
	var zoom_box := VBoxContainer.new()
	zoom_box.name = "ZoomControls"
	zoom_box.anchor_left = 1.0; zoom_box.anchor_right = 1.0; zoom_box.anchor_top = 1.0; zoom_box.anchor_bottom = 1.0
	zoom_box.offset_left = -74; zoom_box.offset_right = -22
	zoom_box.offset_top = -204; zoom_box.offset_bottom = -34
	zoom_box.add_theme_constant_override("separation", 8)
	canvas_panel.add_child(zoom_box)

	for spec in [["plus", 1.25], ["minus", 0.8], ["fit", 0.0]]:
		var b := RU.glyph_button(str(spec[0]), "stone", Vector2(44, 40), func():
			if float(spec[1]) == 0.0:
				reset_view()
			else:
				set_zoom(zoom * float(spec[1]), graph_ctrl.size * 0.5))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		zoom_box.add_child(b)

	var pct_panel := PanelContainer.new()
	pct_panel.custom_minimum_size = Vector2(54, 26)
	pct_panel.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#141520"), 6, Vector4(4, 2, 4, 2), 1))
	_zoom_lbl = S.label("%100", 12, RU.INK, "bold")
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct_panel.add_child(_zoom_lbl)
	zoom_box.add_child(pct_panel)

	# Bottom-left state legend with REAL mini octagonal Grace nodes (summary_r8_6_lutuf_agaci.png)
	_legend_ctrl = GraceLegendControl.new()
	_legend_ctrl.name = "GraceLegend"
	_legend_ctrl.anchor_top = 1.0; _legend_ctrl.anchor_bottom = 1.0
	_legend_ctrl.offset_left = 22; _legend_ctrl.offset_top = -76; _legend_ctrl.offset_bottom = -32
	_legend_ctrl.rebuild()
	canvas_panel.add_child(_legend_ctrl)

	# Right detail panel (472px wide, matching RightPanel exact rect)
	detail_panel = Panel.new()
	detail_panel.name = "GraceDetailPanel"
	detail_panel.add_theme_stylebox_override("panel", UISkin.box("hud8_craft_panel"))
	detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(detail_panel)

	var dm := MarginContainer.new()
	dm.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right"]: dm.add_theme_constant_override(k, 23)
	dm.add_theme_constant_override("margin_top", 24)
	dm.add_theme_constant_override("margin_bottom", 36)
	detail_panel.add_child(dm)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 12)
	dm.add_child(outer_v)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	outer_v.add_child(scroll)

	detail_body = VBoxContainer.new()
	detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_body.add_theme_constant_override("separation", 12)
	scroll.add_child(detail_body)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_unlock_btn = RU.action_cost_button(T.t("grace_unlock_btn"), "1", "rune/resource__icon__krp-24", "gold", Vector2(232, 40), _on_unlock_pressed)
	foot.add_child(_unlock_btn)
	outer_v.add_child(foot)

	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var vp := size if size.x > 100.0 else Vector2(1920, 1080)
	var rp_w := minf(RU.RP_W, vp.x * 0.34)
	var gx := RU.EDGE
	var gy := RU.PANEL_TOP
	var gh := maxf(300.0, vp.y - gy - RU.EDGE - 8.0)
	var gw := maxf(400.0, vp.x - 3.0 * RU.EDGE - rp_w)
	canvas_panel.position = Vector2(gx, gy)
	canvas_panel.size = Vector2(gw, gh)
	detail_panel.position = Vector2(gx + gw + RU.EDGE, gy)
	detail_panel.size = Vector2(rp_w, gh)
	if _lintel_holder.get_child_count() > 0:
		var lintel_child: Control = _lintel_holder.get_child(0)
		var lw := minf(maxf(384.0, lintel_child.custom_minimum_size.x), gw - 40.0)
		lintel_child.size = Vector2(lw, 44.0)
		_lintel_holder.position = Vector2(floorf(gx + (gw - lw) * 0.5), floorf(gy - 24.0))
	if graph_ctrl != null:
		graph_ctrl.queue_redraw()


func reset_view() -> void:
	zoom = 1.0
	pan = Vector2.ZERO
	_sync_zoom_ui()
	graph_ctrl.queue_redraw()


func set_zoom(target_z: float, pivot_local: Vector2) -> void:
	var old_z := zoom
	var new_z := clampf(target_z, 0.65, 2.8)
	if is_equal_approx(old_z, new_z):
		return
	var center := graph_ctrl.size * 0.5 + Vector2(0.0, 6.0)
	var world_under := (pivot_local - center - pan) / old_z
	zoom = new_z
	pan = pivot_local - center - world_under * new_z
	_sync_zoom_ui()
	graph_ctrl.queue_redraw()


func _sync_zoom_ui() -> void:
	if _zoom_lbl != null:
		_zoom_lbl.text = "%%%d" % roundi(zoom * 100.0)
	if _legend_ctrl != null:
		_legend_ctrl.visible = zoom <= 1.25


func refresh() -> void:
	if account == null:
		return
	_status_map.clear()
	var own := Grace.owned(account)
	for id in _nodes_by_id:
		if own.has(id):
			_status_map[id] = "owned"
			continue
		var st := Grace.status(id)
		if st == "planned":
			_status_map[id] = "planned"
			continue
		var ev := Grace.evaluate(account, id)
		if ev.ok:
			_status_map[id] = "buyable"
		elif ev.reason == "hrp":
			_status_map[id] = "krp"
		elif ev.reason == "requirements":
			_status_map[id] = "exp"
		elif ev.reason == "not_playable":
			_status_map[id] = "planned"
		else:
			_status_map[id] = "closed"
	if _legend_ctrl != null:
		_legend_ctrl.rebuild()
	_rebuild_detail()
	_sync_zoom_ui()
	if graph_ctrl != null:
		graph_ctrl.queue_redraw()


func select_node(id: String, focus_on := false) -> void:
	if not _nodes_by_id.has(id):
		return
	selected_id = id
	if focus_on and _pos.has(id):
		var p: Vector4 = _pos[id]
		pan = -Vector2(p.x, p.y) * zoom
	_rebuild_detail()
	graph_ctrl.queue_redraw()


func _on_unlock_pressed() -> void:
	if account == null or not _nodes_by_id.has(selected_id):
		return
	var res := Grace.purchase(account, selected_id)
	if res.ok:
		if not RU.reduced_motion:
			_unlock_pulses.append({"id": selected_id, "t": 0.0, "col": RU.GOLD})
			set_process(true)
		refresh()
		changed.emit()


func _process(dt: float) -> void:
	if _unlock_pulses.is_empty():
		set_process(false)
		return
	var keep: Array = []
	for p in _unlock_pulses:
		p.t = float(p.t) + dt / 0.48
		if float(p.t) < 1.0:
			keep.append(p)
	_unlock_pulses = keep
	if _unlock_pulses.is_empty():
		set_process(false)
	if graph_ctrl != null:
		graph_ctrl.queue_redraw()


func _to_screen(wx: float, wy: float) -> Vector2:
	return graph_ctrl.size * 0.5 + Vector2(0.0, 6.0) + pan + Vector2(wx, wy) * zoom


func _to_world(sp: Vector2) -> Vector2:
	return (sp - graph_ctrl.size * 0.5 - Vector2(0.0, 6.0) - pan) / zoom


func _minimap_rect() -> Rect2:
	return Rect2(14, graph_ctrl.size.y - 182, 260, 168)


func _on_canvas_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			set_zoom(zoom * 1.15, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			set_zoom(zoom / 1.15, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_MIDDLE:
			if ev.pressed:
				if zoom > 1.25 and _minimap_rect().has_point(ev.position):
					_minimap_drag = true
					_pan_from_minimap(ev.position)
					return
				_dragging = true
				_drag_moved = false
				_drag_start = ev.position
				_pan_start = pan
			else:
				_minimap_drag = false
				if _dragging and not _drag_moved and ev.button_index == MOUSE_BUTTON_LEFT:
					var hit := _hit_node(ev.position)
					if hit != "":
						select_node(hit, false)
				_dragging = false
	elif ev is InputEventMouseMotion:
		if _minimap_drag:
			_pan_from_minimap(ev.position)
			return
		if _dragging:
			var delta: Vector2 = ev.position - _drag_start
			if delta.length() > 4.0:
				_drag_moved = true
			pan = _pan_start + delta
			graph_ctrl.queue_redraw()
		else:
			var hit := _hit_node(ev.position)
			if hit != hovered_id:
				hovered_id = hit
				graph_ctrl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hit != "" else Control.CURSOR_DRAG
				graph_ctrl.queue_redraw()


func _pan_from_minimap(p: Vector2) -> void:
	var mr := _minimap_rect()
	var bounds := _world_bounds()
	var k := minf((mr.size.x - 24.0) / maxf(bounds.size.x, 1.0), (mr.size.y - 24.0) / maxf(bounds.size.y, 1.0))
	var mc := mr.get_center()
	var wpos := (p - mc) / k + bounds.get_center()
	pan = -wpos * zoom
	graph_ctrl.queue_redraw()


func _world_bounds() -> Rect2:
	var b := Rect2(-610, -392, 1220, 784)
	for id in _pos:
		var p: Vector4 = _pos[id]
		b = b.expand(Vector2(p.x, p.y))
	return b.grow(36.0)


func _hit_node(sp: Vector2) -> String:
	var k := 1.0 if zoom <= 1.05 else minf(1.35, 0.85 + zoom * 0.25)
	var best := ""
	var best_d := 9999.0
	for id in _pos:
		var p: Vector4 = _pos[id]
		var sc := _to_screen(p.x, p.y)
		var base_r := 40.0 if id == "D00" else (16.0 * (1.18 if int(_nodes_by_id[id].cost) >= 2 else 1.0))
		var rad := base_r * k + 4.0
		var d := sp.distance_to(sc)
		if d <= rad and d < best_d:
			best_d = d
			best = id
	return best


static func _rect_hits(r: Rect2, list: Array) -> bool:
	for o in list:
		if r.intersects(o):
			return true
	return false


static func draw_grace_stone(ci: CanvasItem, c: Vector2, r: float, st: String, sigil: String, sel: bool, hov: bool) -> void:
	var s := 2.0 * r
	var box := Rect2(c - Vector2(r, r), Vector2(s, s))
	var ch := s * 0.28
	if st == "owned":
		RU.draw_soft_glow(ci, c, Vector2.ONE * (r * 2.15), Color("#F2C14E"), 0.34)
	elif st == "buyable":
		RU.draw_soft_glow(ci, c, Vector2.ONE * (r * 2.05), Color("#7FE3F0"), 0.30)
	# Outer chamfered stone socket collar (kit_v1.py:3857-3858)
	var collar_fill := Color("#C9C3D0") if st in ["owned", "buyable", "krp", "exp"] else (Color("#706C78") if st == "planned" else Color("#35394E"))
	var well_fill := Color("#232534") if st != "planned" else Color("#524E5B")
	RU.draw_oct_poly(ci, box.grow(1.6), ch + 1.0, Color("#141520"))
	RU.draw_oct_poly(ci, box, ch, collar_fill)
	var inner_r := maxf(2.0, r - maxf(3.0, r * 0.22))
	var inner_box := Rect2(c - Vector2(inner_r, inner_r), Vector2(inner_r * 2.0, inner_r * 2.0))
	RU.draw_oct_poly(ci, inner_box, inner_r * 0.52, well_fill, Color("#141520"), 1.2)
	var gsz := r * 1.12
	if st == "owned":
		RU.draw_sigil(ci, sigil, c - Vector2(gsz * 0.5, gsz * 0.52), gsz, RU.GOLD, RU.GROOVE, 3.0)
		RU.draw_oct_poly(ci, box.grow(-2.5), ch * 0.85, Color(0, 0, 0, 0), RU.GOLD, 1.6)
	elif st == "buyable":
		RU.draw_sigil(ci, sigil, c - Vector2(gsz * 0.5, gsz * 0.52), gsz, RU.INK, RU.GROOVE, 3.0)
		RU.draw_oct_poly(ci, box.grow(-2.5), ch * 0.85, Color(0, 0, 0, 0), RU.RUNE, 1.8)
	elif st in ["krp", "exp"]:
		RU.draw_sigil(ci, sigil, c - Vector2(gsz * 0.5, gsz * 0.52), gsz, RU.TEXT_DIM, RU.GROOVE, 2.8)
		# Round-8 waiting pip on lower-right rim (kit_v1.py:3866-3869)
		var q := maxf(9.0, r * 0.78)
		var pc := c + Vector2(r * 0.62, r * 0.62)
		var pr := Rect2(pc - Vector2(q * 0.5, q * 0.5), Vector2(q, q))
		RU.draw_oct_poly(ci, pr.grow(1.4), (q + 2.8) * 0.3, RU.GROOVE)
		RU.draw_oct_poly(ci, pr, q * 0.3, Color("#262838"))
		if st == "krp":
			ci.draw_texture_rect(UISkin.tex("rune/resource__icon__krp-24"), pr.grow(-0.6), false)
		else:
			RU.draw_sigil(ci, "hourglass", pr.position + Vector2(1.0, 1.0), q - 2.0, RU.INK, Color(0, 0, 0, 0), 2.4)
	elif st == "planned":
		RU.draw_sigil(ci, "lock", c - Vector2(r * 0.44, r * 0.48), r * 0.88, Color("#8A8592"), Color("#3A3642"), 2.4)
	else:
		RU.draw_sigil(ci, sigil, c - Vector2(gsz * 0.46, gsz * 0.48), gsz * 0.92, Color("#4E5369"), Color(0, 0, 0, 0), 2.5)
	if sel:
		RU.draw_oct_poly(ci, box.grow(3.0), ch + 1.5, Color(0, 0, 0, 0), Color.WHITE, 2.4)
	elif hov:
		RU.draw_oct_poly(ci, box.grow(2.5), ch + 1.2, Color(0, 0, 0, 0), Color("#7FE3F0", 0.9), 1.8)


func _draw_graph(ci: CanvasItem) -> void:
	var rect := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(rect, RU.WELL)
	var oc := _to_screen(0.0, 0.0)
	var detail := zoom > 1.25
	var k := 1.0 if zoom <= 1.05 else minf(1.35, 0.85 + zoom * 0.25)

	# Soft atmospheric center illumination (fades smoothly to zero alpha; nodes/links remain crisp)
	RU.draw_soft_glow(ci, oc, Vector2.ONE * (380.0 * zoom), Color("#F2C14E"), 0.075)
	RU.draw_soft_glow(ci, oc + Vector2(0.0, 20.0 * zoom), Vector2(640.0 * zoom, 460.0 * zoom), Color("#5670A8"), 0.055)

	# Keepout zones for HUD controls (legend/minimap bottom-left, zoom keys bottom-right, lintel top-center)
	var keepout: Array = [
		Rect2(rect.size.x - 84.0, rect.size.y - 208.0, 84.0, 208.0),
		Rect2(rect.size.x * 0.5 - 200.0, -4.0, 400.0, 32.0),
	]
	var hide_under: Array = []
	if detail:
		var mr := _minimap_rect().grow(6.0)
		keepout.append(mr)
		hide_under.append(mr)
	else:
		keepout.append(Rect2(6.0, rect.size.y - 68.0, 620.0, 68.0))

	# Concentric carved rings & sector spokes (kit_v1.py:4311-4323)
	for sk in _sectors:
		var span: Vector2 = _sectors[sk]
		var max_d := 0
		for id in _nodes_by_id:
			if id != "D00" and str(_nodes_by_id[id].section).substr(0, 3) == sk:
				max_d = maxi(max_d, int(_pos[id].w))
		for d in range(0, max_d + 1):
			var r := (92.0 + float(_sec_step[sk]) * float(d)) * zoom
			ci.draw_arc(oc, r, span.x, span.y, 24, Color("#1A1C2A"), 3.0, true)
			ci.draw_arc(oc, r, span.x, span.y, 24, Color("#2B2F46", 0.8), 1.1, true)
		var spoke_a := span.x - deg_to_rad(1.25)
		var r_end := (92.0 + float(_sec_step[sk]) * float(max_d) + 24.0) * zoom
		ci.draw_line(oc + Vector2.from_angle(spoke_a) * (64.0 * zoom), oc + Vector2.from_angle(spoke_a) * r_end, Color("#1A1C2A"), 3.0, true)

	# Curved links toward center + bond beads
	for id in _nodes_by_id:
		var n: Dictionary = _nodes_by_id[id]
		var p2_v: Vector4 = _pos[id]
		var p2 := _to_screen(p2_v.x, p2_v.y)
		var st_i: String = _status_map.get(id, "closed")
		for par in n.parents_all + n.parents_any:
			var pid := str(par)
			if not _pos.has(pid): continue
			var p1_v: Vector4 = _pos[pid]
			var p1 := _to_screen(p1_v.x, p1_v.y)
			var mid := (p1 + p2) * 0.5
			var ctrl := oc + (mid - oc) * 0.86
			var pts := PackedVector2Array()
			for s in 11:
				var t := float(s) / 10.0
				var omt := 1.0 - t
				pts.append(omt * omt * p1 + 2.0 * omt * t * ctrl + t * t * p2)
			var st_p: String = _status_map.get(pid, "closed")
			if st_p == "owned" and st_i == "owned":
				ci.draw_polyline(pts, Color("#F2C14E", 0.14), 8.0 * k, true)
				ci.draw_polyline(pts, RU.GROOVE, 5.5 * k, true)
				ci.draw_polyline(pts, RU.GOLD, 2.2 * k, true)
			elif st_p == "owned" and st_i in ["buyable", "krp", "exp"]:
				ci.draw_polyline(pts, RU.GROOVE, 4.6 * k, true)
				ci.draw_polyline(pts, Color("#7FE3F0", 0.85), 1.8 * k, true)
			else:
				ci.draw_polyline(pts, RU.GROOVE, 3.6 * k, true)
				ci.draw_polyline(pts, Color("#3A3F55" if st_i != "planned" else "#2E3142"), 1.4 * k, true)
		for vp in n.get("links_visual", []):
			var vpid := str(vp)
			if not _pos.has(vpid): continue
			var vp_v: Vector4 = _pos[vpid]
			var p1 := _to_screen(vp_v.x, vp_v.y)
			var dist := p1.distance_to(p2)
			var steps := int(dist / (12.0 * k))
			for s in range(1, steps):
				var bp := p1.lerp(p2, float(s) / float(steps))
				if rect.has_point(bp):
					RU.draw_oct_poly(ci, Rect2(bp - Vector2(2.5 * k, 2.5 * k), Vector2(5.0 * k, 5.0 * k)), 1.5, Color("#8C8792", 0.78))

	# Draw all visible outer nodes
	var vis: Array[String] = []
	var placed: Array = []
	var node_r: Dictionary = {}
	for id in _pos:
		if id == "D00":
			continue
		var pv: Vector4 = _pos[id]
		var sc := _to_screen(pv.x, pv.y)
		var r := 16.0 * (1.18 if int(_nodes_by_id[id].cost) >= 2 else 1.0) * k
		node_r[id] = r
		var nbox := Rect2(sc - Vector2(r + 4.0, r + 4.0), Vector2((r + 4.0) * 2.0, (r + 4.0) * 2.0))
		if not rect.intersects(nbox) or _rect_hits(nbox, hide_under):
			continue
		var st: String = _status_map.get(id, "closed")
		var sk := str(_nodes_by_id[id].section).substr(0, 3)
		draw_grace_stone(ci, sc, r, st, _sec_sigil.get(sk, "prism"), id == selected_id, id == hovered_id)
		vis.append(id)
		placed.append(nbox)

	# Central D00 Golden Hub
	var hr := 40.0 * k
	if rect.grow(hr + 10.0).has_point(oc):
		RU.draw_soft_glow(ci, oc, Vector2.ONE * (hr * 2.2), Color("#FFD86B"), 0.36)
		RuneIcon.draw_rarity_frame(ci, Rect2(oc - Vector2.ONE * hr, Vector2.ONE * (hr * 2.0)), "legendary")
		ci.draw_texture_rect(UISkin.tex("rune/resource__icon__krp-64"), Rect2(oc - Vector2.ONE * (hr * 0.68), Vector2.ONE * (hr * 1.36)), false)
		if selected_id == "D00":
			RU.draw_oct_poly(ci, Rect2(oc - Vector2(hr + 4.0, hr + 4.0), Vector2((hr + 4.0) * 2.0, (hr + 4.0) * 2.0)), (hr + 4.0) * 0.45, Color(0, 0, 0, 0), Color.WHITE, 2.4)
		placed.append(Rect2(oc - Vector2(hr + 4.0, hr + 4.0), Vector2((hr + 4.0) * 2.0, (hr + 4.0) * 2.0)))

	# Detail-zoom cost/exp badges & 2-line wrapped non-overlapping node nameplates (kit_v1.py:4370-4385)
	var f_cap := S.font("bold")
	if detail:
		var prio := {"owned": 1, "buyable": 1, "exp": 1, "krp": 1, "closed": 2, "planned": 3}
		vis.sort_custom(func(a, b):
			if a == selected_id: return true
			if b == selected_id: return false
			return int(prio.get(_status_map.get(a, "closed"), 3)) < int(prio.get(_status_map.get(b, "closed"), 3)))
		for id in vis:
			var st: String = _status_map.get(id, "closed")
			var pv: Vector4 = _pos[id]
			var sc := _to_screen(pv.x, pv.y)
			var r: float = node_r[id]
			var by := sc.y + r + 3.0
			if st == "exp":
				var reqs: Array = _nodes_by_id[id].get("requirements", [])
				if not reqs.is_empty():
					var q: Dictionary = reqs[0]
					var txt := "%d/%d" % [mini(account.stat(str(q.stat)), int(q.min)), int(q.min)]
					var bw := 24.0 + f_cap.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
					var br := Rect2(sc.x - bw * 0.5, by, bw, 18.0)
					if not _rect_hits(br, keepout):
						RU.draw_oct_poly(ci, br, 4.0, RU.GROOVE)
						RU.draw_oct_poly(ci, br.grow(-1.2), 3.0, RU.FIELD_LIT)
						RU.draw_sigil(ci, "hourglass", br.position + Vector2(3.0, 2.5), 13.0, RU.TEXT_DIM, RU.GROOVE, 2.2)
						ci.draw_string(f_cap, br.position + Vector2(18.0, 13.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, RU.INK)
						placed.append(br.grow(1.0))
						by += 20.0
			elif st in ["buyable", "krp"] and int(_nodes_by_id[id].cost) > 0:
				var cost_s := str(int(_nodes_by_id[id].cost))
				var bw := 28.0 + f_cap.get_string_size(cost_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				var br := Rect2(sc.x - bw * 0.5, by, bw, 18.0)
				if not _rect_hits(br, keepout):
					RU.draw_oct_poly(ci, br, 4.0, RU.GROOVE)
					RU.draw_oct_poly(ci, br.grow(-1.2), 3.0, RU.GOLD if st == "buyable" else RU.POOR_BG)
					ci.draw_texture_rect(UISkin.tex("rune/resource__icon__krp-24"), Rect2(br.position + Vector2(4.0, 2.0), Vector2(14.0, 14.0)), false)
					ci.draw_string(f_cap, br.position + Vector2(20.0, 13.0), cost_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#261B08") if st == "buyable" else Color("#FF9EA8"))
					placed.append(br.grow(1.0))
					by += 20.0
			_draw_wrapped_label(ci, f_cap, sc, r, by + 2.0, _node_display_name(id), RU.INK if st not in ["planned", "closed"] else RU.TEXT_MUTED, rect, keepout, placed)

	# Sector label plates with Round-8 bisector obstacle search (kit_v1.py:4388-4416)
	var f_head := S.font("head")
	var obst: Array = placed + keepout
	for s in SECTIONS:
		var sk: String = s[0]
		var span: Vector2 = _sectors[sk]
		var am := (span.x + span.y) * 0.5
		var r_out := 0.0
		for id in _nodes_by_id:
			if id != "D00" and str(_nodes_by_id[id].section).substr(0, 3) == sk:
				var sp := _to_screen(_pos[id].x, _pos[id].y)
				r_out = maxf(r_out, sp.distance_to(oc))
		var title := RU.upper_tr(T.t(_sec_title_key[sk]))
		var pw := f_head.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 36.0
		var spot := Vector2.ZERO
		var found := false
		var spot_r := Rect2()
		var dr_start := int(-60.0 * zoom)
		var dr := dr_start
		while dr <= 190 and not found:
			for da_deg in [0.0, 3.0, -3.0, 6.0, -6.0, 10.0, -10.0, 15.0, -15.0]:
				var a := am + deg_to_rad(da_deg)
				var lp := oc + Vector2.from_angle(a) * (r_out + 28.0 + float(dr))
				var pr := Rect2(lp - Vector2(pw * 0.5, 12.0), Vector2(pw, 24.0))
				if pr.position.x < 12.0 or pr.end.x > rect.size.x - 12.0 or pr.position.y < 12.0 or pr.end.y > rect.size.y - 12.0:
					continue
				if not _rect_hits(pr.grow(3.0), obst):
					spot = lp
					spot_r = pr
					found = true
					break
			dr += 8
		if not found:
			continue
		obst.append(spot_r.grow(3.0))
		RU.draw_oct_poly(ci, spot_r, 6.0, RU.GROOVE)
		RU.draw_oct_poly(ci, spot_r.grow(-1.5), 5.0, Color("#2B2E42"), Color("#4B516C", 0.7), 1.0)
		RU.draw_sigil(ci, _sec_sigil[sk], spot_r.position + Vector2(6.0, 4.5), 15.0, RU.RUNE, RU.GROOVE, 2.8)
		ci.draw_string(f_head, spot_r.position + Vector2(26.0, 16.5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RU.INK)

	# Minimap when zoomed in (summary_r8_11_lutuf_yakin.png)
	if detail:
		_draw_minimap(ci)

	# Transient progression unlock ring pulses (zero idle cost when empty)
	for p in _unlock_pulses:
		var pid := str(p.id)
		if not _pos.has(pid):
			continue
		var pv: Vector4 = _pos[pid]
		var sc := _to_screen(pv.x, pv.y)
		var t: float = clampf(float(p.t), 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var rad := (22.0 + 38.0 * ease_t) * k
		var a := (1.0 - t) * 0.80
		var col: Color = p.col
		RU.draw_soft_glow(ci, sc, Vector2.ONE * (rad * 1.45), col, a * 0.42)
		var pbox := Rect2(sc - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
		RU.draw_oct_poly(ci, pbox, rad * 0.55, Color(0, 0, 0, 0), Color(col.r, col.g, col.b, a), maxf(1.2, (3.0 - 1.6 * t) * k))


func _draw_wrapped_label(ci: CanvasItem, font: Font, nc: Vector2, nr: float, y_below: float, label_txt: String, col: Color, bounds: Rect2, keepout: Array, placed: Array) -> void:
	var lines: Array[String] = RU.wrap_lines(label_txt, font, 12, 118.0, 2)
	if lines.is_empty():
		return
	var max_w := 0.0
	for ln in lines:
		max_w = maxf(max_w, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
	var w := max_w + 14.0
	var h := float(lines.size()) * 16.0 + 4.0
	var cands := [
		Vector2(nc.x - w * 0.5, y_below),
		Vector2(nc.x - w * 0.5, nc.y - nr - 6.0 - h),
		Vector2(nc.x + nr + 6.0, nc.y - h * 0.5),
		Vector2(nc.x - nr - 6.0 - w, nc.y - h * 0.5),
	]
	for p in cands:
		var r := Rect2(p, Vector2(w, h))
		if r.position.x < 8.0 or r.end.x > bounds.size.x - 8.0 or r.position.y < 8.0 or r.end.y > bounds.size.y - 8.0:
			continue
		if _rect_hits(r, keepout) or _rect_hits(r, placed):
			continue
		placed.append(r.grow(2.0))
		RU.draw_oct_poly(ci, r, 5.0, Color("#12141F", 0.86))
		for j in lines.size():
			var tw := font.get_string_size(lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			ci.draw_string(font, Vector2(r.position.x + (w - tw) * 0.5, r.position.y + 13.5 + float(j) * 16.0), lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
		return


func _draw_minimap(ci: CanvasItem) -> void:
	var mr := _minimap_rect()
	# Light-stone chamfered minimap frame (kit_v1.py:4283, summary_r8_11_lutuf_yakin.png)
	RU.draw_oct_poly(ci, mr.grow(2.0), 13.0, RU.GROOVE)
	RU.draw_oct_poly(ci, mr, 12.0, Color("#B4AFBF"), Color("#6C6776"), 1.5)
	RU.draw_oct_poly(ci, mr.grow(-6.0), 8.0, RU.WELL, RU.GROOVE, 1.5)
	var bounds := _world_bounds()
	var k := minf((mr.size.x - 24.0) / maxf(bounds.size.x, 1.0), (mr.size.y - 24.0) / maxf(bounds.size.y, 1.0))
	var mc := mr.get_center()
	var bc := bounds.get_center()
	for id in _pos:
		var p: Vector4 = _pos[id]
		var mp: Vector2 = mc + (Vector2(p.x, p.y) - bc) * k
		var st: String = _status_map.get(id, "closed")
		var col := RU.GOLD if st == "owned" else (RU.RUNE if st == "buyable" else (RU.BAD if st == "krp" else Color("#4E5368")))
		ci.draw_rect(Rect2(mp - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), col)
	var v0 := _to_world(Vector2.ZERO)
	var v1 := _to_world(graph_ctrl.size)
	var vr := Rect2(mc + (v0 - bc) * k, (v1 - v0) * k).intersection(mr.grow(-7.0))
	ci.draw_rect(vr, Color("#F2C14E", 0.1))
	ci.draw_rect(vr, RU.GOLD, false, 2.0)


func _node_display_name(id: String) -> String:
	var n: Dictionary = _nodes_by_id.get(id, {})
	return T.meta_name("grace", id, str(n.get("name_tr", id)))


func _rebuild_detail() -> void:
	for c in detail_body.get_children():
		c.queue_free()
	if not _nodes_by_id.has(selected_id):
		return
	var n: Dictionary = _nodes_by_id[selected_id]
	var st: String = _status_map.get(selected_id, "closed")
	var sk := str(n.section).substr(0, 3)
	var sec_name := T.t(_sec_title_key.get(sk, "grace_sec_3_1"))

	# Top hero header: 96px node socket + title + branch + status chip with crisp vector glyph (kit_v1.py:4426-4435)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(96, 96)
	if selected_id != "D00":
		var sbg := RaritySlot.new()
		sbg.setup("legendary" if st == "owned" else ("rare" if st == "buyable" else "common"))
		sbg.size = Vector2(96, 96)
		sbg.position = Vector2.ZERO
		icon_box.add_child(sbg)
	var root_selected := selected_id == "D00"
	var gnode_ic := GraceMiniNodeIcon.new(st, _sec_sigil.get(sk, "prism"), 96.0 if root_selected else 72.0, root_selected)
	gnode_ic.position = Vector2.ZERO if root_selected else Vector2(12, 12)
	icon_box.add_child(gnode_ic)
	head.add_child(icon_box)

	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 4)
	var title_l := S.label(RU.upper_tr(_node_display_name(selected_id)), 20, RU.INK, "head")
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(title_l)
	tv.add_child(S.label(sec_name, 14, RU.TEXT_DIM, "medium"))
	var chip_spec: Array = {
		"owned": ["check", RU.GOLD],
		"buyable": ["plus", RU.RUNE],
		"krp": ["lock", RU.BAD],
		"exp": ["hourglass", RU.INK],
		"planned": ["lock", RU.TEXT_MUTED],
		"closed": ["lock", RU.TEXT_MUTED],
	}.get(st, ["lock", RU.TEXT_MUTED])
	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#141520"), 6, Vector4(8, 3, 10, 3), 1))
	var ch_h := HBoxContainer.new()
	ch_h.add_theme_constant_override("separation", 6)
	ch_h.add_child(RU.sigil_icon(str(chip_spec[0]), 15.0, chip_spec[1], RU.GROOVE, 2.5))
	ch_h.add_child(S.label(RU.upper_tr(T.t("grace_state_" + st)), 11, RU.INK, "head"))
	chip.add_child(ch_h)
	tv.add_child(chip)
	head.add_child(tv)
	detail_body.add_child(head)

	# AÇAR
	detail_body.add_child(RU.section_head(T.t("grace_unlocks_sec"), "", "prism", 15))
	var desc_text: String = T.meta_text("grace", selected_id, str(n.get("text_tr", "")))
	var v11_idx: int = desc_text.find("**v1.1:**")
	if v11_idx >= 0:
		desc_text = desc_text.left(v11_idx).strip_edges()
	var desc_l := S.label(desc_text, 15, RU.INK, "medium")
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_body.add_child(desc_l)

	# BEDEL
	detail_body.add_child(RU.section_head(T.t("grace_cost_sec"), "", "sentinel", 15))
	var cost_row := HBoxContainer.new()
	cost_row.add_theme_constant_override("separation", 10)
	cost_row.add_child(RU.tex_rect("rune/resource__icon__krp-24", Vector2(36, 36)))
	cost_row.add_child(S.label(str(int(n.cost)), 28, RU.INK, "bold"))
	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_row.add_child(csp)
	var bal_l := S.label("%s %d" % [T.t("acc_balance"), account.balance()], 15, RU.TEXT_DIM, "medium")
	bal_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cost_row.add_child(bal_l)
	detail_body.add_child(cost_row)

	# ÖNKOŞULLAR
	var pars: Array = n.parents_all + n.parents_any
	if not pars.is_empty():
		detail_body.add_child(RU.section_head(T.t("grace_prereq_sec"), "", "marker", 15))
		for i in pars.size():
			detail_body.add_child(_node_jump_row(str(pars[i]), i))

	# DENEYİM ŞARTI
	var reqs: Array = n.get("requirements", [])
	if not reqs.is_empty():
		detail_body.add_child(RU.section_head(T.t("grace_exp_sec"), "", "current", 15))
		for q in reqs:
			var stat_id := str(q.stat)
			var need := int(q.min)
			var have: int = account.stat(stat_id)
			var ok := have >= need
			var rv := VBoxContainer.new()
			rv.add_theme_constant_override("separation", 4)
			rv.add_child(S.label(T.t("stat_" + stat_id), 15, RU.INK, "medium"))
			var bh := HBoxContainer.new()
			bh.add_theme_constant_override("separation", 8)
			var bar := RU.segmented_bar(float(have) / float(maxi(1, need)), RU.GOOD if ok else RU.GOLD, mini(need, 10), Vector2(180, 16))
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bh.add_child(bar)
			bh.add_child(S.label("%d / %d" % [mini(have, need), need], 15, RU.GOOD if ok else RU.INK, "bold"))
			bh.add_child(RU.sigil_icon("check" if ok else "hourglass", 18.0, RU.GOOD if ok else RU.TEXT_DIM, RU.GROOVE, 2.6))
			rv.add_child(bh)
			detail_body.add_child(rv)

	# SONRA AÇILIR
	var kids: Array = _children.get(selected_id, []).slice(0, 3)
	if not kids.is_empty():
		detail_body.add_child(RU.section_head(T.t("grace_next_sec"), "", "hunter", 15))
		for i in kids.size():
			detail_body.add_child(_node_jump_row(str(kids[i]), i))

	# Bottom Unlock CTA
	var can_buy := st == "buyable"
	RU.update_cost_button(_unlock_btn, T.t("grace_unlock_btn"), str(int(n.cost)), int(n.cost) > 0, not can_buy)


func _node_jump_row(nid: String, idx: int) -> Control:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 40)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := RU.FIELD_LIT if idx % 2 == 0 else RU.FIELD_ALT
	btn.add_theme_stylebox_override("normal", RU.flat_box(bg, Color(0, 0, 0, 0), 5, Vector4(8, 4, 8, 4), 0))
	btn.add_theme_stylebox_override("hover", RU.flat_box(bg.lightened(0.1), RU.RUNE, 5, Vector4(8, 4, 8, 4), 1))
	btn.add_theme_stylebox_override("pressed", RU.flat_box(bg, RU.GOLD, 5, Vector4(8, 4, 8, 4), 1))
	btn.pressed.connect(func(): select_node(nid, true))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8; h.offset_right = -10
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(h)
	var st: String = _status_map.get(nid, "closed")
	var sk := str(_nodes_by_id[nid].section).substr(0, 3)
	h.add_child(GraceMiniNodeIcon.new(st, _sec_sigil.get(sk, "prism"), 28.0, nid == "D00"))
	var nl := S.label(_node_display_name(nid), 15, RU.INK, "medium")
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nl.clip_text = true
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(nl)
	var ok := st == "owned"
	h.add_child(RU.sigil_icon("check" if ok else "lock", 18.0, RU.GOOD if ok else RU.TEXT_MUTED, RU.GROOVE, 2.6))
	return btn
