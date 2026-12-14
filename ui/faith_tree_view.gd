extends Control
## Run v3 faith tree — "the rune world-tree" (Claude design v2, 2026-12-08; user: "slotlar, yollar tasarım anlayışımıza
## uymuyor; ağaç yapısına benzesin, dallanma olsun; tasarımsal açıdan şaheser olsun"). Layout: tools/faith_tree_build.py.
## Same interface as ui/meta_trees_view.gd (setup / refresh / focus_half / back_requested / changed).
##
## Composition: a soil line at the trunk; runes grow UP as the canopy (rune knots on boughs, each forking into two
## twigs; shared axis twigs between neighbours fork into the locked runes), towers / merchants / events grow DOWN as
## roots. Branches are curved, taper from trunk to tip, and carry gold light once both ends are owned (a faint cyan sap
## shows the next buyable step). Nodes are the game's own octagonal stone slots (ui/rune_icon.gd): rune knots show the
## 3D rune render whose grade light grows with the ranks bought in that family; other nodes show their factory ability /
## UI icon or tower body render. Click buys the next rank, drag pans, wheel zooms.
## v3 (Claude 2026-12-09; user: "slot içine neden slot koydun", "hizalamanın uyumsuzluğuna bak", "açıklamalar anlaşılır
## değil", "koşu sırasında ağacı güncelleyebiliyorum"): every non-rune node is ONE carved stone (no frame + inner well),
## its kind told by size, rim and a gem / studs inside the border; ranks are a "2/5" pill under the stone; names are drawn
## only where they fit (greedy by importance, never overlapping); the tooltip is a rich keyword text built from
## `ft_<ID>_desc` (tools/faith_tree_text_v3.py) + now/next values + cost + requirement; the one close control is the X
## at the top right; while a run is in progress the tree is read-only (lock chip, scripts/meta/faith_tree.gd run_locked).
## Every number comes from scripts/meta/faith_tree.gd and scripts/run_v3.gd.

signal back_requested
signal changed
signal end_run_requested              # user 13 Dec 2026: "End run" beside the run lock (meta menu settles the run)

const FT := preload("res://scripts/meta/faith_tree.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const Kit := preload("res://ui/f2d.gd")
const RI := preload("res://ui/rune_icon.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const Parts := preload("res://ui/hudv3_parts.gd")
const Keywords := preload("res://ui/keyword_text.gd")
const Tokens := preload("res://ui/tokens.gd")
const STONE := Color("#2a2e38")
const STONE_LIT := Color("#3a3428")
const RIM := Color("#5b6170")
const GEM := Color("#7fe3f0")
## the view's stone shapes -> Duet `hudv3.faith_node` shape names (rune knots keep the game's rune socket)
const DUET_NODE := {"small": "small", "notable": "notable", "mechanic": "mechanic", "keystone": "keystone", "trunk": "trunk"}

const BG := Color("#0f1116")
const SOIL := Color("#15110d")
const SOIL_EDGE := Color("#3a2f22")
const BARK := Color("#2c2620")
const BARK_LIT := Color("#4a3e30")
const BARK_EDGE := Color("#07080b")
const GOLD := Color("#e8c46a")
const SAP := Color("#7fe3f0")
const INK := Color(0.86, 0.88, 0.92, 0.95)
const INK_DIM := Color(0.55, 0.57, 0.62, 0.8)
const NEUTRAL := Color("#b9c2d0")
const FAMILY := {"fire": Color("#ff6a2b"), "ice": Color("#8fd8ff"), "water": Color("#3f8cff"), "electric": Color("#ffe14a"),
	"poison": Color("#7ed957"), "blood": Color("#d9314a"), "meteor": Color("#ff9a3c"), "volcano": Color("#e0482a"),
	"stone": Color("#c8b8a0"), "golem": Color("#b0a08a"), "wind": Color("#bfeee0"), "hive": Color("#f2c14e"),
	"light": Color("#fff3b0"), "mana": Color("#6fa8ff")}
const REGION := {"craft": Color("#d9b27a"), "tower": Color("#a9bcd6"), "merchant": Color("#e3b45e"), "event": Color("#c39be8"),
	"rune_axis": Color("#d8d2c2"), "root": GOLD}
## slot side per kind at zoom 1 (scaled by _k())
const SIDE := {"trunk": 104.0, "knot": 84.0, "rune_mech": 72.0, "keystone": 78.0, "notable": 62.0, "mechanic": 62.0, "small": 50.0}

var account
var _zoom := 0.3
var _pan := Vector2.ZERO
var _drag := false
var _dragged := false
var _user_moved := false
var _hover := ""
var _depth: Dictionary = {}
var _tex: Dictionary = {}
var _top: PanelContainer
var _keeper: Control
## false when the host (ui/meta_menu.gd) already shows the shared keeper at the same pixels
var own_keeper := true
var _tip_box: PanelContainer
var _tip: RichTextLabel
var _lock: Label
var _reset: Button


var _end_run: Button
var _end_armed_at := -100000


func setup(acc) -> void:
	account = acc
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_compute_depth()
	# J7 (user 9 Dec: "this bar looks bad — make it like the in-game level indicator"): faith, level and mechanic
	# rights live in the shared keeper (ui/meta_keeper.gd, the menu's own one when hosted by the meta menu); beside
	# it one more granite band holds the tree's single action — Reset, or the run lock while a run is in progress.
	if own_keeper:
		_keeper = preload("res://ui/meta_keeper.gd").new()
		_keeper.setup(account)
		add_child(_keeper)
	_top = PanelContainer.new()
	_top.name = "FaithTop"
	_top.position = Vector2(368, Parts.BAND_Y)
	_top.custom_minimum_size = Vector2(0, Parts.BAND_H)
	var band_box: StyleBox = Kit.box("hudv3.band").duplicate()
	band_box.content_margin_left = 16
	band_box.content_margin_right = 18
	band_box.content_margin_top = 12
	band_box.content_margin_bottom = 12
	_top.add_theme_stylebox_override("panel", band_box)
	add_child(_top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_top.add_child(row)
	_reset = Parts.button(T.t("ft_reset") if T.has("ft_reset") else "Reset", "secondary", Vector2(150, 44))
	_reset.name = "FaithReset"
	_reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reset.pressed.connect(func():
		FT.respec(account)
		_after())
	row.add_child(_reset)
	var lock_icon := TextureRect.new()
	lock_icon.texture = Kit.icon_tight("ui", "lock", GOLD, 1)
	lock_icon.custom_minimum_size = Vector2(20, 20)
	lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lock_icon.name = "RunLockIcon"
	row.add_child(lock_icon)
	_lock = _label(16, GOLD)
	_lock.name = "RunLock"
	_lock.text = T.t("ft_run_active")
	row.add_child(_lock)
	# User 13 Dec 2026: the tree stays locked while a run lasts, and a strong run never ended, so the moment to spend
	# faith never came. "End run" closes the saved run (asks once: a second press within 3 s confirms).
	# Duet 13 Dec: `hudv3.button_end_run` (200×48 nine-slice, content 46,6,16,8) with `icon.ui.end_run` in its notch
	_end_run = Button.new()
	_end_run.text = T.t("ft_end_run")
	_end_run.custom_minimum_size = Vector2(200, 48)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bx: StyleBox = Kit.box("hudv3.button_end_run", {"normal": "default", "focus": "default"}.get(st, st)).duplicate()
		bx.content_margin_left = 46; bx.content_margin_top = 6; bx.content_margin_right = 16; bx.content_margin_bottom = 8
		_end_run.add_theme_stylebox_override(st, bx)
	_end_run.icon = Kit.tex("icon.ui.end_run", "default_22")
	_end_run.add_theme_constant_override("h_separation", 12)
	_end_run.add_theme_font_override("font", Tokens.font("button"))
	_end_run.add_theme_font_size_override("font_size", Tokens.font_size("button"))
	_end_run.add_theme_color_override("font_color", Tokens.color("color.bone.50"))
	_end_run.focus_mode = Control.FOCUS_NONE
	_end_run.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_end_run.name = "FaithEndRun"
	_end_run.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_end_run.pressed.connect(func():
		if Time.get_ticks_msec() - _end_armed_at <= 3000:
			_end_armed_at = -100000
			end_run_requested.emit()
			return
		_end_armed_at = Time.get_ticks_msec()
		_end_run.text = T.t("ft_end_run_sure")
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(_end_run): _end_run.text = T.t("ft_end_run")))
	row.add_child(_end_run)
	var close := Parts.close_button(func(): back_requested.emit(), T.t("close") if T.has("close") else "")
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.position = Vector2(-24 - close.size.x, 20)
	close.offset_left = -24.0 - 32.0
	close.offset_right = -24.0
	close.offset_top = 20.0
	close.offset_bottom = 52.0
	add_child(close)
	_tip_box = PanelContainer.new()
	_tip_box.add_theme_stylebox_override("panel", Kit.box("tooltip.rich"))
	_tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_box.visible = false
	add_child(_tip_box)
	_tip = RichTextLabel.new()
	_tip.bbcode_enabled = true
	_tip.fit_content = true
	_tip.scroll_active = false
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(380, 0)
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_font_size_override("normal_font_size", 15)
	_tip.add_theme_font_size_override("bold_font_size", 17)
	_tip.add_theme_color_override("default_color", INK)
	_tip_box.add_child(_tip)
	resized.connect(func(): if not _user_moved: fit_view())
	refresh()


func _label(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func refresh() -> void:
	if account == null: return
	if _keeper != null: _keeper.refresh()
	var locked := FT.run_locked(account)
	_lock.visible = locked
	_lock.get_parent().get_node("RunLockIcon").visible = locked
	_reset.visible = not locked
	_reset.disabled = locked
	if _end_run != null: _end_run.visible = locked and end_run_requested.get_connections().size() > 0
	_top.reset_size()
	if not _user_moved: fit_view()
	queue_redraw()


func focus_half(_which: String = "") -> void:
	fit_view()


## Whole tree on screen (the composition reads as one tree first; wheel zooms in for names).
func fit_view() -> void:
	if size.x <= 0.0: return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for n: Dictionary in FT.nodes():
		var p := Vector2(n.pos[0], n.pos[1])
		lo = lo.min(p)
		hi = hi.max(p)
	var span := (hi - lo) + Vector2(260, 260)
	var avail := size - Vector2(0, 116)
	_zoom = clampf(minf(avail.x / span.x, avail.y / span.y), 0.12, 1.2)
	_pan = Vector2(size.x * 0.5, 116.0 + avail.y * 0.5) - (lo + hi) * 0.5 * _zoom
	queue_redraw()


func _compute_depth() -> void:
	var adj: Dictionary = {}
	for n: Dictionary in FT.nodes():
		for e in n.get("edges", []):
			adj.get_or_add(str(n.id), []).append(str(e))
			adj.get_or_add(str(e), []).append(str(n.id))
	_depth = {"ROOT": 0}
	var q: Array = ["ROOT"]
	while not q.is_empty():
		var id: String = q.pop_front()
		for m in adj.get(id, []):
			if not _depth.has(m):
				_depth[m] = int(_depth[id]) + 1
				q.append(m)


func _to_screen(p: Vector2) -> Vector2:
	return _pan + p * _zoom


func _k() -> float:
	return clampf(_zoom * 2.0, 0.42, 1.35)


func _family(n: Dictionary) -> String:
	var u = n.get("unlock")
	if u is Dictionary and str(u.get("type", "")) == "rune_family": return str(u.value)
	var arm := str(n.get("arm", ""))
	return arm if FAMILY.has(arm) else ""


func _color(n: Dictionary) -> Color:
	var fam := _family(n)
	if fam != "": return FAMILY[fam]
	var arm := str(n.get("arm", ""))
	if arm.begins_with("axis_"):
		return {"axis_tick": FAMILY.poison, "axis_area": FAMILY.meteor, "axis_control": FAMILY.ice,
			"axis_conduct": FAMILY.electric, "axis_chain": FAMILY.light}.get(arm, REGION.rune_axis)
	return REGION.get(str(n.get("region", "")), NEUTRAL)


func _shape(n: Dictionary) -> String:
	var id := str(n.id)
	if id == "ROOT": return "trunk"
	var fam_unlock: bool = n.get("unlock") is Dictionary and str(n.unlock.get("type", "")) == "rune_family"
	if str(n.kind) == "root": return "knot" if fam_unlock else "mechanic"
	if str(n.kind) == "mechanic" and fam_unlock: return "rune_mech"
	return str(n.kind) if SIDE.has(str(n.kind)) else "small"


func _side(n: Dictionary) -> float:
	return float(SIDE[_shape(n)]) * _k()


## How far a rune family is grown (ranks bought in its own nodes) -> the knot's grade light 1..5.
func _family_grade(fam: String) -> int:
	var got := 0
	for n: Dictionary in FT.nodes():
		if _family(n) == fam and str(n.kind) not in ["root", "mechanic"]:
			got += FT.rank(account, str(n.id))
	return clampi(1 + got / 3, 1, 5)


func _icon_tex(spec: String, col: Color) -> Texture2D:
	var key := spec + "|" + col.to_html()
	if _tex.has(key): return _tex[key]
	var t: Texture2D = null
	var parts := spec.split(":")
	if parts.size() == 2:
		match parts[0]:
			"ability", "ui": t = Kit.icon_tight(parts[0], parts[1], col, 1)      # cropped: the canvas pad made them tiny
			"body": t = UISkin.tex("bodies/%s_g1" % parts[1])        # assets/ is not imported: the skin loads PNGs
	_tex[key] = t
	return t


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	var bg := Kit.tex("hudv3.faith_bg")
	if bg != null:                                    # Duet 13 Dec: `hudv3.faith_bg` (1280×720) behind the tree
		var kb := maxf(size.x / bg.get_width(), size.y / bg.get_height())
		var bs := bg.get_size() * kb
		draw_texture_rect(bg, Rect2((size - bs) * 0.5, bs), false)
	if account == null: return
	_draw_ground()
	var nodes: Array = FT.nodes()
	for n: Dictionary in nodes:
		for e in n.get("edges", []):
			var m := FT.node(str(e))
			if not m.is_empty(): _draw_branch(m, n)
	var font := get_theme_default_font()
	for n: Dictionary in nodes:
		_draw_node(n, font)


## Soil at the trunk: canopy above, roots below. A warm glow behind the canopy, a cool one among the roots.
func _draw_ground() -> void:
	var soil_y := _to_screen(Vector2(0, 70)).y
	RU.draw_soft_glow(self, _to_screen(Vector2(0, -700)), Vector2.ONE * 1700.0 * _zoom, GOLD, 0.06)
	RU.draw_soft_glow(self, _to_screen(Vector2(0, 900)), Vector2.ONE * 1500.0 * _zoom, Color("#5a8a9a"), 0.04)
	if soil_y < size.y:
		draw_rect(Rect2(0, maxf(0.0, soil_y), size.x, size.y - maxf(0.0, soil_y)), Color(SOIL, 0.85))
		draw_line(Vector2(0, soil_y), Vector2(size.x, soil_y), Color(SOIL_EDGE, 0.9), maxf(2.0, 4.0 * _k()))


func _bezier(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var dy := b.y - a.y
	if absf(dy) < 30.0:
		pts.append(a)
		pts.append(b)
		return pts
	# grow vertically out of the parent, sweep, and arrive at the child along its growth direction
	var c1 := a + Vector2(0.0, dy * 0.55)
	var c2 := b - Vector2(0.0, dy * 0.30)
	for i in 21:
		var t := float(i) / 20.0
		var u := 1.0 - t
		pts.append(a * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + b * t * t * t)
	return pts


func _draw_branch(parent: Dictionary, child: Dictionary) -> void:
	var a := _to_screen(Vector2(parent.pos[0], parent.pos[1]))
	var b := _to_screen(Vector2(child.pos[0], child.pos[1]))
	if (a.x < -200 and b.x < -200) or (a.x > size.x + 200 and b.x > size.x + 200): return
	if (a.y < -200 and b.y < -200) or (a.y > size.y + 200 and b.y > size.y + 200): return
	var pid := str(parent.id)
	var cid := str(child.id)
	var d := float(maxi(int(_depth.get(cid, 6)), int(_depth.get(pid, 6))))
	var w := lerpf(16.0, 5.0, clampf((d - 1.0) / 5.0, 0.0, 1.0)) * _k()
	var pts := _bezier(a, b)
	var p_own := FT.owned(account, pid)
	var c_own := FT.owned(account, cid)
	var edge_state := "owned" if p_own and c_own else ("available" if (p_own and FT.can_buy(account, cid) == "") or (c_own and FT.can_buy(account, pid) == "") else "locked")
	var edge := Kit.tex("hudv3.faith_edge", edge_state)
	if edge != null:                                  # Duet 13 Dec: `hudv3.faith_edge` (32×12) tiled along the branch
		var kk := maxf(0.5, w / 12.0)
		for i in range(1, pts.size()):
			var seg: Vector2 = pts[i] - pts[i - 1]
			var ln := seg.length()
			if ln < 0.5: continue
			draw_set_transform(pts[i - 1], seg.angle(), Vector2(kk, kk))
			draw_texture_rect(edge, Rect2(0.0, -6.0, ln / kk + 1.0, 12.0), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	draw_polyline(pts, BARK_EDGE, w + 4.0 * _k(), true)
	draw_polyline(pts, BARK_LIT if p_own or c_own else BARK, w, true)
	if p_own and c_own:
		draw_polyline(pts, Color(GOLD, 0.16), w * 1.9, true)
		draw_polyline(pts, GOLD, maxf(2.0, w * 0.5), true)
	elif (p_own and FT.can_buy(account, cid) == "") or (c_own and FT.can_buy(account, pid) == ""):
		draw_polyline(pts, Color(SAP, 0.55), maxf(1.5, w * 0.28), true)


func _draw_node(n: Dictionary, font: Font) -> void:
	var id := str(n.id)
	var p := _to_screen(Vector2(n.pos[0], n.pos[1]))
	var s := _side(n)
	if p.x < -s or p.y < -s or p.x > size.x + s or p.y > size.y + s: return
	var rect := Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s))
	var owned := FT.owned(account, id)
	var buyable := FT.can_buy(account, id) == ""
	var reach := owned or FT.reachable(account, id)
	var col := _color(n)
	var hov := 1.0 if id == _hover else 0.0
	var shape := _shape(n)
	var ranks_n := int(n.get("ranks", 1))
	if DUET_NODE.has(shape):
		# Duet 13 Dec (docs/reports/duet_requests_2026-12-13/faith_tree): the carved stone with its own glow,
		# `hudv3.faith_node` <shape>_<locked|available|owned|maxed>; the icon stays on top
		var state := "maxed" if owned and FT.rank(account, id) >= ranks_n else ("owned" if owned else ("available" if buyable or reach else "locked"))
		var part := Kit.tex("hudv3.faith_node", "%s_%s" % [DUET_NODE[shape], state])
		if part != null:
			var cs := part.get_size() * _k()
			draw_texture_rect(part, Rect2(p - cs * 0.5, cs), false, Color(1, 1, 1, 1) if hov < 0.5 else Color(1.12, 1.12, 1.12))
			_draw_node_icon(n, p, s, shape, owned, reach, col)
			if ranks_n > 1:
				_draw_rank_beads(p, s, FT.rank(account, id), ranks_n, reach)
			return
	_draw_backplate(n, p, s, shape, owned, reach, col)
	if owned:
		RU.draw_soft_glow(self, p, Vector2.ONE * s * 1.25, GOLD, 0.22)
	elif buyable:
		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.004)
		RU.draw_soft_glow(self, p, Vector2.ONE * s * 1.15, SAP, 0.10 + 0.10 * pulse)
	match shape:
		"trunk":
			_draw_stone(p, s, GOLD.lightened(0.2), true, hov, true)
			# the centre's sigil: an eight-ray gold star carved straight into the stone (no emblem frame inside)
			var rays := PackedVector2Array()
			for k in 16:
				var rad := s * (0.30 if k % 2 == 0 else 0.11)
				rays.append(p + Vector2.from_angle(-PI * 0.5 + k * PI / 8.0) * rad)
			draw_colored_polygon(rays, GOLD)
			draw_polyline(rays + PackedVector2Array([rays[0]]), BARK_EDGE, maxf(1.0, 1.5 * _k()), true)
		"knot", "rune_mech":
			var fam := _family(n)
			var g := _family_grade(fam) if owned else 1
			RI.draw_rune_socket(self, rect, {"rune": fam, "grade": g}, not owned, hov, RI.RUNE_ICON_RATIO, false)
		_:
			# ONE stone: plate + rim; owned stones are warm and gold-rimmed, reachable ones lit, the rest dark
			var rim := GOLD if owned else (RIM.lightened(0.25) if reach else RIM.darkened(0.25))
			if shape == "notable" and not owned: rim = rim.lerp(GOLD, 0.35)
			_draw_stone(p, s, rim, owned, hov, shape == "notable" or shape == "keystone")
			var icol := col if owned else (col.lerp(NEUTRAL, 0.45) if reach else NEUTRAL.darkened(0.45))
			var tex := _icon_tex(str(n.get("icon", "ui:gear")), icol)
			if tex != null:
				var ir := s * (0.84 if str(n.get("icon", "")).begins_with("body:") else 0.5)
				var mod := Color.WHITE                 # body renders are full colour: dim them while not owned
				if str(n.get("icon", "")).begins_with("body:") and not owned: mod = Color(0.55, 0.55, 0.6, 0.9 if reach else 0.6)
				var tsz := tex.get_size()
				var fit := Vector2(ir, ir) if tsz.x <= 0.0 else (Vector2(ir, ir * tsz.y / tsz.x) if tsz.x >= tsz.y else Vector2(ir * tsz.x / tsz.y, ir))
				draw_texture_rect(tex, Rect2(p - fit * 0.5, fit), false, mod)
			if shape == "mechanic":                 # a sap-cyan gem at the top face, inside the border
				var q := p + Vector2(0, -s * 0.40)
				var gm := maxf(3.0, 4.4 * _k())
				draw_colored_polygon(PackedVector2Array([q + Vector2(0, -gm), q + Vector2(gm, 0), q + Vector2(0, gm), q + Vector2(-gm, 0)]),
					GEM if owned or reach else Color(GEM, 0.4))
	# state rim: buyable -> pulsing sap ring on the stone's own edge (not a second frame)
	if buyable:
		var pulse := 0.6 + 0.4 * sin(float(Time.get_ticks_msec()) * 0.005)
		var oct := Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s))
		RU.draw_oct_poly(self, oct, oct.size.x * 0.29, Color(0, 0, 0, 0), Color(SAP, 0.55 + 0.4 * pulse), maxf(1.5, 2.4 * _k()))
	# ranks (user 9 Dec: "0/5 looks bad — beads should gather around it"): one bead per rank on an arc under the
	# stone, gold once bought — the game's grade-bead language
	var ranks := int(n.get("ranks", 1))
	if ranks > 1:
		_draw_rank_beads(p, s, FT.rank(account, id), ranks, reach)


## Rank beads: small cut diamonds on an arc hugging the stone's lower faces, filled left to right.
func _draw_rank_beads(p: Vector2, s: float, got: int, ranks: int, reach: bool) -> void:
	var bs := maxf(3.6, 6.2 * _k())
	var rad := s * 0.5 + bs * 1.9
	var step := deg_to_rad(clampf(150.0 / float(ranks), 22.0, 32.0))
	var pip_empty := Kit.tex("hudv3.faith_rank", "empty")
	if pip_empty != null:                             # Duet 13 Dec: `hudv3.faith_rank` empty / filled / max (10×10)
		var ps := Vector2(10, 10) * maxf(0.8, _k() * 1.2)
		for i in ranks:
			var ang := PI * 0.5 + (float(ranks - 1) * 0.5 - float(i)) * step
			var q := p + Vector2.from_angle(ang) * rad
			var st := "max" if got >= ranks else ("filled" if i < got else "empty")
			draw_texture_rect(Kit.tex("hudv3.faith_rank", st), Rect2(q - ps * 0.5, ps), false, Color.WHITE if reach or i < got else Color(1, 1, 1, 0.6))
		return
	for i in ranks:
		var ang := PI * 0.5 + (float(ranks - 1) * 0.5 - float(i)) * step
		var q := p + Vector2.from_angle(ang) * rad
		var dia := PackedVector2Array([q + Vector2(0, -bs * 1.3), q + Vector2(bs, 0), q + Vector2(0, bs * 1.3), q + Vector2(-bs, 0)])
		var outer := PackedVector2Array()
		for v in dia: outer.append(q + (v - q) * 1.35)
		draw_colored_polygon(outer, BARK_EDGE)
		if i < got:
			RU.draw_soft_glow(self, q, Vector2.ONE * bs * 4.0, GOLD, 0.30)
			draw_colored_polygon(dia, GOLD)
			draw_colored_polygon(PackedVector2Array([q + Vector2(0, -bs * 1.3), q + Vector2(bs * 0.5, -bs * 0.3), q, q + Vector2(-bs * 0.5, -bs * 0.3)]), Color("#fff1c2"))
		else:
			draw_colored_polygon(dia, Color("#1d2029"))
			draw_polyline(dia + PackedVector2Array([dia[0]]), Color(RIM, 0.95) if reach else Color(RIM, 0.5), maxf(1.0, 1.4 * _k()), true)


func _draw_node_icon(n: Dictionary, p: Vector2, s: float, shape: String, owned: bool, reach: bool, col: Color) -> void:
	if shape == "trunk":                              # the centre's eight-ray gold star on the Duet trunk stone
		var rays := PackedVector2Array()
		for k in 16:
			var rad := s * (0.30 if k % 2 == 0 else 0.11)
			rays.append(p + Vector2.from_angle(-PI * 0.5 + k * PI / 8.0) * rad)
		draw_colored_polygon(rays, GOLD)
		draw_polyline(rays + PackedVector2Array([rays[0]]), BARK_EDGE, maxf(1.0, 1.5 * _k()), true)
		return
	var icol := col if owned else (col.lerp(NEUTRAL, 0.45) if reach else NEUTRAL.darkened(0.45))
	var tex := _icon_tex(str(n.get("icon", "ui:gear")), icol)
	if tex == null:
		return
	var ir := s * (0.84 if str(n.get("icon", "")).begins_with("body:") else 0.5)
	var mod := Color.WHITE
	if str(n.get("icon", "")).begins_with("body:") and not owned: mod = Color(0.55, 0.55, 0.6, 0.9 if reach else 0.6)
	var tsz := tex.get_size()
	var fit := Vector2(ir, ir) if tsz.x <= 0.0 else (Vector2(ir, ir * tsz.y / tsz.x) if tsz.x >= tsz.y else Vector2(ir * tsz.x / tsz.y, ir))
	draw_texture_rect(tex, Rect2(p - fit * 0.5, fit), false, mod)


## J6 (user 9 Dec: "important nodes should look cooler — maybe a glow behind"): keystones sit on a radiant eight-point
## star in their region's colour with a wide halo; notables on a four-point star; mechanics on a cyan glow. The light
## is faint while locked, full once reachable and gold (breathing) once owned.
func _draw_backplate(n: Dictionary, p: Vector2, s: float, shape: String, owned: bool, reach: bool, col: Color) -> void:
	if shape not in ["keystone", "notable", "mechanic"]: return
	var breathe := 0.85 + 0.15 * sin(float(Time.get_ticks_msec()) * 0.0025 + float(p.x) * 0.01)
	var glow_col := GOLD if owned else col
	var a := (0.38 * breathe) if owned else (0.26 if reach else 0.15)
	if shape == "mechanic":
		RU.draw_soft_glow(self, p, Vector2.ONE * s * 2.0, GEM if not owned else GOLD, a)
		return
	RU.draw_soft_glow(self, p, Vector2.ONE * s * (2.8 if shape == "keystone" else 2.0), glow_col, a)
	var points := 8 if shape == "keystone" else 4
	var outer := s * (0.86 if shape == "keystone" else 0.74)
	var valley := s * (0.50 if shape == "keystone" else 0.46)
	var star := PackedVector2Array()
	var off := PI / float(points)
	for k in points * 2:
		var r := outer if k % 2 == 0 else valley
		star.append(p + Vector2.from_angle(-PI * 0.5 + off * (1 if points == 4 else 0) + k * PI / float(points)) * r)
	draw_colored_polygon(star, BARK_EDGE)
	var face := PackedVector2Array()
	for v in star: face.append(p + (v - p) * 0.9)
	draw_colored_polygon(face, (Color("#3b3326") if owned else STONE.lerp(col, 0.12 if reach else 0.05)))
	var edge := GOLD if owned else (col.lerp(GOLD, 0.25) if reach else col.darkened(0.45))
	draw_polyline(face + PackedVector2Array([face[0]]), Color(edge, 0.95 if owned or reach else 0.6), maxf(1.2, 2.0 * _k()), true)


## One carved octagonal stone: dark bevel edge, plate, rim; `thick` doubles the rim for notable / keystone stones.
func _draw_stone(p: Vector2, s: float, rim: Color, warm: bool, hov: float, thick := false) -> void:
	var r := Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s))
	var c := r.size.x * 0.29
	RU.draw_oct_poly(self, r.grow(2.0 * _k()), (r.size.x + 4.0 * _k()) * 0.29, BARK_EDGE)
	RU.draw_oct_poly(self, r, c, (STONE_LIT if warm else STONE).lightened(0.08 * hov))
	var inner := r.grow(-s * 0.12)
	RU.draw_oct_poly(self, inner, inner.size.x * 0.29, Color(1, 1, 1, 0.035))   # soft top light, not a second frame
	RU.draw_oct_poly(self, r, c, Color(0, 0, 0, 0), rim, maxf(1.5, (3.2 if thick else 2.0) * _k()))


func _name(n: Dictionary) -> String:
	var key := str(n.get("name_key", ""))
	if key != "" and T.has(key): return T.t(key)
	return str(n.id).replace("_", " ").capitalize()


func _hit(sp: Vector2) -> String:
	for n: Dictionary in FT.nodes():
		var p := _to_screen(Vector2(n.pos[0], n.pos[1]))
		if p.distance_to(sp) <= _side(n) * 0.5 + 3.0: return str(n.id)
	return ""


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var old := _zoom
			_zoom = clampf(_zoom * (1.12 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12), 0.12, 1.2)
			_pan = ev.position - (ev.position - _pan) * (_zoom / old)
			_user_moved = true
			queue_redraw()
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_drag = true
				_dragged = false
			else:
				if not _dragged:
					var id := _hit(ev.position)
					if id != "" and FT.buy(account, id): _after()
				_drag = false
	elif ev is InputEventMouseMotion:
		if _drag and ev.relative.length() > 0.0:
			_pan += ev.relative
			_dragged = _dragged or ev.relative.length() > 2.0
			_user_moved = true
			queue_redraw()
		var id := _hit(ev.position)
		if id != _hover:
			_hover = id
			queue_redraw()
		_show_tip(id, ev.position)


func _process(_dt: float) -> void:
	if visible and account != null: queue_redraw()        # buyable stones pulse


func _show_tip(id: String, at: Vector2) -> void:
	if id == "":
		_tip_box.visible = false
		return
	var n := FT.node(id)
	var r := FT.rank(account, id)
	var col := _color(n)
	var out := "[b][color=#%s]%s[/color][/b]" % [col.lightened(0.2).to_html(false), _name(n)]
	var kind_key := "ft_kind_" + str(n.kind)
	if T.has(kind_key): out += "  [color=#%s]%s[/color]" % [INK_DIM.to_html(false), T.t(kind_key)]
	var desc_key := "ft_%s_desc" % id
	if T.has(desc_key): out += "\n" + T.t(desc_key, FT.description_values(n))
	# user 14 Dec: no "Grade 0/5 · now · next" line — the dots show the grade, the description says what each adds.
	var cost := FT.next_cost(id, r)
	if cost > 0:
		out += "\n" + T.t("ft_cost", {"n": cost}) + (("  " + T.t("ft_mechanic_cost")) if str(n.kind) == "mechanic" else "")
	var why := FT.can_buy(account, id)
	if why == "ft_unreachable":
		var names: Array = []
		for e in n.get("edges", []):
			names.append(_name(FT.node(str(e))))
		out += "\n[color=#%s]%s[/color]" % [SAP.to_html(false), T.t("ft_need_parent", {"names": ", ".join(names)})]
	elif why != "" and why != "ft_maxed":
		out += "\n[color=#%s]%s[/color]" % [SAP.to_html(false), T.t(why) if T.has(why) else why]
	_tip.text = Keywords.format(out)
	_tip_box.reset_size()
	_tip_box.position = (at + Vector2(18, 18)).min(size - _tip_box.size - Vector2(8, 8))
	_tip_box.visible = true


func _after() -> void:
	refresh()
	changed.emit()
