extends RefCounted
## Strict Automated UI Layout, Panel-Boundary, Scroll-Reachability, Spacing, and Text-Fit Auditor (EN/TR).
## Validates every visible Control tree against:
##   1. Viewport bounds (OUT_OF_VIEWPORT)
##   2. Enclosing framed panel inner-well containment (PANEL_RIM_OVERFLOW) — including real stone rim
##      thicknesses (panel__hud 12/12/12/24, panel__plaque 10/7/10/7) and button 3D stone depth lips!
##   3. Non-scroll clipped overflow (CLIPPED_CHILD_OVERFLOW) — NEVER silently ignores clip_contents!
##      Only narrow explicit exceptions tagged `audit_allow_clip` (pan/zoom graph canvases) or
##      `decor_overflow` (intentional rim ornaments like RarityKeystone, overlapping lintels, backlights).
##   4. ScrollContainer viewport containment, horizontal fit, and vertical slot reachability
##      (SCROLL_OVERFLOW_X, SCROLL_UNREACHABLE_Y).
##   5. Actual font & localization text fit (LABEL_OVERFLOW_X, LABEL_TRUNCATED, LABEL_OVERFLOW_Y, BTN_TEXT_OVERFLOW).
##   6. Interactive sibling overlap and minimum spacing (SIBLING_OVERLAP, CRAMPED_SPACING).
##   7. Top HUD independent left / center / right region spacing (TOPBAR_OVERLAP).
##   8. Exact measured rects for key named UI regions.

const RU := preload("res://ui/rune_ui.gd")
const Slot := preload("res://ui/slot.gd")

const HUD_PANEL_NAMES := [
	"TowerCardPanel", "RightPanel", "DamagePanel", "NavColumn", "AccountFrame", "GraceGraphPanel",
	"GraceDetailPanel", "SpecCanvasFrame", "RunEndPanel", "MenuModal", "DetailsCard",
	"DamageReportCard", "PackFrame", "DecisionPanel", "CraftExpandedPanel"
]
const PLAQUE_NAMES := ["ResourcesPlaqueV8", "WavePlaque"]


static func audit(root: Node, vp: Vector2, tag: String) -> Dictionary:
	var issues: Array[String] = []
	var rects: Dictionary = {}
	var vp_rect := Rect2(Vector2.ZERO, vp).grow(2.0)
	_walk(root, vp_rect, Rect2(), "", false, issues, rects)
	_check_topbar_regions(rects, issues)
	return {
		"tag": tag,
		"vp": [int(vp.x), int(vp.y)],
		"issue_count": issues.size(),
		"issues": issues,
		"rects": rects,
	}


## Returns the inner usable dark-well Rect2 if `c` is a framed panel, or an empty Rect2() otherwise.
static func _panel_inner_rect(c: Control) -> Rect2:
	var gr := c.get_global_rect()
	if gr.size.x < 20.0 or gr.size.y < 20.0:
		return Rect2()
	if c.has_meta("audit_rim"):
		var rim: Vector4 = c.get_meta("audit_rim")
		return _shrink(gr, rim)
	if str(c.name) in HUD_PANEL_NAMES:
		return _shrink(gr, RU.PANEL_RIM.hud)
	if str(c.name) in PLAQUE_NAMES:
		return _shrink(gr, RU.PANEL_RIM.plaque)
	if c is PanelContainer:
		var sb := c.get_theme_stylebox("panel")
		if sb is StyleBoxFlat:
			var sbf := sb as StyleBoxFlat
			return _shrink(gr, Vector4(sbf.border_width_left, sbf.border_width_top, sbf.border_width_right, sbf.border_width_bottom))
		elif sb != null and sb.get_script() != null and str(sb.get_script().resource_path).ends_with("tex_box.gd"):
			var is_plaque: bool = sb.get("expand") is Vector4 and (sb.get("expand") as Vector4).w > 14.0
			return _shrink(gr, RU.PANEL_RIM.plaque if is_plaque else RU.PANEL_RIM.hud)
	return Rect2()


static func _shrink(r: Rect2, rim: Vector4) -> Rect2:
	var w := maxf(0.0, r.size.x - rim.x - rim.z)
	var h := maxf(0.0, r.size.y - rim.y - rim.w)
	return Rect2(r.position + Vector2(rim.x, rim.y), Vector2(w, h))


## Visual bottom depth lip of a Button using Penpot stone brick textures (5px 3D depth hanging below face).
static func _button_visual_rect(b: Button) -> Rect2:
	var gr := b.get_global_rect()
	var sb := b.get_theme_stylebox("normal")
	if sb != null and sb.get_script() != null and str(sb.get_script().resource_path).ends_with("tex_box.gd"):
		var exp_v = sb.get("expand")
		if exp_v is Vector4 and exp_v.w >= 12.0:
			# 13px expand bottom = 8px drop shadow + 5px solid 3D stone depth lip
			gr.size.y += 5.0
	elif sb is StyleBoxTexture:
		var sbt := sb as StyleBoxTexture
		if sbt.expand_margin_bottom >= 12.0:
			gr.size.y += 5.0
	return gr


static func _walk(node: Node, vp_rect: Rect2, panel_inner: Rect2, panel_name: String, inside_scroll: bool, issues: Array[String], rects: Dictionary) -> void:
	var next_panel_inner := panel_inner
	var next_panel_name := panel_name
	var next_inside_scroll := inside_scroll

	if node is Control:
		var c := node as Control
		if not c.visible or not c.is_visible_in_tree():
			return
		var gr := c.get_global_rect()
		if str(c.name) in [
			"ResourcesPlaqueV8", "WavePlaque", "Tab_craft", "Tab_shop", "MenuButton",
			"TowerCardPanel", "RightPanel", "DamagePanel", "NavColumn", "AccountFrame", "GraceGraphPanel",
			"GraceDetailPanel", "SpecCanvasFrame", "RunEndPanel", "Runes8x3", "TowerCells",
			"MerchantPanel", "CraftPage", "CraftInventoryScroll", "TowerBodyRegion",
			"TowerFooter", "TowerUtilityPill"
		]:
			rects[str(c.name)] = [roundi(gr.position.x), roundi(gr.position.y), roundi(gr.size.x), roundi(gr.size.y)]

		var is_decor: bool = c.has_meta("decor_overflow")
		var is_interactive: bool = (c is BaseButton) or (c is LineEdit) or (c is Slot)
		var is_content_leaf: bool = is_interactive or (c is Label) or (c is RichTextLabel)

		# 1. Viewport boundary check (strict: never skip just because parent clips unless audit_allow_clip)
		if not is_decor and not inside_scroll and gr.size.x >= 4.0 and gr.size.y >= 4.0:
			if not vp_rect.encloses(gr):
				var tol_rect := vp_rect.grow(10.0)
				if not tol_rect.encloses(gr):
					issues.append("OUT_OF_VIEWPORT %s rect=%s vp=%s" % [c.get_path(), str(Rect2i(gr)), str(vp_rect.size)])

		# 2. Enclosing framed panel inner-well containment (buttons, slots, labels, scroll viewports)
		if not is_decor and not inside_scroll and panel_inner.has_area() and gr.size.x >= 4.0 and gr.size.y >= 4.0:
			var check_rect := _button_visual_rect(c as Button) if c is Button else gr
			if (is_content_leaf or c is ScrollContainer) and not c.has_meta("audit_skip_panel_bounds"):
				# Allow 1.5px subpixel rounding tolerance, ZERO silent clipping tolerance!
				var allowed := panel_inner.grow(1.5)
				if not allowed.encloses(check_rect):
					issues.append("PANEL_RIM_OVERFLOW %s (%s) in %s inner=%s child=%s" % [
						c.name, c.get_class(), panel_name, str(Rect2i(panel_inner)), str(Rect2i(check_rect))])

		# 3. Non-scroll clip_contents overflow check (never mask overflowing children via clipping!)
		if c.clip_contents and not (c is ScrollContainer) and not (c is Label) and not (c is RichTextLabel) and not (c is LineEdit) and not c.has_meta("audit_allow_clip"):
			var clip_allowed := gr.grow(2.0)
			for ch in c.get_children():
				if ch is Control and (ch as Control).visible and not (ch as Control).has_meta("decor_overflow"):
					var cr := (ch as Control).get_global_rect()
					if cr.size.x >= 4.0 and cr.size.y >= 4.0 and not clip_allowed.encloses(cr):
						issues.append("CLIPPED_CHILD_OVERFLOW %s/%s clip=%s child=%s" % [c.name, ch.name, str(Rect2i(gr)), str(Rect2i(cr))])

		# 4. ScrollContainer audit: viewport inside panel + horizontal containment + full vertical reachability
		if c is ScrollContainer:
			var sc := c as ScrollContainer
			_audit_scroll_container(sc, issues)
			next_inside_scroll = true

		# 5. Label text fit check (actual font, font_size, line_spacing)
		if c is Label and not is_decor:
			var lbl := c as Label
			if not lbl.text.is_empty() and gr.size.x >= 8.0 and gr.size.y >= 8.0:
				var f: Font = lbl.get_theme_font("font")
				var fs: int = lbl.get_theme_font_size("font_size")
				if lbl.autowrap_mode == TextServer.AUTOWRAP_OFF:
					var tw: float = f.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
					if tw > gr.size.x + 3.0 and not lbl.clip_text:
						issues.append("LABEL_OVERFLOW_X %s text='%s' need=%.1f have=%.1f" % [c.name, lbl.text.left(28), tw, gr.size.x])
					elif tw > gr.size.x + 6.0 and lbl.clip_text and lbl.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
						issues.append("LABEL_TRUNCATED %s text='%s' need=%.1f have=%.1f" % [c.name, lbl.text.left(28), tw, gr.size.x])
				else:
					var need_h: float = RU.text_height(lbl, gr.size.x)
					if need_h > gr.size.y + 8.0:
						issues.append("LABEL_OVERFLOW_Y %s text='%s' need=%.1f have=%.1f" % [c.name, lbl.text.left(28), need_h, gr.size.y])

		# 6. Direct Button text fit check (actual font + icon + stylebox horizontal padding)
		if c is Button and not is_decor:
			var b := c as Button
			if not b.text.is_empty() and gr.size.x >= 16.0 and not b.text.contains("\n"):
				var f: Font = b.get_theme_font("font")
				var fs: int = b.get_theme_font_size("font_size")
				var tw: float = f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var icon_w: float = 22.0 if b.icon != null else 0.0
				var sb := b.get_theme_stylebox("normal")
				var pad_x: float = 10.0
				if sb != null:
					pad_x = maxf(pad_x, maxf(0.0, sb.content_margin_left) + maxf(0.0, sb.content_margin_right))
				if tw + icon_w + pad_x > gr.size.x + 3.0:
					issues.append("BTN_TEXT_OVERFLOW %s text='%s' need=%.1f have=%.1f" % [c.name, b.text.left(24), tw + icon_w + pad_x, gr.size.x])

		# 7. Interactive sibling overlap & minimum spacing check
		var interactives: Array[Control] = []
		for ch in c.get_children():
			if ch is Control and (ch as Control).visible and not (ch as Control).has_meta("decor_overflow") and ((ch as Control) is BaseButton or (ch as Control) is LineEdit or (ch as Control) is Slot):
				var cr := (ch as Control).get_global_rect()
				if cr.size.x >= 8.0 and cr.size.y >= 8.0:
					interactives.append(ch as Control)
		for i in interactives.size():
			var a := interactives[i]
			var ra := a.get_global_rect()
			for j in range(i + 1, interactives.size()):
				var b := interactives[j]
				var rb := b.get_global_rect()
				var inter := ra.grow(-1.0).intersection(rb.grow(-1.0))
				if inter.has_area() and inter.size.x > 1.5 and inter.size.y > 1.5:
					issues.append("SIBLING_OVERLAP %s/%s (%s) <-> %s (%s)" % [c.name, a.name, str(Rect2i(ra)), b.name, str(Rect2i(rb))])
				else:
					# Check minimum spacing between adjacent interactive siblings (must have >= 3px gap)
					var horiz_overlap := minf(ra.end.y, rb.end.y) - maxf(ra.position.y, rb.position.y) > 4.0
					var vert_overlap := minf(ra.end.x, rb.end.x) - maxf(ra.position.x, rb.position.x) > 4.0
					if horiz_overlap:
						var dx := maxf(rb.position.x - ra.end.x, ra.position.x - rb.end.x)
						if dx >= -1.0 and dx < 2.5:
							issues.append("CRAMPED_SPACING_X %s/%s <-> %s gap=%.1f" % [c.name, a.name, b.name, dx])
					if vert_overlap:
						var dy := maxf(rb.position.y - ra.end.y, ra.position.y - rb.end.y)
						if dy >= -1.0 and dy < 2.5:
							issues.append("CRAMPED_SPACING_Y %s/%s <-> %s gap=%.1f" % [c.name, a.name, b.name, dy])

		# Enter enclosing panel frame for descendants (tightest enclosing inner well wins)
		var own_inner := _panel_inner_rect(c)
		if own_inner.has_area() and not c.has_meta("audit_allow_clip"):
			next_panel_inner = own_inner if not panel_inner.has_area() else panel_inner.intersection(own_inner)
			next_panel_name = str(c.name)

	for ch in node.get_children():
		_walk(ch, vp_rect, next_panel_inner, next_panel_name, next_inside_scroll, issues, rects)


static func _max_descendant_extents(node: Node, origin: Vector2, acc: Vector2) -> Vector2:
	var res := acc
	for ch in node.get_children():
		if ch is Control:
			var cc := ch as Control
			if not cc.visible or cc.has_meta("decor_overflow"):
				continue
			var r := cc.get_global_rect()
			if r.size.x >= 4.0 and r.size.y >= 4.0:
				res.x = maxf(res.x, r.end.x - origin.x)
				res.y = maxf(res.y, r.end.y - origin.y)
			res = _max_descendant_extents(cc, origin, res)
	return res


static func _audit_scroll_container(sc: ScrollContainer, issues: Array[String]) -> void:
	if sc.get_child_count() == 0:
		return
	var sc_rect := sc.get_global_rect()
	if sc_rect.size.x < 8.0 or sc_rect.size.y < 8.0:
		return
	var child := sc.get_child(0)
	if not (child is Control) or not (child as Control).visible:
		return
	var content := child as Control
	var content_origin := content.get_global_rect().position
	var ext := _max_descendant_extents(content, content_origin, Vector2(content.size.x, maxf(content.size.y, content.get_combined_minimum_size().y)))
	var content_w := ext.x
	var content_h := ext.y
	if content_w > sc_rect.size.x + 4.0 and sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		issues.append("SCROLL_OVERFLOW_X %s content_w=%.1f viewport_w=%.1f" % [sc.name, content_w, sc_rect.size.x])
	# Verify vertical scroll reachability for all slots/buttons inside the scroll content
	var vbar := sc.get_v_scroll_bar()
	var can_scroll_v := sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	if content_h > sc_rect.size.y + 4.0 and not can_scroll_v:
		issues.append("SCROLL_UNREACHABLE_Y %s content_h=%.1f viewport_h=%.1f (vertical scroll disabled)" % [sc.name, content_h, sc_rect.size.y])
	elif content_h > sc_rect.size.y + 4.0 and vbar != null:
		var max_reach := maxf(sc_rect.size.y, vbar.max_value)
		if max_reach + 4.0 < content_h:
			issues.append("SCROLL_UNREACHABLE_Y %s content_h=%.1f max_reach=%.1f" % [sc.name, content_h, max_reach])


static func _check_topbar_regions(rects: Dictionary, issues: Array[String]) -> void:
	if not rects.has("ResourcesPlaqueV8") or not rects.has("WavePlaque"):
		return
	var r_left := _arr_rect(rects["ResourcesPlaqueV8"])
	var r_mid := _arr_rect(rects["WavePlaque"])
	if r_mid.position.x - r_left.end.x < 8.0:
		issues.append("TOPBAR_OVERLAP ResourcesPlaqueV8 (%s) <-> WavePlaque (%s) gap=%.1f" % [str(Rect2i(r_left)), str(Rect2i(r_mid)), r_mid.position.x - r_left.end.x])
	if rects.has("Tab_craft"):
		var r_right := _arr_rect(rects["Tab_craft"])
		if r_right.position.x - r_mid.end.x < 8.0:
			issues.append("TOPBAR_OVERLAP WavePlaque (%s) <-> Tab_craft (%s) gap=%.1f" % [str(Rect2i(r_mid)), str(Rect2i(r_right)), r_right.position.x - r_mid.end.x])


static func _arr_rect(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
