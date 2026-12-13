extends "res://tests/run_all.gd"
const V8 := preload("res://ui/style_v8.gd")
## UI interaction + layout checks, run with a real renderer and a real window size:
##   gamescope --backend headless -w W -h H -- godot --path . --resolution WxH --script res://tests/ui/run_ui.gd -- [--lang tr] [--shots DIR]
## Mouse input is synthesized and pushed through the viewport's normal input path (hover, press, motion with the
## button held → Godot's own drag & drop, release, right-click, keys), so the GUI code paths are the ones a player
## hits. It is not a human with a mouse: feel, timing and pointer precision are not covered.

var shots := ""
var lang := "en"
var _shot_n := 0
var _last := Vector2.ZERO
## AU5: every HUD layer is drawn at the fixed 0.8 design scale. Layout checks therefore measure in HUD design space
## (hud.ui_rect(), as the headless tests do) and the synthetic mouse converts design points to viewport pixels.
var _scale := 1.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--shots" and i + 1 < a.size():
			shots = a[i + 1]
		if a[i] == "--lang" and i + 1 < a.size():
			lang = a[i + 1]
	_ui_run.call_deferred()


func _ui_run() -> void:
	var g = await fresh_game()
	if g == null:
		await _done()
		return
	if str(g.settings.get("lang", "en")) != lang:
		# relaunch-free language switch for the test: rebuild the HUD with the other locale
		g.settings["lang"] = lang
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		preload("res://ui/i18n.gd").load_lang(lang)
		g.hud.queue_free()
		await process_frame
		g.hud = load("res://ui/hud.gd").new()
		g.add_child(g.hud)
		g.hud.setup(g)
	await _wait(0.8)                                  # intro tweens
	_scale = float(g.hud.ui_scale_factor)
	var vp: Vector2 = g.hud.ui_rect().size            # HUD design space (AU5)
	context = "ui[%dx%d %s]" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, lang]
	print("UI canvas %s  window %s" % [vp, DisplayServer.window_get_size()])
	await _panel_checks(g, vp)
	await _layout_checks(g, vp)
	await _tips_v2_checks(g, vp)
	await _drag_checks(g)
	await _inspector_checks(g, vp)
	await _tree_checks(g)
	await _craft_qol_checks(g)
	await _merchant_checks(g, vp)
	await preload("res://tests/test_crafting_v3_ui.gd").new().run(g, self)
	# Fresh state: preceding drag/craft checks intentionally leave modals and inventory changed.
	g = await fresh_game()
	preload("res://ui/i18n.gd").load_lang(lang)
	await preload("res://tests/fixtures/visual_scenarios.gd").inspectors(g, self, _shot)
	await preload("res://tests/fixtures/visual_scenarios.gd").decisions(g, self, _shot)
	await preload("res://tests/fixtures/visual_scenarios.gd").settings(g, self, _shot)
	await _meta_checks(g)
	await _done()


## F5 (2026-11-20): run-end panel and the main menu (account + Grace pages) fit every viewport, no overflow, EN/TR.
func _meta_checks(g) -> void:
	var vp: Vector2 = g.hud.ui_rect().size
	g.wave_state = "fighting"
	g.hud._last_wave_state = "fighting"
	g.wave_state = "lost"
	g.hud._update_live(0.016)
	await _wait(0.2)
	var re = g.hud.run_end
	check(re.visible and _inside(re.panel.get_global_rect(), Rect2(Vector2.ZERO, vp)), "run-end panel inside viewport", str(re.panel.get_global_rect()))
	var bad: Array = _overflow(re.panel)
	check(bad.is_empty(), "run-end panel content stays inside its panel", str(bad))
	await _shot("run_end")
	# The main menu is its own scene: the run-end overlay of this test game must not sit over its captures.
	re.visible = false
	g.hud.visible = false          # the whole test-game HUD (damage panel too) stays out of the menu captures
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	Menu.lang_override = lang
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	root.add_child(menu)
	await _wait(0.2)
	var screen: Rect2 = menu.get_viewport_rect()
	for page in ["account", "grace", "spec"]:
		menu._show(page)
		await _wait(0.2)
		if page == "account":
			check(_inside(menu.account_panel.get_global_rect(), screen), "main menu %s page inside viewport" % page, str(menu.account_panel.get_global_rect()))
			var over: Array = _overflow(menu.account_panel)
			check(over.is_empty(), "main menu %s page content inside its panel" % page, str(over))
			# Decisions 12+13: the account title is the common in-frame title — inside the frame, 12 px clear.
			var account_title: Control = menu._account_lintel.get_child(0)
			check(menu._account_frame.get_global_rect().encloses(account_title.get_global_rect()), "account title inside its frame (no hanging plate)", str(account_title.get_global_rect()))
			check(account_title.get_global_rect().position.y - menu._account_frame.get_global_rect().position.y >= 11.5, "account title has 12px in-frame clearance", str(account_title.get_global_rect().position.y - menu._account_frame.get_global_rect().position.y))
		else:
			# ST3: one composition (Specialization up, Grace down); both nav pages open the same view on their half
			var tv = menu._spec_view
			check(tv != null and tv.visible and _inside(tv.web_canvas.get_global_rect(), screen), "%s: tree view canvas inside viewport" % page, str(tv.web_canvas.get_global_rect() if tv != null else ""))
			var sel_key := "g:GR_poison" if page == "grace" else "s:SD2"
			tv.set_zoom(1.4, tv.web_canvas.size * 0.5)
			check(is_equal_approx(tv.zoom, 1.4), "%s: tree zoom responds interactively" % page)
			# Put a real node under the card so selecting it must exercise the pan.
			var target := Vector2(tv.web_canvas.size.x - tv.CARD_W * 0.5 - 16.0, 90.0)
			tv.pan += target - tv._stone_rect(sel_key).get_center()
			tv._select(sel_key)
			await process_frame
			await process_frame
			check(_inside(tv._card.get_global_rect(), screen), "%s: selected node card inside viewport" % page, str(tv._card.get_global_rect()))
			# Measure clipped stone bounds (decision 11B: selection pans clear of the card).
			var card_rect: Rect2 = tv._card.get_global_rect()
			var canvas_rect: Rect2 = tv.web_canvas.get_global_rect()
			var canvas_transform: Transform2D = tv.web_canvas.get_global_transform()
			# Hidden stones (suppressed under the card per decision 23, or off-canvas) are logged
			# separately from visible overlaps: a stone the view suppresses is not an overlap.
			var hidden_under_card := 0
			var hidden_off_canvas := 0
			var visible_overlap := 0
			var card_local: Rect2 = tv._card_canvas_rect()
			for key: String in tv._pos:
				if key == "g:G00":
					continue # The shared tree canvas leaves this root undrawn.
				var center: Vector2 = tv._to_screen(tv._pos[key])
				var radius: float = float(tv._radius(key))
				var offset := Vector2.ONE * radius
				var node_rect: Rect2 = canvas_transform * Rect2(center - offset, offset * 2.0)
				var hit := node_rect.intersection(canvas_rect).intersection(card_rect)
				if hit.has_area():
					if tv._stone_under_card(key, center, radius, card_local):
						hidden_under_card += 1
						print("TREE_CARD_HIDDEN node=", key, " intersection=", hit, " card=", card_rect, " node_rect=", node_rect, " viewport=", screen.size)
					else:
						visible_overlap += 1
						print("TREE_CARD_VISIBLE_OVERLAP node=", key, " intersection=", hit, " card=", card_rect, " node_rect=", node_rect, " viewport=", screen.size)
				elif center.x < -60.0 or center.y < -60.0 or center.x > tv.web_canvas.size.x + 60.0 or center.y > tv.web_canvas.size.y + 60.0:
					hidden_off_canvas += 1 # _stone() skips stones beyond this margin; they are panned to, not overlaps
			print("TREE_CARD_SUMMARY selected=", sel_key, " hidden_under_card=", hidden_under_card, " hidden_off_canvas=", hidden_off_canvas, " visible_overlaps=", visible_overlap, " card=", card_rect, " viewport=", screen.size)
			check(visible_overlap == 0, "%s: no visible stone overlaps the details card (hidden stones counted separately)" % page)
			# Decision 11 (B): selection pans the tree so the selected node and its neighbours clear the card.
			var focus_keys: Array = [sel_key]
			focus_keys.append_array(tv._neighbours(sel_key))
			var focus_clear := true
			for fk in focus_keys:
				var frect: Rect2 = canvas_transform * tv._stone_rect(fk)
				if card_rect.intersects(frect) or not canvas_rect.grow(0.1).encloses(frect):
					focus_clear = false
					print("TREE_CARD_FOCUS node=", str(fk), " rect=", frect, " card=", card_rect)
			check(focus_clear, "%s: selected node and neighbours stay visible beside the details card" % page)
		await _shot("meta_menu_" + page)
	menu.queue_free()
	Menu.autostart = true
	Menu.lang_override = ""
	await process_frame


func _done() -> void:
	# Release the test world and mesh prototypes before renderer shutdown, as the headless runner does.
	if is_instance_valid(scene):
		root.remove_child(scene)
		scene.free()
	await process_frame
	preload("res://scripts/glb.gd").clear_cache()
	print("%d/%d checks passed" % [passed, checks])
	for f in failures:
		print(f)
	quit(0 if passed == checks else 1)


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _shot(name: String) -> void:
	if shots == "":
		return
	await _wait(0.5)      # UI motion runs on real time (N4): capture the settled screen, not a mid-tween frame
	await RenderingServer.frame_post_draw
	_shot_n += 1
	check(root.get_texture().get_image().save_png("%s/%02d_%s.png" % [shots, _shot_n, name]) == OK, "capture saved: " + name)
	# 1:1 audit (user 29 Nov): every scaled / stretched UI texture on this screen, one line each
	var found: Array[String] = preload("res://tools/ui_scale_audit.gd").audit(root)
	# Text audit (user 3 Dec): crammed plates, captions out of their panel, overlapping texts — text_audit.txt
	var text_found: Array[String] = preload("res://tools/ui_text_audit.gd").audit(root)
	var tf := FileAccess.open("%s/text_audit.txt" % shots, FileAccess.READ_WRITE if FileAccess.file_exists("%s/text_audit.txt" % shots) and _shot_n > 1 else FileAccess.WRITE)
	if tf != null:
		tf.seek_end()
		tf.store_line("## %02d_%s (%d)" % [_shot_n, name, text_found.size()])
		for line in text_found:
			tf.store_line(line)
		tf.close()
	var f := FileAccess.open("%s/scale_audit.txt" % shots, FileAccess.READ_WRITE if FileAccess.file_exists("%s/scale_audit.txt" % shots) and _shot_n > 1 else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line("## %02d_%s (%d)" % [_shot_n, name, found.size()])
		for line in found:
			f.store_line(line)
		f.close()


# ------------------------------------------------------------------ synthetic mouse

func _move(design: Vector2, held := false) -> void:
	_push_motion(design, held)
	await process_frame


func _push_motion(design: Vector2, held := false) -> void:
	var p := design * _scale                 # design point -> viewport pixels (AU5)
	root.warp_mouse(p)                      # Godot reads the drop position from the real pointer (viewport coords)
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	e.relative = p - _last                  # Godot accumulates this against the drag threshold
	e.velocity = e.relative * 60.0
	_last = p
	root.push_input(e, true)


func _button(design: Vector2, idx: int, pressed: bool, dbl := false) -> void:
	var p := design * _scale
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = idx
	e.pressed = pressed
	e.double_click = dbl
	e.button_mask = (MOUSE_BUTTON_MASK_LEFT if idx == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0
	root.push_input(e, true)
	await process_frame


func _click(p: Vector2, idx := MOUSE_BUTTON_LEFT) -> void:
	await _move(p)
	await _button(p, idx, true)
	await _button(p, idx, false)
	await process_frame


func _drag(a: Vector2, b: Vector2) -> void:
	await _move(a)
	await _button(a, MOUSE_BUTTON_LEFT, true)
	for k in range(1, 13):
		await _move(a.lerp(b, k / 12.0), true)
	await _move(b, true)
	await _button(b, MOUSE_BUTTON_LEFT, false)
	await process_frame
	await process_frame


func _key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	root.push_input(e)
	await process_frame
	e = e.duplicate()
	e.pressed = false
	root.push_input(e)
	await process_frame


func _c(ctrl: Control) -> Vector2:
	var p: Vector2 = ctrl.get_global_rect().get_center()
	var w = ctrl.get_viewport()
	if w is Window and w != root and w.is_embedded():    # a popup window (the graft picker): its own coordinates
		p += Vector2(w.position) / _scale
	return p


# ------------------------------------------------------------------ layout

## A world point the camera projects (viewport pixels) in HUD design space.
func _w(viewport_point: Vector2) -> Vector2:
	return viewport_point / _scale


func _inside(r: Rect2, box: Rect2) -> bool:
	return box.grow(1.0).encloses(r)


## Every visible control under `holder` stays inside it (catches text / layout overflow in any language).
func _overflow(holder: Control) -> Array:
	var bad := []
	var box := holder.get_global_rect().grow(2.0)
	var stack: Array = [holder]
	while not stack.is_empty():
		var c = stack.pop_back()
		for ch in c.get_children():
			if ch is Control and ch.is_visible_in_tree() and not ch.has_meta("decor_overflow") and ch.name != "StoneDecor":
				var r: Rect2 = ch.get_global_rect()
				if r.size.x > 0.5 and r.size.y > 0.5 and not box.encloses(r):
					bad.append("%s %s" % [ch.get_class(), r])
				if not ch is ScrollContainer:
					stack.append(ch)
	return bad


func _deep() -> Dictionary:
	return node("fire", 3, {"fire_hit": [node("electric", 3, {"chain": [node("ice", 2), node("poison", 1, {"poison_tick": [node("blood")]})]}),
		node("water", 3, {"push": [node("blood")]}), node("stone", 2)],
		"burn": [node("mana", 3), node("stone", 2, {"armor_shred": [node("light")]}), node("light", 2), node("ice", 1)],
		"fire_trail": [node("ice", 3, {"freeze": [node("electric", 2)]}), node("golem"), node("hive", 2), node("meteor", 1)]})


func _layout_checks(g, vp: Vector2) -> void:
	var screen := Rect2(Vector2.ZERO, vp)
	var hud = g.hud
	# a full inventory and a deep table rune: worst case for the Craft tab
	for i in g.INV_SIZE:
		g.inventory[i] = node(["fire", "ice", "electric", "water", "golem", "mana"][i % 6], 1 + i % 5)
	g.craft.base = _deep()
	g.craft.pending = {"fire_hit": [node("stone")]}
	hud.show_structure_of("base")
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	await _wait(0.3)
	var off := 0
	for s in hud.inv_slots:
		if not _inside(s.get_global_rect(), screen):
			off += 1
	check(off == 0, "all 24 inventory slots on screen", "%d off-screen" % off)
	check(hud.table.get_global_rect().end.y <= hud.inv_grid.get_global_rect().position.y, "Craft arena and actions sit above inventory")
	var craft_scrolls: Array = hud.pages.craft.find_children("*", "ScrollContainer", true, false)
	check(craft_scrolls.all(func(node): return node == hud.craft_ui.inv_scroll)
		and hud.merchant_panel.find_children("*", "ScrollContainer", true, false).is_empty(), "only the inventory can scroll inside Craft and Merchant")
	check(hud.inv_grid.columns == 8, "runes use eight columns")
	check(hud.pages.craft.get_combined_minimum_size().y <= vp.y - V8.PANEL_TOP - 24.0 - 2.0 * hud.PAD, "Craft content fits inside the side panel", str(hud.pages.craft.get_combined_minimum_size()))
	check(hud.armory_slots.all(func(slot): return hud.right_panel.get_global_rect().encloses(slot.get_global_rect())), "all armory slots fit unscrolled Craft panel")
	var panel: Control = hud.root.get_node("RightPanel")
	check(_inside(panel.get_global_rect(), screen), "right panel on screen")
	var ov := _overflow(hud.pages["craft"])
	check(ov.is_empty(), "craft page: nothing overflows the panel", str(ov.slice(0, 3)))
	# tower card with a long rune (biggest numbers / name) stays inside the card and the screen
	var t = build(g)
	t.set_rune(_deep())
	g.select_tower(t)
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	await _wait(0.45)   # N4: the card's open motion runs on real time; leave room for slow GPU frames
	check(_inside(hud.tower_card.get_global_rect(), screen), "tower card on screen")
	var tower_rect: Rect2 = hud.tower_card.get_global_rect()
	var factory_card := Vector2(preload("res://ui/hud_tower_card.gd").CARD_W, preload("res://ui/hud_tower_card.gd").CARD_H)   # 30 Nov: native 340×256
	check(tower_rect.size.is_equal_approx(factory_card) and is_equal_approx(tower_rect.position.x, 24.0) and is_equal_approx(tower_rect.end.y, screen.end.y - 24.0), "factory tower card keeps the bottom-left 24px anchor", str(tower_rect))
	var footer_end := maxf(hud.card_ui.details_btn.get_global_rect().end.y, hud.card_ui.sell_btn.get_global_rect().end.y)
	check(is_equal_approx(tower_rect.end.y - footer_end, 14.0), "factory tower card keeps 14px clearance below the actions", str(footer_end))
	check(hud.card_ui._stat_rows.size() == 3 and str(hud.card_ui._stat_rows[0][0].text) != "" and str(hud.card_ui._stat_rows[0][1].text) != "", "tower card shows its stat rows")
	check(hud.card_ui.rarity_label.is_visible_in_tree(), "tower card displays colored rarity label (summary_r8_1)")
	var ovc := _overflow(hud.tower_card)
	check(ovc.is_empty(), "tower card: nothing overflows", str(ovc.slice(0, 3)))
	await _shot("craft_pip_nested")   # deep _deep() base: nested graft pips settled on their parent rims
	await _shot("v8_craft")
	# tooltip near every corner of the panel / screen: always fully on screen
	var big := _deep()
	var medallion: Control = hud.status.wave_medal_ref
	for s in [hud.inv_slots[0], hud.inv_slots[23], hud.sock_slot, hud.table.base_slot]:
		hud.show_tip(hud.tip_for(big), s)
		await process_frame
		check(_inside(hud.tip.get_global_rect(), screen), "tooltip on screen for %s" % s.kind, str(hud.tip.get_global_rect()))
		check(not hud.tip.get_global_rect().intersects(s.get_global_rect().grow(-2)), "tooltip does not cover its own slot (%s)" % s.kind)
		check(not hud.tip.get_global_rect().intersects(hud.start_btn.get_global_rect()), "long tooltip clears the Start Wave button (%s)" % s.kind, str(hud.tip.get_global_rect()))
		check(not hud.tip.get_global_rect().intersects(medallion.get_global_rect()), "long tooltip clears the wave medallion (%s)" % s.kind, str(hud.tip.get_global_rect()))
	var tip_text: RichTextLabel = hud.tip_text
	var tip_scroll := tip_text.get_v_scroll_bar()
	check(tip_text.get_line_count() > 1 and is_equal_approx(tip_scroll.value, tip_scroll.min_value),
		"long tooltip starts at the top", str(tip_scroll.value))
	await _shot("tooltip")
	tip_text.scroll_to_line(tip_text.get_line_count() - 1)
	await process_frame
	var tip_bottom := maxf(tip_scroll.min_value, tip_scroll.max_value - tip_scroll.page)
	check(is_equal_approx(tip_scroll.value, tip_bottom) and tip_scroll.self_modulate.a == 0.0,
		"tooltip reaches the bottom with a hidden scrollbar", str([tip_scroll.value, tip_bottom]))
	await _shot("tooltip_end")
	hud.hide_tip(hud.tip_owner)
	# shop and menu pages fit too (long localized strings)
	for tab in ["shop", "menu"]:
		hud.select_tab(tab, false)
		if tab == "menu":
			check(hud.menu_open and g.time_mult() == 0, "menu API opens paused center modal")
		await _wait(0.1)
		var o := _overflow(hud.pages[tab]) if tab != "menu" else _overflow(hud.menu_modal)
		check(o.is_empty(), "%s page: nothing overflows" % tab, str(o.slice(0, 3)))
		if tab == "shop":
			check(hud.armory_slots.size() == g.ARMORY_SIZE and hud.armory_slots.all(func(slot): return hud.pages.craft.is_ancestor_of(slot)), "Craft owns every shared armory slot")
			var products: Array = hud.tower_shop_slots.values() + hud.merchant_panel.pack_cards() + hud.shop_slots.values()
			check(products.all(func(product): return product.is_visible_in_tree() and hud.right_panel.get_global_rect().encloses(product.get_global_rect())), "all castle merchant cards fit unscrolled panel")
			# Legacy castle with a second discovered merchant: the stall switcher must be visible in the capture.
			var castle_cell: Vector2i = g.map.castle
			g.merchants.traveling["ui_castle_switch"] = {"id": "ui_castle_switch", "cell": [castle_cell.x, castle_cell.y], "discovered_wave": 0, "expires_wave": 999, "offers": g.merchants.castle.offers.duplicate(true)}
			hud.open_merchant("castle")
			await _wait(0.35)
			var switcher: Control = hud.merchant_panel.find_child("StallSwitcher", true, false)
			check(switcher != null and switcher.is_visible_in_tree(), "legacy castle shows the stall switcher with a second merchant")
			if switcher != null:
				var inner: Rect2 = hud.right_panel.get_global_rect().grow(-12.0)
				var controls := switcher.find_children("*", "Button", true, false)
				check(controls.size() == 2 and controls.all(func(button): return inner.encloses(button.get_global_rect())), "castle switcher buttons clear the panel rim by 12 px")
				products = hud.tower_shop_slots.values() + hud.merchant_panel.pack_cards() + hud.shop_slots.values()
				var bad_products: Array[Rect2] = []
				var switcher_rect := switcher.get_global_rect()
				for product: Control in products:
					var rect := product.get_global_rect()
					if not product.is_visible_in_tree() or not product.size.is_equal_approx(Vector2(98, 134)) or not inner.encloses(rect) or switcher_rect.intersects(rect):
						bad_products.append(rect)
				check(not products.is_empty() and bad_products.is_empty(), "98x134 castle products clear the panel rim and switcher", str(bad_products))
			await _shot("castle_switcher")
			g.merchants.traveling.erase("ui_castle_switch")
			hud.open_merchant("castle")
			await _wait(0.2)
		await _shot(tab)
	hud.close_menu()
	hud.select_tab("craft", false)
	g.sell_tower(t)
	g.craft.base = null
	g.craft.pending = {}
	for i in g.INV_SIZE:
		g.inventory[i] = null
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	await _wait(0.2)


# ------------------------------------------------------------------ drag & drop

func _drag_checks(g) -> void:
	var hud = g.hud
	g.inventory[0] = node("ice", 3)
	g.inventory[1] = node("electric", 2)
	g.inventory[2] = node("stone", 1)
	g.inventory[3] = node("golem", 1)
	g.inventory[4] = node("fire", 1)
	g.inventory[5] = node("fire", 1)
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	await _wait(0.1)
	# hover → tooltip; leave → gone
	await _move(_c(hud.inv_slots[0]))
	await _wait(0.1)
	check(hud.tip.visible and hud.tip_owner == hud.inv_slots[0], "hovering a rune shows its tooltip")
	await _move(Vector2(40, 600))
	check(not hud.tip.visible, "leaving the slot hides the tooltip")
	# drag inventory → base socket
	await _drag(_c(hud.inv_slots[0]), _c(hud.table.base_slot))
	check(g.craft.base != null and g.craft.base.rune == "ice" and g.inventory[0] == null, "drag inventory → base sets the table rune")
	await _wait(0.1)
	# drag a compatible donor onto an ability socket
	var ab_freeze = null
	var ab_locked = null
	for a in hud.table.ab_slots:
		if a.ability.id == "freeze":
			ab_freeze = a.slot
		if a.locked and ab_locked == null:
			ab_locked = a.slot
	check(ab_freeze != null and ab_locked != null, "Ice G3 shows open and locked ability sockets")
	if ab_freeze == null or ab_locked == null:
		return
	await _shot("craft_pip_open")   # settled: open + locked root pips, no graft yet
	await _drag(_c(hud.inv_slots[1]), _c(ab_freeze))
	check(hud.table.picker.visible and g.inventory[1] != null, "drag donor opens the choice ring without consuming donor")
	var ring_rect: Rect2 = hud.table.picker.get_global_rect()
	check(hud.table.get_global_rect().encloses(ring_rect.grow(-1)), "the choice ring stays inside the craft table (no popup)", str(ring_rect))
	await _wait(0.3)
	await _shot("graft_ring")
	await _key(KEY_ESCAPE)
	check(g.inventory[1] != null and g.craft.pending.is_empty() and not hud.table.picker.visible, "Esc cancels the ring and keeps donor")
	await _wait(0.1)
	for a in hud.table.ab_slots:                       # the table may rebuild its sockets after the cancel
		if a.ability.id == "freeze":
			ab_freeze = a.slot
	await _drag(_c(hud.inv_slots[1]), _c(ab_freeze))
	await _wait(0.35)
	var picker = hud.table.picker
	for row in picker.rows:
		if not row.locked:
			await _click(_c(row.slot))                 # one click on an open ability grafts it
			break
	await _wait(0.1)
	check(g.craft.pending.get("freeze", []).size() == 1 and g.inventory[1] == null and not picker.visible, "clicking an ability on the ring grafts it")
	await _wait(0.1)
	await _shot("craft_pip_filled")   # settled: filled graft socket + arc, locked pip still locked
	for a in hud.table.ab_slots:                       # the table rebuilt its sockets after the drop
		if a.locked:
			ab_locked = a.slot
			break
	await _move(_c(ab_locked))
	await _wait(0.2)
	await _shot("craft_pip_locked")
	# a drop on a locked socket changes nothing, and the socket shows the invalid state while hovered
	var before := var_to_str([g.inventory, g.craft])
	await _move(_c(hud.inv_slots[2]))
	await _button(_c(hud.inv_slots[2]), MOUSE_BUTTON_LEFT, true)
	for k in range(1, 13):
		await _move(_c(hud.inv_slots[2]).lerp(_c(ab_locked), k / 12.0), true)
	await _wait(0.15)
	await _move(_c(ab_locked), true)
	check(ab_locked.bad_t > 0.05, "locked socket shows the red 'cannot drop' state under a drag", str(ab_locked.bad_t))
	var preview := root.find_child("DragPreviewArt", true, false) as Control
	check(preview != null and preview.scale.is_equal_approx(Vector2.ONE), "drag preview art stays at unit scale")
	await _shot("drag_locked")
	await _button(_c(ab_locked), MOUSE_BUTTON_LEFT, false)
	await process_frame
	check(var_to_str([g.inventory, g.craft]) == before, "drop on a locked ability socket changes nothing")
	# combine by dropping equal runes onto each other
	await _drag(_c(hud.inv_slots[4]), _c(hud.inv_slots[5]))
	check(g.inventory[5] != null and int(g.inventory[5].grade) == 2 and g.inventory[4] == null, "drop equal runes → combine to G2")
	# swap by dropping on an occupied different rune
	var a3 = g.inventory[3]
	var a2 = g.inventory[2]
	await _drag(_c(hud.inv_slots[3]), _c(hud.inv_slots[2]))
	check(is_same(g.inventory[2], a3) and is_same(g.inventory[3], a2), "drop on a different rune swaps")
	# Drag the actual satellite rather than using the removed structure plaque.
	var pending_slot: Control = null
	for child in hud.table.find_children("*", "Control", true, false):
		if child.get("kind") == "pending" and child.get("index") == {"ability": "freeze", "index": 0}:
			pending_slot = child
			break
	if check(pending_slot != null, "pending donor has a draggable arena satellite"):
		await _drag(_c(pending_slot), _c(hud.inv_slots[1]))
		check(g.craft.pending.is_empty(), "satellite drag takes pending donor back")
	# double-click an inventory rune with a tower selected → socket it
	var t = build(g)
	g.select_tower(t)
	await process_frame
	await _move(_c(hud.inv_slots[5]))
	await _button(_c(hud.inv_slots[5]), MOUSE_BUTTON_LEFT, true, true)
	await _button(_c(hud.inv_slots[5]), MOUSE_BUTTON_LEFT, false)
	check(t.rune != null and t.rune.rune == "fire", "double-click with a tower selected sockets the rune")
	# drag a rune from the inventory onto the tower in the world: the tower shows the new rune afterwards
	# (regression: the drop preview hid the tower's own rune and never showed it again)
	g.inventory[6] = node("ice", 2)
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	g.cam_rig.focus(t.global_position)
	g.cam_rig.snap_now()
	await _wait(0.1)
	var tp: Vector2 = _w(g.cam.unproject_position(t.global_position + Vector3(0, 0.3, 0)))
	await _drag(_c(hud.inv_slots[6]), tp)
	await _wait(0.2)
	check(hud.drag_hint_panel == null or not hud.drag_hint_panel.is_visible_in_tree(), "tower drop clears the drag hint before the pointer moves")
	# the rune is hidden by design while the body is still being built (voxel build, ~1.5 s): this check is about the
	# drop preview, so let the build finish first (quality pass 2026-11-27: the build grew 1.45 → 1.5 s)
	var guard := 0
	while t.is_building() and guard < 240:
		await process_frame
		guard += 1
	check(t.rune != null and t.rune.rune == "ice", "drag inventory → tower in the world sockets the rune")
	check(t.orbit.visible and t.rune_node != null and t.rune_node.is_visible_in_tree(), "the tower shows its rune after a drop")
	# click the tower where it is DRAWN (its rune, high above its cell on the diagonal camera): it gets selected and
	# its options open around it in the world
	g.select_tower(null)
	await _wait(0.1)
	var rune_pt: Vector2 = _w(g.cam.unproject_position(t.global_position + Vector3(0, t.RUNE_Y, 0)))
	check(g.mouse_cell_at(rune_pt) != t.cell, "fixture: the rune is drawn over another ground cell")
	await _click(rune_pt)
	await _wait(0.1)
	check(g.selected_tower == t, "clicking the tower's rune selects the tower")
	# VN3-2b: the world strip (tower_ring) was passive slots only and is gone; the actions live on the card.
	check(hud.card_ui.sell_btn.is_visible_in_tree() and hud.card_ui.remove_btn.is_visible_in_tree(), "Remove rune and Sell live on the tower card, nothing in the world (AM12)")
	var base_pt: Vector2 = _w(g.cam.unproject_position(t.global_position))
	var screen: Rect2 = hud.ui_rect()
	for button in [hud.card_ui.remove_btn, hud.card_ui.sell_btn]:
		check(hud.tower_card.get_global_rect().encloses(button.get_global_rect()) and screen.encloses(button.get_global_rect()), "tower actions inside the tower card and the viewport")
	# Portrait captures at the grade extremes of Duet's 92 px graded frame.
	# Park the simulated pointer off the tower first, so no hover/swap drag hint sits in the captures.
	await _move(Vector2(40, 600))
	var previous_body: String = t.body_id
	var previous_grade: int = t.body_grade
	for p_grade in [1, 5]:
		t.body_id = "sentinel"
		t.body_grade = p_grade
		hud.card_ui.refresh(t)
		await process_frame
		check(hud.drag_hint_panel == null or not hud.drag_hint_panel.is_visible_in_tree(), "g%d portrait capture has no drag hint" % p_grade)
		var frame: TextureRect = hud.card_ui._well
		var frame_tex := preload("res://ui/f2d.gd").tex("hudv3.tower_slot", "g%d_92" % p_grade)
		check(frame_tex != null and frame.texture == frame_tex and frame_tex.get_size() == Vector2(92, 92)
			and frame.get_rect() == Rect2(8, 8, 92, 92) and hud.card_ui._grade_tab.grade == p_grade,
			"g%d portrait shows its native 92px frame and corresponding numeral" % p_grade)
		var body: TextureRect = hud.card_ui._body
		var body_tex := preload("res://ui/f2d.gd").tex("portrait.body72", "sentinel_g%d" % p_grade)
		check(body_tex != null and body.texture == body_tex and body_tex.get_size() == Vector2(72, 72)
			and body.size.is_equal_approx(body_tex.get_size()), "portrait body render loads at native 72px for g%d" % p_grade)
		await _shot("portrait_g%d" % p_grade)
	t.body_id = previous_body
	t.body_grade = previous_grade
	hud.card_ui.refresh(t)
	await _shot("tower_card_world")
	await _click(Vector2(_w(g.cam.unproject_position(t.global_position + Vector3(6, 0, 6)))))
	await _wait(0.1)
	check(g.selected_tower == null and not hud.tower_card.visible, "clicking empty ground closes the tower card")
	# AF1: combat activity must not mount the removed world badge overlay.
	check(not hud.get_property_list().any(func(p): return p.name == "graft_badges"), "graft activation badges are removed from the HUD")
	await _click(_w(g.cam.unproject_position(t.global_position + Vector3(0, 1.0, 0))))
	await _wait(0.4)
	var n_towers: int = g.towers.size()
	await _click(_c(hud.card_ui.sell_btn))   # scale-aware like every other click (ui scale run)
	await _wait(0.1)
	check(g.towers.size() == n_towers - 1 and not hud.tower_card.visible, "Sell on the tower card sells the tower")
	if t in g.towers:
		g.sell_tower(t)
	g.craft_clear()
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	await _wait(0.1)


# ------------------------------------------------------------------ inspector

func _inspector_checks(g, vp: Vector2) -> void:
	g.hud.select_tab("craft", false)
	var hud = g.hud
	var ins = hud.inspector
	var screen := Rect2(Vector2.ZERO, vp)
	g.inventory[6] = _deep()
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	await process_frame
	# right-click opens it, tooltip goes away, panel fits the screen, the full tree does not overlap
	await _move(_c(hud.inv_slots[6]))
	await _wait(0.05)
	await _click(_c(hud.inv_slots[6]), MOUSE_BUTTON_RIGHT)
	await _wait(0.3)
	check(ins.visible and is_same(ins.node, g.inventory[6]), "right-click opens the inspector on that rune")
	check(not hud.tip.visible, "the tooltip is hidden while the inspector is open")
	check(_inside(ins.panel.get_global_rect(), screen), "inspector panel on screen", str(ins.panel.get_global_rect()))
	var inspector_rect: Rect2 = ins.panel.get_global_rect()
	var craft_rect: Rect2 = hud.right_panel.get_global_rect()
	var gap := craft_rect.position.x - inspector_rect.end.x
	if gap < 11.5:
		print("INSPECTOR_OVER_CRAFT gap=", gap, " intersection=", inspector_rect.intersection(craft_rect), " inspector=", inspector_rect, " craft=", craft_rect, " viewport=", vp)
	check(gap >= 11.5, "inspector fits beside the Craft panel with a 12px gap", str(gap))
	check(hud.right_panel.visible, "Craft panel stays visible while the inspector is open")
	check(ins.tree.overlaps() == 0, "inspector tree: no overlapping nodes", str(ins.tree.overlaps()))
	check(ins.tree.out_of_bounds() == 0, "inspector tree: nodes inside its area", str(ins.tree.out_of_bounds()))
	var deep_count := 0
	for it in ins.tree.all_items():
		if it.kind == "rune":
			deep_count += 1
	check(deep_count == g.rl.node_size(g.inventory[6]), "inspector shows every rune of the recipe", "%d vs %d" % [deep_count, g.rl.node_size(g.inventory[6])])
	await _shot("inspector")
	# picking a nested donor shows its contribution text
	var nested = null
	for it in ins.tree.all_items():
		if it.kind == "rune" and it.depth == 2:
			nested = it
			break
	if nested != null:
		await _click(_w(ins.tree.node_center(nested)))
		check(ins.picked_item == nested and ins.detail.get_parsed_text().contains(g.rl.rune_name(nested.rune)), "clicking a nested donor shows its details")
		await _shot("inspector_nested")
	# world is blocked: B does not open the merchant, a click in the world does not reach the game
	var body_before: int = g.selected_body
	await _key(KEY_B)
	check(g.selected_body == body_before and not hud.merchant_panel.is_open, "hotkey B is swallowed while the inspector is open")
	# a click inside the panel keeps it open
	await _click(ins.panel.get_global_rect().position + Vector2(40, ins.panel.size.y - 30))
	check(ins.visible, "clicking inside the panel keeps it open")
	# Esc closes
	await _key(KEY_ESCAPE)
	check(not ins.visible, "Esc closes the inspector")
	# click outside closes, and that click does not switch tabs underneath
	hud.inspect(g.inventory[6])
	await _wait(0.2)
	await _click(_c(hud.tabs["shop"]))
	check(not ins.visible and hud.current_tab == "craft", "a click outside closes it and does not reach the tab underneath")
	# rune consumed by a combine → closes
	g.inventory[7] = node("water", 2)
	g.inventory[8] = node("water", 2)
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	hud.inspect(g.inventory[7])
	await _wait(0.1)
	g.combine(8, 7)
	await _wait(0.1)
	check(not ins.visible, "inspector closes when its rune is consumed")
	# tower: rune swapped → follows; rune removed → closes; tower sold → closes
	var t = build(g)
	t.set_rune(node("fire", 2))
	g.select_tower(t)
	g.store.invalidate() # fixture writes bypass rune_store operations
	g.changed.emit()
	await _wait(0.1)
	await _wait(0.4)                                   # the world options pop in
	check(hud.tower_card.visible and not hud.tower_name.text.is_empty(), "selection shows automatic bottom-left inspector")
	# Full rune inspector remains accessible by right-clicking the socket.
	await _click(_c(hud.sock_slot), MOUSE_BUTTON_RIGHT)
	await _wait(0.2)
	check(ins.visible and is_same(ins.node, t.rune), "right-click tower socket opens full rune inspector")
	g.inventory[9] = node("electric", 3)
	g.socket(t, 9)
	await _wait(0.1)
	check(ins.visible and ins.node.rune == "electric", "rune swapped on the tower → inspector follows the new rune")
	g.unsocket(t)
	await _wait(0.1)
	check(not ins.visible, "rune removed from the tower → inspector closes")
	g.socket(t, g.inventory.find(g.inventory.filter(func(x): return x != null and x.rune == "electric")[0]))
	hud.inspect(t.rune, {"kind": "tower", "tower": t})
	await _wait(0.1)
	g.sell_tower(t)
	await _wait(0.1)
	check(not ins.visible, "tower sold → inspector closes")
	# in-place edit of the shown rune (ungraft on the table) rebuilds the view
	g.craft_clear()
	var host := node("ice", 3, {"freeze": [node("electric", 2)]})
	g.inventory[10] = host
	g.craft_set_base(10)
	hud.inspect(g.craft.base)
	await _wait(0.1)
	var before: int = ins.tree.all_items().size()
	g.craft_ungraft("freeze", 0)
	await _wait(0.1)
	check(ins.visible and ins.tree.all_items().size() < before, "ungraft on the shown rune refreshes the inspector tree")
	# save / load while open → closes (the loaded game owns new rune objects)
	g.craft_clear()
	g.wave_state = "build"
	var path := ProjectSettings.globalize_path("res://tests/artifacts/ui_save.json")
	g.save_game(path)
	hud.inspect(g.inventory[6])
	await _wait(0.1)
	g.load_game(path)
	await _wait(0.3)
	var hud2 = g.hud if is_instance_valid(g) else null
	check(hud2 == null or not hud2.inspector.visible or not is_same(hud2.inspector.node, _deep()), "load while inspecting never leaves a stale rune on screen")
	if is_instance_valid(g) and is_instance_valid(g.hud):
		check(not g.hud.inspector.visible, "inspector closed after load")


# ------------------------------------------------------------------ compact tree interactions

func _tree_checks(g) -> void:
	if not is_instance_valid(g):
		return
	var hud = g.hud
	g.craft_clear()
	g.inventory[11] = node("ice", 3, {"freeze": [node("electric", 3, {"chain": [node("poison")]})], "chill": [node("water", 2)]})
	g.craft_set_base(11)
	hud.select_tab("craft", false)
	await _wait(0.2)
	await _click(_c(hud.table.base_slot), MOUSE_BUTTON_RIGHT)
	await _wait(0.2)
	var ins = hud.inspector
	if not check(ins.visible and is_same(ins.node, g.craft.base), "arena host right-click opens complete rune tree"):
		return
	var freeze = null
	for ab in ins.tree.root_item.kids:
		if ab.ability == "freeze":
			freeze = ab
	if check(freeze != null, "full inspector exposes Freeze branch"):
		await _click(_w(ins.tree.node_center(freeze)))
		check(ins.picked_item == freeze, "full tree ability click selects it")
		check(ins.detail.get_parsed_text().contains(g.rl.ability_name("ice", "freeze")), "inspector describes selected ability")
		await _move(_w(ins.tree.node_center(freeze.kids[0])))
		await process_frame
		check(ins.detail.get_parsed_text().contains(g.rl.rune_name("electric")), "nested donor tooltip names its source rune")
	await _shot("structure_pick")
	await _key(KEY_ESCAPE)



# Merchant interaction suite is intentionally GPU-only. Core transactions are exercised by test_merchants.gd.
func _merchant_checks(g, vp: Vector2) -> void:
	var hud = g.hud
	hud.select_tab("craft", false)
	g.set("selected_body", -1)
	g.armory.fill(null)
	g.store.invalidate_armory()
	fill(g, false)
	g.store.invalidate()
	g.mana = 99999.0
	g.stones = 99999
	g.changed.emit()
	await _wait(0.35)
	check(not hud.get_property_list().any(func(p): return p.name == "build_btn") and not g.has_method("toggle_build"), "Build button and UI build mode are removed")
	var panel = hud.merchant_panel
	var screen := Rect2(Vector2.ZERO, vp)
	check(not panel.is_open and not panel.is_visible_in_tree(), "merchant closed: shared panel content hidden", str(panel.get_global_rect()))
	var target: Vector3 = g.cam_rig._target
	await _key(KEY_B)
	await _wait(0.35)
	check(panel.is_open and panel.merchant_id == "castle", "B opens castle merchant")
	check(_inside(panel.get_global_rect(), screen), "merchant open: panel inside viewport", str(panel.get_global_rect()))
	check(g.cam_rig._target.is_equal_approx(target), "opening merchant preserves camera target")
	await _shot("v8_merchant")
	await _key(KEY_ESCAPE)
	await _wait(0.35)
	check(not panel.is_open and not panel.is_visible_in_tree(), "Esc closes the shared side panel")
	check(g.cam_rig._target.is_equal_approx(target), "closing merchant preserves camera target")
	# Purchase a common chassis through the visible merchant single, then drag it into the world.
	hud.open_merchant()
	await _wait(0.35)
	var cls: String = g.hud.tower_shop_slots.keys()[0]
	var single: Control = hud.tower_shop_slots[cls]
	check(single.get_script() == preload("res://ui/offer_card.gd"), "castle singles use the shared product card")
	hud.show_tip("Merchant tooltip", single)
	await process_frame
	check(hud.tip.visible and hud.tip_layer.layer > hud.layer and hud.tip_layer.layer > hud.fx_canvas.layer and screen.encloses(hud.tip.get_global_rect()), "merchant tooltip is above the panel and inside viewport")
	hud.hide_tip(hud.tip_owner)
	for sc in panel.find_children("*", "ScrollContainer", true, false):
		sc.ensure_control_visible(single)
	await process_frame
	var free: int = g.armory_free_slots()
	await _click(_c(single))
	check(g.armory_free_slots() == free - 1, "merchant common tower purchase enters armory")
	hud.close_merchant()
	hud.select_tab("craft", false)
	await _wait(0.35)
	var body_idx := -1
	for i in g.ARMORY_SIZE:
		if g.armory[i] != null and g.armory[i].has("tower"):
			body_idx = i
			break
	var place = null
	for c in g.wb.buildable:
		if g.can_use_tower_body(body_idx, c):
			place = c
			break
	if check(body_idx >= 0 and place != null, "bought chassis has a placement cell"):
		g.cam_rig.focus(g.cell_world(place))
		g.cam_rig.snap_now()
		await _wait(0.15)
		var before: int = g.towers.size()
		await _drag(_c(hud.armory_slots[body_idx]), _w(g.cam.unproject_position(g.cell_world(place))))
		check(g.towers.size() == before + 1 and g.armory[body_idx] == null, "armory body drag places tower")
	var stall: Array = g.merchants.castle.cell
	var cell := Vector2i(int(stall[0]), int(stall[1]))
	g.cam_rig.focus(g.cell_world(cell))
	g.cam_rig.snap_now()
	await _wait(0.1)
	await _click(_w(g.cam.unproject_position(g.cell_world(cell) + Vector3(0, 0.15, 0))))
	await _wait(0.35)
	check(panel.is_open and panel.merchant_id == "castle", "stall world click opens castle merchant")
	# Discover real traveling stock: castle intentionally sells common base towers and packs.
	var traveling_id := ""
	for poi in g.map.get("pois", []):
		if poi.kind == "merchant":
			g.world_rt.vis.explore(poi.cell)
			var revealed_cells: Array[Vector2i] = [poi.cell]
			g.world_rt._on_revealed(revealed_cells)
			g.merchants.discover()
			traveling_id = str(poi.id)
			g.merchants.traveling[traveling_id].archetype = "tower_smith"
			g.merchants.traveling[traveling_id].offers = preload("res://scripts/merchant_pools.gd").roll(g, traveling_id, "tower_smith")
			break
	check(traveling_id != "", "fixture has a discoverable traveling merchant")
	if traveling_id != "":
		hud.open_merchant(traveling_id)
		await _wait(0.35)
	# A rolled body uses the same product component and arrives directly in armory.
	var body_offer = null
	for row in g.merchants.offers_for(traveling_id):
		if row.type == "body" and not row.sold:
			body_offer = row
			break
	if check(body_offer != null, "traveling merchant has a rolled body single offer"):
		var body_card: Control = panel.buttons[str(body_offer.id)]
		check(body_card.get_script() == single.get_script(), "rolled and common towers share the card component without helper subtitles")
		for sc in panel.find_children("*", "ScrollContainer", true, false):
			sc.ensure_control_visible(body_card)
		await process_frame
		var armory_before: int = g.armory.count(null)
		var runes_before: int = g.inventory.count(null)
		var mana_before: float = g.mana
		var stones_before: int = g.stones
		await _click(_c(body_card))
		check(g.armory.count(null) == armory_before - 1 and g.inventory.count(null) == runes_before and is_equal_approx(g.mana, mana_before) and g.stones == stones_before - int(body_offer.price), "one body purchase goes directly to armory and spends stones only")
	# AV5: the castle sells no packs; packs are bought from a traveling merchant (a pack fixture on the castle cell)
	hud.open_merchant("castle")
	await _wait(0.2)
	check(panel.pack_cards().is_empty(), "castle merchant shows no packs")
	var castle_cell: Vector2i = g.map.castle
	var pack_id := "ui_pack_merchant"
	g.merchants.traveling[pack_id] = {"id": pack_id, "cell": [castle_cell.x, castle_cell.y], "discovered_wave": 0, "expires_wave": 999,
		# VN3-2b: the passive pack kinds are retired (they only validate in save blobs); the ritual-flow
		# fixture uses a live body kind so the purchase really generates options and opens the stage.
		"offers": [{"id": "ui_pack", "type": "pack", "pack": {"kind": "tower_any", "size": "large", "quality": "uncommon"}, "price": 8, "currency": "stones", "sold": false}]}
	g.stones = maxi(g.stones, 100)
	hud.open_merchant(pack_id)
	await _wait(0.35)
	var offer = null
	for row in g.merchants.offers_for(pack_id):
		if row.type == "pack" and not row.sold:
			offer = row
			break
	if not check(offer != null, "traveling merchant has a pack offer"):
		return
	# Scroll to the pack button through the actual scroll container before synthesizing a click.
	var buy_button: Control = panel.buttons[str(offer.id)]
	var scroll: ScrollContainer = null
	for child in panel.find_children("*", "ScrollContainer", true, false):
		scroll = child
	if scroll != null:
		scroll.ensure_control_visible(buy_button)
	await process_frame
	await _click(_c(buy_button))
	await _wait(1.7)
	var stage = hud.pack_stage
	check(stage.visible and not g.merchants.pending.is_empty(), "buy pack opens paid reveal stage")
	var counts: Dictionary = preload("res://scripts/packs.gd").data().sizes[offer.pack.size]
	check(stage.cards.size() == int(counts.shown), "pack stage shows N cards", str(stage.cards.size()))
	# Loot feel v1 (3 Dec): rare+ cards wait for a click (charge, then flip) or AUTO_REVEAL_S; Space opens them all
	await _key(KEY_SPACE)
	await _wait(1.8)
	check(stage.revealed == int(counts.shown), "pack stage flips every card")
	var vr: Rect2 = g.hud.ui_rect() if g != null else stage.get_viewport_rect()
	check(stage.get_global_rect().size.is_equal_approx(vr.size), "pack stage dim covers the viewport", str(stage.get_global_rect()))
	check(vr.encloses(stage.counter.get_global_rect()), "pack stage counter inside viewport", str(stage.counter.get_global_rect()))
	check(stage.confirm.text == preload("res://ui/i18n.gd").t("pack_discard"), "pack confirmation only asks to discard choices")
	# QoL round 1 (user 2026-11-19): the opened-pack picture no longer draws in the ritual — it only repeated
	# the title (standing preference; the pack face node stays as the item/seal data holder, invisible). The
	# visible top chrome is the title + counter line, so that is what the cards must start below.
	var chrome_bottom: float = stage.counter.get_global_rect().end.y
	check(stage.cards.all(func(c): return c.get_global_rect().position.y >= chrome_bottom), "ritual cards sit below the stage's title chrome, never over it", "%s vs %.0f" % [str(stage.cards[0].get_global_rect()), chrome_bottom])
	check(stage.cards.all(func(c): return c.get_global_rect().end.y + 40.0 <= stage.keep_button.get_global_rect().position.y), "ritual cards and fits lines clear the Keep buttons")
	hud.show_tip("Pack tooltip", stage.cards[0])
	await process_frame
	check(hud.tip.visible and hud.tip_layer.layer > hud.layer and hud.tip_layer.layer > hud.fx_canvas.layer and vr.encloses(hud.tip.get_global_rect()), "pack tooltip is above the stage and inside viewport")
	hud.hide_tip(hud.tip_owner)
	await _shot("v8_ritual")
	var free_before: int = g.armory.count(null)
	for i in int(counts.kept):
		await _click(_c(stage.cards[i]))
		if i + 1 < int(counts.kept):
			check(stage.visible and not g.merchants.pending.is_empty(), "pack stays open until every kept option is chosen")
	await _wait(0.15)
	# user 9 Dec 2026: a click only chooses (or un-chooses); the gold Keep button takes the picks.
	check(stage.visible and not g.merchants.pending.is_empty() and stage.selected.size() == int(counts.kept) and g.armory.count(null) == free_before, "last card pick does not resolve by itself")
	check(stage.keep_button.visible and not stage.keep_button.disabled, "Keep button is live once every kept pick is chosen")
	await _click(_c(stage.keep_button))
	await _wait(0.15)
	check(not stage.visible and g.merchants.pending.is_empty(), "Keep click resolves the paid pack")
	check(g.armory.count(null) == free_before - int(counts.kept), "chosen options reach armory on Keep")
	await _key(KEY_ESCAPE)
	await _wait(0.35)
	check(not panel.is_open, "Esc closes merchant after pack")
	# A second purchase verifies Esc cannot silently consume an unresolved paid pack.
	hud.open_merchant()
	await _wait(0.35)
	g.merchants.traveling[pack_id].offers.append({"id": "ui_pack_2", "type": "pack", "pack": {"kind": "tower_any", "size": "small", "quality": "common"}, "price": 8, "currency": "stones", "sold": false})
	g.stones = maxi(g.stones, 100)
	g.merchants.buy_offer(pack_id, "ui_pack_2")
	g.changed.emit()
	await _wait(0.1)
	await _key(KEY_ESCAPE)
	# user 10 Dec 2026 (center-screen exclusivity): Esc cannot close an open paid pack from outside;
	# the panel's own close flow asks before anything is kept/dropped.
	check(stage.visible and not stage.discard_question.visible and not g.merchants.pending.is_empty(), "Esc leaves an unresolved paid pack untouched")
	await _click(_c(stage._frame.get_meta("v3_close_btn")))
	check(stage.visible and stage.discard_question.visible and not g.merchants.pending.is_empty(), "pack close asks before keeping nothing from paid pack")
	var discard_btn: Button = null
	for b in stage.discard_question.find_children("*", "Button", true, false):
		if (b as Button).text == preload("res://ui/i18n.gd").t("pack_discard"):
			discard_btn = b
			break
	check(discard_btn != null, "discard question offers a real discard button")
	if discard_btn != null:
		await _click(_c(discard_btn))
		await _wait(0.35)
	check(not stage.visible and g.merchants.pending.is_empty(), "discard through real input resolves the paid pack keeping nothing")
	hud.close_merchant()
	await _wait(0.35)


# ------------------------------------------------------------------ AF QoL regressions (renderer required)

func _panel_checks(g, vp: Vector2) -> void:
	var hud = g.hud
	var panel: Control = hud.root.get_node("RightPanel")
	check(hud.panel_collapsed and not panel.visible, "run starts with the side panel closed")
	check(hud.right_panel.find_child("PanelHandle", true, false) == null, "collapse handle is removed")
	await _move(vp * 0.5)
	var camera_transform: Transform3D = g.cam.global_transform
	var camera_size: float = g.cam.size
	var target: Vector3 = g.cam_rig._target
	await _click(_c(hud.tabs.craft))
	await _wait(0.3)
	check(not hud.panel_collapsed and hud.current_tab == "craft", "Craft tab opens its panel")
	var r: Rect2 = panel.get_global_rect()
	check(_inside(r, Rect2(Vector2.ZERO, vp)), "side panel stays inside viewport", str(r))
	check(r.position.is_equal_approx(Vector2(vp.x - hud.PANEL_W - 24.0, V8.PANEL_TOP)) and is_equal_approx(r.size.x, float(hud.PANEL_W)), "v8 panel at the right edge, shared top, width604 (design space)", str(r))
	check(r.size.y <= vp.y - V8.PANEL_TOP - 24.0 + 0.5, "side panel fits the design height", str(r))
	var freed: Vector2 = r.get_center()
	await _click(_c(hud.tabs.craft))
	await _wait(0.3)
	check(hud.panel_collapsed and not panel.visible, "clicking the active Craft tab closes it")
	await _move(freed)
	await process_frame
	check(root.gui_get_hovered_control() == hud.world_input, "closed panel releases play area to world input")
	g.selected_body = 0
	await _click(freed, MOUSE_BUTTON_RIGHT)
	check(g.selected_body == -1 and hud.panel_collapsed, "world input reaches released panel area")
	await _key(KEY_C)
	check(not hud.panel_collapsed and hud.current_tab == "craft", "C opens Craft")
	await _key(KEY_B)
	check(not hud.panel_collapsed and hud.current_tab == "shop" and hud.merchant_panel.is_open, "B switches Craft to Merchant")
	await _key(KEY_B)
	check(hud.panel_collapsed and not hud.merchant_panel.is_open, "B closes active Merchant")
	await _key(KEY_C)
	await _key(KEY_ESCAPE)
	check(hud.panel_collapsed and not hud.menu_open, "Esc closes side panel before opening menu")
	check(g.cam.global_transform.is_equal_approx(camera_transform) and is_equal_approx(g.cam.size, camera_size) and g.cam_rig._target.is_equal_approx(target), "panel toggles preserve camera transform zoom and target")
	hud.select_tab("craft", false)


func _craft_qol_checks(g) -> void:
	var hud = g.hud
	var T = preload("res://ui/i18n.gd")
	var stat_text: String = preload("res://ui/merchant_skin.gd").body_stats({"rolls": {"attack": 1.05, "power": 1.02, "range_add": 0.36}})
	var expected_stats := ["Saldırı hızı ×1,05", "Hasar ×1,02", "Menzil +0,36 karo"] if lang == "tr" else ["Attack speed ×1.05", "Damage ×1.02", "Range +0.36 tiles"]
	check(expected_stats.all(func(text): return stat_text.contains(text)), "tower stats name attack speed, damage multipliers and additive range units", stat_text)
	hud.select_tab("craft", false)
	g.craft_clear()
	g.inventory.fill(null)
	g.inventory[0] = node("ice", 3)
	g.inventory[1] = node("electric", 2)
	g.mana = 99999.0
	g.store.invalidate()
	g.changed.emit()
	await _wait(0.15)
	check(hud.table.cancel_btn.text == T.t("cancel"), "craft cancellation has an explicit localized Cancel label")
	check(not hud.table.get_property_list().any(func(p): return p.name == "out_slot"), "craft table has no separate output slot")
	g.craft_set_base(0)
	g.craft_add("freeze", 1)
	await _wait(0.15)
	var pending_slot = null
	for ab in hud.table.ab_slots:
		if ab.ability.id == "freeze":
			pending_slot = ab.slot
	if check(pending_slot != null, "pending donor has an interactive ability ring slot"):
		check(pending_slot.kind == "pending" and pending_slot.index == {"ability": "freeze", "index": 0}, "pending donor drag identifies its ability and index")
		await _drag(_c(pending_slot), _c(hud.inv_slots[2]))
		check(g.craft.pending.is_empty() and g.inventory.any(func(item): return item != null and item.rune == "electric"), "drag pending donor to inventory cancels that graft")
	await _drag(_c(hud.table.base_slot), _c(hud.inv_slots[3]))
	check(g.craft.base == null and g.inventory.any(func(item): return item != null and item.rune == "ice"), "drag base to inventory cancels the table recipe")
	g.craft_clear()
	g.inventory.fill(null)
	g.inventory[0] = node("ice", 3)
	g.inventory[1] = node("electric", 2)
	g.store.invalidate()
	g.craft_set_base(0)
	g.craft_add("freeze", 1)
	await _wait(0.15)
	await _click(_c(hud.table.cancel_btn))
	check(g.craft.base == null and g.craft.pending.is_empty() and g.inventory.count(null) == g.INV_SIZE - 2, "explicit Cancel returns base and donor without losing either rune")
	# Clear fixture writes and stage another transaction for the direct craft click.
	g.inventory.fill(null)
	g.inventory[0] = node("ice", 3)
	g.inventory[1] = node("electric", 2)
	g.store.invalidate()
	g.craft_set_base(0)
	g.craft_add("freeze", 1)
	await _wait(0.15)
	var mana_before: float = g.mana
	var fee: float = g.craft_fee()
	await _click(_c(hud.table.craft_btn))
	# Assert the transaction before waiting for the cosmetic flight tween.
	var result = null
	for item in g.inventory:
		if item != null and item.rune == "ice":
			result = item
	check(result != null and result.get("grafts", {}).get("freeze", []).size() == 1 and g.craft.base == null and g.craft.pending.is_empty() and g.craft.output == null, "one craft click immediately puts the completed graft into inventory")
	check(is_equal_approx(g.mana, mana_before - fee), "direct craft charges its fee exactly once")
	await _wait(0.5)
	check(g.inventory.count(null) == g.INV_SIZE - 1 and is_equal_approx(g.mana, mana_before - fee), "craft flight animation neither duplicates nor charges the result again")
	# Rune sales live in Merchant and still use mana.
	var rune_slot: Control = hud.shop_slots.values()[0]
	check(hud.merchant_panel.is_ancestor_of(rune_slot) and not hud.pages["craft"].is_ancestor_of(rune_slot), "mana rune shop belongs to Merchant")
	hud.open_merchant()
	await _wait(0.1)
	var free_before: int = g.inventory.count(null)
	var stones_before: int = g.stones
	mana_before = g.mana
	await _click(_c(rune_slot))
	check(g.inventory.count(null) == free_before - 1 and g.mana < mana_before and g.stones == stones_before, "single rune purchase enters rune inventory and spends mana only")
	hud.select_tab("craft", false)
	g.craft_clear()
	g.store.invalidate()
	g.changed.emit()
	await _wait(0.15)


func _tempo_rail_checks(g) -> void:
	var hud = g.hud
	# Tempo rail (four stops + gem): stops never overlap, the knob rides the active stop, all inside the wave band.
	var features: Dictionary = g.unlocks.features.duplicate()
	var previous_speed: float = g.speed
	g.unlocks.features["speed5"] = true
	g.set_speed(5.0)
	hud.status.update_speed()
	await process_frame
	var rail: Control = hud.status.speed_track
	check(rail != null and rail.is_visible_in_tree(), "tempo rail is laid out on the wave band")
	if rail != null:
		var stops: Array = rail.get_children().filter(func(n): return n is Button and n.is_visible_in_tree())
		var stops_clear := true
		for i in stops.size():
			for j in range(i + 1, stops.size()):
				stops_clear = stops_clear and not (stops[i] as Control).get_global_rect().intersects((stops[j] as Control).get_global_rect())
		check(stops_clear and stops.size() == 4, "all four tempo rail stops are visible and do not overlap")
		var knob: Control = rail.get_node_or_null("Knob")
		var active_stop: Control = null
		for s in stops:
			if bool((s as Control).get_meta("hudv3_active", false)):
				active_stop = s
		check(knob != null and active_stop == hud.ctrl_btns[3] and knob.get_global_rect().get_center().distance_to(active_stop.get_global_rect().get_center()) <= 2.0, "tempo gem sits on the active 5x stop", str(knob.get_global_rect() if knob != null else Rect2()))
		var rail_rect := rail.get_global_rect()
		check(hud.status.wave_plaque.get_global_rect().encloses(rail_rect) and not rail_rect.intersects(hud.status.wave_medal_ref.get_global_rect()), "tempo rail stays inside the wave band and clear of the medallion", str(rail_rect))
	await _shot("tempo_rail")
	g.unlocks.features = features
	g.set_speed(previous_speed)
	hud.status.update_speed()


# Run by the existing five-viewport GPU matrix. Real pointer + RichTextLabel metadata hit testing.
func _tips_v2_checks(g, vp: Vector2) -> void:
	var hud = g.hud
	var screen := Rect2(Vector2.ZERO, vp)
	var button_rect: Rect2 = hud.menu_button.get_global_rect()
	check(screen.encloses(button_rect) and not button_rect.intersects(hud.right_panel.get_global_rect()), "menu button is inside free top-right space")
	for ctrl in [hud.wave_lbl] + hud.ctrl_btns:
		check(not button_rect.intersects(ctrl.get_global_rect()), "menu button avoids top HUD")
	# VN3-7a (2026-11-20): next wave preview under the start button in the build phase — 1–3 kinds, on screen,
	# clear of the right panel, the menu button and the start button
	if g.wave_state == "build":
		await _wait(0.1)
		var mix: Rect2 = hud.next_mix.get_global_rect()
		check(hud.next_mix.visible and hud.next_mix.get_child_count() in [1, 2, 3] and screen.encloses(mix)
			and not mix.intersects(hud.right_panel.get_global_rect()) and not mix.intersects(button_rect)
			and not mix.intersects(hud.start_btn.get_global_rect()), "next wave preview under the start button", str([hud.next_mix.get_child_count(), mix]))
	await _tempo_rail_checks(g)
	g.paused = false
	await _click(_c(hud.menu_button))
	await _wait(0.1)
	check(hud.menu_open and g.time_mult() == 0 and screen.encloses(hud.menu_modal.get_global_rect()), "menu click opens paused modal inside viewport")
	check(hud.menu_modal.get_global_rect().get_center().distance_to(screen.get_center()) < 2, "menu modal centered")
	await _shot("menu_modal")
	await _key(KEY_ESCAPE)
	check(not hud.menu_open and not g.paused, "Esc closes modal and resumes")
	# Esc clears a selection first; earlier checks may leave a tower selected or the rune inspector open
	g.select_tower(null)
	g.selected_body = -1
	if hud.inspector.visible:
		hud.inspector.hide_inspector()
	await _wait(0.05)
	hud.set_panel_collapsed(true, false, false)
	await _key(KEY_ESCAPE)
	check(hud.menu_open and g.paused, "Esc with no overlay opens menu")
	await _click(_c(hud.pages.menu.get_child(1)))
	check(not hud.menu_open and not g.paused, "Resume button closes modal and resumes")
	g.paused = true
	hud.select_tab("craft", false)
	var K := preload("res://ui/keyword_text.gd")
	var owner: Control = hud.inv_slots[0]
	await _move(_c(owner))
	hud.show_tip(K.glossary().burn[lang].name, owner)
	await _wait(0.05)
	await _hold_alt(true)
	var fixed_position: Vector2 = hud.tip.position
	check(hud.tips.locked and hud.tip.mouse_filter == Control.MOUSE_FILTER_STOP, "holding Alt makes tip interactive")
	# Scan rendered glyph locations, asserting the real signal opened a keyword panel.
	await _hover_keyword(hud.tip_text, 1, "burn")
	check(hud.tips.nested.size() == 1 and hud.tip.position == fixed_position, "real keyword hover opens first nested tip without moving parent")
	if hud.tips.nested.size() == 1:
		await _hover_keyword(hud.tips.nested[0].get_child(0), 2, "trail")
	if hud.tips.nested.size() == 2:
		await _hover_keyword(hud.tips.nested[1].get_child(0), 3, "field")
	check(hud.tips.nested.size() >= 3, "real keyword hover nests three levels")
	for tip_panel in hud.tips.nested:
		check(screen.encloses(tip_panel.get_global_rect()), "nested tooltip stays inside viewport")
	await _shot("alt_nested_keywords")
	await _hold_alt(false)
	check(not hud.tip.visible and hud.tips.nested.is_empty(), "releasing Alt closes all nested tips")
	await _move(_c(owner))
	hud.show_tip(K.glossary().burn[lang].name, owner)
	await _hold_alt(true)
	await _move(Vector2(8, vp.y - 8))
	await _wait(0.35)
	check(not hud.tip.visible, "moving away from locked tips closes them")
	await _hold_alt(false)

func _hold_alt(held: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ALT
	event.pressed = held
	event.alt_pressed = held
	root.push_input(event)
	await process_frame

func _hover_keyword(label: RichTextLabel, expected: int, keyword: String) -> void:
	# The title itself is a linked glossary name. Hit actual glyphs rather than emitting metadata signals.
	var r := label.get_global_rect()
	for y in range(4, mini(160, int(r.size.y)), 4):
		for x in range(4, mini(240, int(r.size.x)), 5):
			_push_motion(r.position + Vector2(x, y))
			if game.hud.tips.nested.size() >= expected and game.hud.tips.nested[expected - 1].get_meta("keyword") == keyword:
				await process_frame
				return
		await process_frame
