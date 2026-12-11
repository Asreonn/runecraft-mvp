extends Control
## World-anchored structure introduction (user 4 Dec: "no cinematic intro for structures — a UI panel above them in the
## world scene with the introduction / description, closed with an X button"). A compact granite panel (the intro
## card's 2D Factory parts) that follows the structure on screen; the game keeps running. Closing it marks the
## structure kind as seen (intro_director.seen.structures), so each kind is introduced once per account.

const F := preload("res://ui/f2d.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
const Tokens := preload("res://ui/tokens.gd")
const W := 300.0
const LINTEL_H := 40.0
const PAD := 12.0

signal closed(id: String)

var hud
var world_pos := Vector3.ZERO
var id := ""
var _body: Panel
var _desc: Label


func setup(h, kind_id: String, title_text: String, line: String, at: Vector3) -> void:
	hud = h
	id = kind_id
	world_pos = at
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lintel := Panel.new()
	lintel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lintel.add_theme_stylebox_override("panel", F.box("intro.body"))
	lintel.size = Vector2(W, LINTEL_H)
	add_child(lintel)
	var title := S.label(title_text, 18, Color.WHITE, "head")
	title.position = Vector2(PAD, 0)
	title.size = Vector2(W - PAD * 2.0 - 32.0, LINTEL_H)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	lintel.add_child(title)
	var x := preload("res://ui/hudv3_parts.gd").close_button(func():
		closed.emit(id)
		queue_free(), T.t("close"))
	x.position = Vector2(W - 10.0 - 32.0, (LINTEL_H - 32.0) * 0.5)
	lintel.add_child(x)
	_body = Panel.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_stylebox_override("panel", F.box("intro.body"))
	_body.position = Vector2(0, LINTEL_H + 4.0)
	add_child(_body)
	_desc = S.label(line, 14, Tokens.color("color.bone.50"))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.position = Vector2(PAD, PAD - 2.0)
	var text_w := W - PAD * 2.0
	# height from the font itself (a wrapped Label reports no height before layout; reset_size() collapsed it to 0 wide)
	var font: Font = _desc.get_theme_font("font")
	var fs: int = _desc.get_theme_font_size("font_size")
	var text_h: float = font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, text_w, fs, -1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	_desc.custom_minimum_size = Vector2(text_w, ceilf(text_h))
	_desc.size = Vector2(text_w, ceilf(text_h))
	_body.add_child(_desc)
	_body.size = Vector2(W, ceilf(text_h) + PAD * 2.0)
	size = Vector2(W, _body.position.y + _body.size.y)
	place()


## Called by intro_director every frame (it then lifts overlapping panels), so the order is fixed.
func place() -> void:
	if hud == null or hud.game == null or hud.game.cam == null:
		return
	var cam: Camera3D = hud.game.cam
	if cam.is_position_behind(world_pos + Vector3.UP * 1.6):
		visible = false
		return
	var p: Vector2 = hud.viewport_to_ui(cam.unproject_position(world_pos + Vector3.UP * 1.6))
	var vp: Vector2 = hud.ui_rect().size
	visible = p.x > -W and p.x < vp.x + W and p.y > -size.y and p.y < vp.y + size.y
	position = (p - Vector2(W * 0.5, size.y)).round()        # whole pixels (UI 1:1): bottom centre above the roof
