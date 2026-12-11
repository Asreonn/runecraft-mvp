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
	# 2026-11-27: every camp warlord now also offers relics; the reveal hands over to that screen, Skip closes it
	if controller.is_open() and str(controller.meta().decision.get("mode", "")) == "artifact":
		t.check(modal.visible and modal.relic.visible, "the camp's relic offer follows the reveal")
		modal.relic.skip_btn.pressed.emit()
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
	# v3 visual-identity & no-receipt gameplay contracts
	_test_v3_contracts(g, t)
	t.finish()


func _test_v3_contracts(g, t) -> void:
	const RU := preload("res://ui/rune_ui.gd")
	var c = g.structures
	var modal = g.hud.structure_decision
	g.mana = 50000.0
	g.stones = 500
	# 1. Caravan: native 88px banner, 3 distinct voxel chests, zero RarityKeystone, confirming skips receipt modal
	var car_id := "v3_contract_caravan"
	g.map.pois.append({"id": car_id, "kind": "caravan", "cell": g.map.castle, "seraph": false})
	g.world_rt.vis.explore(g.map.castle)
	c.state(car_id).pending = [{"kind": "mana", "amount": 50}]
	t.check(c.interact(car_id), "v3 caravan opens")
	modal.refresh()
	var b_car: Control = modal._banner_holder.get_child(modal._banner_holder.get_child_count() - 1)
	t.check(is_equal_approx(b_car.size.y, 36.0), "caravan title: the in-panel title (36 px, never resized)", str(b_car.size))
	t.check(modal.options.size() >= 3 and modal.option_grid.find_children("RarityKeystone", "", true, false).is_empty(), "v3 caravan has 3 chests and zero fake tier keystones", str(modal.options.size()))
	t.check(modal.option_grid.find_children("ChestDiorama", "", true, false).size() == 3, "v3 caravan uses 3D chest diorama frames")
	modal._select(1)
	modal._confirm()
	t.check(not c.is_open() and modal.archetype != "receipt", "v3 caravan confirm skips receipt modal and closes directly", "open=%s arch=%s" % [c.is_open(), modal.archetype])

	# 2. Cave: direct DESCEND DEEPER CTA with cost pills, EXIT secondary, descending skips receipt modal and advances depth 1->2
	var cave_id := "v3_contract_cave"
	g.map.pois.append({"id": cave_id, "kind": "cave", "cell": g.map.castle, "seraph": false})
	c.state(cave_id).pending = [{"kind": "mana", "amount": 40}]
	t.check(c.interact(cave_id), "v3 cave opens")
	modal.refresh()
	var b_cave: Control = modal._banner_holder.get_child(modal._banner_holder.get_child_count() - 1)
	t.check(is_equal_approx(b_cave.size.y, 36.0), "cave title: the in-panel title (36 px, never resized)", str(b_cave.size))
	t.check(modal._direct_cave and modal._confirm_cost_row != null and modal.cancel_button.visible, "v3 cave uses direct DESCEND DEEPER CTA with embedded cost pills + EXIT")
	modal._confirm()
	t.check(c.is_open() and modal.archetype == "depth" and int(c.state(cave_id).depth) == 1, "v3 cave descend skips receipt modal and advances directly to depth 2")
	modal._cancel()
	t.check(not c.is_open() and c.state(cave_id).used, "v3 cave leave claims bag and closes")

	# 3. Tribe: real 3D structure diorama frames, zero RarityKeystone, zero redundant TribeHeader
	var tribe_id := "v3_contract_tribe"
	g.map.pois.append({"id": tribe_id, "kind": "tribe", "cell": g.map.castle, "seraph": false})
	c.state(tribe_id).offers = [car_id]
	c._open({"mode": "structure", "poi": tribe_id})
	modal.refresh()
	t.check(modal.body.find_children("TribeHeader", "", true, false).is_empty(), "v3 tribe has no redundant KEŞFET section header")
	t.check(modal.option_grid.find_children("RarityKeystone", "", true, false).is_empty(), "v3 tribe structure cards have zero fake tier keystones")
	t.check(modal.option_grid.find_children("StructureDiorama", "", true, false).size() == modal.options.size(), "v3 tribe uses architectural StructureDiorama frames")
	c._close()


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
