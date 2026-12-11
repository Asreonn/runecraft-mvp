extends Panel
const F := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/hudv3_parts.gd")
const S := preload("res://ui/style.gd")
const T := preload("res://ui/i18n.gd")
const K := preload("res://ui/keyword_text.gd")
const Tokens := preload("res://ui/tokens.gd")
const Motion := preload("res://ui/ui_motion.gd")
const DIMENSIONS := Vector2(600, 168)

var coach
var title: Label
var waiting: TextureRect
var body: RichTextLabel
var pips: HBoxContainer
var next: Button
var skip: Button
var age := 1.0
var shown_step := ""

func setup(controller) -> void:
	coach = controller
	name = "Narrator"
	size = DIMENSIONS
	add_theme_stylebox_override("panel", F.box("coach.narrator"))
	mouse_filter = Control.MOUSE_FILTER_STOP
	Parts.dress(self)
	var emblem := TextureRect.new()
	emblem.texture = F.tex("coach.emblem")
	emblem.position = Vector2(12, 36)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(emblem)
	waiting = TextureRect.new()
	waiting.texture = F.tex("coach.action")
	waiting.pivot_offset = waiting.texture.get_size() * 0.5
	waiting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(waiting)
	title = S.label("", 22, Tokens.color("color.gold.300"), "head")
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	body = RichTextLabel.new()
	body.position = Vector2(112, 49)
	body.size = Vector2(464, 59)
	body.bbcode_enabled = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_font_override("normal_font", S.font())
	body.add_theme_font_size_override("normal_font_size", 17)
	body.add_theme_color_override("default_color", Tokens.color("color.bone.50"))
	add_child(body)
	pips = HBoxContainer.new()
	pips.position = Vector2(112, 127)
	pips.size = Vector2(200, 24)
	pips.add_theme_constant_override("separation", 7)
	add_child(pips)
	skip = Parts.button("", "secondary", Vector2(138, 40))
	next = Parts.button("", "primary", Vector2(108, 40))
	for button in [skip, next]:
		button.add_theme_font_size_override("font_size", 16)
		add_child(button)
	skip.pressed.connect(coach.skip)
	next.pressed.connect(coach.next)

func present() -> void:
	var step: Dictionary = coach.current()
	if step.is_empty():
		hide()
		return
	if str(step.id) == shown_step:
		return
	shown_step = str(step.id)
	age = 0.0
	var prefix := "tut_" + str(step.id)
	title.text = T.t(prefix + "_title")
	body.text = K.format(T.t(prefix + "_body"))
	next.visible = step.advance is String
	waiting.visible = not next.visible
	title.reset_size()
	var glyph_width := waiting.texture.get_width() + 8.0 if waiting.visible else 0.0
	var title_group_width := title.size.x + glyph_width
	var title_left := roundf((size.x - title_group_width) * 0.5)
	title.position = Vector2(title_left + glyph_width, 0)
	waiting.position = Vector2(title_left, 8)
	waiting.rotation = 0.0
	Parts.set_title_gap(self, title_group_width + 24.0)
	skip.text = T.t("tut_skip")
	next.text = T.t("tut_next")
	next.position = Vector2(460, 116)
	skip.position = Vector2(314 if next.visible else 430, 116)
	for child in pips.get_children():
		pips.remove_child(child)
		child.queue_free()
	var steps: Array = coach.config.steps
	var chapter: int = int(step.chapter)
	var members := steps.filter(func(row): return int(row.chapter) == chapter)
	var current := members.find(step)
	for i in members.size():
		var pip := TextureRect.new()
		var state := "active" if i == current else ("done" if i < current else "default")
		pip.texture = F.tex("coach.pip", state)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
	var chapters := int(steps[-1].chapter)
	if chapters > 1:
		pips.add_child(S.label("%d/%d" % [chapter, chapters], 14))

func layout_for(hud, dt: float) -> void:
	var viewport: Vector2 = hud.ui_rect().size
	var x := (viewport.x - size.x) * 0.5
	var bottom := viewport.y - 24.0
	var left: Rect2 = hud.anchor_rect("bottom_left")
	var right: Rect2 = hud.anchor_rect("right_panel")
	if left.has_area() and x < left.end.x + 12.0:
		x = left.end.x + 12.0
	if right.has_area() and x + size.x > right.position.x - 12.0:
		x = maxf(24.0, right.position.x - size.x - 12.0)
	if left.has_area() and x < left.end.x + 12.0:
		bottom = minf(bottom, left.position.y - 36.0)
	age += dt
	if waiting.visible:
		waiting.rotation = 0.0 if Motion.reduced_motion else fposmod(age, 8.0) * TAU / 8.0
	var slide := 1.0 if Motion.reduced_motion else smoothstep(0.0, 0.25, age)
	position = Vector2(x, bottom - size.y + (1.0 - slide) * 24.0)
	modulate.a = slide
