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
	# The modal-Craft comparison needs Craft active and open for every mode, Cave included:
	# a fresh run starts with the panel collapsed, which skipped the overlap log entirely.
	g.hud.select_tab("craft", false)
	for mode: String in MODES:
		var d: Dictionary
		match mode:
			"seraph": d = {"mode": "seraph", "poi": ids.caravan}
			"receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": [T.t("structure_seraph_loss")], "story": T.t("story_seraph_loss_0")}
			"long_receipt": d = long_receipt(ids.caravan)
			"reveal": d = {"mode": "reveal", "offers": [ids.cave, ids.altar, ids.tribe]}
			"artifact_three": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "pick"}
			"artifact_single": d = {"mode": "artifact", "ids": spare.slice(0, 1), "source": "cave", "phase": "pick"}
			"replace": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "replace", "picked": spare[0]}
			"keeper": d = {"mode": "artifact", "ids": stock.map(func(o): return o.artifact), "merchant": "visual-keeper", "offer_ids": stock.map(func(o): return o.id), "phase": "pick"}
			_: d = {"mode": "structure", "poi": ids[mode]}
		g.hud.select_tab("craft", false)   # re-open per mode so every decision yields one overlap measurement (zero skips)
		c._open(d)
		var modal = g.hud.structure_decision
		for option: Button in modal.options:
			var face: Control = option.get_node_or_null("Face")
			t.check(face != null and face.scale.is_equal_approx(Vector2.ONE), mode + " card face enters at 1:1")
		var banner: Control = modal._banner_holder.get_node_or_null("PanelTitle")
		t.check(banner != null and banner.scale.is_equal_approx(Vector2.ONE), mode + " title enters at 1:1")
		await settle(t)
		var panel: Rect2 = modal.panel.get_global_rect()
		t.check(g.hud.ui_rect().grow(1.0).encloses(panel), mode + " panel inside screen", str(panel))
		if banner != null and not modal._stage_on:
			var title_rect := banner.get_global_rect()
			t.check(panel.encloses(title_rect) and is_equal_approx(title_rect.position.y - panel.position.y, 12.0), mode + " title sits 12px inside the panel", str(title_rect))
			t.check(modal.option_scroll.get_global_rect().position.y - title_rect.end.y >= 11.5, mode + " title clears the content")
		t.check(panel.encloses(modal.confirm_button.get_global_rect()) and (not modal.cancel_button.visible or panel.encloses(modal.cancel_button.get_global_rect())), mode + " actions inside panel")
		t.check(panel.encloses(modal.option_scroll.get_global_rect()) and modal.option_scroll.clip_contents, mode + " scrolling body inside frame")
		t.check(not modal.option_scroll.get_v_scroll_bar().visible, mode + " decision scrollbar stays hidden")
		t.check(log_decision_craft_overlap(g, mode, panel, g.hud.get_window().size),
			mode + " decision panel clears open Craft")
		for option: Button in modal.options:
			var face: Control = option.get_node_or_null("Face")
			t.check(face != null and face.scale.is_equal_approx(Vector2.ONE), mode + " settled card face stays at 1:1")
			if face != null:
				for node: Control in face.find_children("*Diorama", "Control", true, false):
					var dst_rect: Rect2 = node.call("render_dst_rect")
					var visible_rect: Rect2 = node.call("render_visible_rect")
					t.check(dst_rect.has_area() and visible_rect.has_area() and Rect2(Vector2.ZERO, node.size).grow(1.0).encloses(dst_rect) and dst_rect.grow(0.1).encloses(visible_rect), mode + " diorama draw and visible bounds stay inside its frame", str(dst_rect))
					var ratio: Vector2 = node.call("manual_draw_scale")
					print("DIORAMA_DRAW mode=", mode, " asset=", node.get("texture_key"), " draw=", dst_rect.size, " visible=", visible_rect.size, " scale=", ratio)
			for label: Label in option.get_meta("text_labels"):
				t.check(option.get_global_rect().grow(1.0).encloses(label.get_global_rect()) and label.get_visible_line_count() == label.get_line_count(), mode + " option text wraps without clipping")
		var stage_render: TextureRect = modal._stage_render
		if mode == "seraph":
			t.check(stage_render != null and stage_render.is_visible_in_tree(), "Seraph keeps the triggering POI stage")
		if stage_render != null and stage_render.is_visible_in_tree():
			var stage_frame: TextureRect = modal._stage_holder.get_child(0)
			var source_size := stage_render.texture.get_size() if stage_render.texture != null else Vector2.ZERO
			var close_rect: Rect2 = modal.cancel_button.get_global_rect() if modal.cancel_button.is_visible_in_tree() else Rect2()
			t.check(stage_render.texture != null and stage_render.size == Vector2(210, 210), mode + " stage render occupies its 210px seat", str(stage_render.size))
			print("STAGE_DRAW mode=", mode, " src=", source_size, " drawn=", stage_render.size,
				" rect=", stage_render.get_global_rect(), " frame=", stage_frame.get_global_rect(), " close=", close_rect)
			# Decision 19 (A): the 210 px seat stays in the 300x172 stage, and the close key clears the frame.
			if stage_frame != null and close_rect.has_area():
				var gap := close_rect.position.x - stage_frame.get_global_rect().end.x
				t.check(gap >= 11.5, mode + " stage frame clears the close key by 12px", str(gap))
		if mode == "reveal" and banner != null:
			print("REVEAL_TITLE banner=", banner.get_global_rect(), " panel=", panel, " banner_top_inset=", banner.get_global_rect().position.y - panel.position.y)
		if mode == "reveal":
			# Measure the visible art bounds against the footer cost badge (decision 14B).
			for oi in modal.options.size():
				var opt_face: Control = modal.options[oi].get_node_or_null("Face")
				var diorama: Control = opt_face.find_child("StructureDiorama", true, false) if opt_face != null else null
				var badge: Control = opt_face.find_child("CostBadge", true, false) if opt_face != null else null
				t.check(diorama != null and badge != null, "reveal option %d exposes diorama and cost badge for the overlap measurement" % oi)
				if diorama != null and badge != null:
					var local_art: Rect2 = diorama.call("render_visible_rect")
					var render_rect: Rect2 = diorama.get_global_transform() * local_art
					var badge_rect: Rect2 = badge.get_global_rect()
					print("REVEAL_BADGE option=", oi, " badge=", badge_rect, " render=", render_rect, " intersection=", badge_rect.intersection(render_rect))
					# Decision 14 (B): the cost badge lives in the card footer and clears the render art.
					t.check(not badge_rect.intersection(render_rect).has_area(), "reveal option %d cost badge clears the render art" % oi, str(badge_rect.intersection(render_rect)))
					var footer_labels: Array = modal.options[oi].get_meta("text_labels")
					var footer_name: Label = footer_labels[0] if footer_labels.size() == 1 else null
					# Decision 24 (B): name on its own full-width row above a separate badge row.
					t.check(footer_name != null and opt_face.get_global_rect().grow(1.0).encloses(footer_name.get_global_rect())
						and not footer_name.text.strip_edges().is_empty()
						and footer_name.get_visible_line_count() == footer_name.get_line_count()
						and not footer_name.get_global_rect().intersects(badge_rect)
						and badge_rect.position.y >= footer_name.get_global_rect().end.y - 1.0
						and footer_name.get_global_rect().size.x >= badge_rect.size.x,
						"reveal option %d footer name full-width above the badge (decision 24)" % oi,
						str(footer_name.get_global_rect()) if footer_name != null else "no footer name")
		if mode in ["cave", "tribe", "keeper"]:
			var icons: Array[Node] = modal.panel.find_children("CostIcon", "TextureRect", true, false)
			t.check(not icons.is_empty() and icons.all(func(icon: Control): return icon.size == icon.custom_minimum_size and icon.size.x == icon.size.y),
				mode + " cost glyphs keep their square bounds after layout")
		if mode == "cave":
			var well := preload("res://ui/f2d.gd").tex("hudv3.tower_slot")
			var slots: Array[Node] = modal.feature.find_children("*", "TextureRect", true, false)
			t.check(well != null and slots.filter(func(slot): return slot.texture == well and slot.size == well.get_size()).size() == 5,
				"cave bag uses five native factory wells")
		if mode in ["artifact_single", "artifact_three", "replace"]:
			t.check(modal.options.size() == {"artifact_single": 1, "artifact_three": 3, "replace": 8}[mode] and modal.cancel_button.visible, mode + " correct choices and leave action")
		if shot.is_valid(): await shot.call("decision_" + mode)
		if mode == "long_receipt":
			modal.option_scroll.scroll_vertical = 100000
			await settle(t)
			t.check(modal.option_scroll.scroll_vertical > 0 and panel.encloses(modal.confirm_button.get_global_rect()),
				"long receipt scrolls with Continue still in view")
			if shot.is_valid(): await shot.call("decision_long_receipt_end")
		if modal.option_scroll.get_v_scroll_bar().max_value > modal.option_scroll.get_v_scroll_bar().page and not modal.options.is_empty():
			modal.option_scroll.ensure_control_visible(modal.options.back())
			await settle(t)
			t.check(modal.option_scroll.get_global_rect().grow(1.0).encloses(modal.options.back().get_global_rect()), mode + " final option reachable")
			t.check(panel.encloses(modal.confirm_button.get_global_rect())
				and (not modal.cancel_button.visible or panel.encloses(modal.cancel_button.get_global_rect())),
				mode + " actions stay visible after scrolling")
			if shot.is_valid(): await shot.call("decision_" + mode + "_end")
		c._close()
	for phase: String in ["pick", "replace"]:
		await boss_reward(g, t, spare, phase, shot)

static func boss_reward(g, t, offers: Array, phase: String, shot: Callable = Callable()) -> void:
	var mode := "boss_" + phase
	g.hud.select_tab("craft", false)
	g.structures._open({"mode": "artifact", "ids": offers, "source": "boss",
		"boss": "camp_layout", "phase": phase, "picked": offers[0]})
	await settle(t)
	var reward = g.hud.structure_decision.relic
	var panel: Rect2 = reward.panel.get_global_rect()
	var craft: Rect2 = g.hud.right_panel.get_global_rect()
	var view: Rect2 = reward.card_scroll.get_global_rect()
	var expected_size: Vector2 = reward.CARD if phase == "pick" else reward.MINI
	t.check(reward.visible and g.hud.panel_collapsed and g.hud.ui_rect().encloses(panel),
		mode + " reward fits the screen with the side panel closed (Duet relic screen v2)", str([panel, craft]))
	var cards_fit: bool = reward.cards.size() == (offers.size() if phase == "pick" else g.artifacts.ids().size())
	for card: Control in reward.cards:
		var card_rect := card.get_global_rect()
		cards_fit = cards_fit and card.size == expected_size and card_rect.position.x >= view.position.x and card_rect.end.x <= view.end.x
	t.check(cards_fit, mode + " cards keep their authored sizes and fit the wrapped grid")
	if phase == "pick":                               # show the faces (Duet relic screen v2), first card picked
		for card in reward.cards:
			card.reveal_now()
		reward._select(0)
		await settle(t)
	if shot.is_valid():
		await shot.call("decision_" + mode)
	if not reward.cards.is_empty():
		reward.card_scroll.ensure_control_visible(reward.cards.back())
		await settle(t)
	t.check(not reward.cards.is_empty()
		and view.grow(1.0).encloses(reward.cards.back().get_global_rect())
		and not reward.card_scroll.get_v_scroll_bar().visible
		and panel.encloses(reward.take_btn.get_global_rect())
		and panel.encloses(reward.skip_btn.get_global_rect()),
		mode + " last choice and both actions are reachable with the scrollbar hidden")
	g.structures._close()

static func long_receipt(poi_id: String) -> Dictionary:
	var lines := Array((T.t("structure_line_caravan") + "\n").repeat(80).split("\n", false))
	lines.append(T.t("structure_seraph_loss"))
	return {"mode": "receipt", "poi": poi_id, "lines": lines, "story": T.t("story_seraph_loss_1")}

## The shared picker can leave Craft open. Record the intersection for layout review.
static func log_decision_craft_overlap(g, mode: String, panel: Rect2, viewport: Vector2i) -> bool:
	var craft: Control = g.hud.right_panel
	if g.hud.current_tab != "craft" or g.hud.panel_collapsed or not is_instance_valid(craft) or not craft.is_visible_in_tree():
		print("DECISION_OVER_CRAFT_SKIPPED viewport=", viewport, " lang=", T.lang, " mode=", mode, " reason=craft_not_open")
		return false
	var craft_rect := craft.get_global_rect()
	print("DECISION_OVER_CRAFT viewport=", viewport, " canvas=", g.hud.ui_rect().size,
		" lang=", T.lang, " mode=", mode,
		" intersection=", panel.intersection(craft_rect), " panel=", panel, " craft=", craft_rect)
	return not panel.intersects(craft_rect)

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
		g.world_rt.update_enemy(e)
		# The static crowd has no simulation clock. Move past the spawn clip.
		e.refresh_visual(g.now, e._rig.duration(&"spawn") + 0.1)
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
	# The last wave admission is still at the tiny first frame of spawn.
	# Finish only its visual transition, preserving the measured lane positions.
	for actor in g.enemies:
		if actor._clip == &"spawn" and actor._rig.duration(&"spawn") > 0.0:
			actor.refresh_visual(g.now, actor._rig.duration(&"spawn") - actor._clip_time + 0.01)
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
	g.hud.show_settings(true)
	g.hud.settings_modal.select_tab("game")
	await settle(t)
	var toggle: CheckButton = g.hud.settings_modal.find_child("Set_camera_effects", true, false) as CheckButton
	if t.check(toggle != null, "localized camera-effects control present"):
		toggle.button_pressed = false
		t.check(not g.cam_rig.impulse.enabled, "camera effects can be disabled from the actual settings control")
		# 6 Dec: the shared tabbed settings view
		var panel: Control = g.hud.settings_modal.panel
		t.check(g.hud.settings_modal.visible and g.hud.ui_rect().encloses(panel.get_global_rect()), "settings modal inside viewport")
		var settings_title: Control = panel.find_child("PanelTitle", true, false)
		t.check(settings_title != null and is_equal_approx(settings_title.get_global_rect().position.y - panel.get_global_rect().position.y, 12.0), "settings title sits 12px inside the panel")
		t.check(panel.get_global_rect().grow(1.0).encloses(toggle.get_global_rect()), "accessibility toggle reachable in the settings panel")
		if shot.is_valid(): await shot.call("settings_camera_effects_off")
		toggle.button_pressed = true
	g.hud.close_menu()
