extends Control
## Full 202-node interactive Specialization Web (Uzmanlık Ağı)
## Exact Round-8 layout, constellation stones, and HUD matching kit_v1.py:4552-5065
## (summary_r8_9_uzmanlik_agi.png & summary_r8_10_uzmanlik_yakin.png):
## - Authoritative node positions & bridge-ring routes from data/meta/specialization_layout_v1.json
##   rendered with widescreen X_STRETCH=1.45 so all 202 nodes + 10 sector plates sit cleanly inside the 1872×972 frame.
## - Crisp vector rune staves & UI glyphs everywhere (ZERO black-background vfx__glyph PNGs, ZERO emoji!).
## - Round-8 notched keystone outer rings, 22.5°-rotated oath gate octagons, white 4-wedge search reticles,
##   dimmed glyph + corner lock pip for planned, cyan + bridge diamonds, crimson split-diamond excl_mark.
## - 2-line wrapped zoomed node labels with 2D collision avoidance + smart obstacle-avoiding tooltip placement.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const HW := preload("res://ui/hud_widgets.gd")
const T := preload("res://ui/i18n.gd")
const Account := preload("res://scripts/meta/account.gd")
const SpecWeb := preload("res://scripts/meta/spec_web.gd")
const Grace := preload("res://scripts/meta/grace_tree.gd")

const LAYOUT_PATH := "res://data/meta/specialization_layout_v2.json"
const X_STRETCH := 1.45

const SECTOR_META := {
	"4.2": ["spec_sec_4_2", "hunter", Color("#FF9A3C")],
	"4.3": ["spec_sec_4_3", "piercer", Color("#A6E2F7")],
	"4.4": ["spec_sec_4_4", "ricochet", Color("#B79BFF")],
	"4.5": ["spec_sec_4_5", "current", Color("#5AA8F0")],
	"4.6": ["spec_sec_4_6", "trapper", Color("#A6E35C")],
	"4.7": ["spec_sec_4_7", "prism", Color("#D6FFF4")],
	"4.8": ["spec_sec_4_8", "sentinel", Color("#C9B796")],
	"4.9": ["spec_sec_4_9", "harvest", Color("#F7C452")],
	"4.10": ["spec_sec_4_10", "marker", Color("#6FF0D0")],
	"4.11": ["spec_sec_4_11", "bell", Color("#F2C14E")],
	"4.12": ["spec_legend_bridge", "resonance", Color("#7FE3F0")],
	"4.1": ["grace_sec_3_1", "resonance", Color("#ECE6D6")],
	# tree v2 branches (23 Kas, docs/design/skill_tree_v2.md)
	"B1": ["spec_sec_b1", "marker", Color("#F2C14E")],
	"B2": ["spec_sec_b2", "harvest", Color("#F7C452")],
	"B3": ["spec_sec_b3", "bell", Color("#6FF0D0")],
	"B4": ["spec_sec_b4", "prism", Color("#A6E2F7")],
}

signal back_requested
signal changed

var account
var _layout_data: Dictionary = {}
var _nodes: Dictionary = {}        # id -> node dict
var _pos: Dictionary = {}          # id -> Vector2 (raw JSON coordinates)
var _routes: Dictionary = {}       # "A|B" -> "ring"
var _bridge_r := 1468.5
var _world_bounds := Rect2(-2200, -1600, 4400, 3200)
var _grace_names: Dictionary = {}

# Live profile state
var _state: Dictionary = {}        # id -> alloc | avail | planned_route | far | planned | gate
var _search_hits: Dictionary = {}  # id -> true
var _hovered_id := ""
var _selected_id := ""
var _renaming := false

# Camera
var zoom := 0.27
var pan := Vector2.ZERO
var _dragging := false
var _drag_moved := false
var _drag_start := Vector2.ZERO
var _pan_start := Vector2.ZERO
var _minimap_drag := false

# UI controls
var _top_bar: HBoxContainer
var _tabs_box: HBoxContainer
var _rename_edit: LineEdit
var _pts_label: Label
var _pts_pips: Control
var frame_panel: Panel
var web_canvas: Control
var _oath_opt: OptionButton
var _search_edit: LineEdit
var _hits_pill: PanelContainer
var _hits_lbl: Label
var _reset_btn: Button
var _repair_btn: Button
var _invest_btn: Button
var _zoom_lbl: Label
var _legend_ctrl: Control
var _tooltip_card: PanelContainer
var _tooltip_body: VBoxContainer
var _last_tip_rect := Rect2()
var _unlock_pulses: Array = []     # [{id: String, t: float, col: Color}]


class WebCanvas extends Control:
	var owner_view

	func _init(v) -> void:
		owner_view = v
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		owner_view._draw_web(self)

	func _gui_input(ev: InputEvent) -> void:
		owner_view._on_canvas_input(ev)


class PointsPips extends Control:
	var used := 0
	var cap := 1
	var max_cap := 48

	func _init() -> void:
		custom_minimum_size = Vector2(204, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in max_cap:
			var r := i / 24
			var c := i % 24
			var col := RU.GOLD if i < used else (Color("#4A5068") if i < cap else Color("#1E2030"))
			draw_rect(Rect2(float(c) * 8.4, 2.0 + float(r) * 11.0, 6.4, 8.0), col)


class WebTooltipIcon extends Control:
	var kind := "notable"
	var st := "far"
	var sigil := "prism"
	var is_hub := false

	func _init(kd := "notable", state := "far", sg := "prism", hub := false) -> void:
		kind = kd
		st = state
		sigil = sg
		is_hub = hub
		custom_minimum_size = Vector2(56, 56)
		size = Vector2(56, 56)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var cls := preload("res://ui/spec_web_view.gd")
		var c := size * 0.5
		var kd := "notable" if kind == "road" else kind
		var r := 22.0 if is_hub else (20.0 if kd in ["keystone", "origin"] else 16.0)
		cls.draw_constellation_stone(self, "U00" if is_hub else "", c, r, kd, st, sigil, 0.9, false, false, false)


class SpecLegendControl extends Control:
	var entries: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func rebuild() -> void:
		entries = [
			["node", "road", "alloc", T.t("spec_legend_road")],
			["node", "notable", "avail", T.t("spec_legend_notable")],
			["node", "keystone", "far", T.t("spec_legend_keystone")],
			["node", "notable", "planned", T.t("spec_legend_planned")],
		]
		if not SpecWeb.data().exclusive_groups.is_empty():      # tree v2 has no exclusive groups / bridges
			entries.append(["excl", "", "", T.t("spec_legend_excl")])
			entries.append(["bridge", "road", "far", T.t("spec_legend_bridge")])
		var f := S.font("bold")
		var w := 20.0
		for e in entries:
			var lw := f.get_string_size(str(e[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			w += (52.0 if str(e[0]) == "excl" else (30.0 if str(e[0]) == "bridge" else 38.0)) + lw + 18.0
		custom_minimum_size = Vector2(w, 50.0)
		size = custom_minimum_size
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		RU.draw_oct_poly(self, r, 10.0, RU.GROOVE)
		RU.draw_oct_poly(self, r.grow(-2.0), 8.5, Color("#242636", 0.94), Color("#464B64", 0.7), 1.0)
		var f := S.font("bold")
		var cls := preload("res://ui/spec_web_view.gd")
		var xx := 16.0
		var cy := size.y * 0.5
		for e in entries:
			var mode: String = e[0]
			var lab: String = e[3]
			var lw := f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			if mode == "node":
				var kd: String = e[1]
				var st: String = e[2]
				var rr: float = float({"road": 6.5, "notable": 10.5, "keystone": 12.5}.get(kd, 10.0))
				cls.draw_constellation_stone(self, "", Vector2(xx + 14.0, cy), rr, kd, st, "hunter", 0.62, false, false, false)
				draw_string(f, Vector2(xx + 34.0, cy + 4.5), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RU.INK)
				xx += 38.0 + lw + 18.0
			elif mode == "excl":
				cls.draw_excl_mark(self, Vector2(xx + 2.0, cy), Vector2(xx + 38.0, cy), 0.72)
				draw_string(f, Vector2(xx + 46.0, cy + 4.5), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RU.INK)
				xx += 52.0 + lw + 18.0
			else:
				cls.draw_constellation_stone(self, "", Vector2(xx + 10.0, cy + 1.0), 6.5, "road", "far", "hunter", 0.65, false, true, false)
				draw_string(f, Vector2(xx + 26.0, cy + 4.5), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RU.INK)
				xx += 30.0 + lw + 18.0


func setup(acc) -> void:
	account = acc
	name = "SpecWebView"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load_data()
	_build_ui()
	set_process(false)
	refresh()
	fit_view.call_deferred()


func _disp(p: Vector2) -> Vector2:
	return Vector2(p.x * X_STRETCH, p.y)


func _load_data() -> void:
	var d: Dictionary = SpecWeb.data()
	_nodes.clear()
	for n in d.nodes:
		_nodes[str(n.id)] = n
	_layout_data = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	_bridge_r = float(_layout_data.get("bridge_ring_r", 1468.5))
	_routes = _layout_data.get("routes", {})
	_pos.clear()
	var first := true
	for id in _layout_data.get("nodes", {}):
		var arr: Array = _layout_data.nodes[id]
		var p := Vector2(float(arr[0]), float(arr[1]))
		_pos[str(id)] = p
		var dp := _disp(p)
		if first:
			_world_bounds = Rect2(dp, Vector2.ONE)
			first = false
		else:
			_world_bounds = _world_bounds.expand(dp)
	_world_bounds = _world_bounds.grow_individual(180.0, 140.0, 180.0, 140.0)
	var gt: Dictionary = Grace.tree()
	for gn in gt.nodes:
		var gid := str(gn.id)
		_grace_names[gid] = T.meta_name("grace", gid, str(gn.get("name_tr", gid)))


func _sec_key(n: Dictionary) -> String:
	return str(n.get("section", "4.1")).get_slice(" ", 0).trim_suffix(".")


func _build_ui() -> void:
	# Top bar: Back · Profile Tabs · + · Pen · [spacer] · UZMANLIK AĞI | used/cap | 48 pips
	_top_bar = HBoxContainer.new()
	_top_bar.name = "SpecTopBar"
	_top_bar.anchor_left = 0.0; _top_bar.anchor_right = 1.0
	_top_bar.offset_left = RU.EDGE; _top_bar.offset_right = -RU.EDGE
	_top_bar.offset_top = RU.TOP; _top_bar.offset_bottom = RU.TOP + RU.BAR_H
	_top_bar.add_theme_constant_override("separation", 8)
	add_child(_top_bar)

	var back := RU.icon_button("icon-prev", Vector2(44, 44), func(): back_requested.emit(), T.t("back"))
	_top_bar.add_child(back)

	_tabs_box = HBoxContainer.new()
	_tabs_box.add_theme_constant_override("separation", 8)
	_top_bar.add_child(_tabs_box)

	_rename_edit = LineEdit.new()
	_rename_edit.visible = false
	_rename_edit.max_length = 24
	_rename_edit.custom_minimum_size = Vector2(180, 40)
	_rename_edit.add_theme_font_override("font", S.font("bold"))
	_rename_edit.text_submitted.connect(func(txt): _commit_rename(txt))
	_rename_edit.focus_exited.connect(func(): _commit_rename(_rename_edit.text))
	_top_bar.add_child(_rename_edit)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(sp)

	# Right plaque: tree sigil + UZMANLIK AĞI | used / cap | 48 pips (kit_v1.py:4948-4957)
	var pts_plaque := PanelContainer.new()
	pts_plaque.custom_minimum_size = Vector2(0, 44)
	pts_plaque.add_theme_stylebox_override("panel", UISkin.box("hud8_resources", Vector4(18, 16, 18, 26), Vector4(16, 8, 16, 8)))
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	pts_plaque.add_child(ph)
	ph.add_child(RU.sigil_icon("tree", 22.0, RU.GOLD, RU.GROOVE, 2.6))
	var tl := S.label(RU.upper_tr(T.t("mm_spec")), 16, RU.INK, "head")
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(tl)
	var sep := ColorRect.new()
	sep.color = Color("#4A4655", 0.75)
	sep.custom_minimum_size = Vector2(2, 24)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(sep)
	_pts_label = S.label("0 / 1", 16, RU.INK, "bold")
	_pts_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pts_label.custom_minimum_size.x = 58
	ph.add_child(_pts_label)
	_pts_pips = PointsPips.new()
	_pts_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(_pts_pips)
	_top_bar.add_child(pts_plaque)

	# Full-screen framed canvas (exact kit_v1.py:4980 rect x=24..1896, y=76..1048)
	frame_panel = Panel.new()
	frame_panel.name = "SpecCanvasFrame"
	frame_panel.anchor_left = 0.0; frame_panel.anchor_right = 1.0; frame_panel.anchor_top = 0.0; frame_panel.anchor_bottom = 1.0
	frame_panel.offset_left = RU.EDGE; frame_panel.offset_right = -RU.EDGE
	frame_panel.offset_top = RU.PANEL_TOP; frame_panel.offset_bottom = -RU.EDGE - 8.0
	frame_panel.add_theme_stylebox_override("panel", UISkin.box("hud8_meta_panel"))
	frame_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(frame_panel)

	web_canvas = WebCanvas.new(self)
	web_canvas.set_meta("audit_allow_clip", true)
	web_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	web_canvas.offset_left = 14; web_canvas.offset_top = 14
	web_canvas.offset_right = -14; web_canvas.offset_bottom = -26
	frame_panel.add_child(web_canvas)

	# Top-left overlay inside frame: Oath selector (with gate glyph well) + Search + Reset (with reset glyph)
	var controls_bar := HBoxContainer.new()
	controls_bar.anchor_left = 0.0; controls_bar.anchor_right = 1.0
	controls_bar.offset_left = 24; controls_bar.offset_right = -24
	controls_bar.offset_top = 22; controls_bar.offset_bottom = 62
	controls_bar.add_theme_constant_override("separation", 14)
	controls_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_panel.add_child(controls_bar)

	var oath_wrap := PanelContainer.new()
	oath_wrap.custom_minimum_size = Vector2(300, 40)
	oath_wrap.add_theme_stylebox_override("panel", RU.flat_box(Color("#25283B"), Color("#484E6A"), 8, Vector4(5, 4, 6, 4), 1))
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 8)
	oath_wrap.add_child(oh)
	var gate_well := PanelContainer.new()
	gate_well.custom_minimum_size = Vector2(30, 30)
	gate_well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gate_well.add_theme_stylebox_override("panel", RU.flat_box(RU.WELL, Color("#141520"), 6, Vector4(4, 4, 4, 4), 1))
	gate_well.add_child(RU.sigil_icon("gate", 20.0, RU.GOLD, RU.GROOVE, 2.5))
	oh.add_child(gate_well)
	_oath_opt = OptionButton.new()
	_oath_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_oath_opt.flat = true
	_oath_opt.focus_mode = Control.FOCUS_NONE
	_oath_opt.add_theme_font_override("font", S.font("head"))
	_oath_opt.add_theme_font_size_override("font_size", 14)
	_oath_opt.add_theme_color_override("font_color", RU.INK)
	_oath_opt.add_theme_color_override("font_hover_color", RU.GOLD_HI)
	_oath_opt.item_selected.connect(_on_oath_selected)
	oh.add_child(_oath_opt)
	controls_bar.add_child(oath_wrap)

	var search_wrap := PanelContainer.new()
	search_wrap.custom_minimum_size = Vector2(320, 40)
	search_wrap.add_theme_stylebox_override("panel", RU.flat_box(Color("#191C2A", 0.96), Color("#3A3F56"), 8, Vector4(10, 4, 8, 4), 1))
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	search_wrap.add_child(sh)
	sh.add_child(RU.sigil_icon("search", 20.0, RU.TEXT_DIM, RU.GROOVE, 2.4))
	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = T.t("spec_search_placeholder")
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.flat = true
	_search_edit.add_theme_font_override("font", S.font("medium"))
	_search_edit.add_theme_font_size_override("font_size", 15)
	_search_edit.add_theme_color_override("font_color", RU.INK)
	_search_edit.text_changed.connect(_on_search_changed)
	sh.add_child(_search_edit)
	_hits_pill = PanelContainer.new()
	_hits_pill.visible = false
	_hits_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hits_pill.add_theme_stylebox_override("panel", RU.flat_box(Color("#D6DCE8"), Color("#141520"), 6, Vector4(8, 2, 8, 2), 1))
	_hits_lbl = S.label("0", 12, RU.CARVED, "bold")
	_hits_pill.add_child(_hits_lbl)
	sh.add_child(_hits_pill)
	controls_bar.add_child(search_wrap)

	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	csp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_bar.add_child(csp)

	_repair_btn = HW.btn(RU.upper_tr(T.t("spec_repair")), "btn_gold", Vector2(124, 40), "", func():
		SpecWeb.repair(account, str(account.selected_profile().id))
		refresh()
		changed.emit())
	_repair_btn.visible = false
	controls_bar.add_child(_repair_btn)

	_invest_btn = HW.btn("", "btn", Vector2(168, 40), "", func():
		SpecWeb.invest_plan(account, str(account.selected_profile().id))
		refresh()
		changed.emit())
	_invest_btn.visible = false
	controls_bar.add_child(_invest_btn)

	_reset_btn = HW.btn("", "btn", Vector2(232, 40), "", func():
		SpecWeb.reset(account, str(account.selected_profile().id))
		refresh()
		changed.emit())
	var rh := HBoxContainer.new()
	rh.set_anchors_preset(Control.PRESET_FULL_RECT)
	rh.offset_left = 12; rh.offset_right = -12; rh.offset_top = 2; rh.offset_bottom = -4
	rh.alignment = BoxContainer.ALIGNMENT_CENTER
	rh.add_theme_constant_override("separation", 8)
	rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rh.add_child(RU.sigil_icon("reset", 19.0, RU.CARVED, Color(1, 1, 1, 0.45), 2.8))
	var rlbl := S.label(RU.upper_tr(T.t("spec_reset_free")), 14, RU.CARVED, "head")
	rlbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
	rh.add_child(rlbl)
	_reset_btn.add_child(rh)
	controls_bar.add_child(_reset_btn)

	# Bottom-right zoom controls (+ / − / fit vector buttons + % plate, kit_v1.py:4273)
	var zoom_box := VBoxContainer.new()
	zoom_box.name = "ZoomControls"
	zoom_box.anchor_left = 1.0; zoom_box.anchor_right = 1.0; zoom_box.anchor_top = 1.0; zoom_box.anchor_bottom = 1.0
	zoom_box.offset_left = -74; zoom_box.offset_right = -22
	zoom_box.offset_top = -204; zoom_box.offset_bottom = -34
	zoom_box.add_theme_constant_override("separation", 8)
	frame_panel.add_child(zoom_box)
	for spec in [["plus", 1.25], ["minus", 0.8], ["fit", 0.0]]:
		var b := RU.glyph_button(str(spec[0]), "stone", Vector2(44, 40), func():
			if float(spec[1]) == 0.0:
				toggle_fit_view()
			else:
				set_zoom(zoom * float(spec[1]), web_canvas.size * 0.5))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		zoom_box.add_child(b)
	var pct_panel := PanelContainer.new()
	pct_panel.custom_minimum_size = Vector2(56, 26)
	pct_panel.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_LIT, Color("#141520"), 6, Vector4(4, 2, 4, 2), 1))
	_zoom_lbl = S.label("%28", 12, RU.INK, "bold")
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pct_panel.add_child(_zoom_lbl)
	zoom_box.add_child(pct_panel)

	# Bottom-left legend (visible in BOTH overview AND zoomed views — shifts right of minimap when zoomed! kit_v1.py:5050)
	_legend_ctrl = SpecLegendControl.new()
	_legend_ctrl.name = "SpecLegend"
	_legend_ctrl.anchor_top = 1.0; _legend_ctrl.anchor_bottom = 1.0
	_legend_ctrl.offset_left = 24; _legend_ctrl.offset_top = -82; _legend_ctrl.offset_bottom = -32
	_legend_ctrl.rebuild()
	frame_panel.add_child(_legend_ctrl)

	# Floating node tooltip card (360 wide, kit_v1.py:4768-4804)
	_tooltip_card = PanelContainer.new()
	_tooltip_card.visible = false
	_tooltip_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_card.custom_minimum_size = Vector2(360, 0)
	_tooltip_card.add_theme_stylebox_override("panel", RU.flat_box(Color("#242636", 0.96), Color("#B8B2C2"), 10, Vector4(16, 14, 16, 14), 2))
	_tooltip_body = VBoxContainer.new()
	_tooltip_body.add_theme_constant_override("separation", 6)
	_tooltip_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_card.add_child(_tooltip_body)
	frame_panel.add_child(_tooltip_card)


func fit_view() -> void:
	if web_canvas == null or web_canvas.size.x < 100.0:
		return
	# Fit ALL 202 nodes + all 10 sector plates strictly inside the visible frame between top controls (y=68) & legend (y=-76)
	var avail_w := maxf(200.0, web_canvas.size.x - 84.0)
	var avail_h := maxf(200.0, web_canvas.size.y - 168.0)
	zoom = clampf(minf(avail_w / maxf(_world_bounds.size.x, 1.0), avail_h / maxf(_world_bounds.size.y, 1.0)), 0.22, 0.65)
	pan = -_world_bounds.get_center() * zoom + Vector2(0.0, 6.0)
	_sync_zoom_ui()
	_position_tooltip.call_deferred()
	web_canvas.queue_redraw()


func toggle_fit_view() -> void:
	if web_canvas == null or web_canvas.size.x < 100.0:
		return
	var avail_w := maxf(200.0, web_canvas.size.x - 84.0)
	var avail_h := maxf(200.0, web_canvas.size.y - 168.0)
	var full_z := clampf(minf(avail_w / maxf(_world_bounds.size.x, 1.0), avail_h / maxf(_world_bounds.size.y, 1.0)), 0.22, 0.65)
	if absf(zoom - full_z) < 0.04:
		zoom = 0.88
		pan = Vector2.ZERO
	else:
		zoom = full_z
		pan = -_world_bounds.get_center() * zoom + Vector2(0.0, 6.0)
	_sync_zoom_ui()
	_position_tooltip.call_deferred()
	web_canvas.queue_redraw()


func set_zoom(target_z: float, pivot_local: Vector2) -> void:
	var old_z := zoom
	var new_z := clampf(target_z, 0.20, 2.0)
	if is_equal_approx(old_z, new_z):
		return
	var center := web_canvas.size * 0.5
	var world_under := (pivot_local - center - pan) / old_z
	zoom = new_z
	pan = pivot_local - center - world_under * new_z
	_sync_zoom_ui()
	_position_tooltip.call_deferred()
	web_canvas.queue_redraw()


func _sync_zoom_ui() -> void:
	if _zoom_lbl != null:
		_zoom_lbl.text = "%%%d" % roundi(zoom * 100.0)
	if _legend_ctrl != null:
		var detail := zoom >= 0.65 or _nodes.size() <= 40      # tree v2: labels at the fitted view
		_legend_ctrl.visible = true
		_legend_ctrl.offset_left = 342.0 if detail else 24.0


func refresh() -> void:
	if account == null:
		return
	var p: Dictionary = account.selected_profile()
	var v := SpecWeb.refresh(account, p)

	# Rebuild profile tabs (kit_v1.py:4942-4947: profile glyph + name + hotkey badge, plus vector + & pen keys)
	for c in _tabs_box.get_children():
		c.queue_free()
	var profiles: Array = account.profiles()
	for i in profiles.size():
		var prof: Dictionary = profiles[i]
		var pid := str(prof.id)
		var active: bool = pid == str(p.id)
		var vp_w := maxf(size.x, get_viewport().get_visible_rect().size.x if get_viewport() != null else 1920.0)
		var tab_w := 182.0 if vp_w >= 1520.0 else clampf((vp_w - 640.0) / float(maxi(1, profiles.size())), 112.0, 160.0)
		var tab := Button.new()
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(tab_w, 44)
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if active:
			var sb = UISkin.box("rune/button__secondary__normal", Vector4(26, 18, 26, 22), Vector4(10, 4, 10, 4))
			sb.expand = Vector4(8, 8, 8, 13)
			sb.tile_center_x = true
			for st in ["normal", "hover", "pressed", "focus"]:
				tab.add_theme_stylebox_override(st, sb)
			var bar := ColorRect.new()
			bar.color = RU.RUNE
			bar.anchor_left = 0.0; bar.anchor_right = 1.0; bar.anchor_top = 1.0; bar.anchor_bottom = 1.0
			bar.offset_left = 10; bar.offset_right = -10; bar.offset_top = -5; bar.offset_bottom = -2
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tab.add_child(bar)
		else:
			var sb_off := RU.flat_box(Color("#2D3145"), Color("#565D78"), 6, Vector4(10, 4, 10, 6), 2)
			var sb_hov := RU.flat_box(Color("#363B54"), Color("#7B84A6"), 6, Vector4(10, 4, 10, 6), 2)
			tab.add_theme_stylebox_override("normal", sb_off)
			tab.add_theme_stylebox_override("hover", sb_hov)
			tab.add_theme_stylebox_override("pressed", sb_hov)
			tab.add_theme_stylebox_override("focus", sb_off)
		RU.attach_button_fx(tab)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 12; hb.offset_right = -10
		hb.add_theme_constant_override("separation", 7)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab.add_child(hb)
		hb.add_child(RU.sigil_icon("profile", 17.0, RU.CARVED if active else RU.TEXT_DIM, Color(1, 1, 1, 0.35) if active else RU.GROOVE, 2.5))
		var nm := S.label(RU.upper_tr(str(prof.name)), 13, RU.CARVED if active else RU.INK, "head")
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
		hb.add_child(nm)
		var num_b := PanelContainer.new()
		num_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		num_b.add_theme_stylebox_override("panel", RU.flat_box(Color("#242636") if active else Color("#D6DCE8"), Color("#141520"), 4, Vector4(6, 0, 6, 0), 1))
		num_b.add_child(S.label(str(i + 1), 11, RU.INK if active else RU.CARVED, "bold"))
		hb.add_child(num_b)
		tab.pressed.connect(func():
			account.select_profile(pid)
			refresh()
			changed.emit())
		_tabs_box.add_child(tab)

	if profiles.size() < int(Account.rules().profiles.max):
		var plus := RU.glyph_button("plus", "stone", Vector2(44, 44), func():
			account.create_profile()
			refresh()
			changed.emit(), T.t("acc_new_profile"))
		_tabs_box.add_child(plus)

	var ren := RU.glyph_button("pen", "stone", Vector2(44, 44), _start_rename, T.t("acc_rename"))
	_tabs_box.add_child(ren)

	# Points plaque (hide compact pips bar only on narrow viewports so top bar never overflows)
	var vp_w2 := maxf(size.x, get_viewport().get_visible_rect().size.x if get_viewport() != null else 1920.0)
	_pts_label.text = "%d / %d" % [int(v.used), int(v.capacity)]
	_pts_pips.visible = vp_w2 >= 1420.0
	_pts_pips.used = int(v.used)
	_pts_pips.cap = int(v.capacity)
	_pts_pips.max_cap = SpecWeb.cap()
	_pts_pips.queue_redraw()

	# Oath selector
	_oath_opt.clear()
	for o in SpecWeb.oaths():
		var oath_id := str(o)
		var label := RU.upper_tr(T.t("spec_oath_prefix", {"name": T.t("oath_" + oath_id.trim_prefix("oath_"))}))
		_oath_opt.add_item(label)
		_oath_opt.set_item_metadata(_oath_opt.item_count - 1, oath_id)
		_oath_opt.set_item_disabled(_oath_opt.item_count - 1, not SpecWeb.oath_open(account, oath_id))
		if oath_id == str(p.oath_id):
			_oath_opt.select(_oath_opt.item_count - 1)

	# v2 (23 Kas): every oath leads to the single hub → the oath choice means nothing, hide it
	var origins := {}
	for o in SpecWeb.oaths():
		origins[SpecWeb.origin_of(str(o))] = true
	_oath_opt.get_parent().get_parent().visible = origins.size() > 1

	_repair_btn.visible = not v.valid
	var plan_n: int = (p.planned_node_ids as Array).size()
	_invest_btn.visible = plan_n > 0
	_invest_btn.text = RU.upper_tr(T.t("spec_invest", {"n": plan_n}))

	# Compute live state per node
	_state.clear()
	var active_set := {}
	for aid in p.active_node_ids: active_set[str(aid)] = true
	var plan_set := {}
	for pid in p.planned_node_ids: plan_set[str(pid)] = true
	var origin_id := SpecWeb.origin_of(str(p.oath_id))
	for id in _nodes:
		var n: Dictionary = _nodes[id]
		if active_set.has(id):
			_state[id] = "alloc"
		elif SpecWeb.status(id) == "planned" or not SpecWeb.effect_ready(id):
			_state[id] = "planned" if SpecWeb.status(id) == "planned" else ("planned_route" if plan_set.has(id) else "planned")
		elif str(n.type) == "origin":
			_state[id] = "alloc" if id == origin_id else "gate"
		elif SpecWeb.can_allocate(account, p, id).ok:
			_state[id] = "avail"
		elif plan_set.has(id):
			_state[id] = "planned_route"
		else:
			_state[id] = "far"

	if _legend_ctrl != null:
		_legend_ctrl.rebuild()
	_update_search()
	_update_tooltip()
	if web_canvas != null:
		web_canvas.queue_redraw()


func _start_rename() -> void:
	_renaming = true
	_rename_edit.text = str(account.selected_profile().name)
	_rename_edit.visible = true
	_rename_edit.grab_focus()
	_rename_edit.select_all()


func _commit_rename(txt: String) -> void:
	if not _renaming:
		return
	_renaming = false
	_rename_edit.visible = false
	account.rename_profile(str(account.selected_profile().id), txt)
	refresh()
	changed.emit()


func _on_oath_selected(idx: int) -> void:
	var oath_id := str(_oath_opt.get_item_metadata(idx))
	SpecWeb.set_oath(account, str(account.selected_profile().id), oath_id)
	refresh()
	changed.emit()


func _on_search_changed(_txt: String) -> void:
	_update_search()
	web_canvas.queue_redraw()


func _update_search() -> void:
	_search_hits.clear()
	var q := _search_edit.text.strip_edges().to_lower() if _search_edit != null else ""
	if q != "":
		for id in _nodes:
			var n: Dictionary = _nodes[id]
			var n_name: String = T.meta_name("spec", str(id), str(n.get("name_tr", "")))
			var n_desc: String = T.meta_text("spec", str(id), str(n.get("text_tr", "")))
			var hay: String = (n_name + " " + n_desc + " " + str(id)).to_lower()
			if hay.contains(q):
				_search_hits[id] = true
	if _hits_pill != null:
		_hits_pill.visible = not _search_hits.is_empty()
		_hits_lbl.text = T.t("spec_search_hits", {"n": _search_hits.size()})


func _to_screen(p: Vector2) -> Vector2:
	return web_canvas.size * 0.5 + pan + _disp(p) * zoom


func _to_world_disp(sp: Vector2) -> Vector2:
	return (sp - web_canvas.size * 0.5 - pan) / zoom


func _minimap_rect() -> Rect2:
	return Rect2(14, web_canvas.size.y - 182, 300, 168)


func _visual_k() -> float:
	return 1.0 if zoom >= 0.65 else clampf(0.56 + (zoom - 0.25) * 0.85, 0.54, 0.86)


func _on_canvas_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			set_zoom(zoom * 1.18, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			set_zoom(zoom / 1.18, ev.position)
			return
		if ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
			var hit := _hit_node(ev.position)
			if hit != "":
				var p: Dictionary = account.selected_profile()
				if hit in p.planned_node_ids:
					SpecWeb.plan_remove(account, str(p.id), hit)
				else:
					SpecWeb.plan_add(account, str(p.id), hit)
				refresh()
				changed.emit()
			return
		if ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_MIDDLE:
			if ev.pressed:
				if zoom >= 0.65 and _minimap_rect().has_point(ev.position):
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
						_click_node(hit, ev.shift_pressed)
					else:
						_selected_id = ""
						_update_tooltip()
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
			web_canvas.queue_redraw()
			_position_tooltip()
		else:
			var hit := _hit_node(ev.position)
			if hit != _hovered_id:
				_hovered_id = hit
				web_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hit != "" else Control.CURSOR_DRAG
				_update_tooltip()
				web_canvas.queue_redraw()


func _click_node(id: String, with_subtree := false) -> void:
	_selected_id = id
	var p: Dictionary = account.selected_profile()
	var pid := str(p.id)
	var was_active: bool = id in p.active_node_ids
	if was_active:
		var res := SpecWeb.deallocate(account, pid, id, with_subtree)
		if res.ok and not RU.reduced_motion:
			_unlock_pulses.append({"id": id, "t": 0.0, "col": RU.RUNE})
			set_process(true)
	else:
		var res := SpecWeb.allocate(account, pid, id)
		if res.ok and not RU.reduced_motion:
			_unlock_pulses.append({"id": id, "t": 0.0, "col": RU.GOLD})
			set_process(true)
	refresh()
	changed.emit()


func _process(dt: float) -> void:
	if _unlock_pulses.is_empty():
		set_process(false)
		return
	var keep: Array = []
	for p in _unlock_pulses:
		p.t = float(p.t) + dt / 0.45
		if float(p.t) < 1.0:
			keep.append(p)
	_unlock_pulses = keep
	if _unlock_pulses.is_empty():
		set_process(false)
	if web_canvas != null:
		web_canvas.queue_redraw()


func _pan_from_minimap(p: Vector2) -> void:
	var mr := _minimap_rect()
	var k := minf((mr.size.x - 24.0) / maxf(_world_bounds.size.x, 1.0), (mr.size.y - 24.0) / maxf(_world_bounds.size.y, 1.0))
	var wpos := (p - mr.get_center()) / k + _world_bounds.get_center()
	pan = -wpos * zoom
	web_canvas.queue_redraw()
	_position_tooltip()


func _node_radius(id: String, k: float) -> float:
	if id == "U00": return 36.0 * k
	var t := str(_nodes[id].get("type", "road"))
	# tree v2 (few nodes): bigger stones that grow clearly with the tier (sense of progress)
	var big := 1.55 if _nodes.size() <= 40 else 1.0
	return {"road": 10.0, "notable": 16.0, "keystone": 24.0, "origin": 28.0}.get(t, 12.0) * k * big


func _hit_node(sp: Vector2) -> String:
	var k := _visual_k()
	var best := ""
	var best_d := 9999.0
	for id in _pos:
		var sc := _to_screen(_pos[id])
		var rad := _node_radius(id, k) + 5.0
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


static func draw_excl_mark(ci: CanvasItem, p1: Vector2, p2: Vector2, k: float) -> void:
	ci.draw_line(p1, p2, RU.GROOVE, 7.0 * k, true)
	ci.draw_line(p1, p2, Color("#AA3328", 0.92), 2.4 * k, true)
	var m := (p1 + p2) * 0.5
	var q := 8.0 * k
	ci.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -q - 2.0), m + Vector2(q + 2.0, 0), m + Vector2(0, q + 2.0), m + Vector2(-q - 2.0, 0)]), RU.GROOVE)
	ci.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -q), m + Vector2(q, 0), m + Vector2(0, q), m + Vector2(-q, 0)]), Color("#B83C30"))
	ci.draw_line(m + Vector2(-q * 0.45, q * 0.45), m + Vector2(q * 0.45, -q * 0.45), Color("#FFF1E6"), 1.8 * k, true)


static func draw_constellation_stone(ci: CanvasItem, id: String, c: Vector2, r: float, kind: String, st: String, sigil: String, k: float, hit: bool, hybrid: bool, focused: bool) -> void:
	if st == "alloc":
		RU.draw_soft_glow(ci, c, Vector2.ONE * (r + 18.0 * k), Color("#F2C14E"), 0.52)
	elif st == "avail":
		RU.draw_soft_glow(ci, c, Vector2.ONE * (r + 16.0 * k), Color("#7FE3F0"), 0.40)

	# Round-8 search reticle: soft white halo + 4 inward diagonal wedges (kit_v1.py:4700-4708)
	if hit:
		var rr := r + 11.0 * k
		RU.draw_soft_glow(ci, c, Vector2.ONE * (rr + 10.0 * k), Color.WHITE, 0.24)
		for i in 4:
			var a := deg_to_rad(45.0 + float(i) * 90.0)
			var dir := Vector2.from_angle(a)
			var perp := Vector2(-dir.y, dir.x) * (4.5 * k)
			var op := c + dir * rr
			var ip := c + dir * (rr - 7.0 * k)
			var tri := PackedVector2Array([op + perp, ip, op - perp])
			ci.draw_colored_polygon(tri, Color.WHITE)
			var loop := PackedVector2Array([tri[0], tri[1], tri[2], tri[0]])
			ci.draw_polyline(loop, RU.GROOVE, maxf(1.0, 1.4 * k), true)

	if id == "U00":
		RU.draw_soft_glow(ci, c, Vector2.ONE * (r + 24.0 * k), Color("#FFD86B"), 0.55)
		ci.draw_texture_rect(UISkin.tex("rune/meta__emblem"), Rect2(c - Vector2.ONE * (r * 1.4), Vector2.ONE * (r * 2.8)), false)
	elif kind == "road":
		var box := Rect2(c - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
		var tone_col := Color("#C9C3D0") if st in ["alloc", "avail", "gate"] else (Color("#706C78") if st == "planned" else Color("#363B52"))
		RU.draw_oct_poly(ci, box.grow(1.4), r * 0.55 + 1.0, RU.GROOVE)
		RU.draw_oct_poly(ci, box, r * 0.55, tone_col)
		var core := RU.GOLD if st == "alloc" else (RU.RUNE if st == "avail" else (Color("#6E6974") if st == "planned" else Color("#242738")))
		var d := r * 0.44
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), core)
	elif kind == "origin":
		# 22.5°-rotated Oath Gate octagon + crisp vector gate glyph (kit_v1.py:4714-4721)
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 8:
			var a := deg_to_rad(22.5 + float(i) * 45.0)
			outer.append(c + Vector2.from_angle(a) * r)
			inner.append(c + Vector2.from_angle(a) * maxf(3.0, r - 6.5 * k))
		var rim_col := Color("#FFC453") if st == "alloc" else Color("#AEB8CC")
		ci.draw_colored_polygon(outer, rim_col)
		var loop := PackedVector2Array(outer); loop.append(outer[0])
		ci.draw_polyline(loop, RU.GROOVE, 2.2, true)
		ci.draw_colored_polygon(inner, RU.WELL)
		var gsz := 24.0 * k
		RU.draw_sigil(ci, "gate", c - Vector2(gsz * 0.5, gsz * 0.54), gsz, RU.GOLD if st == "alloc" else RU.TEXT_DIM, RU.GROOVE, 2.6)
	else:
		var s := 2.0 * r
		var box := Rect2(c - Vector2(r, r), Vector2(s, s))
		var ch := s * 0.28
		if kind == "keystone":
			# Outer 8-notched keystone ring (kit_v1.py:4724-4731)
			var ob := box.grow(6.5 * k)
			RU.draw_oct_poly(ci, ob.grow(1.5), ob.size.x * 0.29, RU.GROOVE)
			var ring_col := Color("#C9A35A") if st == "alloc" else (Color("#5A6074") if st != "planned" else Color("#4A4652"))
			RU.draw_oct_poly(ci, ob, ob.size.x * 0.29, ring_col)
			for i in 8:
				var a := deg_to_rad(float(i) * 45.0)
				var np := c + Vector2.from_angle(a) * (r + 4.0 * k)
				RU.draw_oct_poly(ci, Rect2(np - Vector2(2.0 * k, 2.0 * k), Vector2(4.0 * k, 4.0 * k)), 1.0, RU.GROOVE)
		var collar_col := Color("#C9C3D0") if st in ["alloc", "avail", "gate"] else (Color("#706C78") if st == "planned" else Color("#35394E"))
		var well_col := Color("#232534") if st != "planned" else Color("#524E5B")
		RU.draw_oct_poly(ci, box.grow(1.5), ch + 1.0, RU.GROOVE)
		RU.draw_oct_poly(ci, box, ch, collar_col)
		var ir := maxf(2.0, r - maxf(3.0, 4.0 * k))
		RU.draw_oct_poly(ci, Rect2(c - Vector2(ir, ir), Vector2(ir * 2.0, ir * 2.0)), ir * 0.52, well_col, RU.GROOVE, 1.1)
		var gcol := RU.GOLD if st == "alloc" else (RU.INK if st in ["avail", "gate"] else (Color("#77727E") if st == "planned" else Color("#5B617A")))
		var gsz := (18.0 if kind == "notable" else 26.0) * k
		RU.draw_sigil(ci, sigil, c - Vector2(gsz * 0.5, gsz * 0.52), gsz, gcol, RU.GROOVE if st != "planned" else Color(0, 0, 0, 0), 2.9)
		if st == "planned":
			var q := maxf(10.0, r * 0.78)
			var pc := c + Vector2(r * 0.66, r * 0.66)
			var pr := Rect2(pc - Vector2(q * 0.5, q * 0.5), Vector2(q, q))
			RU.draw_oct_poly(ci, pr.grow(1.3), (q + 2.6) * 0.3, RU.GROOVE)
			RU.draw_oct_poly(ci, pr, q * 0.3, Color("#8C8792"))
			RU.draw_sigil(ci, "lock", pr.position + Vector2(1.4, 1.2), q - 2.8, Color("#3A3640"), Color(0, 0, 0, 0), 2.2)
		if st == "alloc":
			RU.draw_oct_poly(ci, box.grow(-2.5), ch * 0.85, Color(0, 0, 0, 0), RU.GOLD, 1.6)
		elif st == "avail":
			RU.draw_oct_poly(ci, box.grow(-2.5), ch * 0.85, Color(0, 0, 0, 0), RU.RUNE, 1.8)

	if hybrid:
		var bc := c + Vector2(r * 0.8, -r * 0.8)
		var q := 6.0 * k
		ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -q - 1.8), bc + Vector2(q + 1.8, 0), bc + Vector2(0, q + 1.8), bc + Vector2(-q - 1.8, 0)]), RU.GROOVE)
		ci.draw_colored_polygon(PackedVector2Array([bc + Vector2(0, -q), bc + Vector2(q, 0), bc + Vector2(0, q), bc + Vector2(-q, 0)]), Color("#9FEFFF"))
		ci.draw_line(bc + Vector2(-q * 0.5, 0), bc + Vector2(q * 0.5, 0), RU.GROOVE, maxf(1.2, 1.6 * k), true)
		ci.draw_line(bc + Vector2(0, -q * 0.5), bc + Vector2(0, q * 0.5), RU.GROOVE, maxf(1.2, 1.6 * k), true)

	if focused:
		ci.draw_arc(c, r + 6.5, 0.0, TAU, 30, Color.WHITE, 2.2, true)


func _draw_web(ci: CanvasItem) -> void:
	var rect := Rect2(Vector2.ZERO, ci.size)
	ci.draw_rect(rect, RU.WELL)
	var detail := zoom >= 0.65 or _nodes.size() <= 40      # tree v2: labels at the fitted view
	var k := _visual_k()
	var hc := _to_screen(Vector2.ZERO)

	# Keepouts in canvas-local coords (top controls, zoom keys, legend, minimap, active tooltip)
	var keepout: Array = [
		Rect2(0.0, 0.0, rect.size.x, 62.0),
		Rect2(rect.size.x - 84.0, rect.size.y - 210.0, 84.0, 210.0),
	]
	var hide_under: Array = []
	if detail:
		var mr := _minimap_rect().grow(6.0)
		keepout.append(mr)
		hide_under.append(mr)
		keepout.append(Rect2(326.0, rect.size.y - 72.0, 740.0, 72.0))
	else:
		keepout.append(Rect2(8.0, rect.size.y - 72.0, 740.0, 72.0))
	if _tooltip_card != null and _tooltip_card.visible and _last_tip_rect.size.x > 10.0:
		keepout.append(_last_tip_rect.grow(6.0))

	# Soft atmospheric per-sector radial nebulae + elliptic gate rings (kit_v1.py:4825-4839)
	# Smooth C² Gaussian radial glow texture fades seamlessly to alpha=0 with zero hard circular edges;
	# links, nodes, icons and labels drawn afterward remain 100% crisp.
	for sk in SECTOR_META:
		if sk in ["4.1", "4.12"]: continue
		var pts_s: Array[Vector2] = []
		var sum := Vector2.ZERO
		for id in _nodes:
			if _sec_key(_nodes[id]) == sk and _pos.has(id):
				var sp_pos := _to_screen(_pos[id])
				pts_s.append(sp_pos)
				sum += sp_pos
		if pts_s.is_empty(): continue
		var c := sum / float(pts_s.size())
		var ext := 0.0
		for sp_pos in pts_s:
			ext = maxf(ext, sp_pos.distance_to(c))
		var rad := maxf(200.0 * zoom, ext + 135.0 * zoom) * 1.38
		var col: Color = SECTOR_META[sk][2]
		if Rect2(Vector2(-rad, -rad), rect.size + Vector2(rad * 2.0, rad * 2.0)).has_point(c):
			RU.draw_soft_glow(ci, c, Vector2(rad * 1.08, rad * 0.96), col, 0.16)
	# Subtle warm core atmosphere behind the central U00 constellation hub
	RU.draw_soft_glow(ci, hc, Vector2.ONE * maxf(160.0, 290.0 * zoom), Color("#F2C14E"), 0.09)

	for rr in [150.0, 320.0]:
		var epts := PackedVector2Array()
		for t in 65:
			var a := TAU * float(t) / 64.0
			epts.append(hc + Vector2(cos(a) * rr * X_STRETCH * zoom, sin(a) * rr * zoom))
		ci.draw_polyline(epts, Color("#1A1C2A"), 3.5 * k, true)
		ci.draw_polyline(epts, Color("#2B2F46", 0.78), 1.2, true)

	# Edges (direct or along elliptic outer bridge ring)
	var drawn_edges := {}
	for id in _nodes:
		if not _pos.has(id): continue
		var n: Dictionary = _nodes[id]
		var st_i: String = _state.get(id, "far")
		for par in n.neighbors_any + n.requires_active_all:
			var pid := str(par)
			if not _pos.has(pid): continue
			var ek: String = (str(pid) + "|" + str(id)) if str(pid) < str(id) else (str(id) + "|" + str(pid))
			if drawn_edges.has(ek): continue
			drawn_edges[ek] = true
			var st_p: String = _state.get(pid, "far")
			var pts := _edge_points(pid, id, ek)
			if st_p == "alloc" and st_i == "alloc":
				ci.draw_polyline(pts, Color("#F2C14E", 0.14), 10.0 * k, true)
				ci.draw_polyline(pts, RU.GROOVE, 5.8 * k, true)
				ci.draw_polyline(pts, RU.GOLD, 2.5 * k, true)
			elif (st_p == "alloc" and st_i == "avail") or (st_i == "alloc" and st_p == "avail"):
				ci.draw_polyline(pts, RU.GROOVE, 4.6 * k, true)
				ci.draw_polyline(pts, Color("#7FE3F0", 0.85), 2.0 * k, true)
			elif st_p == "planned_route" or st_i == "planned_route":
				ci.draw_polyline(pts, Color("#7FE3F0", 0.45), 1.7 * k, true)
			elif st_p == "planned" or st_i == "planned":
				ci.draw_polyline(pts, RU.GROOVE, 3.6 * k, true)
				ci.draw_polyline(pts, Color("#2B2E40"), 1.4 * k, true)
			else:
				ci.draw_polyline(pts, RU.GROOVE, 4.0 * k, true)
				ci.draw_polyline(pts, Color("#3E4358"), 1.6 * k, true)

	# Exclusive links ("Ya biri")
	for gname in SpecWeb.data().exclusive_groups:
		var pair: Array = SpecWeb.data().exclusive_groups[gname]
		if pair.size() < 2: continue
		var a := str(pair[0])
		var b := str(pair[1])
		if not (_pos.has(a) and _pos.has(b)): continue
		draw_excl_mark(ci, _to_screen(_pos[a]), _to_screen(_pos[b]), k)

	# Draw all visible nodes
	var vis: Array[String] = []
	var placed: Array = []
	for id in _pos:
		var sc := _to_screen(_pos[id])
		var rad := _node_radius(id, k)
		var nbox := Rect2(sc - Vector2(rad + 4.0, rad + 4.0), Vector2((rad + 4.0) * 2.0, (rad + 4.0) * 2.0))
		if not rect.intersects(nbox) or _rect_hits(nbox, hide_under):
			continue
		var n: Dictionary = _nodes[id]
		var st: String = _state.get(id, "far")
		var sk := _sec_key(n)
		var sigil: String = SECTOR_META.get(sk, ["", "prism", RU.INK])[1]
		draw_constellation_stone(ci, id, sc, rad, str(n.type), st, sigil, k, _search_hits.has(id), sk == "4.12", id == _hovered_id or id == _selected_id)
		vis.append(id)
		placed.append(nbox)

	# Zoomed 2-line wrapped node labels with 2D collision avoidance (ZERO ellipses! kit_v1.py:4901-4912)
	var f_cap := S.font("bold")
	if detail:
		var prio := {"alloc": 0, "avail": 1, "gate": 1, "far": 2, "planned": 3, "planned_route": 2}
		var tprio := {"keystone": 0, "origin": 0, "notable": 1, "road": 2}
		vis.sort_custom(func(a, b):
			var pa := int(prio.get(_state.get(a, "far"), 3))
			var pb := int(prio.get(_state.get(b, "far"), 3))
			if pa != pb: return pa < pb
			return int(tprio.get(str(_nodes[a].type), 2)) < int(tprio.get(str(_nodes[b].type), 2)))
		for id in vis:
			var n: Dictionary = _nodes[id]
			if not (str(n.type) in ["notable", "keystone", "origin"]) and _nodes.size() > 40:
				continue           # tree v2 (23 nodes): every node is labelled
			var sc := _to_screen(_pos[id])
			var rad := _node_radius(id, k)
			var st: String = _state.get(id, "far")
			var nm := T.meta_name("spec", id, str(n.get("name_tr", id)))
			var pad_y := 9.0 if str(n.type) == "keystone" else 4.0
			_draw_wrapped_label(ci, f_cap, sc, rad + (5.0 if str(n.type) == "keystone" else 0.0), sc.y + rad + pad_y, nm, RU.INK if st in ["alloc", "avail", "gate"] else RU.TEXT_MUTED, rect, keepout, placed)

	# Sector label plates (outside each cluster, strictly inside canvas, crisp vector staves)
	var f_head := S.font("head")
	for sk in SECTOR_META:
		if sk in ["4.1", "4.12"]: continue
		var ids: Array = []
		for id in _nodes:
			if _sec_key(_nodes[id]) == sk and _pos.has(id): ids.append(id)
		if ids.is_empty(): continue
		var mean := Vector2.ZERO
		for id in ids: mean += _to_screen(_pos[id])
		mean /= float(ids.size())
		var dir := (mean - hc).normalized()
		var max_proj := 0.0
		for id in ids:
			max_proj = maxf(max_proj, (_to_screen(_pos[id]) - mean).dot(dir))
		var lp := mean + dir * (max_proj + 38.0 * k)
		if _nodes.size() <= 40:
			# tree v2: the branch title sits beside its keystone
			var far_id: String = ids[0]
			for id in ids:
				if (_to_screen(_pos[id]) - hc).length() > (_to_screen(_pos[far_id]) - hc).length(): far_id = id
			var kp := _to_screen(_pos[far_id])
			var side := 1.0 if kp.x >= hc.x else -1.0          # beside the keystone, on the outer side (nothing else is there)
			var tw := f_head.get_string_size(RU.upper_tr(T.t(SECTOR_META[sk][0])), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 36.0
			lp = kp + Vector2(side * (_node_radius(far_id, k) + tw * 0.5 + 10.0), 0.0)
		var title := RU.upper_tr(T.t(SECTOR_META[sk][0]))
		var pw := f_head.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 36.0
		if not detail:
			lp.x = clampf(lp.x, pw * 0.5 + 14.0, rect.size.x - pw * 0.5 - 14.0)
			lp.y = clampf(lp.y, 76.0, rect.size.y - 78.0)
		elif not rect.grow(24.0).has_point(lp):
			continue
		var pr := Rect2(lp - Vector2(pw * 0.5, 12.0), Vector2(pw, 24.0))
		RU.draw_oct_poly(ci, pr, 6.0, RU.GROOVE)
		RU.draw_oct_poly(ci, pr.grow(-1.5), 5.0, Color("#2B2E42"), Color("#4B516C", 0.7), 1.0)
		RU.draw_sigil(ci, str(SECTOR_META[sk][1]), pr.position + Vector2(6.0, 4.5), 15.0, SECTOR_META[sk][2], RU.GROOVE, 2.8)
		ci.draw_string(f_head, pr.position + Vector2(26.0, 16.5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RU.INK)

	# Minimap when zoomed in (summary_r8_10_uzmanlik_yakin.png)
	if detail and zoom >= 0.65:      # the small v2 tree fits the frame: no minimap at the fitted view
		_draw_minimap(ci)

	# Transient node allocation/deallocation pulse rings (zero idle cost when empty)
	for p in _unlock_pulses:
		var pid := str(p.id)
		if not _pos.has(pid):
			continue
		var sc := _to_screen(_pos[pid])
		var base_r := _node_radius(pid, k)
		var t: float = clampf(float(p.t), 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var rad := base_r + (6.0 + 34.0 * ease_t) * k
		var a := (1.0 - t) * 0.80
		var col: Color = p.col
		RU.draw_soft_glow(ci, sc, Vector2.ONE * (rad * 1.45), col, a * 0.40)
		ci.draw_arc(sc, rad, 0.0, TAU, 36, Color(col.r, col.g, col.b, a), maxf(1.2, (2.8 - 1.5 * t) * k), true)


func _draw_wrapped_label(ci: CanvasItem, font: Font, nc: Vector2, nr: float, y_below: float, label_txt: String, col: Color, bounds: Rect2, keepout: Array, placed: Array) -> void:
	var lines: Array[String] = RU.wrap_lines(label_txt, font, 12, 126.0, 2)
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
		if r.position.x < 8.0 or r.end.x > bounds.size.x - 8.0 or r.position.y < 64.0 or r.end.y > bounds.size.y - 8.0:
			continue
		if _rect_hits(r, keepout) or _rect_hits(r, placed):
			continue
		placed.append(r.grow(2.0))
		RU.draw_oct_poly(ci, r, 5.0, Color("#12141F", 0.86))
		for j in lines.size():
			var tw := font.get_string_size(lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			ci.draw_string(font, Vector2(r.position.x + (w - tw) * 0.5, r.position.y + 13.5 + float(j) * 16.0), lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
		return


func _edge_points(a: String, b: String, ek: String) -> PackedVector2Array:
	var p1: Vector2 = _pos[a]
	var p2: Vector2 = _pos[b]
	if str(_routes.get(ek, "")) == "ring":
		var a1 := p1.angle()
		var a2 := p2.angle()
		var da := wrapf(a2 - a1, -PI, PI)
		var pts := PackedVector2Array([_to_screen(p1)])
		var steps := 12
		for i in range(1, steps):
			var t := float(i) / float(steps)
			var ang := a1 + da * t
			pts.append(_to_screen(Vector2.from_angle(ang) * _bridge_r))
		pts.append(_to_screen(p2))
		return pts
	return PackedVector2Array([_to_screen(p1), _to_screen(p2)])


func _draw_minimap(ci: CanvasItem) -> void:
	var mr := _minimap_rect()
	RU.draw_oct_poly(ci, mr.grow(2.0), 13.0, RU.GROOVE)
	RU.draw_oct_poly(ci, mr, 12.0, Color("#B4AFBF"), Color("#6C6776"), 1.5)
	RU.draw_oct_poly(ci, mr.grow(-6.0), 8.0, RU.WELL, RU.GROOVE, 1.5)
	var k := minf((mr.size.x - 24.0) / maxf(_world_bounds.size.x, 1.0), (mr.size.y - 24.0) / maxf(_world_bounds.size.y, 1.0))
	var mc := mr.get_center()
	var bc := _world_bounds.get_center()
	for id in _pos:
		var mp: Vector2 = mc + (_disp(_pos[id]) - bc) * k
		var st: String = _state.get(id, "far")
		var col := RU.GOLD if st == "alloc" else (RU.RUNE if st == "avail" else Color("#4C5168"))
		ci.draw_rect(Rect2(mp - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), col)
	var v0 := _to_world_disp(Vector2.ZERO)
	var v1 := _to_world_disp(web_canvas.size)
	var vr := Rect2(mc + (v0 - bc) * k, (v1 - v0) * k).intersection(mr.grow(-7.0))
	ci.draw_rect(vr, Color("#F2C14E", 0.1))
	ci.draw_rect(vr, RU.GOLD, false, 2.0)


func _update_tooltip() -> void:
	var nid := _hovered_id if _hovered_id != "" else _selected_id
	if nid == "" or not _nodes.has(nid):
		_tooltip_card.visible = false
		_last_tip_rect = Rect2()
		return
	for c in _tooltip_body.get_children():
		_tooltip_body.remove_child(c)
		c.queue_free()
	var n: Dictionary = _nodes[nid]
	var st: String = _state.get(nid, "far")
	var sk := _sec_key(n)
	var sigil: String = SECTOR_META.get(sk, ["", "prism", RU.INK])[1]

	# Header: real vector constellation stone + name + type/cost chip + YAKINDA badge
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(WebTooltipIcon.new(str(n.get("type", "notable")), st, sigil, nid == "U00"))

	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 4)
	var title_l := S.label(RU.upper_tr(T.meta_name("spec", nid, str(n.get("name_tr", nid)))), 16, RU.INK, "head")
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.custom_minimum_size.x = 264
	tv.add_child(title_l)

	var sub_h := HBoxContainer.new()
	sub_h.add_theme_constant_override("separation", 8)
	var type_lbl := T.t("spec_type_" + str(n.get("type", "road")))
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD_ALT, Color("#141520"), 5, Vector4(8, 2, 8, 2), 1))
	chip.add_child(S.label(T.t("spec_tip_cost", {"type": type_lbl, "n": int(n.cost)}), 12, RU.TEXT_DIM, "bold"))
	sub_h.add_child(chip)
	if st == "planned":
		var soon := PanelContainer.new()
		soon.add_theme_stylebox_override("panel", RU.flat_box(Color("#8C8792"), Color("#141520"), 5, Vector4(8, 2, 8, 2), 1))
		soon.add_child(S.label(RU.upper_tr(T.t("spec_legend_planned")), 11, Color("#24212B"), "head"))
		sub_h.add_child(soon)
	tv.add_child(sub_h)
	h.add_child(tv)
	_tooltip_body.add_child(h)

	var txt := T.meta_text("spec", nid, str(n.get("text_tr", "")))
	var v11 := txt.find("**v1.1:**")
	if v11 >= 0: txt = txt.left(v11).strip_edges()
	var body_l := S.label(txt, 14, RU.INK, "medium")
	body_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_l.custom_minimum_size = Vector2(328, RU.text_height(body_l, 328.0))
	_tooltip_body.add_child(body_l)

	var div := ColorRect.new()
	div.color = Color("#4A4655", 0.8)
	div.custom_minimum_size = Vector2(0, 1)
	_tooltip_body.add_child(div)

	if not (n.requires_active_all as Array).is_empty():
		var names: Array = (n.requires_active_all as Array).map(func(x): return T.meta_name("spec", str(x), str(_nodes.get(str(x), {}).get("name_tr", x))))
		_tooltip_body.add_child(S.label(T.t("spec_tip_req", {"list": " + ".join(names)}), 12, RU.TEXT_DIM, "medium"))
	elif not (n.neighbors_any as Array).is_empty():
		var names: Array = (n.neighbors_any as Array).slice(0, 2).map(func(x): return T.meta_name("spec", str(x), str(_nodes.get(str(x), {}).get("name_tr", x))))
		_tooltip_body.add_child(S.label(T.t("spec_tip_conn", {"list": " / ".join(names)}), 12, RU.TEXT_DIM, "medium"))
	if not (n.required_discovery_all as Array).is_empty():
		var gnames: Array = (n.required_discovery_all as Array).map(func(x): return str(_grace_names.get(str(x), x)))
		_tooltip_body.add_child(S.label(T.t("spec_tip_grace", {"list": " + ".join(gnames)}), 12, RU.GOLD, "medium"))

	if st == "avail":
		_tooltip_body.add_child(S.label(T.t("spec_tip_click_alloc"), 11, RU.RUNE, "bold"))
	elif st == "alloc" and str(n.type) != "origin":
		_tooltip_body.add_child(S.label(T.t("spec_tip_click_dealloc"), 11, RU.TEXT_MUTED, "bold"))
	elif st != "planned":
		_tooltip_body.add_child(S.label(T.t("spec_tip_rclick_plan"), 11, RU.TEXT_MUTED, "bold"))

	_tooltip_card.visible = true
	_position_tooltip.call_deferred()


func _position_tooltip() -> void:
	if not _tooltip_card.visible:
		_last_tip_rect = Rect2()
		return
	var nid := _hovered_id if _hovered_id != "" else _selected_id
	if not _pos.has(nid) or web_canvas == null:
		return
	_tooltip_card.size = Vector2(360.0, 0.0)
	_tooltip_card.reset_size()
	var ts := _tooltip_card.get_combined_minimum_size()
	ts.x = maxf(ts.x, 360.0)
	var k := _visual_k()
	var sc := _to_screen(_pos[nid])
	var tr := _node_radius(nid, k)
	var detail := zoom >= 0.65 or _nodes.size() <= 40      # tree v2: labels at the fitted view
	var csize := web_canvas.size
	var obst: Array = [
		Rect2(0.0, 0.0, csize.x, 66.0),
		Rect2(csize.x - 86.0, csize.y - 210.0, 86.0, 210.0),
	]
	if detail:
		obst.append(_minimap_rect().grow(8.0))
		obst.append(Rect2(326.0, csize.y - 74.0, 740.0, 74.0))
	else:
		obst.append(Rect2(8.0, csize.y - 74.0, 740.0, 74.0))
	# Penalize covering nearby stones (kit_v1.py:5017-5038)
	var stones: Array = []
	for oid in _pos:
		if oid == nid: continue
		var osc := _to_screen(_pos[oid])
		var orad := _node_radius(oid, k) + 6.0
		if Rect2(Vector2.ZERO, csize).has_point(osc):
			stones.append(Rect2(osc - Vector2(orad, orad), Vector2(orad * 2.0, orad * 2.0)))

	var gap := tr + 34.0
	var cands: Array[Vector2] = []
	for dy in [-ts.y * 0.5, -ts.y + 30.0, -30.0, -ts.y * 0.5 - 24.0, -ts.y * 0.5 + 24.0]:
		cands.append(Vector2(sc.x + gap, sc.y + dy))
		cands.append(Vector2(sc.x - gap - ts.x, sc.y + dy))
	for dx in [-ts.x * 0.5, -60.0, -ts.x + 60.0]:
		cands.append(Vector2(sc.x + dx, sc.y + tr + 42.0))
		cands.append(Vector2(sc.x + dx, sc.y - tr - 18.0 - ts.y))

	var best_p := Vector2(clampf(sc.x + gap, 16.0, maxf(16.0, csize.x - ts.x - 16.0)), clampf(sc.y - ts.y * 0.5, 70.0, maxf(70.0, csize.y - ts.y - 16.0)))
	var best_cost := 1e12
	for cp in cands:
		var cr := Rect2(cp, ts)
		if cr.position.x < 12.0 or cr.end.x > csize.x - 12.0 or cr.position.y < 68.0 or cr.end.y > csize.y - 12.0:
			continue
		var cost := 0.0
		for o in obst:
			var inter := cr.intersection(o)
			if inter.has_area():
				cost += inter.get_area() * 8.0
		for st_r in stones:
			var inter := cr.intersection(st_r)
			if inter.has_area():
				cost += inter.get_area() * 3.0
		if cost < best_cost:
			best_cost = cost
			best_p = cp
	_last_tip_rect = Rect2(best_p, ts)
	_tooltip_card.position = (best_p + web_canvas.position).round()
	_tooltip_card.size = ts
	web_canvas.queue_redraw()
