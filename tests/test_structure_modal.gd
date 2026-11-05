extends RefCounted
## Headless geometry/input acceptance only. Penpot appearance and real pointer checks remain on the host.

func run(_game, t) -> void:
	var g = await t.fresh_game()
	t.context = "structure_modal"
	g.campaign.run.modifiers.boss_reveal = true
	g.campaign.run.modifiers.seraph = true
	var controller = g.structures
	var hud = g.hud
	var modal = hud.structure_decision
	g.paused = false
	t.check(controller.after_camp(5), "real hidden POIs open the decision screen after a boss")
	t.check(modal.visible and g.paused and is_zero_approx(g.time_mult()), "decision uses the menu pause path")
	var before_time: float = g.now
	g._process(0.5)
	t.check(is_equal_approx(g.now, before_time), "simulation time freezes while the modal owns pause")
	var speed: float = g.speed
	_key(hud, KEY_SPACE)
	_key(hud, KEY_2)
	_key(hud, KEY_N)
	t.check(g.paused and g.speed == speed and g.wave == 0, "world pause, speed and wave shortcuts are blocked")
	hud.open_menu()
	t.check(not hud.menu_open and modal.visible, "menu cannot take the structure modal's pause ownership")
	_key(hud, KEY_ESCAPE)
	t.check(modal.visible and controller.is_open(), "mandatory reveal cannot be dismissed with Esc")
	t.check(modal.options.size() > 0 and modal.options.size() <= 3 and modal.confirm_button.disabled, "compact options require explicit selection before confirmation")
	await _geometry(g, t)
	t.context = "structure_modal"
	var decision: Dictionary = controller.meta().decision
	var target: Dictionary = controller.poi(str(decision.offers[0]))
	var target_cell: Vector2i = target.cell
	modal.options[0].pressed.emit()
	t.check(controller.is_open() and not g.cell_visible(target_cell) and not modal.confirm_button.disabled, "selecting a card does not reveal or grant a reward")
	modal.confirm_button.pressed.emit()
	t.check(not controller.is_open() and not modal.visible and g.cell_visible(target_cell), "confirm commits the real reveal and closes the modal")
	t.check(not g.paused, "closing restores the previous running state")
	# Cancel is legal before committing a Seraph roll and does not consume its reward rights.
	var optional: Dictionary = {}
	for p in g.map.get("pois", []):
		if controller.data().kinds.has(str(p.kind)):
			optional = p
			break
	t.check(not optional.is_empty(), "optional structure fixture exists")
	if not optional.is_empty():
		g.paused = true
		controller._open({"mode": "seraph", "poi": str(optional.id)})
		var before: Dictionary = controller.state(str(optional.id)).duplicate(true)
		_key(hud, KEY_ESCAPE)
		t.check(not controller.is_open() and not modal.visible and controller.state(str(optional.id)) == before, "Esc cancels Seraph confirmation without rolling or consuming anything")
		t.check(g.paused, "closing preserves a pause that predates the decision")
	t.finish()


func _geometry(g, t) -> void:
	var hud = g.hud
	var modal = hud.structure_decision
	var parent: Node = hud.get_parent()
	var probe := SubViewport.new()
	probe.name = "StructureHeadlessLayoutProbe"
	probe.disable_3d = true
	probe.render_target_update_mode = SubViewport.UPDATE_DISABLED
	probe.size_2d_override_stretch = true
	t.root.add_child(probe)
	hud.reparent(probe)
	for physical: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1440, 1080), Vector2i(2560, 1080), Vector2i(1080, 1920)]:
		t.context = "structure_modal/%dx%d" % [physical.x, physical.y]
		var factor: float = minf(float(physical.x) / 1920.0, float(physical.y) / 1080.0)
		probe.size = physical
		probe.size_2d_override = Vector2i(roundi(float(physical.x) / factor), roundi(float(physical.y) / factor))
		await t.process_frame
		await t.process_frame
		var screen: Rect2 = hud.ui_rect()
		var panel: Rect2 = modal.panel.get_global_rect()
		t.check(screen.encloses(panel), "panel fits the logical canvas", str(panel))
		t.check(panel.get_center().distance_to(screen.get_center()) <= 1.0, "decision is centered", str(panel))
		t.check(modal.options.all(func(option): return panel.encloses(option.get_global_rect()) and option.size.x > 0 and option.size.y > 0), "all reveal cards are visible inside the panel")
		t.check(panel.encloses(modal.confirm_button.get_global_rect()) and not modal.cancel_button.visible, "mandatory confirm fits and cancel is hidden")
	hud.reparent(parent)
	probe.queue_free()
	await t.process_frame
	await t.process_frame


func _key(hud, code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	hud._input(event)
