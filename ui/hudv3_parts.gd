extends RefCounted

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## HUD v3 building blocks (Claude, 2026-11-29; spec: docs/asset_factory/COMPONENT_CATALOG.md "HUD + panels v3").
## Every surface is a factory asset (assets/ui/f2d, ids hudv3.*); the only runtime drawing is PolyProgress, a generic
## progress trace along the same regular polygon the factory medallion uses (r, sides and rotation from the asset).

const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const Tokens := preload("res://ui/tokens.gd")

## Medallion geometry = tools/asset_factory_2d/components/hudv3/medallion_*.json (r, sides; the track sits at r - 5).
## Shared top-row geometry (1920×1080 logical): every top band is 76 high, centred on y = 66.
const CY := 66.0
const BAND_Y := 28.0
const BAND_H := 76.0

const MEDALLION := {
	"medallion_level": {"r": 38.0, "sides": 6, "rot": -90.0},
	"medallion_wave": {"r": 44.0, "sides": 8, "rot": -67.5},
	"medallion_castle": {"r": 30.0, "sides": 8, "rot": -67.5},
}


static func band(node_name: String, rect: Rect2) -> Panel:
	var p := Panel.new()
	p.name = node_name
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Kit.box("hudv3.band"))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


static func well(rect: Rect2) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", Kit.box("hudv3.well"))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A carved key: default / hover / pressed faces; `set_active` swaps every face to the gold active face.
static func key(rect: Rect2, text := "", icon_name := "", tint := "color.bone.50") -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = text
	if icon_name != "":
		b.icon = Kit.icon_tight("ui", icon_name, Tokens.color(tint))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 22)
	b.add_theme_font_override("font", Tokens.font("batch_d.type.number"))
	b.add_theme_font_size_override("font_size", 18)
	set_active(b, false)
	return b


static func set_active(b: Button, on: bool) -> void:
	var faces := {"normal": "default", "hover": "hover", "pressed": "pressed", "hover_pressed": "pressed", "disabled": "default", "focus": "default"}
	for state in faces:
		b.add_theme_stylebox_override(state, Kit.box("hudv3.key", "active" if on else faces[state]))
	var col := Tokens.color("color.ink.800") if on else Tokens.color("color.bone.50")
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, col)
	b.add_theme_color_override("icon_normal_color", col)
	b.add_theme_color_override("icon_hover_color", col)
	b.add_theme_color_override("icon_pressed_color", col)
	b.set_meta("hudv3_active", on)


static func medallion(id: String, center: Vector2) -> TextureRect:
	var s := Kit.size("hudv3." + id)
	var t := Parts.picture(Kit.tex("hudv3." + id), s)
	t.position = center - s * 0.5
	return t


## Progress along the medallion's rim track (clockwise from the top), plus an optional ghost segment.
class PolyProgress extends Control:
	var sides := 8
	var radius := 39.0
	var rot := -67.5
	var frac := 0.0
	var ghost := 0.0
	var color := Color.WHITE
	var ghost_color := Color(1, 1, 1, 0.45)
	var width := 4.5

	func _init(spec: Dictionary, tint: Color) -> void:
		sides = int(spec.sides)
		radius = float(spec.r) - 5.0
		rot = float(spec.rot)
		color = tint
		ghost_color = Color(tint, 0.47)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := (float(spec.r) * 2.0 + 8.0)
		size = Vector2(s, s)
		custom_minimum_size = size

	func set_progress(amount: float, gain := 0.0) -> void:
		var a := clampf(amount, 0.0, 1.0)
		var g := clampf(gain, 0.0, 1.0 - a)
		if is_equal_approx(a, frac) and is_equal_approx(g, ghost):
			return
		frac = a
		ghost = g
		queue_redraw()

	func _trace() -> PackedVector2Array:
		var c := size * 0.5
		var pts := PackedVector2Array()
		for k in sides:
			var ang := deg_to_rad(rot + 360.0 * k / sides)
			pts.append(c + Vector2(cos(ang), sin(ang)) * radius)
		if sides == 8:      # start at the top edge's midpoint (octagon has a flat top)
			pts.insert(0, (pts[sides - 1] + pts[0]) * 0.5)
		pts.append(pts[0])
		return pts

	func _partial(pts: PackedVector2Array, f: float) -> PackedVector2Array:
		var total := 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		var left := total * f
		var out := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			if left <= 0.0:
				break
			var seg := pts[i].distance_to(pts[i + 1])
			var t := minf(1.0, left / maxf(seg, 0.001))
			out.append(pts[i].lerp(pts[i + 1], t))
			left -= seg
		return out

	func _draw() -> void:
		var pts := _trace()
		if ghost > 0.0:
			var g := _partial(pts, frac + ghost)
			if g.size() > 1:
				draw_polyline(g, ghost_color, width, true)
		if frac > 0.0:
			var p := _partial(pts, frac)
			if p.size() > 1:
				draw_polyline(p, color, width, true)


## A carved stone button (factory hudv3.button, label-free, tiled — never stretched): "primary" gold, "secondary"
## lightstone, "danger" red. Text in the token button type, dark ink on stone / gold, bone on red.
static func button(text: String, kind := "secondary", min_size := Vector2(160, 44)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", Tokens.font("button"))
	b.add_theme_font_size_override("font_size", Tokens.font_size("button"))
	set_button_kind(b, kind)
	AudioDirector.bind_button(b)
	b.pressed.connect(func():
		var current := str(b.get_meta("hudv3_button", ""))
		if current == "primary":
			AudioDirector.emit_at(b, "ui.confirm"))
	return b


static func set_button_kind(b: Button, kind: String) -> void:
	var faces := {"normal": kind, "hover": kind + "_hover", "pressed": kind + "_pressed", "hover_pressed": kind + "_pressed",
		"focus": kind, "disabled": "disabled"}
	for state in faces:
		b.add_theme_stylebox_override(state, Kit.box("hudv3.button", faces[state]))
	var ink := Tokens.color("color.bone.50") if kind == "danger" else Tokens.color("color.ink.800")
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_disabled_color", Color(Tokens.color("color.ink.800"), 0.6))   # readable on the dimmed stone
	b.set_meta("hudv3_button", kind)


## Dress a modal body (concept "slab + channel + keystones"): small cyan studs on the four corners, the cyan
## rune channel along the top edge (factory strip, tiled), cyan pips on the side midpoints. Everything is anchored,
## so it follows the panel when it resizes. `channel_inset_right` keeps the channel clear of a close key.
## A panel that clips its contents (clip_contents) gets the dress as a sibling that follows its rect instead, so the
## keystones that straddle the corners are never cut.
static func dress(panel: Control, channel := true, channel_inset_right := 0.0) -> void:
	if panel.has_node("V3Dress") or panel.has_meta("v3_dress"):
		return
	var root := Control.new()
	root.name = "V3Dress"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_meta("decor_overflow", true)
	if panel.clip_contents and panel.get_parent() != null:
		var host := panel.get_parent()
		host.add_child(root)
		host.move_child(root, panel.get_index() + 1)
		panel.set_meta("v3_dress", root)
		var sync := func() -> void:
			if is_instance_valid(root):
				root.position = panel.position
				root.size = panel.size
				root.visible = panel.visible
		panel.item_rect_changed.connect(sync)
		panel.visibility_changed.connect(sync)
		sync.call()
	else:
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.add_child(root)
	if panel is Container and root.get_parent() == panel:
		# a container lays the dress over its content rect: push it back out to the panel's own edges
		var sb: StyleBox = panel.get_theme_stylebox("panel")
		var m := [sb.get_margin(SIDE_LEFT), sb.get_margin(SIDE_TOP), sb.get_margin(SIDE_RIGHT), sb.get_margin(SIDE_BOTTOM)] if sb != null else [0.0, 0.0, 0.0, 0.0]
		var inner := Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = -m[0]; inner.offset_top = -m[1]; inner.offset_right = m[2]; inner.offset_bottom = m[3]
		root.add_child(inner)
		root = inner
	if channel:
		# two halves around an optional title gap (set_title_gap); together they span the top edge
		for half in ["ChannelL", "ChannelR"]:
			var ch := TextureRect.new()
			ch.name = half
			ch.texture = Kit.tex("hudv3.channel")
			ch.stretch_mode = TextureRect.STRETCH_TILE
			ch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ch.offset_top = 7.0
			ch.offset_bottom = 21.0
			if half == "ChannelL":
				ch.anchor_left = 0.0; ch.anchor_right = 0.5
				ch.offset_left = 24.0; ch.offset_right = 0.0
				ch.flip_h = true      # both halves start their pattern at the centre: the glyphs mirror (UI_RULES §2)
			else:
				ch.anchor_left = 0.5; ch.anchor_right = 1.0
				ch.offset_left = 0.0; ch.offset_right = -24.0 - channel_inset_right
			root.add_child(ch)
		panel.set_meta("v3_dress_root", root)
	for c in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var k := TextureRect.new()
		k.name = "Keystone"
		k.texture = Kit.tex("hudv3.keystone", "stud")      # small cyan corner stud on the frame (30 Nov)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.anchor_left = c.x; k.anchor_right = c.x; k.anchor_top = c.y; k.anchor_bottom = c.y
		var ox := 6.0 if c.x == 0.0 else -34.0
		var oy := 6.0 if c.y == 0.0 else -34.0
		k.offset_left = ox; k.offset_right = ox + 28.0; k.offset_top = oy; k.offset_bottom = oy + 28.0
		root.add_child(k)
	for side in [0.0, 1.0]:
		var p := TextureRect.new()
		p.name = "Pip"
		p.texture = Kit.tex("hudv3.keystone", "pip")
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.anchor_left = side; p.anchor_right = side; p.anchor_top = 0.5; p.anchor_bottom = 0.5
		var x := 4.0 if side == 0.0 else -14.0
		p.offset_left = x; p.offset_right = x + 28.0; p.offset_top = -7.0; p.offset_bottom = 21.0
		root.add_child(p)


## The HUD v3 granite body (30 Nov: the user likes the textured stone everywhere, only softer / less dense) as a
## drop-in for an older panel frame: same content margins as `old`, factory hudv3.band tiled 1:1.
static func body_like(old: StyleBox) -> StyleBox:
	var sb: StyleBox = Kit.box("hudv3.band").duplicate()
	if old != null:
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			sb.set_content_margin(side, old.get_content_margin(side) if old.get_content_margin(side) >= 0.0 else old.get_margin(side))
	return sb


## The one title plate (factory hudv3.lintel, 44 px, native scale — never resized vertically, tiled horizontally):
## "stone" lightstone + ink (structures, panels), "gold" (victory), "red" (defeat / risk) with bone text.
const LINTEL_H := 44.0

static func lintel(text: String, tone := "stone") -> Panel:
	var state: String = {"stone": "default", "gold": "gold", "red": "red"}.get(tone, "default")
	var box := Panel.new()
	box.name = "Lintel"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", Kit.box("hudv3.lintel", state))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", Tokens.font("panel_title"))
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Tokens.color("color.bone.50") if tone == "red" else Tokens.color("color.ink.800"))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.offset_bottom = -2.0
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	var w := ceilf(Tokens.font("panel_title").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x) + 64.0
	box.custom_minimum_size = Vector2(maxf(160.0, w), LINTEL_H)
	box.size = box.custom_minimum_size
	return box



## Open a gap in the top channel for a title of width `gap`, centred (0 closes it).
static func set_title_gap(panel: Control, gap: float) -> void:
	var root: Control = panel.get_meta("v3_dress_root") if panel.has_meta("v3_dress_root") else (panel.get_meta("v3_dress") if panel.has_meta("v3_dress") else null)
	if root == null or not is_instance_valid(root):
		return
	var l: Control = root.find_child("ChannelL", true, false)
	var r: Control = root.find_child("ChannelR", true, false)
	if l != null: l.offset_right = -gap * 0.5
	if r != null: r.offset_left = gap * 0.5


## The in-panel title (30 Nov: the stone plate read cheap and too big): Eczar 22 in bone — or the tone colour — sitting
## in the top channel's gap. 36 px tall, hugging its text.
const TITLE_H := 36.0

static func title(text: String, tone := "stone") -> Control:
	var box := Control.new()
	box.name = "PanelTitle"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", Tokens.font("panel_title"))
	lbl.add_theme_font_size_override("font_size", 22)
	var col := Tokens.color("color.bone.50")
	if tone == "red": col = Tokens.color("color.red.300")
	elif tone == "gold": col = Tokens.color("color.gold.200")
	lbl.add_theme_color_override("font_color", col)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	var w := ceilf(Tokens.font("panel_title").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x) + 40.0
	box.custom_minimum_size = Vector2(w, TITLE_H)
	box.size = box.custom_minimum_size
	return box


## Put a `title()` into a dressed panel's top channel gap (works for Containers too: it lives in the dress root,
## centred on the top edge, and the channel opens around it).
static func place_title(panel: Control, text: String, tone := "stone") -> Control:
	var root: Control = panel.get_meta("v3_dress_root") if panel.has_meta("v3_dress_root") else null
	if root == null or not is_instance_valid(root):
		return null
	var t := title(text, tone)
	var w := t.size.x
	t.anchor_left = 0.5; t.anchor_right = 0.5; t.anchor_top = 0.0; t.anchor_bottom = 0.0
	t.offset_left = -roundf(w * 0.5); t.offset_right = t.offset_left + w
	t.offset_top = -4.0; t.offset_bottom = TITLE_H - 4.0
	root.add_child(t)
	set_title_gap(panel, w + 24.0)
	return t


## K-Kapat (H25): the one close button across the whole game — 32×32 hudv3 carved key with cross glyph.
const CLOSE_SIZE := 32.0
const CLOSE_RIGHT_INSET := 10.0

static func close_button(on_close: Callable, tip_text := "") -> Button:
	var b := key(Rect2(0, 0, CLOSE_SIZE, CLOSE_SIZE), "", "cross")
	b.name = "Close"
	b.add_theme_constant_override("icon_max_width", 16)
	b.tooltip_text = tip_text
	if on_close.is_valid():
		b.pressed.connect(on_close)
	return b


## Mount the 32×32 X close button at the top-right of a dressed panel (10 px inside the right edge,
## vertically centred in the title strip). Hides the top-right corner stud and trims ChannelR clear.
static func place_close(panel: Control, on_close: Callable, tip_text := "", top_offset := 8.0) -> Button:
	var b := close_button(on_close, tip_text)
	b.z_index = 2
	var dress_root: Control = panel.get_meta("v3_dress_root") if panel.has_meta("v3_dress_root") else (panel.get_meta("v3_dress") if panel.has_meta("v3_dress") else null)
	if dress_root != null and is_instance_valid(dress_root):
		for ch in dress_root.get_children():
			if ch.name.begins_with("Keystone") and ch is Control and is_equal_approx(ch.anchor_left, 1.0) and is_equal_approx(ch.anchor_top, 0.0):
				ch.visible = false
		var cr: Control = dress_root.find_child("ChannelR", true, false)
		if cr != null:
			cr.offset_right = -(CLOSE_RIGHT_INSET + CLOSE_SIZE + 10.0)
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.anchor_top = 0.0
		b.anchor_bottom = 0.0
		b.offset_left = -(CLOSE_RIGHT_INSET + CLOSE_SIZE)
		b.offset_right = -CLOSE_RIGHT_INSET
		b.offset_top = top_offset
		b.offset_bottom = top_offset + CLOSE_SIZE
		dress_root.add_child(b)
	else:
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.anchor_top = 0.0
		b.anchor_bottom = 0.0
		b.offset_left = -(CLOSE_RIGHT_INSET + CLOSE_SIZE)
		b.offset_right = -CLOSE_RIGHT_INSET
		b.offset_top = top_offset
		b.offset_bottom = top_offset + CLOSE_SIZE
		panel.add_child(b)
	panel.set_meta("v3_close_btn", b)
	return b


static func set_close_visible(panel: Control, show: bool) -> void:
	var b: Control = panel.get_meta("v3_close_btn") if panel.has_meta("v3_close_btn") else null
	if b != null and is_instance_valid(b):
		b.visible = show
	var dress_root: Control = panel.get_meta("v3_dress_root") if panel.has_meta("v3_dress_root") else (panel.get_meta("v3_dress") if panel.has_meta("v3_dress") else null)
	if dress_root != null and is_instance_valid(dress_root):
		for ch in dress_root.get_children():
			if ch.name.begins_with("Keystone") and ch is Control and is_equal_approx(ch.anchor_left, 1.0) and is_equal_approx(ch.anchor_top, 0.0):
				ch.visible = not show
		var cr: Control = dress_root.find_child("ChannelR", true, false)
		if cr != null:
			cr.offset_right = -(CLOSE_RIGHT_INSET + CLOSE_SIZE + 10.0) if show else -24.0

