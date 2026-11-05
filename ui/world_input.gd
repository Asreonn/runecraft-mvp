extends Control
const T := preload("res://ui/i18n.gd")
## Full-screen catcher under the HUD panels: clicks on the map (build / select tower) and
## drops of runes onto towers.

var game


func _gui_input(ev: InputEvent) -> void:
	if _gui_input_cam(ev):
		accept_event()
		return
	if ev is InputEventMouseMotion:
		var c = game.mouse_cell_at(get_global_transform_with_canvas() * ev.position)
		var id: String = game.structures.at_cell(c) if c != null and game.structures != null else ""
		tooltip_text = ""
		if id != "":
			var poi: Dictionary = game.structures.poi(id)
			tooltip_text = T.t("structure_" + str(poi.kind))
			if game.structures.is_seraph(poi): tooltip_text += "\n" + game.structures.seraph_text()
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		game.world_click(ev.button_index, get_global_transform_with_canvas() * ev.position)
		accept_event()


func _can_drop_data(p: Vector2, data: Variant) -> bool:
	if not (data is Dictionary and data.get("src", "") in ["inv", "output", "armory"]):
		return false
	if data.get("node", {}).has("tower"):
		var at: Vector2 = get_global_transform_with_canvas() * p
		var target = game.tower_under(at)
		var cell = target.cell if target != null else game.mouse_cell_at(at)
		var valid: bool = data.src == "armory" and cell != null and game.can_use_tower_body(int(data.idx), cell)
		game.hud.set_drag_hint(self, T.t("body_place_hint"), valid)
		return valid
	if data.get("node", {}).has("passive"):
		var t = game.tower_under(get_global_transform_with_canvas() * p)
		var valid: bool = data.src == "armory" and preload("res://ui/hud_armory.gd").passive_slot(t) >= 0
		game.hud.set_drag_hint(self, T.t("passive_equip"), valid)
		return valid
	if data.src == "armory":
		return false
	var t = game.tower_under(get_global_transform_with_canvas() * p)
	game.drop_tower = t
	if t == null:
		game.hud.set_drag_hint(self, "", false)
		return false
	var name: String = game.rl.rune_name(data.node.rune)
	game.hud.set_drag_hint(self, T.t("drop_tower_socket", {"name": name, "grade": int(data.node.grade)}) if t.rune == null else T.t("drop_tower_swap"), true)
	return true


func _drop_data(p: Vector2, data: Variant) -> void:
	if data.get("node", {}).has("tower"):
		var at: Vector2 = get_global_transform_with_canvas() * p
		var target = game.tower_under(at)
		var cell = target.cell if target != null else game.mouse_cell_at(at)
		if cell != null:
			game.use_tower_body(int(data.idx), cell)
		return
	var t = game.tower_under(get_global_transform_with_canvas() * p)
	game.drop_tower = null
	if t != null:
		game.select_tower(t)
		if data.node.has("passive"):
			var index: int = preload("res://ui/hud_armory.gd").passive_slot(t)
			if index >= 0:
				game.equip_passive(t, index, int(data.idx))
			return
		if data.src == "output":
			game.socket_output(t)
		else:
			game.socket(t, data.idx)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and game != null:
		game.drop_tower = null
		game.hud.clear_drag_hint(self)


func _gui_input_cam(ev: InputEvent) -> bool:
	return game.cam_rig != null and game.cam_rig.handle_input(ev.xformed_by(get_global_transform_with_canvas()))
