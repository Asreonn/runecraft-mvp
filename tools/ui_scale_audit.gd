extends RefCounted
## UI 1:1 audit (user 29 Nov: "scale is always 1:1 — at most nine-slice, never a scale change; if it does not fit,
## change the design"). Walks every visible Control and reports UI art that is drawn at a size other than its own:
##   SCALED_TEX    a TextureRect whose texture is drawn larger / smaller than its pixels (stretch / keep-aspect modes)
##   BOX_STRETCH   a StyleBoxTexture stretching its centre or edges (axis mode STRETCH) beyond the source size
##   NODE_SCALE    a Control with a non-1 scale (it scales every texture below it)
##   MANUAL_DRAW   a Control that resamples by hand in _draw (manual_draw_scale() != 1), e.g. StructureFrameView
##   LEGACY_BOX    an old Penpot TexBox / skin box (to be replaced by factory art)
## Findings name the control and print ratios to 4 decimals, so a near-unit transform (1.0040) is told apart from 1.0000.
## 3D renders (rune / tower / chest / structure / enemy icons) are pictures, not UI art: they are listed apart
## as RENDER_SCALED so the UI findings stay readable.

const TOL := 0.02
const RENDER_HINTS := ["rune_", "chest_", "structure_", "icon_tw_", "enemy", "body", "stall", "portrait"]


static func audit(root: Node) -> Array[String]:
	var out: Array[String] = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is Control) or not n.is_visible_in_tree():
			continue
		var ctl: Control = n
		var where := _where(ctl)
		var light := ctl is TextureRect and _is_light(ctl)
		if not light and not ctl.scale.is_equal_approx(Vector2.ONE) and ctl.size.x > 1.0:
			out.append("NODE_SCALE %s name=%s scale=%s" % [where, ctl.name, _ratio(ctl.scale)])
		if ctl.has_method("manual_draw_scale"):
			var mk: Vector2 = ctl.call("manual_draw_scale")
			if mk.x > 0.0 and mk.y > 0.0 and not mk.is_equal_approx(Vector2.ONE):
				var drawn := Vector2.ZERO
				if ctl.has_method("render_dst_rect"):
					var dst_rect: Rect2 = ctl.call("render_dst_rect")
					drawn = dst_rect.size
				out.append("MANUAL_DRAW %s name=%s src=%s drawn=%s k=%s" % [where, ctl.name, _v(drawn / mk), _v(drawn), _ratio(mk)])
		if ctl is TextureRect and not light:
			_tex_rect(ctl, where, out)
		for slot in ["panel", "normal", "hover", "pressed", "disabled"]:
			if ctl.has_theme_stylebox_override(slot):
				_box(ctl, ctl.get_theme_stylebox(slot), slot, where, out)
				break
	return out


static func _tex_rect(t: TextureRect, where: String, out: Array[String]) -> void:
	if t.texture == null or t.size.x < 1.0 or t.size.y < 1.0:
		return
	if t.stretch_mode in [TextureRect.STRETCH_KEEP, TextureRect.STRETCH_KEEP_CENTERED, TextureRect.STRETCH_TILE]:
		return
	var src: Vector2 = t.texture.get_size()
	if src.x < 1.0 or src.y < 1.0:
		return
	var k := Vector2(t.size.x / src.x, t.size.y / src.y)
	if t.stretch_mode in [TextureRect.STRETCH_KEEP_ASPECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED, TextureRect.STRETCH_KEEP_ASPECT_COVERED]:
		var m := minf(k.x, k.y) if t.stretch_mode != TextureRect.STRETCH_KEEP_ASPECT_COVERED else maxf(k.x, k.y)
		k = Vector2(m, m)
	if absf(k.x - 1.0) <= TOL and absf(k.y - 1.0) <= TOL:
		return
	var render := false
	var low := where.to_lower()
	for h in RENDER_HINTS:
		if low.contains(h):
			render = true
	var tag := "RENDER_SCALED" if render else "SCALED_TEX"
	out.append("%s %s name=%s src=%s drawn=%s k=%s" % [tag, where, t.name, _v(src), _v(src * k), _ratio(k)])


static func _box(ctl: Control, sb: StyleBox, slot: String, where: String, out: Array[String]) -> void:
	if sb == null:
		return
	if sb is StyleBoxTexture:
		var st: StyleBoxTexture = sb
		if st.texture == null:
			return
		var src: Vector2 = st.texture.get_size()
		var mx := st.texture_margin_left + st.texture_margin_right
		var my := st.texture_margin_top + st.texture_margin_bottom
		var bad: Array[String] = []
		if st.axis_stretch_horizontal == StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH and ctl.size.x - mx > src.x - mx + 0.5:
			bad.append("x %.0f→%.0f" % [src.x - mx, ctl.size.x - mx])
		if st.axis_stretch_vertical == StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH and ctl.size.y - my > src.y - my + 0.5:
			bad.append("y %.0f→%.0f" % [src.y - my, ctl.size.y - my])
		if not bad.is_empty():
			out.append("BOX_STRETCH %s [%s] %s" % [where, slot, ", ".join(bad)])
	elif sb.get_script() != null and str(sb.get_script().resource_path).contains("tex_box"):
		out.append("LEGACY_BOX %s [%s] size=%s" % [where, slot, _v(ctl.size)])


## Explicit light tags and additive sprites are exempt from the artwork scale audit.
static func _is_light(ctl: Control) -> bool:
	if ctl.has_meta("light_effect"):
		return true
	var material := ctl.material as CanvasItemMaterial
	return material != null and material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD


static func _where(c: Control) -> String:
	var parts: Array[String] = []
	var n: Node = c
	var depth := 0
	while n != null and depth < 4:
		parts.push_front(str(n.name))
		n = n.get_parent()
		depth += 1
	return "/".join(parts)


static func _v(v: Vector2) -> String:
	return "%dx%d" % [roundi(v.x), roundi(v.y)]


static func _ratio(v: Vector2) -> String:
	return "%.4fx%.4f" % [v.x, v.y]
