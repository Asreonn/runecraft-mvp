extends RefCounted
## Small drawing / widget helpers shared by several UI files (free-model review: _badge existed twice).

const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")


## A Penpot badge plate (`badge_rune` / `badge_dark`) with a short white label, right-aligned at `at`.
static func badge(ci: CanvasItem, text: String, at: Vector2, tex := "badge_dark") -> void:
	var f := S.font("bold")
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 10.0
	var rr := Rect2(at - Vector2(w, 0), Vector2(w, 16))
	ci.draw_style_box(UISkin.box(tex, Vector4(5, 5, 5, 5)), rr)
	ci.draw_string(f, rr.position + Vector2(5, 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
