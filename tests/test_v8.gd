extends RefCounted
## v8 contracts exercised without a renderer. Pixel/real-pointer acceptance stays in tests/ui/run_ui.gd.
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const Card := preload("res://ui/card_v8.gd")
const Offer := preload("res://ui/offer_card.gd")
const Pack := preload("res://ui/pack_view.gd")
const QUALITIES := ["common", "uncommon", "rare", "epic", "legendary"]

func run(g, t) -> void:
	var hud = g.hud
	t.context = "v8/shell"
	# Model A (2026-12-01): Space is no longer a pause key; HUD buttons still take no keyboard focus
	var was_paused: bool = g.paused
	var focused: Button = g.hud.tabs.values()[0]
	t.check(focused.focus_mode == Control.FOCUS_NONE, "HUD buttons take no keyboard focus")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	g.hud._input(space)
	t.check(g.paused == was_paused, "Space does not pause (no tactical pause)")
	var fresh = load("res://scripts/game.gd").new()
	t.check(not fresh.settings.has("ui_scale") and is_equal_approx(load("res://ui/hud.gd").DESIGN_SCALE, 1.0), "no UI scale setting; the HUD is designed at authoritative 1:1 1920x1080 scale")
	fresh.free()
	t.check(hud.panel_collapsed and not hud.right_panel.visible, "run starts with panel closed")
	t.check(hud.right_panel.find_child("PanelHandle", true, false) == null, "obsolete collapse handle absent")
	t.check(hud.tabs.size() == 2 and hud.tabs.has("craft") and hud.tabs.has("shop"), "only Craft and Merchant tabs")
	var camera: Transform3D = g.cam.global_transform
	var target: Vector3 = g.cam_rig._target
	hud.tabs.craft.pressed.emit()
	t.check(not hud.panel_collapsed and hud.current_tab == "craft" and hud.pages.craft.visible, "Craft tab opens")
	hud.tabs.craft.pressed.emit()
	t.check(hud.panel_collapsed and not hud.right_panel.visible, "active Craft tab closes")
	_key(hud, KEY_C)
	t.check(not hud.panel_collapsed and hud.current_tab == "craft", "C opens Craft")
	_key(hud, KEY_B)
	t.check(not hud.panel_collapsed and hud.current_tab == "shop" and hud.merchant_panel.is_open, "B switches to Merchant")
	_key(hud, KEY_B)
	t.check(hud.panel_collapsed and not hud.merchant_panel.is_open, "B closes active Merchant")
	hud.open_merchant()
	t.check(hud.current_tab == "shop" and hud.merchant_panel.is_open, "open_merchant API opens shared panel")
	hud.close_merchant()
	t.check(hud.panel_collapsed and not hud.merchant_panel.is_open, "close_merchant API closes shared panel")
	hud.select_tab("merchant", false)
	t.check(hud.current_tab == "shop" and hud.merchant_panel.is_open, "merchant tab alias remains callable")
	_key(hud, KEY_ESCAPE)
	t.check(hud.panel_collapsed and not hud.menu_open, "Esc closes side panel first")
	g.select_tower(null)
	g.selected_body = -1
	_key(hud, KEY_ESCAPE)
	t.check(hud.menu_open, "next Esc opens menu when nothing else is open")
	_key(hud, KEY_ESCAPE)
	t.check(not hud.menu_open, "Esc closes menu")
	hud.select_tab("craft", false)
	hud.select_tab("craft", false)
	t.check(not hud.panel_collapsed, "nonanimated explicit selection is idempotent for bots")
	await t.process_frame
	await t.process_frame
	var rect: Rect2 = hud.right_panel.get_global_rect()
	var screen: Rect2 = hud.ui_rect()
	t.check(is_equal_approx(rect.size.x, 472.0) and is_equal_approx(rect.position.y, V8.PANEL_TOP), "panel width 472 at the shared top")
	t.check(is_equal_approx(rect.end.x, screen.end.x - 24.0), "side panel keeps 24 pixel right inset")
	if screen.size.is_equal_approx(Vector2(1920, 1080)):
		t.check(is_equal_approx(rect.position.x, 1424.0), "1080p panel x1424")
	t.check(rect.size.y <= _panel_max(hud) and screen.encloses(rect), "content height within the panel room and inside the HUD")
	var sc_list: Array = hud.pages.craft.find_children("*", "ScrollContainer", true, false)
	var sc_bar_max := 0.0
	if not sc_list.is_empty():
		var sb: VScrollBar = (sc_list[0] as ScrollContainer).get_v_scroll_bar()
		sc_bar_max = maxf(0.0, sb.max_value - sb.page) if sb != null else 0.0
	t.check(sc_list.size() <= 1 and sc_bar_max <= 1.0, "Craft inventory needs no scroll at 1080p", "scroll_max=%.1f" % sc_bar_max)
	t.check(hud.merchant_panel.find_children("*", "ScrollContainer", true, false).is_empty(), "Merchant has no scroll container")
	t.check(hud.inv_grid.columns == 8 and hud.inv_slots.size() == 24, "rune inventory8 by3")
	t.check(hud.armory_slots.size() == g.ARMORY_SIZE and g.ARMORY_SIZE == 32 and int(g.armory_unlocked.tower) == 8 and hud.armory_slots.all(func(slot): return hud.pages.craft.is_ancestor_of(slot)), "armory is one tower-body category (32 cells, 8 unlocked, AV2 / AV11) under Craft")
	t.check(hud.inv_slots.all(func(slot): return hud.pages.craft.get_global_rect().encloses(slot.get_global_rect())), "every inventory slot inside unscrolled Craft")
	t.check(g.cam.global_transform.is_equal_approx(camera) and g.cam_rig._target.is_equal_approx(target), "shell operations preserve camera")
	await _geometry(g, t)
	await _viewport_sweep(g, t)
	var drag_source: Control = hud.inv_slots[0]
	hud.on_drag_start("inv")
	drag_source.force_drag({"src": "inv", "idx": 0, "node": t.node("fire", 1)}, Control.new())
	hud.set_drag_hint(drag_source, "Slot hint")
	t.check(hud.drag_hint_panel.visible and hud.drag_hint_owner == drag_source, "slot owns its visible drag hint")
	hud.clear_drag_hint(drag_source)
	t.check(not hud.drag_hint_panel.visible and hud.drag_hint_owner == null, "clear_drag_hint dismisses the hint immediately")
	hud.set_drag_hint(hud.world_input, "Tower hint")
	t.check(t.root.gui_is_dragging() and hud.drag_hint_panel.visible, "tower hint is visible after a drag changes targets")
	t.root.gui_cancel_drag()
	await t.process_frame
	t.check(not hud.drag_hint_panel.visible and hud.drag_hint_owner == null, "ending the drag clears its last target hint")
	var previous_mana: float = g.mana
	g.mana = 0.0
	hud.refresh()
	g.mana = 1.0
	hud.refresh()
	var rune_card = hud.shop_slots["fire"]
	var expected_reason: String = preload("res://ui/i18n.gd").t("v8_need_more", {"n": g.rune_cost("fire") - 1})
	t.check(rune_card.visual.overlay.find_children("*", "Label", true, false).any(func(label): return label.text == expected_reason), "blocked rune missing-currency count updates before affordability changes")
	g.mana = previous_mana
	hud.refresh()
	# Old saves retain recovered storage beyond the nominal shared capacity.
	var original_armory: Array = g.armory.duplicate(true)
	g.armory.fill({"tower": "hunter", "grade": 1})
	g.armory.append({"tower": "hunter", "grade": 1})
	g.store.invalidate_armory()
	hud.refresh()
	# no pager since AV2: a kind's grid simply grows past its 16 cells, so every recovered item stays visible
	t.check(hud.armory_slots.size() == g.ARMORY_SIZE + 1 and hud.armory_slots[g.ARMORY_SIZE].visible and hud.armory_slots[g.ARMORY_SIZE].node != null, "legacy armory overflow keeps every indexed slot visible")
	g.armory.assign(original_armory)
	g.store.invalidate_armory()
	hud.refresh()
	t.check(hud.armory_slots.size() == g.ARMORY_SIZE, "ordinary armory returns to its full capacity")
	for quality: String in ["common", "uncommon", "rare", "epic", "legendary"]:
		var sound: AudioStreamWAV = preload("res://ui/ritual_audio_v8.gd").cue(quality)
		var peak := 0
		for i: int in sound.data.size() / 2:
			peak = maxi(peak, absi(sound.data.decode_s16(i * 2)))
		t.check(sound.loop_mode == AudioStreamWAV.LOOP_DISABLED and sound.get_length() > 0.05 and sound.get_length() < 1.0 and peak > 100 and peak < 32767, "short non-silent non-clipping ritual cue: " + quality)
	_arena(g, t)
	_cards(g, t)
	await _feedback(g, t)
	await _ritual(g, t)
	_locales(t)
	t.finish()

func _geometry(g, t) -> void:
	t.context = "v8/geometry"
	var hud = g.hud
	hud.select_tab("craft", false)
	await t.process_frame
	await t.process_frame
	var panel: Rect2 = hud.right_panel.get_global_rect()
	t.check(hud.pages.craft.get_combined_minimum_size().y <= _panel_max(hud) - 52.0, "actual Craft minimum content fits the panel without scrolling", str(hud.pages.craft.get_combined_minimum_size()))
	for i: int in hud.armory_slots.size():
		var slot: Control = hud.armory_slots[i]
		t.check(panel.encloses(slot.get_global_rect()), "armory slot enclosed by side panel: %d" % i, str(slot.get_global_rect()))
	hud.open_merchant("castle")
	await t.process_frame
	await t.process_frame
	panel = hud.right_panel.get_global_rect()
	var contents: Control = hud.merchant_panel.get_node("MerchantContents")
	# 30 Nov: measured directly (the awning now hangs inside the frame; the old PAD budget predates HUD v3)
	t.check(panel.grow(0.5).encloses(contents.get_global_rect()) and contents.get_global_rect().size.y >= contents.get_combined_minimum_size().y - 0.5, "actual Merchant and inner list fit available logical height inside frame", "%s in %s" % [contents.get_global_rect(), panel])
	t.check(hud.tower_shop_slots.size() == (preload("res://ui/hud_towers.gd").open_bodies(g) as Array).size() and hud.merchant_panel.singles.get_child_count() == (preload("res://ui/hud_towers.gd").open_bodies(g) as Array).size(), "castle sells one card per open body (VN3-2b)")
	t.check(hud.merchant_panel.pack_cards().is_empty(), "castle sells no packs (AV5)")
	t.check(hud.shop_slots.size() == g.rl.spec.runes.size(), "castle has every unlocked rune card")
	var products: Array = hud.tower_shop_slots.values() + hud.merchant_panel.pack_cards() + hud.shop_slots.values()
	for i: int in products.size():
		var product: Control = products[i]
		t.check(product.is_visible_in_tree() and panel.encloses(product.get_global_rect()), "merchant card enclosed by side panel: %d" % i, "%s %s" % [product.name, product.get_global_rect()])
	hud.select_tab("craft", false)
	await t.process_frame
	await t.process_frame

func _viewport_sweep(g, t) -> void:
	# A disabled-render viewport exercises the existing HUD at the same physical sizes
	# and canvas_items/expand mapping as the GPU matrix, without opening another window.
	var hud = g.hud
	var parent: Node = hud.get_parent()
	var probe := SubViewport.new()
	probe.name = "V8HeadlessLayoutProbe"
	probe.disable_3d = true
	probe.render_target_update_mode = SubViewport.UPDATE_DISABLED
	probe.size_2d_override_stretch = true
	t.root.add_child(probe)
	hud.reparent(probe)
	var sizes: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1440, 1080), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(1080, 1920)]
	for physical: Vector2i in sizes:
		t.context = "v8/viewport_%dx%d" % [physical.x, physical.y]
		var factor := minf(1.0, float(physical.y) / 1080.0)
		var canvas := Vector2i(roundi(float(physical.x) / factor), roundi(float(physical.y) / factor))
		probe.size = physical
		probe.size_2d_override = canvas
		hud.select_tab("craft", false)
		await t.process_frame
		await t.process_frame
		var canvas_rect: Rect2 = hud.root.get_viewport_rect()
		var screen: Rect2 = hud.ui_rect()
		var rect: Rect2 = hud.right_panel.get_global_rect()
		t.check(canvas_rect.size.is_equal_approx(Vector2(canvas)), "probe exposes expanded logical canvas", "%s expected%s" % [canvas_rect.size, canvas])
		t.check(is_equal_approx(rect.size.x, 472.0) and is_equal_approx(rect.position.y, V8.PANEL_TOP) and is_equal_approx(rect.end.x, screen.end.x - 24.0) and rect.size.y <= _panel_max(hud) and screen.encloses(rect), "Craft panel geometry fits expanded canvas", str(rect))
		if physical == Vector2i(1920, 1080):
			t.check(rect.position.is_equal_approx(Vector2(screen.end.x - 24.0 - 472.0, V8.PANEL_TOP)), "1920 panel origin at the right inset and the shared top", str(rect))
		t.check(hud.pages.craft.get_combined_minimum_size().y <= _panel_max(hud) - 52.0, "actual Craft content fits without scrolling")
		t.check(hud.inv_slots.all(func(slot): return rect.encloses(slot.get_global_rect())), "all24 rune slots enclosed")
		t.check(hud.armory_slots.all(func(slot): return rect.encloses(slot.get_global_rect())), "all12 armory slots enclosed")
		hud.open_merchant("castle")
		await t.process_frame
		await t.process_frame
		rect = hud.right_panel.get_global_rect()
		# HUD v3 (29 Nov): measured directly — the merchant contents end inside the right panel's frame, no scrolling
		# (was a budget of screen − PANEL_TOP − 24 − 2·PAD that predates the v3 body margins)
		var mc: Control = hud.merchant_panel.get_node("MerchantContents")
		t.check(rect.grow(0.5).encloses(mc.get_global_rect()) and mc.get_global_rect().size.y >= mc.get_combined_minimum_size().y - 0.5 and hud.merchant_panel.find_children("*", "ScrollContainer", true, false).is_empty(), "actual Merchant content fits available logical height without scrolling", "%s in %s" % [mc.get_global_rect(), rect])
		t.check(hud.tower_shop_slots.values().all(func(card): return card.is_visible_in_tree() and rect.encloses(card.get_global_rect())), "all6 tower cards enclosed")
		t.check(hud.merchant_panel.pack_cards().all(func(card): return card.is_visible_in_tree() and rect.encloses(card.get_global_rect())), "all4 pack cards enclosed")
		t.check(hud.shop_slots.values().all(func(card): return card.is_visible_in_tree() and rect.encloses(card.get_global_rect())), "all rune cards enclosed")
		t.check(screen.encloses(hud.menu_button.get_global_rect()) and hud.tabs.values().all(func(tab): return screen.encloses(tab.get_global_rect())), "tabs and standalone menu stay on canvas")
		hud.set_panel_collapsed(true, false, false)
		t.check(not hud.right_panel.is_visible_in_tree(), "closed panel releases full play area")
	hud.reparent(parent)
	probe.queue_free()
	hud.select_tab("craft", false)
	await t.process_frame
	await t.process_frame

func _key(hud, code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	hud._input(event)

func _arena(g, t) -> void:
	t.context = "v8/arena"
	var table = g.hud.table
	# Rün Dili kiti (Argon, 20 Kas)
	t.check(g.hud.right_panel.get_node("PanelArt").get_theme_stylebox("panel").texture == preload("res://ui/f2d.gd").tex("hudv3.band") and not g.hud.right_panel.get_node("PanelArt").has_node("StoneDecor"), "craft panel: HUD v3 granite body, moss removed")
	t.check(table.craft_btn.get_theme_stylebox("normal").texture == preload("res://ui/f2d.gd").tex("hudv3.button", "primary") and table.craft_btn.get_theme_stylebox("disabled").texture == preload("res://ui/f2d.gd").tex("hudv3.button", "disabled"), "Craft is the HUD v3 primary gold button")
	t.check(table.cancel_btn.get_theme_stylebox("normal").texture == preload("res://ui/f2d.gd").tex("hudv3.button", "secondary") and table.cancel_btn.size.y >= 40.0 and not table.cancel_btn.has_node("StoneDecor"), "Cancel is the HUD v3 secondary stone button, cracks removed")
	g.inventory.fill(null)
	g.craft = {"base": t.node("ice", 5), "pending": {}, "output": null}
	g.store.invalidate()
	g.hud.refresh()
	var centre: Vector2 = table.CIRCLE_C       # the ring centres in the room above the buttons (AV, user 2026-11-05)
	var angles := [-90.0, -18.0, 54.0, 126.0, 198.0]
	for i: int in table.ab_slots.size():
		var ability: Dictionary = table.ab_slots[i]
		var slot: Control = ability.slot
		var p: Vector2 = slot.position + slot.size * 0.5 - centre
		t.check(absf(p.length() - table.slot_r) <= 1.5 and absf(wrapf(p.angle() - deg_to_rad(angles[i]), -PI, PI)) < 0.03, "ability socket matches Rune Language ring radius and angle: %d" % i)
		# user 13 Dec ("the mechanic icons don't show"): every socket shows its mechanic glyph again
		t.check(ability.glyph != null and slot.glyph == ability.glyph and not ability.label.visible, "mechanic glyph shown on the socket for %s" % ability.ability.id)
	var open: Dictionary = table.GraftView.build(table)
	t.check(open.rings.is_empty() and open.spokes.size() == table.ab_slots.size(), "empty sockets draw spokes without graft badges")
	g.craft.base = g.rl.parse("ice5{freeze:[fire3:fire_trail{fire_trail:[ice2:chill{chill:[water1:water_hit{water_hit:[poison2:toxic_stack]}]}]}]}")
	g.store.invalidate()
	g.hud.refresh()
	t.check(int(table.graph_tree.get("max_depth", 0)) >= 4, "deep depth-4+ graft tree extracted without old two-level cutoff")
	var audit: Dictionary = table.audit_graph()
	t.check(int(audit.get("node_collisions", 1)) == 0 and int(audit.get("out_of_bounds", 1)) == 0, "adaptive nested graph remains collision-free inside arena", str(audit))
	_check_grafts(table, t)
	var roomy_size: Vector2 = table.size
	var roomy_minimum: Vector2 = table.custom_minimum_size
	# The HUD raises the minimum height to fill its panel. Exercise the shorter arena at its original minimum.
	table.custom_minimum_size = Vector2(roomy_minimum.x, 434.0)
	table.size = Vector2(roomy_size.x, 434.0)
	table._layout()
	t.check(float(table.graph_layout.x_aspect) > 1.0, "short Craft fixture exercises the widened layout", str(table.graph_layout.x_aspect))
	audit = table.audit_graph()
	t.check(int(audit.node_collisions) == 0 and int(audit.out_of_bounds) == 0,
		"widened Craft recipe stays collision-free and in bounds", str(audit))
	_check_grafts(table, t)
	var expand_rect := Rect2(table.expand_btn.position, table.expand_btn.size) if table.expand_btn != null else Rect2()
	t.check(table.expand_btn != null and table.expand_btn.visible
		and Rect2(Vector2.ZERO, table.size).encloses(expand_rect),
		"Expand key is visible inside the Craft panel on the deep widened layout", str(expand_rect))
	t.check(FileAccess.get_file_as_string("res://ui/craft_table.gd").contains("craft_circle"),
		"Craft draws the runic disc under the wheel again (user 13 Dec: \"the runic frame doesn't show\"; supersedes decision 36)")
	g.craft.base = t.node("fire", 3, {"fire_hit": [t.node("electric", 3, {"chain": [t.node("ice", 2), t.node("poison", 1, {"poison_tick": [t.node("blood")]})]}),
		t.node("water", 3, {"push": [t.node("blood")]}), t.node("stone", 2)],
		"burn": [t.node("mana", 3), t.node("stone", 2, {"armor_shred": [t.node("light")]}), t.node("light", 2), t.node("ice", 1)],
		"fire_trail": [t.node("ice", 3, {"freeze": [t.node("electric", 2)]}), t.node("golem"), t.node("hive", 2), t.node("meteor", 1)]})
	g.store.invalidate()
	g.hud.refresh()
	_check_grafts(table, t)
	table.custom_minimum_size = roomy_minimum
	table.size = roomy_size
	table._layout()
	g.craft_clear()

func _check_grafts(table, t) -> void:
	var geo: Dictionary = table.GraftView.build(table)
	var arena := Rect2(0, 0, table.size.x, table.ROW_Y - 10)
	var seats: Array[Rect2] = []
	t.check(geo.rings.size() >= 2, "nested recipe draws hub and donor rings")
	for ring in geo.rings:
		for seg in ring.segs:
			var half := float(ring.ps) * 0.5 + 1.5
			var box := Rect2(seg.pc - Vector2.ONE * half, Vector2.ONE * half * 2.0)
			t.check(arena.encloses(box) and seg.pc == seg.pc.round(), "snapped seat inside arena " + str(seg.key), str(box))
			for other in seats:
				t.check(not box.intersects(other), "separate graft seats " + str(seg.key), str([box, other]))
			seats.append(box)
			t.check(seg.pc.distance_to(seg.to) >= float(seg.to_r) + half, "seat clears donor " + str(seg.key), str([ring.c, seg.pc, seg.to, seg.to_r, half]))
			t.check(seg.pc.distance_to(ring.c) >= float(ring.edge) + half, "seat clears parent " + str(seg.key), str([ring.edge, ring.r, half]))


func _cards(g, t) -> void:
	t.context = "v8/cards"
	var RU := preload("res://ui/rune_ui.gd")
	for i: int in QUALITIES.size():
		var quality: String = QUALITIES[i]
		var tower := Offer.new()
		tower.setup({"tower": "volley", "rarity": quality, "rolls": {"attack": 1.0, "power": 1.0, "range_add": 0.0}}, 17)
		var face = tower.card_face
		t.check(face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile") and face.get_node("Layers/TowerSlot").offer == tower.item, "tower Rune Language card uses clean rarity slot renderer: " + quality)
		t.check(face.price_seat.visible and face.price_label.text == "17", "tower price seat and no helper subtitle: " + quality)
		t.check(face.base_size == Vector2(98, 134) and face.get_node("Layers/TowerSlot").offer.tower == "volley", "tower card is the fixed HUD v3 tile (98x134): " + quality)
		tower.free()
		var body_id: String = {"common": "sentinel", "uncommon": "hunter", "rare": "ricochet", "epic": "bell", "legendary": "executioner"}[quality]
		var body_face := Card.new()
		body_face.setup({"tower": body_id, "grade": i + 1}, 23)
		t.check(body_face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile") and body_face.get_node("Layers/TowerSlot").offer.tower == body_id, "body card uses clean rarity slot renderer: " + quality)
		t.check(body_face.get_node("Layers/TowerSlot").offer.grade == i + 1, "body renderer receives its exact grade for one bead row: " + quality)
		var glow: TextureRect = body_face.get_node("Layers/BackLight")
		t.check(glow.texture == RU.soft_glow_tex() and glow.material is CanvasItemMaterial and glow.get_index() == 1, "rarity halo sits just above the tile frame, additive: " + quality)
		body_face.set_hover(true)
		t.check(body_face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile", "hover"), "hover switches card to Rune Language hover frame: " + quality)
		t.check(body_face.scale.is_equal_approx(Vector2.ONE), "hover never scales the card face (1:1): " + quality)
		body_face.set_selected(true)
		t.check(body_face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile", "selected"), "selected switches card to Rune Language selected frame: " + quality)
		body_face.free()
		var pack := Pack.new()
		pack.setup({"kind": "tower_any", "size": "small", "quality": quality}, 31, {"shown": 2, "kept": 1})
		t.check(pack.card_face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile") and pack.card_face.get_node("Layers/KindIcon").get_meta("chest") == "tower", "tower pack shows the 3D tower chest render: " + quality)
		t.check(pack.card_face.price_seat.visible and pack.card_face.price_label.text == "31", "pack Rune Language price seat: " + quality)
		pack.free()
	var die := Pack.new()
	die.setup({"kind": "tower_any", "size": "die", "quality": "common"}, 17, {"shown": 1, "kept": 1})
	var die_face: TextureRect = die.card_face.find_child("DieFace", true, false)
	t.check(die_face != null and die_face.texture == V8.tex("rune/pack__die__idle") and die_face.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "die storefront card shows the Rune Language die face, aspect kept")
	t.check(die.card_face.find_child("PickLine", true, false) == null, "a single-result die carries no pick line")
	t.check(die.card_face.title_label.text == preload("res://ui/i18n.gd").t("v8_die_name_tower"), "the die plaque names the die", die.card_face.title_label.text)
	t.check(preload("res://ui/merchant_skin.gd").pack_name(die.pack) == preload("res://ui/i18n.gd").t("v8_die_name_tower"), "the die tooltip names the die, not a pack")
	die.free()
	var rune := Card.new()
	rune.setup({"rune": "fire", "grade": 1}, 13, "mana")
	t.check(rune.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile") and rune.get_node("Layers/GradeBeads").texture == preload("res://ui/f2d.gd").tex("hudv3.grade_strip", "g1"), "rune card keeps the factory frame and the native grade strip")
	var well: TextureRect = rune.get_node("Layers/RuneSlot")
	var well_tex := preload("res://ui/f2d.gd").tex("hudv3.rune_slot", "default_64")
	t.check(well_tex != null and well.texture == well_tex
		and well_tex.get_size() == Vector2(64, 64) and well.size == well_tex.get_size(), "rune card uses the neutral 64px factory well at 1:1")
	rune.set_offer_state(true)
	var veil := rune.overlay.get_child(0) as ColorRect if rune.overlay.get_child_count() == 1 else null
	t.check(rune.price_seat.visible and rune.price_label.text == RU.upper_tr(preload("res://ui/i18n.gd").t("v8_sold"))
		and not rune.price_seat.get_child(0).visible and rune.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile", "sold")
		and veil != null and veil.color.a > 0.0 and veil.color.a < 1.0,
		"sold tile uses the darker face, dimmed art and sold word")
	rune.free()
	var face := Card.new()
	face.setup({"tower": "executioner", "grade": 5}, 0, "stones", false)
	t.check(not face.price_seat.visible, "ritual hides price seat contents")
	face.set_selected(true)
	t.check(face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile", "selected"), "selection lights the tile frame gold")
	face.set_offer_state(true)
	t.check(face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile", "sold") and face.overlay.get_child_count() > 0 and face.overlay.get_child(0).color.a >= 0.4, "Sold state uses disabled card frame and dim veil")
	face.set_offer_state(false, "blocked")
	var why: Control = face.overlay.get_node_or_null("BlockedReason")
	t.check(why != null and why.text == "blocked", "Blocked state stores reason text and red price plaque")
	face.free()

func _feedback(g, t) -> void:
	t.context = "v8/feedback"
	var hud = g.hud
	g.craft_clear()
	g.inventory.fill(null)
	g.inventory[0] = t.node("fire", 3)
	g.inventory[1] = t.node("ice", 2)
	g.craft_set_base(0)
	hud.table.picker.open_for("fire_hit", 1)
	hud.table.picker.select_pick("chill")
	hud.table.picker.confirmed.emit()
	hud.refresh()
	hud.table._process(0.02)
	var graft_nodes: Array = hud.table.feedback_layer.get_children().filter(func(child): return str(child.name).begins_with("GraftSpark"))
	t.check(not graft_nodes.is_empty(), "fresh graft spawns link spark")
	var graft_sprites: Array = []
	for graft_node in graft_nodes:
		graft_sprites.append_array(graft_node.find_children("*", "TextureRect", true, false))
	t.check(not graft_sprites.is_empty() and graft_sprites.all(func(pic): return pic.has_meta("light_effect")), "graft spark sprites carry the light_effect tag")
	if not graft_nodes.is_empty():
		var graft_findings: Array[String] = []
		for graft_node in graft_nodes:
			var graft_audit: Array[String] = preload("res://tools/ui_scale_audit.gd").audit(graft_node)
			graft_findings.append_array(graft_audit)
		t.check(graft_findings.is_empty(), "graft spark sprites are recognised as light by the 1:1 scale audit", str(graft_findings))
	hud.table._craft()
	var craft_nodes: Array = hud.table.feedback_layer.get_children().filter(func(child): return str(child.name).begins_with("Craft"))
	t.check(not craft_nodes.is_empty(), "craft spawns donor pull and spark feedback")
	var source: Control = hud.inv_slots[0]
	hud.animate_purchase({"rune": "fire", "grade": 1, "grafts": {}}, source)
	var flight: Node = hud.fx_layer.get_node_or_null("PurchaseFeedback")
	t.check(flight != null, "purchase feedback node spawns")
	if flight != null:
		var textures: Array = flight.find_children("*", "TextureRect", true, false).map(func(pic): return pic.texture)
		if flight is TextureRect:
			textures.append(flight.texture)
		t.check(textures.has(V8.tex("vfx8_spark")) and textures.has(V8.tex("vfx8_trail")), "purchase flies approved spark plus trail")
	await t.create_timer(0.8, true, false, true).timeout
	t.check(craft_nodes.any(func(child): return is_instance_valid(child)), "craft ritual stays visible through charge and convergence")
	if is_instance_valid(flight):
		var flight_ref: WeakRef = weakref(flight)
		await t.wait_until(func(): return flight_ref.get_ref() == null, 3000)
	t.check(not is_instance_valid(flight), "purchase feedback frees itself")
	# N4 (29 Nov): the craft ritual runs on real time (UI animation ignores pause and game speed), while this runner's
	# timers are game time and can outrun the wall clock; wait up to 3 real seconds for it to finish.
	var real_start := Time.get_ticks_msec()
	while craft_nodes.any(func(child): return is_instance_valid(child)) and Time.get_ticks_msec() - real_start < 3000:
		await t.process_frame
	t.check(craft_nodes.all(func(child): return not is_instance_valid(child)), "craft feedback frees itself",
		str(craft_nodes.filter(func(child): return is_instance_valid(child)).map(func(child): return "%s:%s" % [child.name, child.get_class()])))
	t.check(graft_nodes.all(func(child): return not is_instance_valid(child)), "fresh graft feedback stops and frees itself")

func _ritual(g, t) -> void:
	t.context = "v8/ritual"
	g.armory.fill(null)
	g.stones = 99999
	var m = g.merchants
	m.castle.offers = [{"id": "v8_ritual", "type": "pack", "pack": {"kind": "tower_any", "size": "mega", "quality": "legendary"}, "price": 80, "currency": "stones", "sold": false}]
	t.check(m.buy_offer("castle", "v8_ritual"), "paid ritual fixture opens")
	var stage = g.hud.pack_stage
	stage.sync()
	# VN3 (user 2026-11-19): the ritual opens like any panel — no darkened world — and every option card is drawn at
	# the stage's card height (bigger than the old ×1.3), shrinking only to fit beside an open right panel.
	t.check(is_equal_approx(stage.get_node("RitualScrim").color.a, 0.0), "ritual does not darken the world")
	t.check(stage.cards.all(func(card): return absf(card.size.y - stage._card_h) < 0.5 and stage._card_h == 134.0), "ritual cards are the native 98×134 tile (1:1, no scale)", str(stage._card_h))
	t.check(stage._pack_art.has_node("BrokenSeal"), "opened Penpot pack carries broken seal")
	var tower = t.build(g)
	g.select_tower(tower)
	g.hud.refresh()
	# VN3-2b: the tower card shows the body's own face (name, rarity colour, grade, damage, APS); the
	# passive rows and their locked-slot tooltips are gone with the passive system.
	if tower != null:
		tower.set_rune(t.node("fire", 3, {"fire_hit": [t.node("ice", 2)]}))
		t.check(stage._fits({"tower": tower.body_id, "grade": tower.body_grade}) == preload("res://ui/i18n.gd").t("v8_fits_tower"), "fits line keeps a body option readable")
	var pending: Dictionary = m.pending.duplicate(true)
	stage.request_close()
	t.check(stage.discard_question.visible and m.pending == pending, "Esc request never loses paid options")
	stage.discard_question.hide()
	# user 9 Dec 2026: nothing turns by itself — the player clicks each card or presses Space (here: Space, fast-forwarded)
	await t.create_timer(0.3).timeout
	t.check(stage.revealed == 0, "cards stay face down until the player turns them")
	stage.finish_ritual()
	t.check(stage.revealed == stage.cards.size(), "Space turns every card through the real flips")
	t.check(stage.cards.all(func(card): return not card.get_node("Fits").visible), "no fits line under the revealed cards (user 9 Dec)")
	for i: int in stage.cards.size():
		if Card.quality_of(m.pending.options[i]) == "legendary":
			var halo: TextureRect = stage.cards[i].get_node_or_null("LegendaryHalo")
			t.check(halo != null and halo.texture == preload("res://ui/f2d.gd").tex("hudv3.loot_glow", "card_legendary") and stage.cards[i].get_node_or_null("LegendaryRays") == null and stage.cards[i].get_node_or_null("LegendaryBeam") == null, "legendary reveal uses the factory glow, no rays or beam (asrin 11 Dec)")
	stage._select(0)
	t.check(stage.selected == [0] and m.pending == pending, "partial mega selection preserves paid escrow")
	var faces: Array = stage.cards[0].find_children("*", "Control", true, false).filter(func(n): return n.get_script() == Card)
	if t.check(faces.size() == 1, "ritual reuses shared card face"):
		var face = faces[0]
		t.check(face.frame.texture == preload("res://ui/f2d.gd").tex("hudv3.tile", "selected"), "ritual selected card lights its own rim")
		t.check(not face.price_seat.visible, "ritual has no price text")
	stage._select(2)
	t.check(not m.pending.is_empty() and stage.selected == [0, 2], "the last pick does not resolve by itself")
	stage._resolve_selected()
	t.check(m.pending.is_empty() and not stage.visible and g.armory.count(null) == g.ARMORY_SIZE - 2, "Keep resolves exactly the two chosen paid items")

func _locales(t) -> void:
	t.context = "v8/locales"
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/en.json"))
	var tr: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/tr.json"))
	var en_keys: Array = en.ui.keys()
	var tr_keys: Array = tr.ui.keys()
	en_keys.sort()
	tr_keys.sort()
	t.check(en_keys == tr_keys, "English Turkish UI key parity")
	for locale: Dictionary in [en, tr]:
		var text: String = JSON.stringify(locale.ui).to_lower()
		t.check(not text.contains("goes to the armory") and not text.contains("cephaneliğe gider") and not text.contains("mana stone ·"), "obsolete helper subtitles removed from locale")

## Panel room in HUD space: canvas height at the 80 % design size minus the top and bottom insets.
func _panel_max(hud) -> float:
	return hud.ui_rect().size.y - V8.PANEL_TOP - 24.0
