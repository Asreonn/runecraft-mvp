extends RefCounted
## The driver's actions use the same controls and gameplay commands as a player.

static func act(g, step: String) -> bool:
	var targets: Dictionary = g.tutorial.targets
	match step:
		"welcome", "castle_hp", "resources", "next_wave", "champion", "free_play":
			g.tutorial.coach.narrator.next.pressed.emit()
		"camera":
			var turn := InputEventKey.new()
			turn.keycode = KEY_E
			turn.pressed = true
			g.cam_rig.handle_input(turn)
			var scroll := InputEventMouseButton.new()
			scroll.button_index = MOUSE_BUTTON_WHEEL_UP
			scroll.pressed = true
			scroll.global_position = g.get_viewport().get_visible_rect().get_center()
			g.cam_rig.handle_input(scroll)
		"camp":
			g.world_click(MOUSE_BUTTON_LEFT, screen(g, targets["camp:0"]))
		"buy_body":
			g.hud.tower_shop_slots.sentinel.on_click.call(false)
		"place":
			return place(g, targets.build_0)
		"buy_rune":
			g.hud.shop_slots.fire.pressed.emit()
		"socket":
			var idx := rune_slot(g, "fire1")
			if idx < 0 or g.towers.is_empty(): return false
			return g.socket(g.towers[0], idx)
		"start_wave":
			g.hud.start_btn.pressed.emit()
		"enemy_intro", "wave_done":
			pass
		"combine":
			var first := rune_slot(g, "fire1")
			var second := rune_slot(g, "fire1", first + 1)
			if first < 0 or second < 0: return false
			g.hud.craft_ui._click_inv(first, false)
			g.hud.craft_ui._click_inv(second, false)
		"graft":
			var host := rune_slot(g, "fire2")
			var donor := rune_slot(g, "ice1")
			if host < 0 or donor < 0: return false
			if not g.craft_set_base(host): return false
			if not g.craft_add("burn", donor): return false
			return g.do_craft()
		"scout":
			g.world_click(MOUSE_BUTTON_RIGHT, screen(g, targets.scout))
		"structure":
			g.world_click(MOUSE_BUTTON_LEFT, screen(g, targets.runestone))
			return g.structures.is_open() and g.structures.choose(0)
		"second_front":
			g.hud.tower_shop_slots.sentinel.on_click.call(false)
		_:
			return false
	return true

static func place(g, cell: Vector2i) -> bool:
	var idx: int = g.armory.find_custom(func(item): return item is Dictionary and item.get("tower") == "sentinel")
	if idx < 0: return false
	if g.hud.panel_collapsed or g.hud.current_tab != "craft": return false
	var slot = g.hud.armory_slots[idx]
	slot.on_click.call(false)
	g.world_click(MOUSE_BUTTON_LEFT, screen(g, cell))
	return g.tower_at_cell(cell) != null

static func screen(g, cell: Vector2i) -> Vector2:
	return g.cam.unproject_position(g.cell_world(cell))

static func rune_slot(g, recipe: String, start := 0) -> int:
	for i in range(start, g.inventory.size()):
		if g.runlog.recipe(g.inventory[i]) == recipe: return i
	return -1
