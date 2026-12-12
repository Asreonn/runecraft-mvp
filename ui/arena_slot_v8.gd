extends "res://ui/slot.gd"
## Rune Language (Rün Dili) octagonal socket for the radial craft wheel (host 84px, ability 46px / locked 42px).
## Shares the exact centralized 5-layer grade-slot visual language & pixel-centered geometry of Icon (ui/rune_icon.gd):
##   - Host / Grafted ability / Satellite: exact centered stone frame + grade-tinted jewel interior & inner bevel + 3D rune + grade beads
##   - Empty open socket: exact centered stone frame + concentric cyan octagonal groove + the ability's family-tinted glyph
##   - Locked ability: clean stone frame + muted glyph + small lock pip; a filled socket keeps a corner glyph badge.

const GraphDraw := preload("res://ui/craft_graph_draw.gd")
const V8 := preload("res://ui/style_v8.gd")

var arena_kind := "ability" # ability | host | satellite
var picked_glyph: Texture2D
var picked_tint := Color.WHITE      # the donor rune's family colour (not the host's glyph_tint)
var visual_lift := 0.0


func _init(g, k: String, i: Variant = -1, extent := Vector2(64, 64)) -> void:
	super(g, k, i, extent)


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var invalid := maxf(bad_t, invalid_flash)
	var rect := Rect2(Vector2.ZERO, size)
	var tex_r := Icon.slot_tex_rect(rect)
	var well := Icon.slot_well_rect(rect)
	var center := well.get_center()

	if arena_kind == "host":
		if drop_t > 0.01 or invalid > 0.01:
			RU.draw_soft_glow(self, rect.get_center(), rect.size * 0.72, Color("#F06A5A") if invalid > drop_t else Color("#7FE3F0"), maxf(drop_t, invalid) * 0.7)
		if node != null and node.has("rune"):
			Icon.draw_rune_socket(self, rect, node, dim, hover_t, Icon.HOST_ICON_RATIO, true, visual_lift, func() -> void: _draw_state_rim(rect))
		else:
			draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), tex_r, false)
			var rim_r := well.grow(-2.0)
			var rim_col := Color("#F06A5A", 0.92) if invalid > 0.05 else (Color("#7FE3F0", 1.0) if drop_t > 0.05 or hover_t > 0.2 else Color("#7FE3F0", 0.78))
			RU.draw_oct_poly(self, rim_r, rim_r.size.x * Icon.WELL_CHAMFER, Color(0, 0, 0, 0), rim_col, 2.0)
			var ps := minf(well.size.x, well.size.y) * 0.34
			RU.draw_sigil(self, "plus", center - Vector2(ps, ps) * 0.5, ps, RU.RUNE, RU.GROOVE, 3.0)
		return

	if arena_kind == "ability":
		if drop_t > 0.01 or invalid > 0.01:
			RU.draw_soft_glow(self, rect.get_center(), rect.size * 0.72, Color("#F06A5A") if invalid > drop_t else Color("#7FE3F0"), maxf(drop_t, invalid) * 0.7)
		# User 2026-11-22 ("the mechanic icons are gone"): every ability socket shows its ability's own glyph again —
		# family-tinted when open, muted with a small lock pip when locked (clean frame, never the baked lock texture
		# under a glyph), and as a corner badge once a rune sits in it.
		if node != null and node.has("rune"):
			Icon.draw_rune_socket(self, rect, node, dim, hover_t, Icon.RUNE_ICON_RATIO, true, 0.0, func() -> void: _draw_state_rim(rect))
			if glyph != null:
				var bs := clampf(well.size.x * 0.34, 12.0, 18.0)
				var br := Rect2(Vector2(rect.position.x + 1.0, rect.end.y - bs - 1.0), Vector2(bs, bs))
				RU.draw_oct_poly(self, br.grow(1.5), (bs + 3.0) * Icon.WELL_CHAMFER, Color("#141520"))
				RU.draw_oct_poly(self, br, bs * Icon.WELL_CHAMFER, RU.WELL, Color(glyph_tint, 0.8), 1.0)
				draw_texture_rect(glyph, br.grow(-2.0), false, glyph_tint)
		else:
			GraphDraw.draw_ability_socket(self, rect, glyph, glyph_tint, locked, selected, hover_t, drop_t, invalid)
	elif node != null and node.has("rune"):
		Icon.draw_rune_socket(self, rect, node, dim, hover_t, Icon.RUNE_ICON_RATIO, true, visual_lift, func() -> void: _draw_state_rim(rect))   # I–V tab here too (asrin 12 Dec)
	elif glyph != null:
		draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), tex_r, false)
		var gs := well.size.x * (0.50 if locked else 0.62)
		var gr := Rect2(center - Vector2(gs, gs) * 0.5, Vector2(gs, gs))
		draw_texture_rect(glyph, gr, false, Color(S.TEXT_MUTED, 0.45) if locked else glyph_tint.lerp(Color.WHITE, 0.15 * hover_t))
		if not locked:
			_draw_state_rim(rect)

	if picked_glyph != null:
		# small dark seat so the badge never sits on the grade beads' light (QA claude_ui_pass1 P4)
		var pr := Rect2(Vector2(size.x - 12, size.y - 21), Vector2(18, 18))   # 14 -> 18 (asrin 12 Dec: icons too small); sits on the collar edge, clear of the I–V tab
		RU.draw_oct_poly(self, pr.grow(1.0), 5.0, Color("#141520"))
		RU.draw_oct_poly(self, pr, 4.5, RU.WELL, Color(picked_tint, 0.8), 1.2)
		draw_texture_rect(picked_glyph, pr.grow(-2.0), false, picked_tint)
	if arena_kind == "ability" and stack_existing + stack_pending > 1:
		var text: String = str(stack_existing + stack_pending)
		var seat := Rect2(Vector2(size.x - 18, -3), Vector2(20, 15))
		draw_rect(seat, Color("#141520"))
		draw_rect(seat.grow(-1.0), Color("#2D3044"))
		var count_font: Font = S.font("bold")
		var width: float = count_font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10).x
		draw_string(count_font, seat.position + Vector2((seat.size.x - width) * 0.5, 11.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, V8.INK)


func _draw_state_rim(r: Rect2) -> void:
	var col := Color(0, 0, 0, 0)
	var lw := 2.2
	if maxf(bad_t, invalid_flash) > 0.05 or no_effect:
		col = Color("#F06A5A", 0.96)
	elif drop_t > 0.05:
		col = Color("#7FE3F0", 0.98)
	elif selected:
		col = Color("#FFF7D6", 0.98)
		lw = 2.4
	elif hover_t > 0.2:
		col = Color("#7FE3F0", 0.78)
		lw = 2.0
	if col.a <= 0.01:
		return
	var rr := r.grow(-0.5 if selected else -1.0)
	var ch := minf(rr.size.x, rr.size.y) * Icon.OUTER_CHAMFER
	if selected:
		RU.draw_oct_poly(self, rr, ch, Color(0, 0, 0, 0), Color("#10111A", 0.88), lw + 1.8)
	RU.draw_oct_poly(self, rr, ch, Color(0, 0, 0, 0), col, lw)
