extends RefCounted
## Calibrated UI text audit (user 3 Dec: "why can't you see basic UI errors like a name crammed into its plate or a
## caption running out of its panel?"). Walks every visible Label / RichTextLabel / Button with text, computes real
## glyph ink bounds from Font ascent/descent + alignment, respects clip_contents ancestors and visible frames, skips
## intentional layered/shadow duplicates and modal-over-HUD occlusion, and reports:
##   TEXT_OVERFLOW   text wider than its own control or wrapped content taller than an unscrollable control
##   TEXT_TIGHT      real glyph ink sits too close to a small visible plate/pill/button border
##   OUT_OF_PANEL    real glyph ink extends outside its nearest visible framed ancestor (or a Button leaves its bar)
##   TEXT_OVERLAP    two visible texts (or sibling buttons) overlap on screen (tooltip-vs-HUD excluded; tooltip-vs-tooltip kept)
## Drawn text (draw_string on a canvas) is not seen here; GPU captures stay the authority for that.

const MIN_SIZE := 4.0
const PAD_PLATE_X := 6.0
const PAD_PLATE_Y := 4.0
const PAD_PILL_X := 4.0
const PAD_PILL_Y := 2.5
const SMALL_FRAME_H := 80.0
const PILL_FRAME_H := 30.0
const MODAL_NAMES := ["MenuModal", "PackStage", "StructureDecision", "RuneInspector", "CraftExpanded", "TowerDetails", "DamageReport", "RunEnd", "IntroCard"]
const DESCENDER_CHARS := "gjpqyçğş,;()[]|/"
const DIACRITIC_UPPER := "İĞŞÜÖÇÂÎÛÄËÏ"


static func audit(root: Node) -> Array[String]:
	var out: Array[String] = []
	var texts: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n = stack.pop_back()
		var children: Array = n.get_children()
		for ci in range(children.size() - 1, -1, -1):
			stack.append(children[ci])
		if not (n is Control) or not n.is_visible_in_tree():
			continue
		var ctl: Control = n
		if ctl.size.x < MIN_SIZE or ctl.size.y < MIN_SIZE or not _effectively_visible(ctl):
			continue
		var txt := _text(ctl)
		if txt.strip_edges() == "":
			continue
		var clip_rect := _ancestor_clip(ctl)
		var r := ctl.get_global_rect()
		if clip_rect.has_area():
			var vis_ctl := r.intersection(clip_rect)
			if vis_ctl.size.x <= 1.0 or vis_ctl.size.y <= 1.0:
				continue
		var where := _where(ctl)
		var clean_txt := txt.replace("\n", " ").strip_edges()
		var m := _measure(ctl, txt, r)
		var glyph_r: Rect2 = m.glyph_rect
		if clip_rect.has_area():
			var clipped := glyph_r.intersection(clip_rect)
			if clipped.size.x <= 1.0 or clipped.size.y <= 1.0:
				continue
			glyph_r = clipped

		# 1. TEXT_OVERFLOW (horizontal overflow or unscrollable vertical clipping)
		if bool(m.overflow_x) and not ctl.has_meta("audit_allow_ellipsis"):
			out.append("TEXT_OVERFLOW %s text=\"%s\" need=%d have=%d" % [where, clean_txt.left(40), int(ceilf(float(m.need_w))), int(floorf(float(m.avail_w)))])
		elif bool(m.overflow_y):
			out.append("TEXT_OVERFLOW %s text=\"%s\" need_h=%d have_h=%d" % [where, clean_txt.left(40), int(ceilf(float(m.need_h))), int(floorf(float(m.avail_h)))])

		# 2. OUT_OF_PANEL & TEXT_TIGHT against nearest visible framed ancestor
		var frame := _visible_frame(ctl)
		if frame != null and not ctl.has_meta("audit_outside_parent"):
			var fr: Rect2 = frame.get_global_rect()
			if ctl is Button and frame != ctl:
				# A button inside a framed bar/panel (e.g. TreesView FIT button clipped past top bar)
				if not fr.grow(1.5).encloses(r):
					out.append("OUT_OF_PANEL %s text=\"%s\" text=%s panel=%s(%s)" % [where, clean_txt.left(40), _r(r), frame.name, _r(fr)])
			elif not fr.grow(1.5).encloses(glyph_r):
				out.append("OUT_OF_PANEL %s text=\"%s\" text=%s panel=%s(%s)" % [where, clean_txt.left(40), _r(glyph_r), frame.name, _r(fr)])
			elif fr.size.y < SMALL_FRAME_H and not ctl.has_meta("audit_allow_tight"):
				var gap_x := minf(glyph_r.position.x - fr.position.x, fr.end.x - glyph_r.end.x)
				var gap_y := minf(glyph_r.position.y - fr.position.y, fr.end.y - glyph_r.end.y)
				var min_x := PAD_PILL_X if fr.size.y <= PILL_FRAME_H else PAD_PLATE_X
				var min_y := PAD_PILL_Y if fr.size.y <= PILL_FRAME_H else PAD_PLATE_Y
				if gap_x < min_x or gap_y < min_y:
					var gap := minf(gap_x, gap_y)
					out.append("TEXT_TIGHT %s text=\"%s\" gap=%d plate=%s(%s)" % [where, clean_txt.left(40), int(floorf(gap)), frame.name, _r(fr)])

		# Also check Button's own glyph rect against its own visible button frame
		if ctl is Button and _has_visible_style(ctl, "normal") and not ctl.has_meta("audit_allow_tight"):
			if not r.grow(1.5).encloses(glyph_r):
				out.append("OUT_OF_PANEL %s text=\"%s\" text=%s panel=%s(%s)" % [where, clean_txt.left(40), _r(glyph_r), ctl.name, _r(r)])
			elif r.size.y < SMALL_FRAME_H:
				var bgx := minf(glyph_r.position.x - r.position.x, r.end.x - glyph_r.end.x)
				var bgy := minf(glyph_r.position.y - r.position.y, r.end.y - glyph_r.end.y)
				var bmx := PAD_PILL_X if r.size.y <= PILL_FRAME_H else PAD_PLATE_X
				var bmy := PAD_PILL_Y if r.size.y <= PILL_FRAME_H else PAD_PLATE_Y
				if bgx < bmx or bgy < bmy:
					out.append("TEXT_TIGHT %s text=\"%s\" gap=%d plate=%s(%s)" % [where, clean_txt.left(40), int(floorf(minf(bgx, bgy))), ctl.name, _r(r)])

		texts.append({
			"ctl": ctl,
			"rect": glyph_r,
			"box": r,
			"where": where,
			"txt": clean_txt,
			"is_tip": _is_tooltip(ctl),
			"layer": _canvas_layer(ctl),
			"modal": _modal_root(ctl),
		})

	# 3. Pairwise TEXT_OVERLAP
	for i in texts.size():
		var a: Dictionary = texts[i]
		for j in range(i + 1, texts.size()):
			var b: Dictionary = texts[j]
			if a.ctl.is_ancestor_of(b.ctl) or b.ctl.is_ancestor_of(a.ctl):
				continue
			if a.ctl.has_meta("audit_allow_overlap") or b.ctl.has_meta("audit_allow_overlap"):
				continue
			# Tooltips float over the HUD intentionally, but two tooltips overlapping each other is a real bug.
			if a.is_tip != b.is_tip:
				continue
			# Skip different CanvasLayers unless both are tooltips.
			if a.layer != b.layer and not (a.is_tip and b.is_tip):
				continue
			# Skip HUD behind an open modal overlay.
			if a.modal != b.modal:
				continue
			# Skip intentional drop-shadow duplicate labels (same text within 3px).
			if a.txt == b.txt and a.rect.position.distance_to(b.rect.position) <= 3.5:
				continue
			var inter: Rect2 = a.rect.intersection(b.rect)
			var sibling_btn_overlap: bool = (a.ctl is Button and b.ctl is Button
				and a.ctl.get_parent() == b.ctl.get_parent()
				and _has_visible_style(a.ctl, "normal") and _has_visible_style(b.ctl, "normal")
				and a.box.intersection(b.box).size.x > 1.5 and a.box.intersection(b.box).size.y > 1.5)
			if (inter.size.x > 1.5 and inter.size.y > 1.5) or sibling_btn_overlap:
				out.append("TEXT_OVERLAP %s \"%s\" × %s \"%s\"" % [a.where, a.txt.left(24), b.where, b.txt.left(24)])
	return out


static func _effectively_visible(ctl: Control) -> bool:
	var n: Node = ctl
	while n != null:
		if n.is_in_group("ui_motion_exit"):
			return false
		if n is CanvasItem:
			var ci: CanvasItem = n
			if not ci.visible or ci.modulate.a < 0.05:
				return false
		n = n.get_parent()
	return true


static func _ancestor_clip(ctl: Control) -> Rect2:
	var clip := Rect2()
	var has := false
	var p := ctl.get_parent()
	while p != null:
		if p is Control:
			var pc: Control = p
			if pc.clip_contents or pc is ScrollContainer:
				var pr := pc.get_global_rect()
				clip = pr if not has else clip.intersection(pr)
				has = true
		elif p is CanvasLayer:
			break
		p = p.get_parent()
	return clip if has else Rect2()


static func _text(ctl: Control) -> String:
	if ctl is Label:
		return ctl.text
	if ctl is Button:
		return ctl.text
	if ctl is RichTextLabel:
		return ctl.get_parsed_text()
	return ""


static func _has_descender(txt: String) -> bool:
	for i in txt.length():
		if DESCENDER_CHARS.contains(txt.substr(i, 1)):
			return true
	return false


static func _has_upper_diacritic(txt: String) -> bool:
	for i in txt.length():
		if DIACRITIC_UPPER.contains(txt.substr(i, 1)):
			return true
	return false


static func _glyph_band(font: Font, fs: int, txt: String) -> Dictionary:
	var ascent := font.get_ascent(fs)
	var descent := font.get_descent(fs)
	var line_h := maxf(font.get_height(fs), ascent + descent)
	var cap_ratio := 0.84 if _has_upper_diacritic(txt) else 0.72
	var cap_h := clampf(float(fs) * cap_ratio, float(fs) * 0.62, ascent)
	var desc_h := minf(descent, float(fs) * 0.24) if _has_descender(txt) else 0.0
	return {
		"ascent": ascent,
		"descent": descent,
		"line_h": line_h,
		"top_in_line": maxf(0.0, ascent - cap_h),
		"bot_in_line": minf(line_h, ascent + desc_h),
		"ink_h": cap_h + desc_h,
	}


static func _measure(ctl: Control, txt: String, r: Rect2) -> Dictionary:
	var font: Font = ctl.get_theme_font("normal_font" if ctl is RichTextLabel else "font")
	var fs: int = ctl.get_theme_font_size("normal_font_size" if ctl is RichTextLabel else "font_size")
	if font == null or fs <= 0:
		return {"glyph_rect": r, "overflow_x": false, "overflow_y": false, "need_w": 0.0, "avail_w": r.size.x, "need_h": 0.0, "avail_h": r.size.y}

	var band := _glyph_band(font, fs, txt)

	if ctl is Button:
		var sb: StyleBox = ctl.get_theme_stylebox("normal")
		var ml := sb.get_margin(SIDE_LEFT) if sb != null else 0.0
		var mr := sb.get_margin(SIDE_RIGHT) if sb != null else 0.0
		var mt := sb.get_margin(SIDE_TOP) if sb != null else 0.0
		var mb := sb.get_margin(SIDE_BOTTOM) if sb != null else 0.0
		var icon_w := 0.0
		if ctl.icon != null:
			var max_iw: int = ctl.get_theme_constant("icon_max_width")
			var iw: float = float(ctl.icon.get_width())
			if max_iw > 0:
				iw = minf(iw, float(max_iw))
			icon_w = iw + float(ctl.get_theme_constant("h_separation"))
		var avail_w := maxf(1.0, r.size.x - ml - mr - icon_w)
		var avail_h := maxf(1.0, r.size.y - mt - mb)
		var need_w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var draw_w := minf(need_w, avail_w) if ctl.clip_text else need_w
		var content_x := r.position.x + ml + (icon_w if ctl.icon_alignment == HORIZONTAL_ALIGNMENT_LEFT else 0.0)
		var x := content_x
		if ctl.alignment == HORIZONTAL_ALIGNMENT_CENTER:
			x = content_x + (avail_w - draw_w) * 0.5
		elif ctl.alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			x = content_x + avail_w - draw_w
		var line_y := r.position.y + mt + (avail_h - float(band.line_h)) * 0.5
		var gy := line_y + float(band.top_in_line)
		var gh := maxf(1.0, float(band.ink_h))
		return {
			"glyph_rect": Rect2(x, gy, maxf(1.0, draw_w), gh),
			"overflow_x": need_w > avail_w + 1.5,
			"overflow_y": false,
			"need_w": need_w,
			"avail_w": avail_w,
			"need_h": float(band.line_h),
			"avail_h": avail_h,
		}

	if ctl is RichTextLabel:
		var rtl: RichTextLabel = ctl
		var sb: StyleBox = rtl.get_theme_stylebox("normal")
		var ml := sb.get_margin(SIDE_LEFT) if sb != null else 0.0
		var mr := sb.get_margin(SIDE_RIGHT) if sb != null else 0.0
		var mt := sb.get_margin(SIDE_TOP) if sb != null else 0.0
		var mb := sb.get_margin(SIDE_BOTTOM) if sb != null else 0.0
		var avail_w := maxf(1.0, r.size.x - ml - mr)
		var avail_h := maxf(1.0, r.size.y - mt - mb)
		var raw_widest := 0.0
		for line in txt.split("\n"):
			raw_widest = maxf(raw_widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		var wrapped := rtl.autowrap_mode != TextServer.AUTOWRAP_OFF
		var draw_w := minf(raw_widest, avail_w) if wrapped else raw_widest
		var content_h := float(rtl.get_content_height())
		var draw_h := minf(content_h, avail_h) if content_h > 0.0 else avail_h
		var centered: bool = rtl.text.strip_edges().begins_with("[center]") or rtl.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
		var x := r.position.x + ml + ((avail_w - draw_w) * 0.5 if centered else 0.0)
		var y := r.position.y + mt + float(band.top_in_line)
		var gh := maxf(1.0, draw_h - float(band.top_in_line) - maxf(0.0, float(band.line_h) - float(band.bot_in_line)))
		var overflow_x := (not wrapped) and raw_widest > avail_w + 1.5
		var overflow_y := (not rtl.scroll_active) and content_h > avail_h + 3.5
		return {
			"glyph_rect": Rect2(x, y, maxf(1.0, draw_w), gh),
			"overflow_x": overflow_x,
			"overflow_y": overflow_y,
			"need_w": raw_widest,
			"avail_w": avail_w,
			"need_h": content_h,
			"avail_h": avail_h,
		}

	# Label
	var lbl: Label = ctl
	var wrapped_lbl := lbl.autowrap_mode != TextServer.AUTOWRAP_OFF
	var need_w := 0.0
	var need_h := float(band.line_h)
	var draw_w := 0.0
	if wrapped_lbl:
		var msz := font.get_multiline_string_size(txt, lbl.horizontal_alignment, maxf(1.0, r.size.x), fs)
		draw_w = minf(msz.x, r.size.x)
		need_w = draw_w
		need_h = msz.y
	else:
		var lines := txt.split("\n")
		for line in lines:
			need_w = maxf(need_w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		draw_w = minf(need_w, r.size.x) if lbl.clip_text else need_w
		var line_sep := float(lbl.get_theme_constant("line_spacing"))
		need_h = float(band.line_h) * float(lines.size()) + line_sep * float(maxi(0, lines.size() - 1))

	var x := r.position.x
	if lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (r.size.x - draw_w) * 0.5
	elif lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += r.size.x - draw_w

	var box_y := r.position.y
	if lbl.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		box_y += (r.size.y - need_h) * 0.5
	elif lbl.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		box_y += r.size.y - need_h

	var ink_top := box_y + float(band.top_in_line)
	var ink_bot := box_y + need_h - maxf(0.0, float(band.line_h) - float(band.bot_in_line))
	var overflow_x := (not wrapped_lbl) and need_w > r.size.x + 1.5
	var overflow_y := wrapped_lbl and lbl.clip_text and need_h > r.size.y + 3.5
	return {
		"glyph_rect": Rect2(x, ink_top, maxf(1.0, draw_w), maxf(1.0, ink_bot - ink_top)),
		"overflow_x": overflow_x,
		"overflow_y": overflow_y,
		"need_w": need_w,
		"avail_w": r.size.x,
		"need_h": need_h,
		"avail_h": r.size.y,
	}


static func _has_visible_style(ctl: Control, style_name: String) -> bool:
	var sb: StyleBox = ctl.get_theme_stylebox(style_name)
	if sb == null or sb is StyleBoxEmpty:
		return false
	if sb is StyleBoxFlat:
		var flat: StyleBoxFlat = sb
		var has_border := (flat.border_width_left > 0 or flat.border_width_right > 0
			or flat.border_width_top > 0 or flat.border_width_bottom > 0) and flat.border_color.a >= 0.05
		return flat.bg_color.a >= 0.05 or has_border
	return true


## Nearest ancestor that draws a visible frame (Panel, PanelContainer or Button with a non-empty stylebox).
static func _visible_frame(ctl: Control) -> Control:
	var p := ctl.get_parent()
	var depth := 0
	while p != null and depth < 5:
		if p is Control and p.is_visible_in_tree():
			if (p is Panel or p is PanelContainer or p.has_theme_stylebox_override("panel")) and _has_visible_style(p, "panel"):
				return p
			if p is Button and p != ctl and _has_visible_style(p, "normal"):
				return p
		p = p.get_parent()
		depth += 1
	return null


static func _is_tooltip(ctl: Control) -> bool:
	var p: Node = ctl
	while p != null:
		var nm := str(p.name).to_lower()
		if "tip" in nm or "tooltip" in nm:
			return true
		if p is Control and p.has_meta("keyword"):
			return true
		p = p.get_parent()
	return false


static func _canvas_layer(ctl: Control) -> int:
	var p: Node = ctl
	while p != null:
		if p is CanvasLayer:
			return (p as CanvasLayer).layer
		p = p.get_parent()
	return 0


static func _modal_root(ctl: Control) -> String:
	var p: Node = ctl
	while p != null:
		var nm := str(p.name)
		if nm in MODAL_NAMES:
			return nm
		p = p.get_parent()
	return ""


static func _where(ctl: Control) -> String:
	var parts: Array = []
	var p: Node = ctl
	while p != null and parts.size() < 4:
		parts.push_front(str(p.name))
		p = p.get_parent()
	return "/".join(parts)


static func _r(r: Rect2) -> String:
	return "%d,%d %dx%d" % [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)]
