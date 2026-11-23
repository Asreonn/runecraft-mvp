extends RefCounted
## Deterministic, presentation-only fixtures shared by rendered runners and headless checks.
const T := preload("res://ui/i18n.gd")
const A := preload("res://scripts/artifacts.gd")
const Pools := preload("res://scripts/merchant_pools.gd")
const MODES := ["cave", "altar", "caravan", "runestone", "tribe", "seraph", "receipt", "long_receipt", "reveal", "artifact_three", "artifact_single", "replace", "keeper"]

static func decisions(g, t, shot: Callable = Callable()) -> void:
	var c = g.structures
	var ids := {}
	for kind: String in ["cave", "altar", "caravan", "runestone", "tribe"]:
		for p in g.map.pois:
			if p.kind == kind:
				ids[kind] = str(p.id)
				break
		if not ids.has(kind):
			ids[kind] = "visual-" + kind
			g.map.pois.append({"id": ids[kind], "kind": kind, "cell": g.map.castle, "seraph": false})
	for i in g.inventory.size(): g.inventory[i] = t.node("electric", 5)
	for aid: String in A.known_ids():
		if g.artifacts.ids().size() >= 8: break
		g.artifacts.add(aid)
	var spare: Array = A.known_ids().filter(func(aid): return not g.artifacts.has(aid)).slice(0, 3)
	var stock: Array = Pools.roll(g, "visual-keeper", "artifact_keeper")
	g.merchants.traveling["visual-keeper"] = {"id": "visual-keeper", "cell": [g.map.castle.x, g.map.castle.y], "discovered_wave": 0, "expires_wave": 100, "archetype": "artifact_keeper", "joined": false, "offers": stock}
	c.state(ids.tribe).offers = [ids.cave, ids.altar, ids.caravan]
	for mode: String in MODES:
		var d: Dictionary
		match mode:
			"seraph": d = {"mode": "seraph", "poi": ids.caravan}
			"receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": [T.t("structure_seraph_loss")], "story": T.t("story_seraph_loss_0")}
			"long_receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": Array((T.t("structure_line_caravan") + "\n").repeat(35).split("\n")), "story": T.t("story_seraph_loss_1")}
			"reveal": d = {"mode": "reveal", "offers": [ids.cave, ids.altar, ids.tribe]}
			"artifact_three": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "pick"}
			"artifact_single": d = {"mode": "artifact", "ids": spare.slice(0, 1), "source": "cave", "phase": "pick"}
			"replace": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "replace", "picked": spare[0]}
			"keeper": d = {"mode": "artifact", "ids": stock.map(func(o): return o.artifact), "merchant": "visual-keeper", "offer_ids": stock.map(func(o): return o.id), "phase": "pick"}
			_: d = {"mode": "structure", "poi": ids[mode]}
		c._open(d)
		await settle(t)
		var modal = g.hud.structure_decision
		var panel: Rect2 = modal.panel.get_global_rect()
		t.check(g.hud.ui_rect().grow(1.0).encloses(panel), mode + " panel inside screen", str(panel))
		t.check(panel.encloses(modal.confirm_button.get_global_rect()) and (not modal.cancel_button.visible or panel.encloses(modal.cancel_button.get_global_rect())), mode + " actions inside panel")
		t.check(panel.encloses(modal.option_scroll.get_global_rect()) and modal.option_scroll.clip_contents, mode + " scrolling body inside frame")
		for option: Button in modal.options:
			for label: Label in option.get_meta("text_labels"):
				t.check(option.get_global_rect().grow(1.0).encloses(label.get_global_rect()) and label.get_visible_line_count() == label.get_line_count(), mode + " option text wraps without clipping")
		if mode in ["artifact_single", "artifact_three", "replace"]:
			t.check(modal.options.size() == {"artifact_single": 1, "artifact_three": 3, "replace": 8}[mode] and modal.cancel_button.visible, mode + " correct choices and leave action")
		if shot.is_valid(): await shot.call("decision_" + mode)
		if modal.option_scroll.get_v_scroll_bar().max_value > modal.option_scroll.get_v_scroll_bar().page and not modal.options.is_empty():
			modal.option_scroll.ensure_control_visible(modal.options.back())
			await settle(t)
			t.check(modal.option_scroll.get_global_rect().grow(1.0).encloses(modal.options.back().get_global_rect()), mode + " final option reachable")
			if shot.is_valid(): await shot.call("decision_" + mode + "_end")
		c._close()

static func crowd(g, center_s: float, count: int = 36) -> Array:
	var actors := []
	for i in count:
		var s := maxf(0.0, center_s - float(i / 3) * 0.45)
		g._spawn(["normal", "fast", "brute", "shielded", "support", "mage"][i % 6], s)
		var e = g.enemies.back()
		e.lateral_offset = float(i % 3 - 1) * preload("res://scripts/enemy_lanes.gd").OFFSET
		g.world_rt.vis.explore(e.cell())
		e.hp *= 0.72
		if i % 3 == 0: e.st["burn|visual"] = {"left": 4.0}
		elif i % 3 == 1: e.st["poison|visual"] = {"left": 4.0, "stacks": 3}
		else: e.st["cold|visual"] = {"left": 4.0, "stacks": 2}
		e.refresh_visual(g.now, 0.0)
		g.world_rt.update_enemy(e)
		actors.append(e)
	return actors

static func inspectors(g, t, shot: Callable = Callable()) -> void:
	var tower = t.build(g)
	if tower == null: return
	g.cam_rig.focus(tower.global_position, 14.0)
	g.cam_rig.snap_now()
	g.select_tower(tower)
	g.hud.refresh()
	await settle(t)
	var card = g.hud.tower_card
	t.check(card.visible and g.hud.ui_rect().encloses(card.get_global_rect()) and g.hud.card_ui.content.visible, "tower inspector in screen")
	if shot.is_valid(): await shot.call("inspect_1_tower")
	var camp = g.camps.camps[0]
	g.world_rt.vis.explore(camp.cell)
	g.camps.update_visibility()
	g.cam_rig.focus(g.cell_world(camp.cell), 14.0)
	g.cam_rig.snap_now()
	g.select_tower(null)
	g.world_click(MOUSE_BUTTON_LEFT, g.cam.unproject_position(g.cell_world(camp.cell)))
	g.hud.refresh()
	await settle(t)
	var cp = g.hud.camp_inspector
	t.check(g.selected_camp == 0 and card.visible and not g.hud.card_ui.content.visible, "world click switches tower to camp")
	await inspector_frame(g, t, "camp", shot)
	# Admit a real W25 army through the actual lane/wave logic, then freeze a deterministic snapshot.
	g.set_process(false)
	g.vfx.set_process(false)
	g.wave = 24
	g.wave_state = "build"
	g.start_wave()
	g.paused = false
	for i in 900:
		g._process(1.0 / 60.0)
		g.vfx._process(1.0 / 60.0)
		if g.enemies.size() >= 36: break
	g.paused = true
	for e in g.enemies:
		g.world_rt.vis.explore(e.cell())
		g.world_rt.update_enemy(e)
	var enemy = g.enemies[0]
	enemy.st["burn|visual"] = {"left": 4.0}
	enemy.hp *= 0.72
	enemy.refresh_visual(g.now, 0.0)
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(enemy.cell()), 12.0))
	for i in 10: g.world_rt.process(0.1, 0.0)
	g.cam_rig.focus(enemy.global_position, 12.0)
	g.cam_rig.snap_now()
	preload("res://tests/fixtures/visual_scale.gd").measure(g, t, T.lang)
	g.world_click(MOUSE_BUTTON_LEFT, g.cam.unproject_position(enemy.global_position + Vector3.UP * 0.12))
	g.hud.refresh()
	await settle(t)
	t.check(g.selected_enemy == enemy and g.selected_camp == -1 and g.enemies.size() >= 36, "world click switches camp to enemy in a crowd")
	t.check(cp.text().contains(T.t("inspect_status_burn")), "selected enemy has live burn status")
	await inspector_frame(g, t, "enemy_crowd", shot)
	var old_text: String = cp.text()
	enemy.hp *= 0.5
	g.hud._update_live(0.0)
	t.check(old_text != cp.text(), "inspector health updates live")
	await inspector_frame(g, t, "enemy_damaged", shot)
	g.select_tower(null)
	g.hud.refresh()

static func inspector_frame(g, t, name: String, shot: Callable) -> void:
	var cp = g.hud.camp_inspector
	var frame: Rect2 = g.hud.tower_card.get_global_rect()
	t.check(g.hud.ui_rect().encloses(frame) and frame.encloses(cp.scroll.get_global_rect()), name + " inspector frame and scroll fit screen")
	t.check(frame.encloses(cp.title.get_global_rect()) and cp.title.get_visible_line_count() == cp.title.get_line_count(), name + " heading fits")
	t.check(cp.labels().all(func(l: Label) -> bool: return l.get_visible_line_count() == l.get_line_count()) and cp.detail.size.x <= cp.scroll.size.x, name + " body wraps without label truncation")
	if shot.is_valid(): await shot.call("inspect_" + name)
	cp.scroll.scroll_vertical = 100000
	await settle(t)
	t.check(cp.detail.get_global_rect().end.y <= cp.scroll.get_global_rect().end.y + 1.0, name + " final text line reachable", "detail=%s scroll=%s value=%s max=%s page=%s" % [cp.detail.get_global_rect(), cp.scroll.get_global_rect(), cp.scroll.scroll_vertical, cp.scroll.get_v_scroll_bar().max_value, cp.scroll.get_v_scroll_bar().page])
	if shot.is_valid(): await shot.call("inspect_" + name + "_end")
	cp.scroll.scroll_vertical = 0

static func settle(t) -> void:
	for i in 4: await t.process_frame

static func settings(g, t, shot: Callable = Callable()) -> void:
	g.hud.open_menu()
	g.hud.settings_box.visible = true
	await settle(t)
	var toggle: CheckButton
	for child in g.hud.settings_box.get_children():
		if child is CheckButton and child.text == T.t("set_camera_effects"): toggle = child
	if t.check(toggle != null, "localized camera-effects control present"):
		toggle.button_pressed = false
		t.check(not g.cam_rig.impulse.enabled, "camera effects can be disabled from the actual settings control")
		t.check(g.hud.ui_rect().encloses(g.hud.menu_modal.get_global_rect()), "settings modal inside viewport")
		var scroll: ScrollContainer = g.hud.menu_modal.get_child(0)
		scroll.ensure_control_visible(toggle)
		await settle(t)
		t.check(scroll.get_global_rect().grow(1.0).encloses(toggle.get_global_rect()), "accessibility toggle reachable in menu scroll")
		if shot.is_valid(): await shot.call("settings_camera_effects_off")
		toggle.button_pressed = true
	g.hud.close_menu()
