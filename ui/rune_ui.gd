extends RefCounted
## Shared Rune Language (Rün Dili) UI component builders backed directly by the 438 exported Penpot textures
## in assets/ui/rune/ plus crisp vector rune staves from sigils_v1.py / meta_section.py / web_section.py.
## Every screen in the game shares this one scale, palette, typography, and component language.

const Assets := preload("res://scripts/runtime_assets.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const Prim := preload("res://ui/ui_primitives.gd")

# Authoritative 1920x1080 scale constants (kit_v1.py / hud_v3_section.py / summary_r8_3_olcek_lejant.png)
const TOP := 16.0
const EDGE := 24.0
const BAR_H := 44.0
const BAR_D := 6.0
const PANEL_TOP := 112.0   # HUD v3: see style_v8.PANEL_TOP
const RP_W := 472.0
const RP_PAD := 23.0          # rim 12 + pad 11 -> inner width 426 = 8*48 + 7*6
const RP_IW := 426.0
const CELL := 48.0
const CGAP := 6.0
const BL_W := 383.0
const BL_H := 312.0
## User 2026-11-22: the bottom-left camp / enemy inspector took too much room ("smaller, not more compact") — it was
## a 456×372 layout drawn at 0.84. 29 Nov ("scale is always 1:1"): it is laid out natively at 383×312, scale 1.
const BL_SCALE := 1.0
## Measured opaque stone-rim insets (left, top, right, bottom in 1x design px inside control rect)
## Directly measured from assets/ui/rune/panel__*.png (bottom includes 3D stone depth lip!).
const PANEL_RIM := {
	"hud": Vector4(12, 12, 12, 24),
	"plaque": Vector4(10, 7, 10, 7),
}
const BTN_H := 40.0
const CARD_W := 100.0
const CARD_H := 150.0

# Rune Language palette
const FIELD := Color("#242636")
const FIELD_LIT := Color("#2D3044")
const FIELD_ALT := Color("#27293B")
const WELL := Color("#1B1D2A")
const GROOVE := Color("#141520")
const RULE_HI := Color("#4A4655")
const RUNE := Color("#7FE3F0")
const GOLD := Color("#F2C14E")
const GOLD_HI := Color("#FFD86B")
const GOLD_DIM := Color("#8C6F30")
const INK := Color("#ECE6D6")
const TEXT_DIM := Color("#B9B2C4")
const TEXT_MUTED := Color("#8C8590")
const GOOD := Color("#8ED45E")
const BAD := Color("#F06A5A")
const POOR_BG := Color("#4A2026")
const CARVED := Color("#26222C")

const SIGIL_PATHS := Prim.SIGIL_PATHS
const FRIEZE_NAMES := Prim.FRIEZE_NAMES

## Global accessibility preference mirrored from game.settings["reduced_motion"].
## Synced with ui/ui_primitives.gd so low-level button/nudge helpers share the single flag.
static var reduced_motion: bool:
	get:
		return Prim.reduced_motion
	set(v):
		Prim.reduced_motion = v


static func normalize_sigil(key: String) -> String:
	return Prim.normalize_sigil(key)


static func oct_points(r: Rect2, c: float) -> PackedVector2Array:
	return Prim.oct_points(r, c)


static func draw_oct_poly(ci: CanvasItem, r: Rect2, c: float, fill: Color, stroke := Color(0, 0, 0, 0), sw := 1.0) -> void:
	Prim.draw_oct_poly(ci, r, c, fill, stroke, sw)


static func draw_sigil(ci: CanvasItem, name: String, pos: Vector2, sz: float, col: Color, lip_col := Color(0, 0, 0, 0), line_w := 2.6, glow_col := Color(0, 0, 0, 0)) -> void:
	Prim.draw_sigil(ci, name, pos, sz, col, lip_col, line_w, glow_col)


static func rs_draw_sigil(rid: RID, name: String, pos: Vector2, sz: float, col: Color, lip_col := Color(0, 0, 0, 0), line_w := 2.8, glow_col := Color(0, 0, 0, 0)) -> void:
	Prim.rs_draw_sigil(rid, name, pos, sz, col, lip_col, line_w, glow_col)


static func sigil_icon(name: String, sz := 20.0, col := INK, lip := GROOVE, sw := 2.6) -> Control:
	var k := Prim.normalize_sigil(name)
	if k != "":
		return Prim.SigilIconControl.new(k, sz, col, lip, sw)
	var tr := tex_rect(name, Vector2(sz, sz))
	tr.modulate = col
	return tr


## Real font-measured multiline height including Godot Label line_spacing (prevents ScrollContainer overflow bugs).
static func text_height(label: Label, width: float) -> float:
	if label == null or label.text.is_empty():
		return 0.0
	var font: Font = label.get_theme_font("font")
	var fs: int = label.get_theme_font_size("font_size")
	var w := maxf(1.0, width)
	var raw_h: float = font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
	var ls: float = float(maxi(3, label.get_theme_constant("line_spacing")))
	# Estimate wrapped line count conservatively per explicit paragraph
	var line_h: float = maxf(1.0, font.get_height(fs))
	var approx_lines: int = maxi(1, int(ceil(raw_h / line_h)))
	var explicit_breaks: int = label.text.count("\n")
	var total_lines: int = maxi(approx_lines, explicit_breaks + 1)
	return ceilf(raw_h + float(maxi(0, total_lines - 1)) * ls)


## Word-wrap text accurately against the real font and pixel width (zero blind ellipsis truncation).
static func wrap_lines(text: String, font: Font, font_size: int, max_w: float, max_lines := 2) -> Array[String]:
	var words := text.split(" ", false)
	var out: Array[String] = []
	var cur := ""
	for w in words:
		var cand := w if cur == "" else (cur + " " + w)
		if font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_w or cur == "":
			cur = cand
		else:
			out.append(cur)
			cur = w
			if out.size() >= max_lines - 1:
				break
	# Collect any leftover words onto the final line cleanly
	if out.size() < max_lines:
		var consumed := 0
		for ln in out:
			consumed += ln.split(" ", false).size()
		var rest := " ".join(words.slice(consumed))
		if rest != "":
			out.append(rest)
	return out


static func soft_glow_tex() -> Texture2D:
	return Prim.soft_glow_tex()


static func draw_soft_glow(ci: CanvasItem, center: Vector2, radius: Vector2, col: Color, strength := 0.14) -> void:
	Prim.draw_soft_glow(ci, center, radius, col, strength)


static func has_rune_tex(slug: String) -> bool:
	return Assets.exists("res://assets/ui/rune/%s.png" % slug)


static func rtex(slug: String) -> Texture2D:
	return UISkin.tex("rune/" + slug)


static func upper_tr(s: String) -> String:
	if T.lang != "tr":
		return s.to_upper()
	return s.replace("i", "İ").replace("ı", "I").replace("ğ", "Ğ").replace("ü", "Ü").replace("ş", "Ş").replace("ö", "Ö").replace("ç", "Ç").to_upper()


static func flat_box(bg: Color, border := Color(0, 0, 0, 0), radius := 6, pad := Vector4(10, 6, 10, 6), bw := 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	if border.a > 0.01:
		sb.border_color = border
		sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


static func tex_rect(key: String, sz: Vector2, keep_aspect := true) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = UISkin.tex(key)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep_aspect else TextureRect.STRETCH_SCALE
	tr.custom_minimum_size = sz
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Carved section header (kit_v1.py:section_head): dark rune socket (22x22) + crisp vector cyan stave +
## Cinzel 17 title + engraved groove/lip rule + diamond + optional right count (13px).
class SectionHeadControl extends Control:
	var title_text := ""
	var count_text := ""
	var glyph_key := "prism"
	var font_sz := 16

	func _init(t := "", c := "", g := "prism", fs := 16) -> void:
		title_text = t
		count_text = c
		glyph_key = g
		font_sz = fs
		custom_minimum_size = Vector2(120, 22)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(t: String, c := "") -> void:
		if title_text != t or count_text != c:
			title_text = t
			count_text = c
			queue_redraw()

	func _draw() -> void:
		var ru := preload("res://ui/rune_ui.gd")
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		# Chamfered dark rune socket (22x22)
		ru.draw_oct_poly(self, Rect2(0, cy - 11.0, 22.0, 22.0), 5.0, Color("#141520"))
		ru.draw_oct_poly(self, Rect2(1.5, cy - 9.5, 19.0, 19.0), 4.0, Color("#1B1D2A"))
		var sk := ru.normalize_sigil(glyph_key)
		if sk != "":
			ru.draw_sigil(self, sk, Vector2(3.5, cy - 7.5), 15.0, Color("#7FE3F0"), Color("#141520"), 2.8)
		else:
			draw_texture_rect(UISkin.tex(glyph_key), Rect2(3.5, cy - 7.5, 15.0, 15.0), false, Color("#7FE3F0"))
		var f := S.font("head")
		var disp := ru.upper_tr(title_text)
		var tw := f.get_string_size(disp, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var baseline := cy + (f.get_ascent(font_sz) - f.get_descent(font_sz)) * 0.5
		draw_string_outline(f, Vector2(30, baseline), disp, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, 3, Color(0.05, 0.05, 0.08, 0.85))
		draw_string(f, Vector2(30, baseline), disp, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color("#ECE6D6"))
		var cw := 0.0
		if count_text != "":
			var fc := S.font("bold")
			cw = fc.get_string_size(count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var cb := cy + (fc.get_ascent(13) - fc.get_descent(13)) * 0.5
			draw_string(fc, Vector2(w - cw, cb), count_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#B9B2C4"))
		var r0 := 30.0 + tw + 10.0
		var r1 := w - (cw + 12.0 if count_text != "" else 4.0)
		if r1 - r0 > 18.0:
			draw_line(Vector2(r0, cy), Vector2(r1 - 8.0, cy), Color("#141520"), 2.0)
			draw_line(Vector2(r0, cy + 1.5), Vector2(r1 - 8.0, cy + 1.5), Color("#4A4655"), 1.0)
			var dx := r1 - 4.0
			draw_colored_polygon(PackedVector2Array([Vector2(dx, cy - 4.0), Vector2(dx + 4.0, cy), Vector2(dx, cy + 4.0), Vector2(dx - 4.0, cy)]), Color("#5A5768"))


static func section_head(title: String, count := "", glyph := "prism", font_size := 17) -> SectionHeadControl:
	return SectionHeadControl.new(title, count, glyph, font_size)


## Carved stone lintel header overlapping a panel's top edge (RUNECRAFT, HESAP VE PROFİL, LÜTUF AĞACI).
## Uses exact 9-slice margins (68, 18, 68, 24) keeping both carved end runes and cyan diamonds 100% unstretched.
static func lintel(title: String, width := 384.0, height := 44.0, font_size := 22) -> Control:
	var disp := upper_tr(title)
	var f := S.font("head")
	var tw := f.get_string_size(disp, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var final_w := maxf(width, ceilf(tw) + 156.0)
	var holder := Panel.new()
	holder.custom_minimum_size = Vector2(final_w, height)
	holder.size = Vector2(final_w, height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = preload("res://ui/tex_box.gd").new().setup(rtex("panel__header-band"), Vector4(68, 18, 68, 24), Vector4(68, 4, 68, 6))
	sb.expand = Vector4(8, 8, 8, 8)
	sb.tile_center_x = true
	sb.clean_top_u = Vector2(520, 584)
	holder.add_theme_stylebox_override("panel", sb)
	var lbl := S.label(disp, font_size, CARVED, "head")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.offset_left = 64
	lbl.offset_right = -64
	lbl.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.38))
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	holder.add_child(lbl)
	return holder


## Every title plate is drawn exactly this tall (user 2026-11-27 "başlık sıkıştırılmış", 29 Nov "scale 1:1");
## callers place it and may widen it (it tiles), never resize its height.
const BANNER_H := 36.0   # HUD v3 (30 Nov): the in-panel title height (hudv3_parts.title), never resized


## Title plate for run end / rewards (gold = victory, red = defeat).
static func title_banner(title: String, kind := "defeat", width := 520.0, _height := BANNER_H) -> Control:
	## HUD v3 (user 29 Nov: "scale is always 1:1"): every title is the native 44 px factory lintel — gold for a
	## victory, red for a defeat. The old Penpot banner was resampled to each caller's height; `_height` is ignored.
	## 30 Nov (user: the plate read cheap, titles too big): the title sits inside the panel, in the channel's gap.
	return preload("res://ui/hudv3_parts.gd").title(title, "gold" if kind == "victory" else "red")


## Stat number box using data__number-box__accent / neutral / muted with unstretched chamfered corners.
static func number_box(value: String, label_text: String, tone := "neutral", sz := Vector2(150, 86)) -> Control:
	var holder := Panel.new()
	holder.custom_minimum_size = sz
	holder.size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = preload("res://ui/tex_box.gd").new().setup(rtex("data__number-box__" + tone), Vector4(20, 20, 20, 24), Vector4(10, 8, 10, 8))
	sb.expand = Vector4(6, 6, 6, 6)
	sb.tile_edges_x = true
	holder.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(v)
	var val_col := GOLD if tone == "accent" else (INK if tone == "neutral" else TEXT_DIM)
	var vl := S.label(value, 28, val_col, "bold")
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(vl)
	var ll := S.label(label_text, 13, TEXT_DIM, "medium")
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ll)
	return holder


## Segmented progress bar (Account, Grace detail, Damage panel) with smooth live fill transitions.
class SegmentedBar extends Control:
	var ratio := 0.0:
		set(v):
			ratio = clampf(v, 0.0, 1.0)
			if not _initialized:
				_display_ratio = ratio
				_initialized = true
				queue_redraw()
			elif absf(_display_ratio - ratio) > 0.002:
				set_process(true)
			else:
				_display_ratio = ratio
				queue_redraw()
	var _display_ratio := 0.0
	var _initialized := false
	var fill_color := Color("#F2C14E")
	var segments := 8

	func _init(r := 0.0, col := Color("#F2C14E"), segs := 8, sz := Vector2(180, 14)) -> void:
		_display_ratio = clampf(r, 0.0, 1.0)
		_initialized = true
		ratio = _display_ratio
		fill_color = col
		segments = maxi(1, segs)
		custom_minimum_size = sz
		size = sz
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func _process(dt: float) -> void:
		if preload("res://ui/rune_ui.gd").reduced_motion:
			_display_ratio = ratio
			set_process(false)
			queue_redraw()
			return
		_display_ratio = lerpf(_display_ratio, ratio, clampf(dt * 12.0, 0.0, 1.0))
		if absf(_display_ratio - ratio) <= 0.002:
			_display_ratio = ratio
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#141520"))
		var inner := r.grow(-2.0)
		draw_rect(inner, Color("#1B1D2A"))
		var fw := inner.size.x * _display_ratio
		if fw > 1.0:
			draw_rect(Rect2(inner.position, Vector2(fw, inner.size.y)), fill_color)
			draw_rect(Rect2(inner.position, Vector2(fw, maxf(2.0, inner.size.y * 0.28))), fill_color.lightened(0.28))
		if segments > 1:
			var step := inner.size.x / float(segments)
			for i in range(1, segments):
				var x := roundf(inner.position.x + step * i)
				draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color("#141520"), 2.0)


static func segmented_bar(ratio: float, col := GOLD, segs := 8, sz := Vector2(180, 14)) -> SegmentedBar:
	return SegmentedBar.new(ratio, col, segs, sz)


static func attach_button_fx(b: Button, allow_scale := true) -> void:
	Prim.attach_button_fx(b, allow_scale)


static func nudge_invalid(c: Control, amp := 3.5) -> void:
	Prim.nudge_invalid(c, amp)


## Square icon button backed by assets/ui/rune/button__<family>__<state>.png
## Exact 1:1 Penpot proportions: 8px shadow pad + 44/40px stone face + 5px 3D bottom stone depth (expand bottom=13).
static func icon_button(family: String, sz := Vector2(44, 44), cb := Callable(), tooltip := "") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.size = sz
	b.tooltip_text = tooltip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var mapped: String = {"hover_pressed": "pressed"}.get(st, st)
		var slug := "button__%s__%s" % [family, mapped]
		if not has_rune_tex(slug):
			slug = "button__%s__normal" % family
		var sb := StyleBoxTexture.new()
		sb.texture = rtex(slug)
		sb.expand_margin_left = 8
		sb.expand_margin_top = 8
		sb.expand_margin_right = 8
		sb.expand_margin_bottom = 13
		b.add_theme_stylebox_override(st, sb)
	attach_button_fx(b)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## Square stone button with crisp vector glyph centered inside (e.g. +, -, fit, pen, plus).
static func glyph_button(glyph_name: String, kind := "stone", sz := Vector2(44, 40), cb := Callable(), tooltip := "", glyph_col := Color(0, 0, 0, 0)) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.size = sz
	b.tooltip_text = tooltip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	V8.skin_button(b, kind)
	b.text = ""
	var col := glyph_col
	if col.a < 0.01:
		col = Color("#3A240A") if kind == "gold" else (Color("#FFF1E6") if kind == "danger" else CARVED)
	var lip := Color(1, 1, 1, 0.45) if kind == "stone" else Color("#141520")
	var ic := sigil_icon(glyph_name, minf(sz.x, sz.y) * 0.54, col, lip, 2.8)
	ic.set_anchors_preset(Control.PRESET_CENTER)
	ic.offset_left = -ic.custom_minimum_size.x * 0.5
	ic.offset_right = ic.custom_minimum_size.x * 0.5
	ic.offset_top = -ic.custom_minimum_size.y * 0.5
	ic.offset_bottom = ic.custom_minimum_size.y * 0.5
	b.add_child(ic)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## Speed button backed directly by assets/ui/rune/button__speed-<kind>__<state>.png
## Crops the 8px@1x (16px@2x) outer shadow pad cleanly via region_rect and uses zero expand_margin
## so speed keys NEVER bleed above, below, or past the right bevel of WavePlaque.
static func skin_speed_button(b: Button, kind: String, active := false) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.text = ""
	b.icon = null
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var suffix: String = "on" if active else ({"hover_pressed": "pressed", "disabled": "normal"}.get(st, st))
		var slug := "button__speed-%s__%s" % [kind, suffix]
		if not has_rune_tex(slug):
			slug = "button__speed-%s__normal" % kind
		var sb := StyleBoxTexture.new()
		sb.texture = rtex(slug)
		sb.region_rect = Rect2(16, 16, 80, 90)
		b.add_theme_stylebox_override(st, sb)
	attach_button_fx(b, false)


## Reusable recessed cost pill component (shared by CRAFT, RECRUIT, combine drag-hint, etc.).
static func make_cost_pill(cost_text: String, icon_key: String, tone := "gold") -> PanelContainer:
	var pill := PanelContainer.new()
	pill.name = "CostPill"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.custom_minimum_size = Vector2(72, 28)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 6)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(ph)
	if icon_key != "":
		var ic := tex_rect(icon_key, Vector2(18, 18))
		ic.name = "CostIcon"
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ph.add_child(ic)
	var cl := S.label(cost_text, 15, Color("#FFF0B8"), "bold")
	cl.name = "CostLabel"
	cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	ph.add_child(cl)
	style_cost_pill(pill, tone)
	return pill


static func style_cost_pill(pill: PanelContainer, tone := "gold") -> void:
	var bg := Color("#4A2F0C")
	var border := Color("#F2C14E", 0.55)
	var ink := Color("#FFF0B8")
	match tone:
		"unaffordable":
			bg = Color("#5A1C24")
			border = Color("#E05A68")
			ink = Color("#FFB8C0")
		"disabled":
			bg = Color("#23273A")
			border = Color("#5B6380")
			ink = Color("#C8E6FF")
		"stone", "mana":
			bg = Color("#1B2133")
			border = Color("#6FC3E8", 0.72)
			ink = Color("#CFEFFF")
	pill.add_theme_stylebox_override("panel", flat_box(bg, border, 6, Vector4(10, 3, 10, 3), 1))
	var cl: Label = pill.find_child("CostLabel", true, false)
	if cl != null:
		cl.add_theme_color_override("font_color", ink)


## Styled Rune Language button with recessed right cost well (kit_v1.py:price_button — ÜRET, KATIL, +1 PUAN, AÇ).
static func action_cost_button(label_text: String, cost_text: String, icon_key: String, kind := "gold", sz := Vector2(232, 40), cb := Callable()) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.size = sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	V8.skin_button(b, kind)
	b.text = ""
	var hb := HBoxContainer.new()
	hb.name = "CostLayout"
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 12
	hb.offset_right = -10
	hb.offset_top = 4
	hb.offset_bottom = -4
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	var lbl := S.label(upper_tr(label_text), 15, Color("#3A240A") if kind == "gold" else (Color("#FFF1E6") if kind == "danger" else CARVED), "head")
	lbl.name = "ActionLabel"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0))
	hb.add_child(lbl)
	var pill := make_cost_pill(cost_text, icon_key, "gold" if kind == "gold" else "stone")
	hb.add_child(pill)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## Update an action_cost_button dynamically without recreating it (auto-fits ActionLabel so it never collides with CostPill).
static func update_cost_button(b: Button, label_text: String, cost_text: String, show_cost: bool, disabled_state: bool, unaffordable := false) -> void:
	b.disabled = disabled_state
	var pill: PanelContainer = b.find_child("CostPill", true, false)
	if pill != null:
		pill.visible = show_cost
		var tone := "unaffordable" if unaffordable else ("disabled" if disabled_state else "gold")
		style_cost_pill(pill, tone)
		var cl: Label = pill.find_child("CostLabel", true, false)
		if cl != null:
			cl.text = cost_text
	var lbl: Label = b.find_child("ActionLabel", true, false)
	if lbl != null:
		lbl.text = upper_tr(label_text)
		lbl.add_theme_color_override("font_color", Color("#3E3B46") if disabled_state else Color("#3A240A"))
		var pill_w := maxf(84.0, pill.get_combined_minimum_size().x + 8.0) if (pill != null and show_cost) else 0.0
		var avail := maxf(64.0, maxf(b.size.x, b.custom_minimum_size.x) - 24.0 - pill_w)
		var f: Font = lbl.get_theme_font("font")
		var fs := 15
		while fs > 11 and f.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > avail:
			fs -= 1
		lbl.add_theme_font_size_override("font_size", fs)


## Format integer with thin spaces ("1 240") like summary_r8_1..10.
static func fmt_int(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var k := 0
	for i in range(s.length() - 1, -1, -1):
		if k > 0 and k % 3 == 0:
			out = " " + out
		out = s[i] + out
		k += 1
	return ("-" if n < 0 else "") + out


## Format float with Turkish comma when in TR locale.
static func fmt_dec(x: float, decimals := 1) -> String:
	var s := ("%." + str(decimals) + "f") % x
	return s.replace(".", ",") if T.lang == "tr" else s
