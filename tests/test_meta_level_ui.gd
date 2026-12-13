extends RefCounted
## ST3 level UI (2026-11-23, "seviye sistemini oyuna yedir"): the main-menu top plaque shows the player level badge +
## a thin XP bar beside the HRP indicator (tooltip "Level N — X / Y kills"), the Lütuf nav button carries the
## unspent-Grace-point badge, level-ups get ONE short fading notice per menu session, and the tree view's top-bar
## Grace count pulses once per open while points are unspent. EN/TR parity of every new key.
## The settlement game paths (castle fall / replaced / abandoned / quit) live in tests/test_trees_v3.gd settle_paths.
## Round 2 (REVIEW_1 #1): the tooltips must be REACHABLE, not just set — gui_find_control skips MOUSE_FILTER_IGNORE
## (the S.label/SegmentedBar default), so the plaque badge + XP bar are STOP and the account completion bar is PASS;
## a simulated cursor (Viewport.push_input, see tests/artifacts/probe_hover.gd) must hover each of them headlessly.

const Account := preload("res://scripts/meta/account.gd")
const Prog := preload("res://scripts/meta/progression.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")
const T := preload("res://ui/i18n.gd")


func run(_g, t) -> void:
	# These desktop layout assertions need a desktop viewport on the headless backend.
	var original_size: Vector2i = t.root.size
	var original_scale_size: Vector2i = t.root.content_scale_size
	t.root.size = Vector2i(1920, 1080)
	t.root.content_scale_size = t.root.size
	await t.process_frame
	t.context = "meta_level_ui/locale"
	for lang in ["tr", "en"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/%s.json" % lang))
		var ui: Dictionary = d.get("ui", {})
		var missing: Array = ["st3_level_tip", "st3_level_tip_max", "st3_level_notice"].filter(func(k): return not ui.has(k) or str(ui[k]).is_empty())
		t.check(missing.is_empty(), "%s locale has every new level key %s" % [lang, str(missing)])
		T.load_lang(lang)
		t.check(not T.t("st3_level_tip", {"n": 7, "a": 3, "b": 39}).contains("{"), lang + " resolves the level tooltip placeholders")
		t.check(not T.t("st3_level_notice", {"n": 2, "p": 2}).contains("{"), lang + " resolves the notice placeholders")

	# fixture: one settled run leaves the account at level 2, part way into it, with one pending level-up
	# (front-loaded curve 4 Dec: level 2 may need only a few kills, so the fixture stays inside it from the data)
	t.context = "meta_level_ui/plaque"
	var need1: int = Prog.xp_to_next(1)
	var into2: int = maxi(1, Prog.xp_to_next(2) - 1)
	var acc = Account.memory()
	Prog.settle(acc, "ui-run", need1 + into2, "lost")
	var info: Dictionary = Prog.level_info(Prog.total_kills(acc))
	t.check(int(info.level) == 2 and int(info.into) == into2 and int(info.need) > 0, "fixture: level 2, part way into it", str(info))
	Account._shared = acc
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	t.root.add_child(menu)
	await t.process_frame
	for key: String in ["continue", "tutorial", "settings"]:
		var nav: Button = menu._nav_btns[key]
		var glyph := nav.find_child("NavIcon", true, false) as TextureRect
		var well := glyph.get_parent() as Control if glyph != null else null
		t.check(well != null and glyph.size == Vector2(18, 18)
			and glyph.get_global_rect().get_center().distance_to(well.get_global_rect().get_center()) <= 1.0,
			"%s sidebar glyph stays centred and square" % key)
	t.check(menu._plaque_level.text == str(int(info.level)), "the plaque level badge equals level_info().level")
	var want_frac: float = float(info.into) / float(maxi(1, int(info.need)))
	t.check(is_equal_approx(float(menu._plaque_xp.get("ratio")), clampf(want_frac, 0.0, 1.0)), "the plaque XP bar ratio equals into/need")
	var tip: String = T.t("st3_level_tip", {"n": int(info.level), "a": int(info.into), "b": int(info.need)})
	t.check(menu._plaque_level.tooltip_text == tip and menu._plaque_xp.tooltip_text == tip, "the level tooltip reads 'Level N — X / Y kills'")
	# ST3 round 2 (REVIEW_1 #1): tooltip REACHABILITY — gui_find_control skips MOUSE_FILTER_IGNORE (the
	# S.label/SegmentedBar default), so the badge + bar take the cursor themselves (STOP) and a simulated
	# hover must find exactly them, not the plaque behind them. The harness keeps the paused game scene
	# alive under this menu; its HUD is a CanvasLayer that draws above this Control menu — in production
	# the menu REPLACES the game scene, so hide the game's canvas layers for a faithful hover simulation.
	for cl in _g.find_children("*", "CanvasLayer", true, false):
		cl.visible = false
	t.check(menu._plaque_level.mouse_filter == Control.MOUSE_FILTER_STOP and menu._plaque_xp.mouse_filter == Control.MOUSE_FILTER_STOP, "the badge + XP bar accept the cursor (MOUSE_FILTER_STOP, not the IGNORE default)")
	await _settle(t, menu._plaque_level)
	_hover_at(menu._plaque_level)
	var hov1: Control = menu.get_viewport().gui_get_hovered_control()
	t.check(hov1 == menu._plaque_level, "the cursor over the badge finds the badge — the tooltip really shows", "got %s at %s (badge rect %s)" % [str(hov1), str(menu._plaque_level.get_global_rect().get_center()), str(menu._plaque_level.get_global_rect())])
	_hover_at(menu._plaque_xp)
	var hov2: Control = menu.get_viewport().gui_get_hovered_control()
	t.check(hov2 == menu._plaque_xp, "the cursor over the XP bar finds the bar — the tooltip really shows", "got %s (xp rect %s)" % [str(hov2), str(menu._plaque_xp.get_global_rect())])
	var avail: int = STree.grace_available(acc)
	t.check(avail == 1, "fixture: exactly one unspent Grace point")
	t.check(menu._grace_badge.visible and menu._grace_badge_lbl.text == str(avail), "the Lütuf nav badge counts the unspent Grace points")

	# the level-up notice: exactly one short line per menu session, never a popup, never repeated
	t.context = "meta_level_ui/notice"
	t.check(menu._notice_chip != null and menu._notice_chip.visible and menu._notice_chip.get_child_count() > 0, "the level-up notice appears under the top plaque")
	t.check(menu._notice_lbl.text == T.t("st3_level_notice", {"n": 1, "p": int(Prog.rules().level.points_per_level)}), "the notice line is '+N level · +N Grace points'")
	t.check(menu._notice_chip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the notice is a passing line, not a popup/modal (input never blocked)")
	t.check(menu._show_level_notice() == 0, "a second take in the same menu session shows nothing")
	var menu2 = load("res://ui/meta_menu.tscn").instantiate()
	t.root.add_child(menu2)
	t.check(menu2._notice_chip == null or not menu2._notice_chip.visible, "the second menu open (same account) shows no notice again")
	menu2.queue_free()

	# ST3 round 2 (REVIEW_1 #1 side note): the account page completion tooltip was equally dead (SegmentedBar
	# IGNORE); PASS keeps the bar hoverable while unhandled drag/wheel still reaches the account ScrollContainer.
	t.context = "meta_level_ui/account_page"
	menu._show("account")
	await t.process_frame
	var spec_bars: Array = menu.find_children("SpecBar", "Control", true, false)
	t.check(spec_bars.size() == 1, "the account page completion bar is present exactly once", str(spec_bars.size()))
	var bar: Control = spec_bars[0] if spec_bars.size() == 1 else null
	t.check(bar != null and bar.mouse_filter == Control.MOUSE_FILTER_PASS, "the completion bar stays hoverable yet forwards unhandled input (MOUSE_FILTER_PASS)")
	if bar != null:
		await _settle(t, bar)
	_hover_at(bar)
	var hov3: Control = menu.get_viewport().gui_get_hovered_control()
	t.check(hov3 == bar, "the cursor over the completion bar finds the bar — the tooltip really shows", "got %s (bar rect %s)" % [str(hov3), str(bar.get_global_rect() if bar != null else Rect2())])

	# the tree view pulses the Grace count once while points are unspent; spending them hides the nav badge
	t.context = "meta_level_ui/tree_view"
	menu._show("grace")
	t.check(menu._spec_view._gp_pulsed, "the tree view top bar pulses once while unspent points exist")
	menu._spec_view.refresh()
	t.check(menu._spec_view._gp_pulsed, "further refreshes do not pulse again (once per open)")
	t.check(STree.grace_purchase(acc, "GR_poison").ok, "fixture: spend the single Grace point")
	menu._sync_top_plaque()
	t.check(not menu._grace_badge.visible, "no unspent points → no nav badge")
	menu._spec_view.refresh()
	t.check(menu._spec_view._gp_lbl.text == T.t("st3_grace_points", {"n": 0}), "the tree view count reads the same engine number")
	var tree = menu._spec_view
	for key in ["g:GR_poison", "s:SD2"]:
		tree.set_zoom(1.4, Vector2.ZERO)
		var target := Vector2(tree.web_canvas.size.x - tree.CARD_W * 0.5 - 16.0, 90.0)
		tree.pan += target - tree._stone_rect(key).get_center()
		var initial_pan: Vector2 = tree.pan
		tree._select(key)
		await t.process_frame
		await t.process_frame
		var card: Rect2 = tree.web_canvas.get_global_transform().affine_inverse() * tree._card.get_global_rect()
		var canvas := Rect2(Vector2.ZERO, tree.web_canvas.size)
		var group: Rect2 = tree._stone_rect(key)
		for neighbour in tree._neighbours(key):
			group = group.merge(tree._stone_rect(neighbour))
		t.check(tree.pan != initial_pan and canvas.grow(0.1).encloses(group) and not group.intersects(card.grow(11.5)),
			"%s and its neighbours pan into view clear of the card" % key, str([group, card]))

	t.context = "meta_level_ui/tree_glyph_card"
	# Use the smaller start-open Grace stone and one stone of each Specialization tier.
	var seats := {"g:GR_fire": 12.0, "s:SD2": 10.0, "s:SD3": 16.0, "s:SD6": 22.0, "s:S00": 26.0}
	tree.set_zoom(0.62, Vector2.ZERO)
	for key: String in seats:
		var radius: float = tree._radius(key)
		t.check(float(seats[key]) <= (2.0 - 0.56) * radius,
			"%s glyph square clears all stone edges at the half-open zoom" % key)
	for z in [tree.MIN_OVERVIEW_ZOOM, 0.62, 1.4, 2.2]:
		tree.set_zoom(z, Vector2.ZERO)
		for key: String in seats:
			t.check(tree._glyph_size(key) == seats[key], "%s glyph seat stays fixed at zoom %.2f" % [key, z])
	# Decision 37: zoom never drops below the minimum overview zoom, and at that zoom every fixed
	# glyph seat (all tiers, Grace and the shared centre emblem) still clears its stone.
	tree.set_zoom(0.01, Vector2.ZERO)
	t.check(is_equal_approx(tree.zoom, tree.MIN_OVERVIEW_ZOOM), "zoom stops at the minimum overview zoom (decision 37)")
	tree.fit_view()
	t.check(tree.zoom >= tree.MIN_OVERVIEW_ZOOM, "full-tree Fit stops at the minimum overview zoom (decision 37)", str(tree.zoom))
	tree.set_zoom(tree.MIN_OVERVIEW_ZOOM, Vector2.ZERO)
	var seat_clear := true
	for key: String in tree._pos:
		if key == "g:G00":
			continue # the shared centre stone is drawn once as s:S00
		if tree._glyph_size(key) > 1.44 * tree._radius(key):
			seat_clear = false
			print("glyph seat overflows its stone at minimum zoom: ", key, " glyph=", tree._glyph_size(key), " radius=", tree._radius(key))
	t.check(seat_clear, "every fixed glyph seat clears its stone at the minimum overview zoom")
	tree.set_zoom(1.0, Vector2.ZERO)
	await t.process_frame
	await t.process_frame
	var card_now: Rect2 = tree._card_canvas_rect()
	var edge := Vector2(card_now.position.x - 2.0, card_now.get_center().y)
	var radius: float = tree._radius("g:GR_poison")
	tree.pan += edge - tree._stone_rect("g:GR_poison").get_center()
	t.check(tree._stone_under_card("g:GR_poison", edge, radius, card_now) and tree._hit(edge) != "g:GR_poison",
		"a stone crossing the details card is neither drawn nor clickable")
	tree.pan += Vector2(120.0, card_now.get_center().y) - tree._stone_rect("g:GR_poison").get_center()
	t.check(not tree._stone_under_card("g:GR_poison", tree._to_screen(tree._pos["g:GR_poison"]), radius, card_now),
		"a stone clear of the card is not clipped")

	# restore the game overlay the hover checks hid (the harness frees this scene on the next fresh_game anyway)
	for cl in _g.find_children("*", "CanvasLayer", true, false):
		cl.visible = true
	menu.queue_free()
	Menu.autostart = true
	Account.reset_shared()
	t.root.size = original_size
	t.root.content_scale_size = original_scale_size
	await t.process_frame
	t.finish()


## Wait until container layout places the control: containers sort children through deferred calls,
## so at least one frame MUST pass before any rect is trustworthy (a fresh Label already carries its
## min-size rect before sorting, which is NOT the laid-out position).
func _settle(t, c: Control) -> void:
	await t.process_frame
	for i in 12:
		var r: Rect2 = c.get_global_rect()
		if r.size.x > 1.0 and r.size.y > 1.0:
			return
		await t.process_frame


## Simulate the cursor at the control's centre. Input.parse_input_event is dead headless, but
## Viewport.push_input feeds the GUI hit test directly (method proven in tests/artifacts/probe_hover.gd).
func _hover_at(c: Control) -> void:
	if not is_instance_valid(c):
		return
	var p: Vector2 = c.get_global_rect().get_center()
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.global_position = p
	c.get_viewport().push_input(ev, true)
