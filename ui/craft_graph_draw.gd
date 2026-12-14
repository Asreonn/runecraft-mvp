extends RefCounted
## Shared, stateless Rune Language graph drawing. Craft and inspector use identical sockets and curves.

const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const Icon := preload("res://ui/rune_icon.gd")


## Duet request 25 (13 Dec): native craft socket frames `hudv3.craft_socket` host_70 / open_44 / open_46 / locked_42,
## drawn 1:1 centred on the slot instead of the 176 px armory frame scaled down. Falls back to the old frame when
## the factory part is missing.
static func socket_frame(ci: CanvasItem, tex_r: Rect2, kind: String) -> void:
	var state := "host_70" if kind == "host" else ("locked_42" if kind == "locked" else ("open_46" if tex_r.size.x >= 45.0 else "open_44"))
	var t: Texture2D = preload("res://ui/f2d.gd").tex("hudv3.craft_socket", state)
	if t == null:
		ci.draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), tex_r, false)
		return
	var sz := t.get_size()
	ci.draw_texture_rect(t, Rect2((tex_r.get_center() - sz * 0.5).round(), sz), false)


static func draw_ability_socket(ci: CanvasItem, rect: Rect2, glyph: Texture2D, glyph_tint: Color,
		locked := false, selected := false, hover_t := 0.0, drop_t := 0.0, bad_t := 0.0) -> void:
	var tex_r := Icon.slot_tex_rect(rect)
	var well := Icon.slot_well_rect(rect)
	var center := well.get_center()
	if locked:
		socket_frame(ci, tex_r, "locked")
		if glyph != null:
			var ls := well.size.x * 0.50
			ci.draw_texture_rect(glyph, Rect2(center - Vector2(ls, ls) * 0.5, Vector2(ls, ls)), false, Color(S.TEXT_MUTED, 0.42))
		var lp := clampf(well.size.x * 0.26, 9.0, 13.0)
		RU.draw_sigil(ci, "lock", center + Vector2(well.size.x * 0.18, well.size.y * 0.16), lp, Color("#B8B2C4"), Color("#141520"), 1.8)
	else:
		socket_frame(ci, tex_r, "open")
		# Concentric cyan octagonal groove + the ability's glyph (a "+" only when the ability has no glyph)
		var rim_r := well.grow(-1.5)
		var rim_col := Color("#F06A5A", 0.95) if bad_t > 0.05 else (Color("#FFF7D6", 0.96) if selected else Color("#7FE3F0", 1.0 if (drop_t > 0.05 or hover_t > 0.1) else 0.80))
		RU.draw_oct_poly(ci, rim_r, rim_r.size.x * Icon.WELL_CHAMFER, Color(0, 0, 0, 0), rim_col, 2.0 if (selected or drop_t > 0.05 or bad_t > 0.05) else 1.7)
		if glyph != null:
			var gs2 := well.size.x * 0.60
			ci.draw_texture_rect(glyph, Rect2(center - Vector2(gs2, gs2) * 0.5, Vector2(gs2, gs2)), false, glyph_tint.lerp(Color.WHITE, 0.2 * hover_t))
		else:
			var ps := minf(well.size.x, well.size.y) * 0.46
			RU.draw_sigil(ci, "plus", center - Vector2(ps, ps) * 0.5, ps, RU.RUNE, RU.GROOVE, 3.0)


static func draw_curve(ci: CanvasItem, p0: Vector2, ctrl: Vector2, p1: Vector2,
		outer_col: Color, outer_w: float, inner_col: Color, inner_w: float, steps := 10) -> void:
	var pts := PackedVector2Array()
	for s in steps + 1:
		var t := float(s) / float(steps)
		var omt := 1.0 - t
		pts.append(omt * omt * p0 + 2.0 * omt * t * ctrl + t * t * p1)
	ci.draw_polyline(pts, outer_col, outer_w, true)
	ci.draw_polyline(pts, inner_col, inner_w, true)
