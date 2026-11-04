extends "res://tests/ui/run_ui.gd"
## Real pointer checks for CanvasLayer scale, preserving world projection and input mapping.
func _initialize() -> void:
	_scale_run.call_deferred()

func _c(ctrl: Control) -> Vector2:
	return ctrl.get_global_transform_with_canvas() * (ctrl.size * 0.5)

func _rect(ctrl: Control) -> Rect2:
	var transform := ctrl.get_global_transform_with_canvas()
	return Rect2(transform * Vector2.ZERO, transform.basis_xform(ctrl.size))

func _scale_run() -> void:
	var g = await fresh_game()
	if g == null:
		_done()
		return
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--shots" and i + 1 < args.size(): shots = args[i + 1]
	var hud = g.hud
	await _wait(0.8)
	var screen := root.get_visible_rect()
	var camera: Transform3D = g.cam.global_transform
	var zoom: float = g.cam.size
	var minimum: float = 1.0
	for factor: float in [1.0, 0.9, 0.8]:
		context = "ui-scale/%.0f%%" % (factor * 100)
		g.apply_setting("ui_scale", factor)
		await _wait(0.12)
		hud.select_tab("craft", false)
		await _wait(0.1)
		check(hud.root.size.is_equal_approx(screen.size / factor), "logical UI grows as physical controls shrink")
		check(g.cam.global_transform.is_equal_approx(camera) and is_equal_approx(g.cam.size, zoom), "UI scaling preserves world camera projection")
		check(is_equal_approx(_rect(hud.right_panel).size.x, 604.0 * factor), "side panel and contents scale together")
		check(absf(_rect(hud.right_panel).end.x - (screen.end.x - 24.0 * factor)) < 1, "scaled right panel retains edge anchor")
		check(screen.encloses(_rect(hud.right_panel)), "scaled panel stays inside physical viewport")
		check(is_equal_approx(hud.root.get_node("WavePlaque").size.x, 544.0), "wave bar has the wider 544px design with side padding")
		check(hud.tip_layer.scale == Vector2.ONE * factor and hud.fx_canvas.scale == Vector2.ONE * factor and hud.menu_layer.scale == Vector2.ONE * factor, "tooltip modal and effects share UI scale")
		# Real pointer uses transformed coordinates. A scaled tab must remain clickable.
		await _click(_c(hud.tabs.shop))
		check(hud.current_tab == "shop" and not hud.panel_collapsed, "real click opens scaled Merchant tab")
		await _click(_c(hud.tabs.craft))
		check(hud.current_tab == "craft", "real click returns to scaled Craft")
		await _click(_c(hud.menu_button))
		check(hud.menu_open and screen.encloses(_rect(hud.menu_modal)), "scaled menu opens inside physical viewport")
		hud.settings_box.visible = true
		await _wait(0.1)
		var slider: HSlider = hud.settings_box.get_node("UIScaleSetting/UIScaleSlider")
		check(is_equal_approx(float(g.settings.ui_scale), factor), "scale saved as a user setting")
		# Keep the settings widget synchronized when the setting was exercised through the API.
		slider.set_value_no_signal(factor)
		hud.close_menu()
		await _shot("scale_%d" % roundi(factor * 100))
	# The actual setting widget drives a live change through its normal signal.
	hud.open_menu()
	hud.settings_box.visible = true
	await _wait(0.1)
	var slider: HSlider = hud.settings_box.get_node("UIScaleSetting/UIScaleSlider")
	slider.value = 0.9
	await _wait(0.1)
	check(is_equal_approx(hud.ui_scale_factor, 0.9), "settings slider applies 90 percent live")
	hud.close_menu()
	g.selected_body = -1
	g.select_tower(null)
	hud.select_tab("craft", false)
	# Run the existing real drag/drop suite at 90%, including inventory→world socketing.
	await _drag_checks(g)
	context = "ui-scale/world-anchor"
	var tower = build(g)
	g.select_tower(tower)
	await _wait(0.3)
	var foot: Vector2 = g.cam.unproject_position(tower.global_position)
	check(screen.encloses(_rect(hud.card_ui.sell_btn)) and _rect(hud.tower_card).encloses(_rect(hud.card_ui.sell_btn)), "scaled tower actions stay inside the tower card")
	hud.show_tip("Scale tooltip", hud.sock_slot)
	await _wait(0.1)
	check(screen.encloses(_rect(hud.tip)), "scaled tooltip fits physical viewport")
	g.apply_setting("ui_scale", 1.0)
	g.sell_tower(tower)
	_done()
