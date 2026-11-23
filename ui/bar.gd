extends Control
## Rune Language resource/damage bar using exported Penpot kit textures (assets/ui/rune/resource__bar__* and data__bar-element__*).

const UISkin := preload("res://ui/skin.gd")
const S := preload("res://ui/style.gd")

const FILL_COLORS := {
	"hp": Color("#E4505E"),
	"mana": Color("#5AA8F0"),
	"stone": Color("#C28BFF"),
	"wave": Color("#F2C14E"),
	"fire": Color("#FF9A3C"),
	"ice": Color("#7FE3F0"),
	"electric": Color("#B79BFF"),
	"poison": Color("#8ED45E"),
	"water": Color("#5AA8F0"),
	"blood": Color("#E4505E"),
	"gold": Color("#F2C14E"),
}

var kind := "hp"
var value := 1.0
var text := ""
var font_size := 13
var shine := 0.0
var segments := 5


func _init(k := "hp", sz := Vector2(220, 20)) -> void:
	kind = k
	custom_minimum_size = sz
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	# Carved groove well
	draw_rect(r, Color("#141520"))
	var inner := r.grow(-2.0)
	if inner.size.x <= 2.0 or inner.size.y <= 2.0:
		return
	draw_rect(inner, Color("#1B1D2A"))
	var fw := roundf(inner.size.x * clampf(value, 0.0, 1.0))
	var col: Color = FILL_COLORS.get(kind, Color("#F2C14E"))
	if fw >= 2.0:
		draw_rect(Rect2(inner.position, Vector2(fw, inner.size.y)), col)
		draw_rect(Rect2(inner.position, Vector2(fw, maxf(2.0, inner.size.y * 0.28))), col.lightened(0.28))
		if shine > 0.0:
			var x := roundf(fmod(shine, 1.0) * fw)
			draw_rect(Rect2(Vector2(inner.position.x + maxf(0.0, x - 14.0), inner.position.y), Vector2(minf(14.0, x), inner.size.y)), Color(1, 1, 1, 0.14))
	if segments > 1 and size.y <= 20.0:
		var step := inner.size.x / float(segments)
		for i in range(1, segments):
			var sx := roundf(inner.position.x + step * i)
			draw_line(Vector2(sx, inner.position.y), Vector2(sx, inner.end.y), Color("#141520"), 2.0)
	if text != "":
		var f := S.font("bold")
		var fs := font_size
		var ts := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pos := Vector2(roundf((size.x - ts.x) * 0.5), roundf(size.y * 0.5 + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5))
		draw_string_outline(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0.05, 0.05, 0.07, 0.95))
		draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ECE6D6"))
