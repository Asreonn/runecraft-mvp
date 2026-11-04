extends "res://ui/slot.gd"
## Existing Slot ownership/input contract, using only the v8 socket and seal artwork.
const V8 := preload("res://ui/style_v8.gd")

var arena_kind := "ability" # ability | host | satellite
var picked_glyph: Texture2D
var visual_lift := 0.0


func _init(g, k: String, i: Variant = -1, extent := Vector2(64, 64)) -> void:
	super(g, k, i, extent)


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var rect := Rect2(Vector2.ZERO, size)
	# square sockets like the earlier table (user, 2026-11-03); a donor's satellite is drawn as its nested rune circle
	# by the links layer, so the slot itself only shows hover / drag light
	if arena_kind == "ability":
		var st := "normal"
		if locked:
			st = "locked"
		elif bad_t > 0.01:
			st = "invalid"
		elif drop_t > 0.01:
			st = "drop"
		elif selected:
			st = "selected"
		if drop_t > 0.01 or bad_t > 0.01:
			draw_texture_rect(UISkin.tex("slot5_glow_bad" if bad_t > drop_t else "slot5_glow"), rect.grow(rect.size.x * 0.25), false, Color(1, 1, 1, maxf(drop_t, bad_t) * 0.7))
		draw_style_box(_box(st), rect)
	if arena_kind == "ability" and node != null and node.has("rune"):
		# a filled socket shows its newest donor rune; the ability icon moves to the corner
		var extent := Vector2.ONE * size.x * 0.66
		draw_texture_rect(V8.tex("rune_%s_g%d" % [node.rune, clampi(int(node.grade), 1, 5)]), Rect2(size * 0.5 - extent * 0.5, extent), false)
		if glyph != null:
			draw_texture_rect(glyph, Rect2(Vector2(4, size.y - 20), Vector2(16, 16)), false, glyph_tint)
	elif arena_kind == "ability" and glyph != null:
		var extent := Vector2(24, 24)
		draw_texture_rect(glyph, Rect2(size * 0.5 - extent * 0.5, extent), false, Color(S.TEXT_MUTED, 0.55) if locked else glyph_tint)
	elif node != null and node.has("rune"):
		var extent := Vector2.ONE * (30.0 if arena_kind == "satellite" else 64.0)
		draw_texture_rect(V8.tex("rune_%s_g%d" % [node.rune, clampi(int(node.grade), 1, 5)]), Rect2(size * 0.5 - extent * 0.5 + Vector2(0, visual_lift), extent), false)
	elif hint != "":
		var font: Font = S.font("medium")
		var width: float = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_CENTER, -1, 20).x
		draw_string(font, Vector2((size.x - width) * 0.5, size.y * 0.5 + 7), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, V8.DIM)
	if picked_glyph != null:
		draw_texture_rect(picked_glyph, Rect2(Vector2(size.x - 20, size.y - 20), Vector2(14, 14)), false, glyph_tint)
	if locked:
		draw_texture_rect(V8.tex("icon_lock"), Rect2(size - Vector2(18, 18), Vector2(12, 12)), false, Color(1, 1, 1, 0.65))
	if arena_kind == "ability" and stack_existing + stack_pending > 0:
		var text: String = str(stack_existing + stack_pending)
		var seat := Rect2(Vector2(size.x - 25, 2), Vector2(26, 16))
		draw_texture_rect(V8.tex("badge8"), seat, false)
		var count_font: Font = S.font("bold")
		var width: float = count_font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10).x
		draw_string(count_font, seat.position + Vector2((seat.size.x - width) * 0.5, 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, V8.INK)
