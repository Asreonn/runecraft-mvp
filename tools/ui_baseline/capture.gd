extends SceneTree
## BASELINE-001. Uses shipped controls and seeded, ephemeral game state.

const T := preload("res://ui/i18n.gd")
const Account := preload("res://scripts/meta/account.gd")
const Trees := preload("res://scripts/meta/tree_engine.gd")
const Progression := preload("res://scripts/meta/progression.gd")
const Menu := preload("res://ui/meta_menu.gd")
const Artifacts := preload("res://scripts/artifacts.gd")
const Armory := preload("res://ui/hud_armory.gd")
const MerchantOffers := preload("res://scripts/merchant_offers.gd")
const DevSession := preload("res://scripts/dev/dev_session.gd")
const SEED := 42
const SETTLE_FRAMES := 24
const SCALE_SCREENS := ["gameplay_hud", "pause_menu", "settings", "tower_card",
	"rune_inspector", "crafting_table", "merchant_castle", "structure_altar"]

var game
var hud
const REPRESENTATIVES := {
	"tower_card": "rune_socketed",
	"crafting_table": "host_and_donor_pending",
	"inventory_armory": "full",
	"artifacts_belt": "populated",
	"pack_opening": "revealed",
}

var lang := "en"
var mode := "full"
var ui_scale := 1.0
var scale_label := "1.0"
var resolution := "1920x1080"
var output := ""
var validate := false
var rows: FileAccess
var seen := {}
var previous_pointer := Vector2.ZERO
var failures := 0
var captured := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var options := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size(), 2):
		if i + 1 >= args.size():
			fail("Expected value for " + args[i])
			quit(2)
			return
		options[args[i]] = args[i + 1]
	lang = options.get("--lang", "en")
	mode = options.get("--mode", "full")
	scale_label = options.get("--scale", "1.0")
	ui_scale = float(scale_label)
	resolution = options.get("--size", resolution)
	output = options.get("--out", "")
	validate = options.get("--validate-fixtures", "no") == "yes"
	if output.is_empty() or lang not in ["en", "tr"] or mode not in ["full", "representative", "scale"] or ui_scale <= 0.0:
		fail("Invalid capture arguments")
		quit(2)
		return
	var artifacts := ProjectSettings.globalize_path("res://tests/artifacts").simplify_path()
	if not options_path(output).begins_with(artifacts + "/") or not options_path(OS.get_environment("XDG_DATA_HOME")).begins_with(artifacts + "/"):
		fail("Output and XDG_DATA_HOME must be inside tests/artifacts")
		quit(2)
		return
	if not validate and DisplayServer.get_name() == "headless":
		fail("A rendered display is required")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		fail("Could not create " + output)
		quit(2)
		return
	var metadata := "fixture-validation.jsonl" if validate else "captures.jsonl"
	if FileAccess.file_exists(output.path_join(metadata)):
		fail("Capture destination already exists")
		quit(2)
		return
	rows = FileAccess.open(output.path_join(metadata), FileAccess.WRITE)
	if rows == null:
		fail("Could not open " + metadata)
		quit(2)
		return

	seed(SEED)
	Account._shared = Account.memory()
	if mode != "scale":
		await capture_meta()
	# The game uses a clean account, independent of the progressed menu fixture.
	Account._shared = Account.memory()
	await start_game()
	await capture_hud()
	await capture_tower()
	await capture_craft()
	await capture_merchants()
	if mode == "scale":
		await capture_altar()
	else:
		await capture_structures()
		await capture_end()
		await capture_dev()
	await release_game()
	Account.reset_shared()
	rows.close()
	print("BASELINE_%s %d failures=%d" % ["VALIDATED" if validate else "CAPTURED", captured, failures])
	quit(0 if failures == 0 and captured > 0 else 1)


func options_path(path: String) -> String:
	if path.is_empty():
		return ""
	return ProjectSettings.globalize_path(path if path.is_absolute_path() else "res://" + path).simplify_path()


func fail(message: String) -> void:
	failures += 1
	printerr("BASELINE_ERROR " + message)


func frames(count: int) -> void:
	for i in count:
		await process_frame


func shot(screen: String, state: String, surface: Node, sources: Array, wait_frames := SETTLE_FRAMES) -> void:
	if mode != "full" and (seen.has(screen) or REPRESENTATIVES.get(screen, state) != state or (mode == "scale" and screen not in SCALE_SCREENS)):
		return
	var key := screen + "__" + state
	if seen.has(key):
		fail("Duplicate state " + key)
		return
	seen[screen] = true
	seen[key] = true
	await frames(wait_frames)
	if not is_instance_valid(surface):
		fail("Missing root for " + key)
		return
	if not validate:
		await RenderingServer.frame_post_draw
	var rects: Array = []
	collect_controls(surface, rects)
	if rects.is_empty():
		fail("No visible Controls for " + key)
		return
	var filename := key + ".png"
	if not validate:
		var image := root.get_texture().get_image()
		var expected := Vector2i(int(resolution.get_slice("x", 0)), int(resolution.get_slice("x", 1)))
		if image == null or image.is_empty() or image.get_size() != expected:
			fail("Framebuffer mismatch for %s (expected %s, got %s)" % [key, expected, image.get_size() if image != null else "null"])
			return
		if FileAccess.file_exists(output.path_join(filename)) or image.save_png(output.path_join(filename)) != OK:
			fail("Could not save " + filename)
			return
	rows.store_line(JSON.stringify({
		"screen": screen, "state": state, "file": filename if not validate else null,
		"resolution": resolution, "scale": ui_scale, "lang": lang,
		"scale_kind": "emulated scale" if mode == "scale" else "native",
		"source_scripts": sources, "surface": str(surface.get_path()), "controls": rects,
		"viewport_rect": rect_values(root.get_visible_rect()), "settle_frames": wait_frames,
		"fixture_validation": validate,
	}))
	rows.flush()
	captured += 1
	print("BASELINE_SHOT ", key)


func rect_values(rect: Rect2) -> Array:
	return [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func collect_controls(node: Node, rects: Array) -> void:
	# A hidden CanvasLayer can own Controls outside the HUD's normal subtree.
	if node is CanvasLayer and not node.visible:
		return
	if node is Control and node.is_visible_in_tree():
		var control := node as Control
		var local_rect := Rect2(Vector2.ZERO, control.size)
		var canvas_rect: Rect2 = control.get_global_transform_with_canvas() * local_rect
		var item := {"path": str(control.get_path()), "type": control.get_class(),
			"canvas_rect": rect_values(canvas_rect),
			"framebuffer_rect": rect_values(root.get_stretch_transform() * canvas_rect),
			"clip_contents": control.clip_contents}
		if control.get_script() != null:
			item["script"] = control.get_script().resource_path
		if control is Label or control is RichTextLabel:
			item["text"] = control.text
			item["line_count"] = control.get_line_count()
			item["visible_line_count"] = control.get_visible_line_count()
		elif control is Button or control is LineEdit:
			item["text"] = control.text
		if control is BaseButton:
			item["disabled"] = control.disabled
			item["pressed"] = control.button_pressed
			item["draw_mode"] = control.get_draw_mode()
		rects.append(item)
	for child in node.get_children():
		# 3D scenery has no target Controls and can contain thousands of nodes.
		if not child is Node3D:
			collect_controls(child, rects)


func capture_meta() -> void:
	var acc = Account._shared
	acc.earn("baseline", 34, "test")
	Progression.settle(acc, "baseline-fixture", 9000, "lost")
	for id in ["GR_poison", "GR_stone", "GT_piercer", "GA_first", "GF_targeting"]:
		Trees.grace_purchase(acc, id)
	for id in ["SC1", "SC2", "SC3", "SC4", "SC5", "SC8"]:
		Trees.allocate(acc, "", id)
	var extra: Dictionary = acc.create_profile()
	if not extra.is_empty():
		acc.rename_profile(str(extra.id), "Kuzeyin Ateş Hattı" if lang == "tr" else "Northern Fire Line")
	Menu.autostart = false
	Menu.lang_override = lang
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	menu.name = "MetaMenu"
	root.add_child(menu)
	await frames(12)
	await shot("main_menu", "normal", menu, ["ui/meta_menu.gd", "ui/meta_backdrop.gd"])
	if not validate and mode == "full":
		var button: Button = menu._nav_btns.settings
		await pointer(button)
		if not button.is_hovered():
			fail("Main menu Settings did not receive hover")
		await shot("main_menu", "hover", menu, ["ui/meta_menu.gd"])
		# Release outside the button so the next fixture owns the Settings modal.
		await mouse_button(true, center(button))
		if button.get_draw_mode() != BaseButton.DRAW_PRESSED:
			fail("Main menu Settings did not receive press")
		await shot("main_menu", "pressed", menu, ["ui/meta_menu.gd"], 0)
		await move_pointer(Vector2(4, 4), true)
		await mouse_button(false, Vector2(4, 4))
	menu._open_settings()
	await shot("main_settings", "normal", menu._settings_modal, ["ui/meta_menu.gd"])
	menu._close_settings()
	menu._show("account")
	await shot("meta_account", "populated", menu.account_panel, ["ui/meta_menu.gd", "scripts/meta/account.gd"])
	menu._renaming_profile_id = str(acc.data.profiles[0].id)
	menu._rebuild_account_body()
	await shot("meta_account", "rename_profile", menu.account_panel, ["ui/meta_menu.gd"])
	menu._show("spec")
	await frames(6)
	var view = menu._spec_view
	view.fit_view()
	await shot("meta_trees", "overview", view, ["ui/meta_trees_view.gd", "ui/meta_menu.gd"])
	view.focus_half("spec")
	view._select("s:SC8")
	await shot("meta_trees", "specialization_selected", view, ["ui/meta_trees_view.gd"])
	view._select("s:SC9")
	await shot("meta_trees", "specialization_locked_conflict", view, ["ui/meta_trees_view.gd"])
	view.focus_half("grace")
	view._select("g:GR_wind")
	await shot("meta_trees", "grace_selected", view, ["ui/meta_trees_view.gd"])
	menu.queue_free()
	await frames(2)


func start_game() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hud = game.hud
	game.paused = true
	game.sandbox = true
	hud.ui_scale_factor = ui_scale
	hud.scale = Vector2.ONE * ui_scale
	for canvas in [hud.tip_layer, hud.menu_layer, hud.fx_canvas]:
		canvas.scale = hud.scale
	hud._resize_ui()
	hud.tips.close_all()
	await frames(24)


func release_game() -> void:
	current_scene = null
	game.structures.dispose()
	game.queue_free()
	await frames(3)


func update() -> void:
	game.store.invalidate()
	game.store.invalidate_armory()
	game.changed.emit()
	hud.refresh(true)


func center(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas() * (control.size * 0.5)


func pointer(control: Control) -> void:
	await move_pointer(center(control))


func move_pointer(point: Vector2, held := false) -> void:
	if validate:
		return
	var local := point
	root.warp_mouse(local)
	var motion := InputEventMouseMotion.new()
	motion.position = local
	motion.global_position = local
	motion.relative = point - previous_pointer
	motion.velocity = motion.relative * 60.0
	previous_pointer = point
	if held:
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	await frames(2)


func mouse_button(down: bool, point: Vector2) -> void:
	var local := point
	var event := InputEventMouseButton.new()
	event.position = local
	event.global_position = local
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(event, true)
	await frames(2)


func capture_hud() -> void:
	game.mana = 1240.0
	game.stones = 84
	game.countdown = 12.0
	game.castle_hp = maxi(1, roundi(float(game.castle_max) * 0.73))
	game.message_t = 0.0
	game.paused = false
	game.set_process(false) # Keep authored HUD values stable while allowing its tweens to run.
	update()
	await shot("gameplay_hud", "build_countdown", hud.root, ["ui/hud.gd", "ui/hud_status.gd", "ui/castle_bar.gd"])
	game.wave = 5
	game.wave_state = "spawning"
	game.set_speed(3.0)
	update()
	await shot("gameplay_hud", "wave_spawning", hud.root, ["ui/hud.gd", "ui/hud_status.gd"])
	game.wave_state = "fighting"
	update()
	await shot("gameplay_hud", "wave_fighting", hud.root, ["ui/hud.gd", "ui/hud_status.gd"])
	await frames(45)
	await shot("gameplay_hud", "combat_settled", hud.root, ["ui/hud.gd", "ui/hud_status.gd"])
	game.set_speed(1.0)
	game.wave = 0
	game.wave_state = "build"
	update()
	hud.open_menu()
	await shot("pause_menu", "normal", hud.menu_layer, ["ui/hud.gd", "ui/hud_pages.gd"])
	hud.settings_box.show()
	await shot("settings", "expanded", hud.menu_layer, ["ui/hud.gd", "ui/hud_pages.gd"])
	for ctrl in hud.settings_box.get_children():
		if ctrl is CheckButton and ctrl.text == T.t("set_dev_mode"):
			ctrl.set_pressed_no_signal(true)
			ctrl.toggled.emit(true)
	var menu_scroll: ScrollContainer = hud.menu_modal.get_child(0)
	await frames(3)
	menu_scroll.scroll_vertical = int(menu_scroll.get_v_scroll_bar().max_value)
	await shot("settings", "developer_mode_enabled", hud.menu_layer, ["ui/hud.gd", "ui/hud_pages.gd"])
	for ctrl in hud.settings_box.get_children():
		if ctrl is CheckButton and ctrl.text == T.t("set_dev_mode"):
			ctrl.set_pressed_no_signal(false)
			ctrl.toggled.emit(false)
	hud.close_menu()
	game.paused = true
	if mode != "scale":
		game.notify(T.t("msg_intro_wisp"))
		var at: Vector3 = game.wb.castle_pos + Vector3.UP * 2.4
		game.vfx.float_text(at, "+120", Color("#7FD3FF"))
		await shot("notifications", "toast_and_float", hud.root, ["ui/hud.gd", "scripts/vfx.gd"], 10)
	game.message_t = 0.0


func rune(id: String, grade: int, grafts := {}) -> Dictionary:
	return {"rune": id, "grade": grade, "grafts": grafts}


func fill_bags() -> void:
	var runes := ["fire", "ice", "electric", "poison", "water", "stone", "light", "mana"]
	var bodies := ["sentinel", "hunter", "bell", "prism", "piercer", "harvest"]
	for i in game.inventory.size():
		game.inventory[i] = rune(runes[i % runes.size()], i % 5 + 1)
	for i in game.armory.size():
		game.armory[i] = {"tower": bodies[i % bodies.size()], "grade": i % 5 + 1}
	update()


func capture_tower() -> void:
	game.unlocks.all_open = true
	game.armory[0] = {"tower": "sentinel", "grade": 2}
	game.armory[1] = {"tower": "sentinel", "grade": 2}
	var castle: Vector2i = game.map.castle
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var valid: Array = cells.filter(func(cell): return game.can_use_tower_body(0, cell))
	if valid.size() < 2:
		fail("No visible build cells")
		return
	var cell: Vector2i = valid[0]
	game.cam_rig.focus(game.cell_world(cell), 13.0)
	game.cam_rig.snap_now()
	if not validate and mode != "scale":
		game.selected_body = 0
		await frames(2)
		await move_pointer(game.cam.unproject_position(game.cell_world(cell)))
		game._update_ghost()
		if not game.ghost.visible or game._ghost_ok != 1:
			fail("Valid tower placement ghost did not appear")
		await shot("tower_placement", "valid", hud.root, ["scripts/game.gd", "ui/world_input.gd"], 4)
		await move_pointer(game.cam.unproject_position(game.cell_world(castle)))
		game._update_ghost()
		if not game.ghost.visible or game._ghost_ok != 0:
			fail("Invalid tower placement ghost did not appear")
		await shot("tower_placement", "invalid", hud.root, ["scripts/game.gd", "ui/world_input.gd"], 4)
	game.selected_body = -1
	game.ghost.hide()
	if not game.use_tower_body(0, cell):
		fail("Could not place tower fixture")
		return
	var tower = game.tower_at_cell(cell)
	update()
	await shot("tower_card", "empty_socket", hud.tower_card, ["ui/hud_tower_card.gd", "ui/hud_towers.gd", "ui/slot.gd"])
	tower.set_rune(rune("fire", 4, {"burn": [rune("electric", 3, {"chain": [rune("water", 2)]})]}))
	game.damage_ledger.record(tower.tid, 1780.0, 1602.0, "fire", {"src": "rune", "intent_uid": "r.fire4.burn"})
	update()
	await shot("tower_card", "rune_socketed", hud.tower_card, ["ui/hud_tower_card.gd", "ui/hud_towers.gd", "ui/slot.gd"])
	if not game.use_tower_body(1, cell):
		fail("Could not merge tower bodies")
	update()
	await shot("tower_card", "upgraded_body", hud.tower_card, ["ui/hud_tower_card.gd", "scripts/game.gd"])
	if mode == "scale":
		game.select_tower(null)
		return
	hud.tower_details.open(tower)
	await shot("tower_details", "wave", hud.tower_details, ["ui/tower_details.gd", "scripts/damage_ledger.gd"])
	hud.tower_details.set_scope("map")
	await shot("tower_details", "map", hud.tower_details, ["ui/tower_details.gd", "scripts/damage_ledger.gd"])
	hud.tower_details.close()
	var tip_owner: Control = hud.card_ui._hero_slot
	await pointer(tip_owner)
	hud.show_tip(hud.card_ui._tower_tip(tower), tip_owner)
	await shot("tooltip_tower", "normal", hud.tip, ["ui/hud_tooltip.gd", "ui/hud_tower_card.gd"])
	hud.tips.close_all()
	game.select_tower(null)
	update()
	hud.damage_panel.refresh(true)
	await shot("damage_panel", "populated", hud.damage_panel, ["ui/damage_panel.gd", "scripts/damage_ledger.gd"])
	hud.damage_report.open()
	await shot("damage_report", "wave", hud.damage_report, ["ui/damage_report.gd", "scripts/damage_ledger.gd"])
	hud.damage_report.close()

	var camp = game.camps.camps[0]
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(camp.cell), 5.0))
	game.camps.update_visibility()
	game.cam_rig.focus(game.cell_world(camp.cell), 14.0)
	game.cam_rig.snap_now()
	game.select_camp(0)
	update()
	await shot("camp_inspector", "normal", hud.tower_card, ["ui/camp_inspector.gd", "ui/hud.gd"])
	game.wave = 5
	game.wave_state = "fighting"
	game._spawn("boss", float(camp.s))
	var boss = game.enemies.back()
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(boss.cell()), 6.0))
	game.world_rt.update_enemy(boss)
	game.cam_rig.focus(boss.global_position, 14.0)
	game.cam_rig.snap_now()
	game.select_enemy(boss)
	update()
	await shot("boss_inspector", "normal", hud.tower_card, ["ui/camp_inspector.gd", "scripts/enemy.gd"])
	boss.hp *= 0.42
	boss.st["burn|baseline"] = {"left": 4.0}
	boss.refresh_visual(game.now, 0.0)
	update()
	await shot("boss_inspector", "damaged_status", hud.tower_card, ["ui/camp_inspector.gd", "scripts/enemy.gd"])
	game._spawn("mage", float(camp.s) + 1.0)
	var enemy = game.enemies.back()
	game.world_rt.update_enemy(enemy)
	game.select_enemy(enemy)
	update()
	await shot("enemy_inspector", "normal", hud.tower_card, ["ui/camp_inspector.gd", "scripts/enemy.gd"])
	game.select_tower(null)
	for actor in game.enemies:
		actor.queue_free()
	game.enemies.clear()
	game.wave = 0
	game.wave_state = "build"
	game.center_on_castle()
	game.cam_rig.snap_now()
	update()


func capture_craft() -> void:
	game.inventory.fill(null)
	game.armory.fill(null)
	hud.select_tab("craft", false)
	hud.set_panel_collapsed(false, false, false)
	update()
	await shot("crafting_table", "empty", hud.table, ["ui/craft_table.gd", "ui/hud_craft_page.gd"])
	await shot("inventory_armory", "empty_locked_slots", hud.pages.craft, ["ui/hud_craft_page.gd", "ui/hud_armory.gd", "ui/slot.gd"])
	if mode == "full":
		var empty_belt: Control = hud.get_meta("artifacts_row")
		await frames(4)
		hud.craft_ui.inv_scroll.ensure_control_visible(empty_belt)
		await shot("artifacts_belt", "empty_locked_slots", empty_belt, ["ui/hud_armory.gd", "ui/slot.gd"])
		hud.craft_ui.inv_scroll.scroll_vertical = 0
	fill_bags()
	var deep := rune("fire", 4, {"fire_hit": [rune("water", 3, {"wet": [rune("poison", 2)]})],
		"burn": [rune("electric", 3, {"chain": [rune("stone", 2)]})]})
	game.inventory[0] = deep
	update()
	await shot("inventory_armory", "full", hud.pages.craft, ["ui/hud_craft_page.gd", "ui/hud_armory.gd", "ui/slot.gd"])
	hud.craft_ui.inv_scroll.scroll_vertical = int(hud.craft_ui.inv_scroll.get_v_scroll_bar().max_value)
	await shot("inventory_armory", "scrolled_to_gear", hud.pages.craft, ["ui/hud_craft_page.gd", "ui/hud_armory.gd"])
	hud.craft_ui.inv_scroll.scroll_vertical = 0
	await frames(3)
	var slot: Control = hud.inv_slots[0]
	slot.selected = true
	slot.queue_redraw()
	await shot("rune_slots", "selected", hud.craft_ui.inv_scroll, ["ui/slot.gd", "ui/hud_craft_page.gd"])
	await pointer(slot)
	hud.show_tip(hud.tip_for(deep), slot)
	await shot("tooltip_rune", "long_description", hud.tip, ["ui/hud_tooltip.gd", "ui/keyword_text.gd"])
	# Use the shipped nested tooltip stack, holding the pointer in its bridge while it settles.
	hud.tips.set_alt(true)
	hud.tips.open_keyword("burn", 0)
	hud.tips.open_keyword("trail", 1)
	hud.tips.open_keyword("field", 2)
	await shot("tooltip_keyword", "nested", hud.tip_layer, ["ui/hud_tooltip.gd", "ui/keyword_text.gd"], 5)
	hud.tips.set_alt(false)
	hud.tips.close_all()
	if not validate and mode != "scale":
		await pointer(slot)
		await mouse_button(true, center(slot))
		await move_pointer(center(slot) + Vector2(-64, -32), true)
		await move_pointer(Vector2(0.55, 0.52) * root.get_visible_rect().size, true)
		if not root.gui_is_dragging():
			fail("Rune drag preview did not start")
		await shot("drag_preview", "rune_in_flight", hud, ["ui/drag_preview.gd", "ui/slot.gd"], 4)
		root.gui_cancel_drag()
		await mouse_button(false, Vector2(0.55, 0.52) * root.get_visible_rect().size)
	hud.inspect(deep)
	await shot("rune_inspector", "overview", hud.inspector, ["ui/rune_inspector.gd", "ui/rune_inspector_graph.gd"])
	for item in hud.inspector.tree.all_items():
		if item.kind == "rune" and item.depth == 2:
			hud.inspector.tree.selected = item
			hud.inspector._show_detail(item)
			break
	await shot("rune_inspector", "nested_donor", hud.inspector, ["ui/rune_inspector.gd", "ui/rune_inspector_graph.gd"])
	hud.inspector.hide_inspector()

	game.inventory.fill(null)
	game.inventory[0] = deep
	game.inventory[1] = rune("ice", 2)
	update()
	if not game.craft_set_base(0):
		fail("Could not set crafting host")
	await shot("crafting_table", "host_selected_locked_grade", hud.table, ["ui/craft_table.gd", "ui/arena_slot_v8.gd"])
	hud.craft_expanded.open()
	await shot("craft_graph", "expanded", hud.craft_expanded, ["ui/craft_graph_expanded.gd", "ui/craft_graph_draw.gd"])
	hud.craft_expanded.close()
	var picker = hud.table.picker
	if not picker.open_for("fire_trail", 1):
		fail("Could not open donor ring")
	await shot("donor_picker", "open_locked_abilities", picker, ["ui/graft_ring.gd", "ui/craft_table.gd"])
	picker.select_pick("chill")
	await shot("donor_picker", "selected_preview", picker, ["ui/graft_ring.gd", "ui/craft_table.gd"])
	picker._confirm_pick()
	if game.craft.pending.is_empty():
		fail("Donor ring did not stage a graft")
	await shot("crafting_table", "host_and_donor_pending", hud.table, ["ui/craft_table.gd", "ui/arena_slot_v8.gd"])
	var saved_mana: float = game.mana
	game.mana = 0.0
	hud.table.update_cost()
	await shot("crafting_table", "disabled_unaffordable", hud.table, ["ui/craft_table.gd"])
	game.mana = saved_mana
	hud.table.update_cost()
	hud.table._craft()
	var ritual: Node = hud.table.feedback_layer.get_node_or_null("CraftRitual")
	await shot("crafting_table", "ritual_mid_animation", ritual, ["ui/craft_ritual.gd", "ui/craft_table.gd"], 58)
	await frames(110)
	await shot("crafting_table", "result_inventory", hud.pages.craft, ["ui/craft_table.gd", "ui/hud_craft_page.gd"])
	hud.set_panel_collapsed(true, false, false)


func capture_merchants() -> void:
	var panel = hud.merchant_panel
	hud.open_merchant("castle")
	await shot("merchant_castle", "normal", panel, ["ui/merchant_panel.gd", "ui/offer_card.gd"])
	if mode == "scale":
		hud.close_merchant()
		return
	game.stones = 0
	update()
	await shot("merchant_castle", "unaffordable", panel, ["ui/merchant_panel.gd", "ui/offer_card.gd"])
	game.stones = 84

	var merchants = game.merchants
	var stock_ids := {}
	for kind in MerchantOffers.TYPES:
		var id: String = "baseline_" + kind
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED + int(kind.hash())
		var vendor: Dictionary = merchants._v2_merchant(id, game.map.castle)
		vendor.v2 = {"type": kind, "level": 4, "rarity": "rare", "biome": 2}
		vendor.archetype = merchants.V2_ARCHETYPE[kind]
		vendor.offers = merchants._v2_offers(id, vendor.v2, rng, 0)
		merchants.traveling[id] = vendor
		stock_ids[kind] = id

	var rune_id: String = stock_ids.rune_trader
	hud.open_merchant(rune_id)
	update()
	await shot("merchant_rune_trader", "populated", panel, ["ui/merchant_panel.gd", "ui/offer_card.gd", "scripts/merchant_offers.gd"])
	var rune_stock: Array = merchants.traveling[rune_id].offers
	var single_index := rune_stock.find_custom(func(offer): return offer.type == "rune")
	if single_index >= 0:
		rune_stock[single_index].sold = true
		merchants.serial += 1
		update()
	else:
		fail("No rune trade fixture for sold state")
	await shot("merchant_rune_trader", "sold_offer", panel, ["ui/merchant_panel.gd", "ui/offer_card.gd"])
	hud.open_merchant(stock_ids.tower_architect)
	await shot("merchant_tower_architect", "populated", panel, ["ui/merchant_panel.gd", "ui/offer_card.gd"])
	hud.open_merchant(stock_ids.relic_dealer)
	await shot("merchant_relic_dealer", "populated", panel, ["ui/merchant_panel.gd", "ui/offer_card.gd"])
	hud.open_merchant(stock_ids.gambler)
	await shot("merchant_gambler", "populated", panel, ["ui/merchant_panel.gd", "ui/pack_view.gd"])

	# A seeded paid 4-to-2 pack with room for one selected card before delivery.
	var pack := {"id": "baseline_pack", "type": "pack", "price": 4, "currency": "stones", "sold": false,
		"pack": {"kind": "rune_any", "format": "4to2", "size": "4to2", "quality": "epic"},
		"v2": {"type": "pack", "unit": "rune", "format": "4to2", "quality": "epic", "gambler": false, "seed": 103}}
	rune_stock.push_front(pack)
	merchants.serial += 1
	hud.open_merchant(rune_id)
	update()
	await shot("merchant_packs", "sealed_offer", panel, ["ui/merchant_panel.gd", "ui/pack_view.gd"])
	if not merchants.buy_offer(rune_id, pack.id):
		fail("Could not buy seeded pack")
		hud.close_merchant()
		return
	hud.pack_stage.sync()
	await shot("pack_opening", "mid_reveal", hud.pack_stage, ["ui/pack_stage.gd", "ui/card_v8.gd"], 24)
	await shot("pack_opening", "revealed", hud.pack_stage, ["ui/pack_stage.gd", "ui/card_v8.gd"], 120)
	if hud.pack_stage.cards.is_empty():
		fail("Pack did not expose rune cards")
	else:
		await shot("rune_cards", "revealed_pack_cards", hud.pack_stage._card_row, ["ui/pack_stage.gd", "ui/card_v8.gd"])
	hud.pack_stage._select(0)
	if hud.pack_stage.selected.size() != 1:
		fail("Could not select one revealed pack card")
	await shot("pack_opening", "selected", hud.pack_stage, ["ui/pack_stage.gd", "ui/card_v8.gd"])
	hud.pack_stage.request_close()
	await shot("pack_opening", "discard_confirmation", hud.pack_stage, ["ui/pack_stage.gd"])
	hud.pack_stage._discard()
	# Blank prize data uses the same merchant reveal contract as a spent gambler die.
	merchants.reveal = {"outcome": "blank", "unit": "rune", "die": true, "pack": pack.pack.duplicate(true), "merchant": stock_ids.gambler}
	hud.pack_stage.sync()
	await shot("pack_opening", "gambler_blank", hud.pack_stage, ["ui/pack_stage.gd", "scripts/merchants.gd"], 100)
	hud.pack_stage._close_blank()
	hud.close_merchant()


func poi(kind: String) -> Dictionary:
	for row in game.map.pois:
		if row.kind == kind and not game.structures.state(str(row.id)).get("used", false):
			return row
	var fixture := {"id": "baseline_" + kind, "kind": kind, "cell": game.map.castle, "seraph": false}
	game.map.pois.append(fixture)
	return fixture


func open_structure(data: Dictionary) -> void:
	var controller = game.structures
	controller._close()
	controller._open(data)
	hud.structure_decision.refresh()


func close_structure() -> void:
	game.structures._close()
	hud.structure_decision.refresh()
	hud.reward_fly.skip_all()


func capture_altar() -> void:
	open_structure({"mode": "structure", "poi": poi("altar").id})
	await shot("structure_altar", "normal", hud.structure_decision, ["ui/structure_decision.gd", "scripts/structures.gd"])
	if mode == "full" and not hud.structure_decision.options.is_empty():
		hud.structure_decision._select(0)
		await shot("structure_altar", "selected_blessing", hud.structure_decision, ["ui/structure_decision.gd", "scripts/structures.gd"])
	close_structure()


func capture_structures() -> void:
	var controller = game.structures
	var modal = hud.structure_decision
	var cave := poi("cave")
	var caravan := poi("caravan")
	var altar := poi("altar")
	var tribe := poi("tribe")
	var stone := poi("runestone")
	controller.state(str(tribe.id)).offers = [cave.id, altar.id, caravan.id]
	game.mana = 99999.0
	game.stones = 999
	update()
	await capture_altar()
	open_structure({"mode": "structure", "poi": cave.id})
	await shot("structure_cave", "before_descent", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])
	controller.state(str(cave.id)).pending = [{"kind": "rune", "item": rune("electric", 2)}, {"kind": "mana", "amount": 120}]
	modal._confirm()
	await shot("structure_cave", "deeper_with_loot", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])
	game.mana = 0.0
	game.stones = 0
	modal._signature = ""
	modal.refresh()
	await shot("structure_cave", "disabled_unaffordable", modal, ["ui/structure_decision.gd"])
	close_structure()
	game.mana = 99999.0
	game.stones = 999

	open_structure({"mode": "structure", "poi": caravan.id})
	await shot("structure_caravan", "normal", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])
	modal._select(1)
	await shot("structure_caravan", "selected_coffer", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])
	controller.state(str(caravan.id)).pending = [{"kind": "rune", "item": rune("fire", 3)}]
	modal._confirm()
	if not controller.state(str(caravan.id)).used:
		fail("Caravan chest was not opened")
	# The game bypasses reward fly-ins when the display server is headless.
	if not validate and mode == "full":
		if not hud.reward_fly.is_playing():
			fail("Caravan did not launch its reward animation")
		await shot("structure_caravan", "opening", hud.reward_fly, ["ui/structure_decision.gd", "ui/reward_fly.gd", "scripts/structures.gd"], 38)
	open_structure({"mode": "structure", "poi": tribe.id})
	await shot("structure_tribe", "normal", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])
	open_structure({"mode": "structure", "poi": stone.id})
	await shot("structure_runestone", "normal", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])
	modal._select(2)
	await shot("structure_runestone", "selected_rune", modal, ["ui/structure_decision.gd"])
	open_structure({"mode": "seraph", "poi": caravan.id})
	await shot("structure_seraph", "trial", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])
	open_structure({"mode": "receipt", "poi": caravan.id, "lines": [T.t("structure_seraph_loss")], "story": T.t("story_seraph_loss_0")})
	await shot("structure_receipt", "normal", modal, ["ui/structure_decision.gd"])
	var long_lines := Array((T.t("structure_line_caravan") + "\n").repeat(35).strip_edges().split("\n"))
	open_structure({"mode": "receipt", "poi": caravan.id, "lines": long_lines, "story": T.t("story_seraph_loss_1")})
	await shot("structure_receipt", "overflow", modal, ["ui/structure_decision.gd"])
	modal.option_scroll.scroll_vertical = int(modal.option_scroll.get_v_scroll_bar().max_value)
	await shot("structure_receipt", "overflow_scrolled", modal, ["ui/structure_decision.gd"])
	open_structure({"mode": "reveal", "offers": [cave.id, altar.id, tribe.id]})
	await shot("structure_boss_reveal", "three_locations", modal, ["ui/structure_decision.gd", "scripts/structures.gd"])

	var rarities := {}
	for id in Artifacts.known_ids():
		var rarity: String = Artifacts.data().artifacts[id].rarity
		if not rarities.has(rarity):
			rarities[rarity] = id
	var offer := [rarities.common, rarities.epic, rarities.legendary]
	open_structure({"mode": "artifact", "ids": offer, "source": "cave", "phase": "pick"})
	await shot("artifact_offer", "three_choices", modal, ["ui/structure_decision.gd", "scripts/artifacts.gd"])
	open_structure({"mode": "artifact", "ids": offer.slice(0, 1), "source": "cave", "phase": "pick"})
	await shot("artifact_offer", "single_choice", modal, ["ui/structure_decision.gd"])
	close_structure()

	var dealer: Dictionary = game.merchants.traveling.baseline_relic_dealer.duplicate(true)
	dealer.id = "baseline_relic_offer"
	dealer.departed = false
	game.merchants.traveling[dealer.id] = dealer
	hud.open_merchant(dealer.id)
	if not game.merchants.open_keeper(dealer.id):
		fail("Could not open relic dealer choice")
	await shot("artifact_offer", "relic_dealer_choice", modal, ["ui/structure_decision.gd", "scripts/merchants.gd"])
	close_structure()
	hud.close_merchant()

	game.artifacts.add(str(rarities.rare))
	controller.meta().bosses["30"] = {"offers": [], "picked": "", "artifact_ids": [], "artifact_done": false, "artifact_source": "boss_final"}
	controller._open_artifact(offer, "boss_final", {"boss": "30"})
	modal.refresh()
	var reward = modal.relic
	await shot("boss_relic_reward", "revealed", reward, ["ui/relic_reward.gd", "ui/relic_socket.gd"], 156)
	reward._select(2)
	await shot("boss_relic_reward", "selected", reward, ["ui/relic_reward.gd", "ui/relic_socket.gd"])
	reward._take()
	close_structure()
	hud.select_tab("craft", false)
	hud.set_panel_collapsed(false, false, false)
	update()
	var belt: Control = hud.get_meta("artifacts_row")
	await frames(4)
	hud.craft_ui.inv_scroll.ensure_control_visible(belt)
	await shot("artifacts_belt", "populated", belt, ["ui/hud_armory.gd", "ui/slot.gd"])
	var relic_slot: Control = hud.get_meta("artifact_slots")[0]
	await pointer(relic_slot)
	relic_slot._tip(true)
	await shot("tooltip_artifact", "normal", hud.tip, ["ui/hud_armory.gd", "ui/hud_tooltip.gd"])
	hud.tips.close_all()
	Armory.relic_menu(hud, relic_slot)
	await shot("artifacts_belt", "item_actions", hud.get_meta("relic_menu", null), ["ui/hud_armory.gd"])
	Armory.close_relic_menu(hud)
	hud.set_panel_collapsed(true, false, false)
	for id in Artifacts.known_ids():
		if game.artifacts.is_full():
			break
		game.artifacts.add(id)
	var spare: Array = Artifacts.known_ids().filter(func(id): return not game.artifacts.has(id))
	open_structure({"mode": "artifact", "ids": spare.slice(0, 3), "source": "cave", "phase": "replace", "picked": spare[0]})
	await shot("artifact_offer", "replace_full_belt", modal, ["ui/structure_decision.gd", "scripts/artifacts.gd"])
	close_structure()


func capture_end() -> void:
	game.wave_state = "fighting"
	hud._last_wave_state = "fighting"
	game.wave_state = "lost"
	update()
	await shot("run_end", "defeat", hud.run_end, ["ui/run_end.gd", "ui/hud.gd"])
	hud.run_end.shown = false
	hud.run_end.hide()
	hud.run_end.show_end(true)
	await shot("run_end", "victory_overlay_helper", hud.run_end, ["ui/run_end.gd"])
	hud.run_end.hide()
	# The normal game's victory route is a toast and staged transition.
	await release_game()
	await start_game()
	game.wave = game.camps.last_wave()
	game.complete_map()
	await shot("map_transition", "victory_beat", hud.root, ["scripts/game.gd", "ui/hud.gd"], 12)
	var deadline := Time.get_ticks_msec() + 120000
	while game.wave_state == "travel" and Time.get_ticks_msec() < deadline:
		await process_frame
	if game.wave_state != "build" or int(game.campaign.run.map_index) != 2:
		fail("Map transition did not reach map 2")
		return
	game.paused = true
	await shot("map_transition", "next_map_ready", hud.root, ["scripts/game.gd", "ui/hud.gd"])


func capture_dev() -> void:
	await release_game()
	DevSession.pending = "arena"
	await start_game()
	if not game.dev_map or not is_instance_valid(game.dev_lab):
		fail("Developer arena did not open")
		return
	await shot("developer_lab", "expanded", game.dev_lab, ["ui/dev_lab.gd", "scripts/dev/dev_session.gd"])
	game.dev_lab._toggle_panel()
	await shot("developer_lab", "collapsed", game.dev_lab, ["ui/dev_lab.gd", "scripts/dev/dev_session.gd"])
