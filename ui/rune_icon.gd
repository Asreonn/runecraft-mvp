extends RefCounted
const UISkin := preload("res://ui/skin.gd")
## Draws a rune the way loot is shown: the slot's well is filled with its grade light (rcui / grade_g1…g5 — grey,
## green, blue, purple, gold, brightest at the bottom), the Penpot rune cube on top, and donor-coloured graft marks at
## the top-right. No grade pips and nothing round: the grade reads from the light colour.

## `frame` (optional) draws the slot rim as a top layer: called after the light + icon, before marks / tier text.
## light: when given (slot15 layering, user 2026-11-05) the grade light fills that rect — the full cell under the
## frame — with the slot15_glow_g* art; otherwise the old grade_g* light fills the well.
static func draw(ci: CanvasItem, well: Rect2, node, game, dim := false, lift := 0.0, frame := Callable(), light := Rect2()) -> void:
	if node == null:
		return
	if node.has("tower"):
		var skin := preload("res://ui/merchant_skin.gd")
		var rarity := str(node.rarity)
		_light(ci, skin.QUALITIES.find(rarity) + 1, well, light)
		var side := minf(well.size.x, well.size.y) * 0.66
		ci.draw_texture_rect(UISkin.tex("icon_cl_" + str(node.tower)), Rect2(well.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, skin.colour(rarity))
		if frame.is_valid(): frame.call()
		return
	if node.has("passive"):
		var tier := clampi(int(node.tier), 1, 5)
		_light(ci, tier, well, light)
		var side := minf(well.size.x, well.size.y) * 0.65
		ci.draw_texture_rect(UISkin.tex("icon_pa_" + str(node.passive)), Rect2(well.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
		if frame.is_valid(): frame.call()
		var f := preload("res://ui/style.gd").font("bold")
		var text: String = ["I", "II", "III", "IV", "V"][tier - 1]
		var fs := maxi(10, int(well.size.x * 0.2))
		ci.draw_string(f, Vector2(well.end.x - 12, well.end.y - 2), text, HORIZONTAL_ALIGNMENT_RIGHT, -1, fs, Color("#ECE6D6"))
		return
	var g := clampi(int(node.grade), 1, 5)
	_light(ci, g, well, light, dim)   # loot light (decision 11)
	var s := minf(well.size.x, well.size.y) * (0.84 + 0.04 * lift)
	var r := Rect2(well.get_center() - Vector2(s, s) * 0.5 - Vector2(0, 2.0 * lift), Vector2(s, s))
	ci.draw_texture_rect(UISkin.tex("rune_%s_g%d" % [node.rune, g]), r, false, Color(0.55, 0.55, 0.6) if dim else Color.WHITE)
	if frame.is_valid(): frame.call()
	# graft marks: small diamonds in the donors' colours (first 3 direct donors) + the recipe size when it is bigger
	var donors := []
	for ab in node.grafts:
		for d in node.grafts[ab]:
			donors.append(d)
	if donors.is_empty():
		return
	for i in mini(donors.size(), 3):
		var dc: Dictionary = game.rune_colors(donors[i].rune)
		var p := Vector2(well.end.x - 6.0 - i * 8.0, well.position.y + 6.0)
		ci.draw_texture_rect(UISkin.tex("seal8"), Rect2(p - Vector2(5, 5), Vector2(10, 10)), false, Color(dc.core))
	var total: int = game.rl.node_size(node) - 1
	if total > 3:
		var f := preload("res://ui/style.gd").font("bold")
		var t := "+%d" % total
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var at := Vector2(well.end.x - w - 3.0, well.position.y + 21.0)
		ci.draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color("#100F14"))
		ci.draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#D8FBFF"))


static func _light(ci: CanvasItem, g: int, well: Rect2, light: Rect2, dim := false) -> void:
	var tint := Color(0.7, 0.7, 0.72) if dim else Color.WHITE
	if light.has_area():
		ci.draw_texture_rect(UISkin.tex("slot15_glow_g%d" % g), light, false, tint)
	else:
		ci.draw_texture_rect(UISkin.tex("grade_g%d" % g), well, false, tint)

