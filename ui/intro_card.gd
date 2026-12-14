extends Control
const F := preload("res://ui/f2d.gd")
const T := preload("res://ui/i18n.gd")
const S := preload("res://ui/style.gd")
const Tokens := preload("res://ui/tokens.gd")
const Motion := preload("res://ui/ui_motion.gd")
const Towers := preload("res://ui/hud_towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
const DIMENSIONS := Vector2(360, 172)
const BAR_H := 64.0
const CARD_IN := 0.3
const BAR_IN := 0.35
const BAR_OUT := 0.3

var hud
var subject := Vector3.ZERO
var panel: Control
var title: Label
var lintel: TextureRect
var portrait: TextureRect
var portrait_frame: TextureRect
var role: Label
var chip: Panel
var description: Label
var granite: Panel
var cont: Label
var size_now := DIMENSIONS             # grows with a long description (_fit_body)
var top: TextureRect
var bottom: TextureRect
var screen_subject := Vector2.ZERO
var side := 0.0
var leader := false
var bar_progress := 0.0

func setup(h) -> void:
	hud = h
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top = _picture(self, F.tex("intro.letterbox"), Rect2(0, 0, 2, BAR_H))
	bottom = _picture(self, F.tex("intro.letterbox"), Rect2(0, 0, 2, BAR_H))
	bottom.flip_v = true
	for bar in [top, bottom]:
		bar.stretch_mode = TextureRect.STRETCH_TILE
		bar.modulate.a = 0.92
	panel = Control.new()
	panel.size = DIMENSIONS
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	granite = Panel.new()
	granite.position = Vector2(0, 52)
	granite.size = Vector2(360, 120)
	granite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	granite.add_theme_stylebox_override("panel", F.box("intro.body"))
	panel.add_child(granite)
	lintel = _picture(panel, null, Rect2(0, 0, 360, 52))
	title = S.label("", 28, Color.WHITE, "head")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.position = Vector2(28, 0)
	title.size = Vector2(304, 52)
	panel.add_child(title)
	portrait_frame = _picture(panel, F.tex("intro.portrait"), Rect2(12, 76, 72, 72))
	portrait = _picture(panel, null, Rect2(12, 76, 72, 72))
	chip = Panel.new()
	chip.position = Vector2(96, 64)          # ≥ 12 px below the lintel (UI_RULES §2)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", F.box("chip.label"))
	panel.add_child(chip)
	role = S.label("", 14, Tokens.color("color.bone.50"), "bold")
	role.position = Vector2(10, 0)
	role.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(role)
	description = S.label("", 16, Tokens.color("color.bone.50"))
	description.position = Vector2(96, 101)
	description.size = Vector2(252, 59)      # bottom 12 px inside the 172 px body
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(description)
	# 4 Dec: the card waits for the player — a quiet continue key on the lintel's right
	cont = S.label(T.t("intro_continue"), 12, Tokens.color("color.bone.50"), "bold")
	cont.name = "Continue"
	cont.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cont.position = Vector2(200, 64)
	cont.size = Vector2(148, 32)
	cont.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cont.modulate.a = 0.75
	panel.add_child(cont)
	hide()

func _picture(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = texture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(pic)
	pic.position = rect.position
	pic.size = rect.size
	return pic

func begin(row: Dictionary) -> void:
	var id := str(row.id)
	var enemy: bool = row.group == "enemies"
	var tower: bool = row.group == "bodies"
	var merchant := id.begins_with("merchant_")
	lintel.texture = F.tex("intro.lintel", "enemy" if enemy else ("tower" if tower else "default"))
	title.add_theme_color_override("font_color", Tokens.color("color.bone.50" if enemy else "color.ink.900"))
	title.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	portrait_frame.visible = enemy
	if enemy:
		var subject_ref: Variant = row.get("subject")
		var actor: Variant = subject_ref.get_ref() if subject_ref is WeakRef else null
		var name_key := str(actor.display_name_key) if is_instance_valid(actor) else ""
		title.text = T.t(name_key if not name_key.is_empty() else "enemy_" + id + "_name")
		role.text = T.t("intro_role_" + id) if T.has("intro_role_" + id) else preload("res://scripts/enemy_info.gd").info(id, hud.game).role
		portrait.texture = F.tex("render.enemy72", actor.portrait_id() if is_instance_valid(actor) and actor.has_method("portrait_id") else id)
	elif tower:
		title.text = Towers.body_name(id)
		role.text = T.t("intro_role_" + Bodies.role(id))
		portrait.texture = F.tex("portrait.body72", "%s_g%d" % [id, int(row.grade)])
	elif merchant:
		var archetype := id.trim_prefix("merchant_")
		var stall: Dictionary = {"runesmith": "rune_trader", "tower_smith": "tower_architect",
			"charm_seller": "rune_trader", "pack_trader": "rune_trader", "artifact_keeper": "relic_dealer"}
		var key := str(stall.get(archetype, archetype))
		title.text = T.t("intro_name_" + archetype)
		role.text = T.t("intro_role_merchant")
		portrait.texture = F.tex("render.stall72", key)
	else:
		title.text = T.t("structure_" + id)
		role.text = T.t("intro_role_structure")
		portrait.texture = F.tex("render.structure72", str({"watchtower": "runestone", "forge": "caravan"}.get(id, id)))
	description.text = preload("res://scripts/enemy_info.gd").info(id, hud.game).desc if enemy else T.t("intro_" + id + "_line")
	chip.size = Vector2(role.get_minimum_size().x + 20, 32)
	role.size = Vector2(chip.size.x - 20, 32)
	_fit_body()
	panel.modulate.a = 0.0
	bar_progress = 0.0
	side = 0.0
	leader = false
	show()
	update_intro(0.0)

## User 13 Dec 2026: long descriptions (champions) ran out of the card. The body grows with the text; the continue key
## moves under the text when the role chip would reach it.
func _fit_body() -> void:
	description.size = Vector2(252, 0)
	var text_h := description.get_combined_minimum_size().y
	var cont_below := chip.position.x + chip.size.x + 8.0 > cont.position.x + cont.size.x - cont.get_minimum_size().x
	var h := maxf(DIMENSIONS.y, description.position.y + text_h + (36.0 if cont_below else 0.0) + 12.0)
	description.size = Vector2(252, text_h)
	cont.position = Vector2(200, h - 12.0 - 32.0) if cont_below else Vector2(200, 64)
	size_now = Vector2(DIMENSIONS.x, h)
	panel.size = size_now
	granite.size = Vector2(DIMENSIONS.x, h - 52.0)


func update_intro(elapsed: float) -> void:
	bar_progress = _progress(elapsed, BAR_IN)
	_place_bars(bar_progress)
	hud.set_intro_opacity(1.0 - bar_progress)
	var intro_pos: Vector2 = hud.game.cam.unproject_position(subject)
	screen_subject = hud.viewport_to_ui(intro_pos)
	var vp: Vector2 = hud.ui_rect().size
	if side == 0.0 and elapsed >= BAR_IN:
		side = 1.0 if screen_subject.x < vp.x * 0.5 else -1.0
	var x := screen_subject.x + 40.0 if side > 0.0 else screen_subject.x - 40.0 - size_now.x
	var bounds := Vector2(24, BAR_H + 12)
	var rest := Vector2(x, screen_subject.y - size_now.y * 0.5).clamp(bounds, vp - size_now - bounds)
	var reveal := _progress(maxf(0.0, elapsed - BAR_IN), CARD_IN) if elapsed >= BAR_IN else 0.0
	panel.position = rest - Vector2(side * 32.0 * (1.0 - reveal), 0.0)
	panel.modulate.a = reveal
	leader = reveal > 0.0
	queue_redraw()

func _place_bars(progress: float) -> void:
	var view: Vector2 = hud.ui_rect().size
	top.position.y = -BAR_H * (1.0 - progress)
	bottom.position.y = view.y - BAR_H * progress
	top.size.x = view.x
	bottom.size.x = view.x

func _progress(value: float, seconds: float) -> float:
	return 1.0 if Motion.reduced_motion else smoothstep(0.0, seconds, value)

func leave() -> void:
	var old := bar_progress
	var tween := create_tween().set_parallel().set_ignore_time_scale(true)
	tween.tween_property(panel, "modulate:a", 0.0, Motion.duration(0.2))
	tween.tween_method(func(p: float):
		_place_bars(p)
		hud.set_intro_opacity(1.0 - p)
		queue_redraw(), old, 0.0, Motion.duration(BAR_OUT)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func finish() -> void:
	hide()
	hud.set_intro_opacity(1.0)

func _draw() -> void:
	if not leader:
		return
	var from := panel.position + Vector2(0.0 if side > 0.0 else size_now.x, size_now.y * 0.5)
	var offset := screen_subject - from
	draw_set_transform(from, offset.angle())
	var tint := Color(1, 1, 1, panel.modulate.a)
	draw_texture_rect(F.tex("intro.line"), Rect2(0, -1, offset.length(), 2), true, tint)
	draw_set_transform(screen_subject)
	draw_texture(F.tex("intro.dot"), Vector2(-3, -3), tint)
	draw_set_transform(Vector2.ZERO)
