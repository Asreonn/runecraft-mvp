extends Control
const F := preload("res://ui/f2d.gd")
const Motion := preload("res://ui/ui_motion.gd")
const Narrator := preload("res://ui/tutorial/narrator_panel.gd")
const Marker := preload("res://scripts/vfx/coach_ground.gd")
const POINTER_HALF := Vector2(22, 28)
const POINTER_GAP := 10.0
const POINTER_PERIOD := 0.8
const FRAME_ARM := 26.0

var engine
var game
var narrator: Panel
var marker: Node3D
var time := 0.0

func setup(controller) -> void:
	engine = controller
	game = engine.game
	name = "TutorialCoach"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	narrator = Narrator.new()
	add_child(narrator)
	narrator.setup(engine)
	marker = Marker.new()
	game.vfx.add_child(marker)

func present() -> void:
	narrator.present()

func _process(dt: float) -> void:
	var enabled: bool = engine.scripted() and not game.intros.holding() and not game.hud.menu_open and (
		game.wave_state not in ["lost", "tutorial_won"])
	visible = enabled
	narrator.visible = enabled and engine.step_id() != "enemy_intro" and not game.structures.is_open()
	var target := str(engine.current().get("target", ""))
	var cell = engine.world_cell(target.trim_prefix("world:")) if target.begins_with("world:") else null
	marker.visible = enabled and cell != null and not game.structures.is_open()
	if marker.visible:
		var radius := float(game.world_rt.cfg.roads.compound_radius) if target == "world:castle" else 0.5
		if target == "world:camp:0":
			var center: Vector2i = game.camps.camps[0].cell
			for footprint: Vector2i in game.camps.camps[0].cells:
				radius = maxf(radius, Vector2(footprint - center).length() + 0.5)
		var at: Vector3 = game.cell_world(cell)
		if not game.cell_visible(cell):
			at.y = maxf(at.y, preload("res://scripts/world/fog_view.gd").TOP)
		marker.point_at(at, radius)
	time += dt
	if narrator.visible:
		narrator.layout_for(game.hud, dt)
	queue_redraw()

func _draw() -> void:
	if engine == null:
		return
	var step: Dictionary = engine.current()
	if step.is_empty() or game.structures.is_open():
		return
	var target := str(step.target)
	if marker.visible:
		var up := marker.global_position + Vector3.UP * Marker.PILLAR_HEIGHT
		if not game.cam.is_position_behind(up):
			var at: Vector2 = game.hud.viewport_to_ui(game.cam.unproject_position(up))
			var vp: Rect2 = game.hud.ui_rect()
			at.y -= POINTER_HALF.y + POINTER_GAP
			var safe := POINTER_HALF + Vector2(0, 6)
			at = at.clamp(safe, vp.size - safe)
			_pointer(at, 0.0)
	var anchor := str(step.get("secondary", "")) if target.begins_with("world:") else target
	if anchor.is_empty():
		return
	var rect: Rect2 = game.hud.anchor_rect(anchor)
	if not rect.has_area():
		return
	_frame(rect.grow(8.0))

func _frame(rect: Rect2) -> void:
	var breath := 0.5 if Motion.reduced_motion else 0.5 - 0.5 * cos(time * TAU / 1.2)
	var outer := rect.grow(3.0 * breath)
	draw_style_box(F.box("coach.halo"), outer.grow(6.0))
	var inlay_tint := Color(1, 1, 1, lerpf(0.45, 0.90, breath))
	var groove := F.tex("coach.line")
	var inlay := F.tex("coach.line_inlay")
	var at := [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]
	var bracket := F.tex("coach.frame")
	var glint := F.tex("coach.frame_gem")
	for i in 4:
		draw_set_transform(at[i], float(i) * PI * 0.5)
		var length := outer.size.x if i % 2 == 0 else outer.size.y
		if length > FRAME_ARM * 2.0:
			var edge := Rect2(FRAME_ARM, 0, length - FRAME_ARM * 2.0, groove.get_height())
			draw_texture_rect(groove, edge, true)
			draw_texture_rect(inlay, edge, true, inlay_tint)
		draw_texture(bracket, Vector2.ZERO)
		if not Motion.reduced_motion:
			var phase := fposmod(time - float(i) * 0.15, 1.2)
			var flash := maxf(0.0, 1.0 - absf(phase - 0.075) / 0.075)
			if flash > 0.0:
				draw_texture(glint, Vector2.ZERO, Color(1, 1, 1, flash))
	draw_set_transform(Vector2.ZERO)
	var vp: Vector2 = game.hud.ui_rect().size
	var c := outer.get_center()
	var room := [outer.position.y, outer.position.x, vp.x - outer.end.x, vp.y - outer.end.y]
	var side := 0
	for i in range(1, room.size()):
		if room[i] > room[side] + 8.0:
			side = i
	if room[side] < POINTER_HALF.y * 2.0 + POINTER_GAP + 6.0:
		return
	var distance := POINTER_HALF.y + POINTER_GAP
	var p := [Vector2(c.x, outer.position.y - distance), Vector2(outer.position.x - distance, c.y),
		Vector2(outer.end.x + distance, c.y), Vector2(c.x, outer.end.y + distance)]
	_pointer(p[side], [0.0, -PI * 0.5, PI * 0.5, PI][side])

func _pointer(at: Vector2, angle: float) -> void:
	var arrow := F.tex("coach.pointer")
	var axis := Vector2.UP.rotated(angle)
	var bob := 0.0
	if not Motion.reduced_motion:
		var opacities := [0.25, 0.15, 0.08]
		for i in range(opacities.size() - 1, -1, -1):
			draw_set_transform(at + axis * _bob(time - (i + 1) * 0.05), angle)
			draw_texture(arrow, -POINTER_HALF, Color(1, 1, 1, opacities[i]))
		bob = _bob(time)
	draw_set_transform(at + axis * bob, angle)
	draw_texture(arrow, -POINTER_HALF)
	draw_set_transform(Vector2.ZERO)

func _bob(at: float) -> float:
	return 3.0 * (1.0 - cos(at * TAU / POINTER_PERIOD))
