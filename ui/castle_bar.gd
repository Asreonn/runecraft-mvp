extends Control
## The castle's HP above the castle in the game world (user, 2026-11-02: HP is a real gauge, so it belongs on the castle;
## mana and stones are counters in the top left). HUD v3 (user 29 Nov chose option B): the castle medallion — a chamfered square (11 Dec; an octagon before)
## with the castle sigil and the HP number; the HP drains along its border. Under 30 % the sigil and number turn red.
## Follows the castle on screen every frame; hidden while the castle is off screen.

const V3 := preload("res://ui/hudv3_parts.gd")
const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const Tokens := preload("res://ui/tokens.gd")

var game
var bar: Control          # the medallion (kept as `bar` for hud.bars["hp"])
var ring
var sigil: TextureRect
var caption: Label
var _crit := false


func setup(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spec: Dictionary = V3.MEDALLION.medallion_castle
	var side := float(spec.r) * 2.0 + 8.0
	bar = Control.new()
	bar.size = Vector2(side, side)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.add_child(V3.medallion("medallion_castle", Vector2(side, side) * 0.5))
	ring = V3.PolyProgress.new(spec, Tokens.color("color.red.400"))
	bar.add_child(ring)
	sigil = Parts.picture(Kit.icon_tight("ui", "castle", Tokens.color("color.bone.100")), Vector2(18, 18))
	sigil.position = Vector2(side * 0.5 - 9, side * 0.5 - 18.0)
	bar.add_child(sigil)
	caption = Parts.label("", "batch_d.type.number", "color.text.number")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(0, side * 0.5 - 1.0)
	caption.size = Vector2(side, 22)
	caption.add_theme_font_size_override("font_size", 15)
	bar.add_child(caption)


func refresh() -> void:
	var v := float(game.castle_hp) / float(maxi(game.castle_max, 1))
	ring.set_progress(v)
	var txt := str(game.castle_hp)
	if caption.text != txt:
		caption.text = txt
	bar.tooltip_text = "%d / %d" % [game.castle_hp, game.castle_max]
	var crit := v < 0.3
	if crit != _crit:
		_crit = crit
		caption.add_theme_color_override("font_color", Tokens.color("color.red.300") if crit else Tokens.color("color.text.number"))
		sigil.texture = Kit.icon_tight("ui", "castle", Tokens.color("color.red.300") if crit else Tokens.color("color.bone.100"))


func _process(_dt: float) -> void:
	if game == null or game.cam == null or game.wb == null:
		return
	var top: Vector3 = game.wb.castle_pos + Vector3(0, 3.4, 0)
	var vp: Vector2 = game.hud.ui_rect().size
	if game.cam.is_position_behind(top):
		visible = false
		return
	var p: Vector2 = game.hud.viewport_to_ui(game.cam.unproject_position(top))
	visible = Rect2(Vector2.ZERO, vp).grow(-20).has_point(p)
	bar.position = p - bar.size * 0.5
