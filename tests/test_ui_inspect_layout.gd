extends RefCounted
## Real Control geometry only; no rendering claim. Exercise every decision mode in both locales.
const T := preload("res://ui/i18n.gd")
const A := preload("res://scripts/artifacts.gd")
const Pools := preload("res://scripts/merchant_pools.gd")
const Motion := preload("res://ui/ui_motion.gd")
const Scenarios := preload("res://tests/fixtures/visual_scenarios.gd")
const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1440, 1080), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(1080, 1920)]

func run(g, t) -> void:
	# Measure settled authored dimensions, independent of the entrance tween's temporary overshoot.
	var old_reduced_motion: bool = Motion.reduced_motion
	Motion.reduced_motion = true
	var modal = g.hud.structure_decision
	var c = g.structures
	var ids := {}
	for kind: String in ["cave", "altar", "caravan", "runestone", "tribe"]:
		for p in g.map.pois:
			if p.kind == kind: ids[kind] = str(p.id); break
		if not ids.has(kind):
			# World generation need not include every kind in this seed. Add a test-only POI,
			# then use the real state/view controller exactly as for a generated structure.
			ids[kind] = "layout-" + kind
			g.map.pois.append({"id": ids[kind], "kind": kind, "cell": g.map.castle, "seraph": false})
		t.check(not c.poi(ids[kind]).is_empty(), kind + " controller fixture ready")
	# Long real altar list, plus eight real artifact replacement slots.
	for i in g.inventory.size(): g.inventory[i] = t.node("electric", 5)
	for aid: String in A.known_ids():
		if g.artifacts.ids().size() >= 8: break
		g.artifacts.add(aid)
	var spare: Array = A.known_ids().filter(func(aid): return not g.artifacts.has(aid)).slice(0, 3)
	var stock: Array = Pools.roll(g, "layout-keeper", "artifact_keeper")
	g.merchants.traveling["layout-keeper"] = {"id": "layout-keeper", "cell": [g.map.castle.x, g.map.castle.y], "discovered_wave": 0, "expires_wave": 100, "archetype": "artifact_keeper", "joined": false, "offers": stock}
	c.state(ids.tribe).offers = [ids.cave, ids.altar, ids.caravan]
	var parent: Node = g.hud.get_parent()
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.size_2d_override_stretch = true
	t.root.add_child(viewport)
	Motion.restore(g.hud.right_panel)
	g.hud.reparent(viewport)
	g._spawn("support", g.camps.camps[0].s)
	var enemy = g.enemies.back()
	g.world_rt.vis.explore(enemy.cell()); enemy.visible = true
	for status in ["burn", "poison", "cold", "wet", "bleed", "slow", "blind", "lit", "shred", "charge", "mana_mark", "trailing", "blessed"]:
		enemy.st[status + "|probe"] = {"left": 3.0, "pct": 0.05}
	var language: String = T.lang
	var receipts: Array = []
	for physical: Vector2i in SIZES:
		var factor := minf(1.0, float(physical.y) / 1080.0)
		viewport.size = physical
		viewport.size_2d_override = Vector2i(roundi(physical.x / factor), roundi(physical.y / factor))
		await _settle(t)
		for lang: String in ["en", "tr"]:
			T.load_lang(lang)
			t.context = "ui_inspect_layout/%dx%d/%s/inspector" % [physical.x, physical.y, lang]
			g.hud.select_tab("craft", false)
			g.inventory[0] = t.node("fire", 3)
			g.store.invalidate()
			g.hud.inspect(g.inventory[0])
			await _settle(t)
			var inspector = g.hud.inspector
			var inspector_rect: Rect2 = inspector.panel.get_global_rect()
			var craft: Rect2 = g.hud.right_panel.get_global_rect()
			t.check(g.hud.ui_rect().encloses(inspector_rect) and g.hud.right_panel.is_visible_in_tree()
				and craft.position.x - inspector_rect.end.x >= 12.0 and inspector.tree.size.x > 0.0,
				"Inspector and Craft fit side by side", str([inspector_rect, craft]))
			inspector.hide_inspector()
			for mode: String in ["cave", "altar", "caravan", "runestone", "tribe", "seraph", "receipt", "long_receipt", "reveal", "artifact_three", "artifact_single", "replace", "keeper"]:
				t.context = "ui_inspect_layout/%dx%d/%s/%s" % [physical.x, physical.y, lang, mode]
				var d: Dictionary
				match mode:
					"seraph": d = {"mode": "seraph", "poi": ids.caravan}
					"receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": [T.t("structure_seraph_loss")], "story": T.t("story_seraph_loss_0")}
					"long_receipt": d = Scenarios.long_receipt(ids.caravan)
					"reveal": d = {"mode": "reveal", "offers": [ids.cave, ids.altar, ids.tribe]}
					"artifact_three": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "pick"}
					"artifact_single": d = {"mode": "artifact", "ids": spare.slice(0, 1), "source": "cave", "phase": "pick"}
					"replace": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "replace", "picked": spare[0]}
					"keeper": d = {"mode": "artifact", "ids": stock.map(func(o): return o.artifact), "merchant": "layout-keeper", "offer_ids": stock.map(func(o): return o.id), "phase": "pick"}
					_: d = {"mode": "structure", "poi": ids[mode]}
				g.hud.select_tab("craft", false)   # re-open per mode so every decision yields one overlap measurement (zero skips)
				c._open(d)
				await _settle(t)
				var screen: Rect2 = g.hud.ui_rect()
				var panel: Rect2 = modal.panel.get_global_rect()
				t.check(screen.encloses(panel) and panel.size.y <= screen.size.y - 48.0, "bounded panel inside logical viewport", str(panel))
				# User 13 Dec 2026: the panel sits in the exact screen centre even with Craft open; it narrows
				# symmetrically so it still never intersects Craft (24 px clearance); y stays below the top HUD.
				var craft_rect: Rect2 = g.hud.right_panel.get_global_rect()
				var craft_visible: bool = g.hud.right_panel.is_visible_in_tree() and not g.hud.panel_collapsed
				var expected_cx: float = screen.get_center().x
				if craft_visible and (craft_rect.position.x - 24.0 - screen.get_center().x) * 2.0 < modal.CENTRED_MIN_W:
					expected_cx = screen.position.x + 20.0 + (craft_rect.position.x - 24.0 - screen.position.x - 20.0) * 0.5
				t.check(absf(panel.get_center().x - expected_cx) <= 2.5
					and (absf(panel.get_center().y - screen.get_center().y) <= 1.5 or panel.position.y <= 116.5),
					"centred on the screen (or beside Craft on narrow screens) after container layout", str(panel))
				t.check(craft_visible and panel.position.x >= screen.position.x + 19.0 and craft_rect.position.x - panel.end.x >= 23.0,
					"decision panel keeps clear of Craft while centred", str([panel, craft_rect]))
				t.check(panel.encloses(modal.confirm_button.get_global_rect()) and (not modal.cancel_button.visible or panel.encloses(modal.cancel_button.get_global_rect())), "actions remain visible")
				if mode == "cave":
					t.check(modal._cave_leave_btn.visible and panel.encloses(modal._cave_leave_btn.get_global_rect())
						and modal.confirm_button.get_global_rect().encloses(modal._confirm_cost_row.get_global_rect()),
						"Cave Leave and the complete Confirm cost row stay inside the offer")
				t.check(panel.encloses(modal.option_scroll.get_global_rect()), "body clips inside frame")
				t.check(Scenarios.log_decision_craft_overlap(g, mode, panel, physical), "Craft is open for the decision overlap comparison")
				if mode == "seraph":
					var stage: Control = modal._stage_holder.get_child(0)
					var close: Rect2 = modal.cancel_button.get_global_rect()
					t.check(stage.is_visible_in_tree() and modal._stage_render.size == Vector2(210, 210)
						and close.position.x - stage.get_global_rect().end.x >= 12.0,
						"Seraph keeps the native stage and clears the close key by 12px")
				var fit := true
				for option: Button in modal.options:
					var r := option.get_global_rect()
					fit = fit and r.position.x >= panel.position.x and r.end.x <= panel.end.x and r.size.x > 0.0
					for label: Label in option.get_meta("text_labels"):
						fit = fit and r.grow(1.0).encloses(label.get_global_rect())
				t.check(fit, "wrapped card labels/costs fit each card horizontally and vertically")
				var bar: VScrollBar = modal.option_scroll.get_v_scroll_bar()
				t.check(not bar.visible, "the decision panel never shows a scroll bar", mode)
				if mode == "caravan" and physical in [Vector2i(1440, 1080), Vector2i(1080, 1920)]:
					# Decision 21+27: cards wrap to as many rows as the free area needs (3 cols at
					# 1440, 2 rows at 1080) and every card stays fully visible without scrolling.
					var visible_options: Rect2 = modal.option_scroll.get_global_rect().grow(1.0)
					var expected_columns := 3 if physical.x == 1440 else 2
					t.check(modal.option_grid.columns == expected_columns and modal.options.size() == 3
						and modal.options.all(func(card: Button): return visible_options.encloses(card.get_global_rect())),
						"Caravan cards are fully visible without scrolling at narrow widths", str(visible_options))
				if mode == "replace" and bar.max_value > bar.page + 0.5:
					modal.option_scroll.ensure_control_visible(modal.options.back())
					await _settle(t)
					t.check(modal.option_scroll.get_global_rect().grow(1.0).encloses(modal.options.back().get_global_rect()),
						"the last replacement option is reachable at narrow widths")
					t.check(panel.encloses(modal.confirm_button.get_global_rect())
						and modal.cancel_button.visible and panel.encloses(modal.cancel_button.get_global_rect()),
						"replacement actions remain visible after scrolling")
				elif mode == "long_receipt":
					# Decision 28: normal 15 px text scrolls inside the hidden-bar scroll; Continue stays in view (checked above).
					t.check(bar.max_value > bar.page + 0.5 and modal.line_label.get_theme_font_size("font_size") == 15,
						"long receipt scrolls at normal text size (decision 28)", str([bar.max_value, bar.page, modal.line_label.get_theme_font_size("font_size")]))
					modal.option_scroll.scroll_vertical = 100000
					await _settle(t)
					t.check(modal.option_scroll.scroll_vertical > 0 and panel.encloses(modal.confirm_button.get_global_rect()),
						"Continue stays visible at the end of the long receipt")
				else:
					t.check(bar.max_value <= bar.page + 0.5, "the body fits its panel (nothing to scroll)", str([bar.max_value, bar.page]))
				if mode in ["cave", "caravan", "receipt"]:
					var wide: float = {"cave": 572.0, "caravan": 640.0}.get(mode, 440.0)   # 30 Nov: v3 buttons are a few px wider
					var extra_rows := maxi(0, ceili(float(modal.options.size()) / modal.option_grid.columns) - 1)
					var extra_height: float = extra_rows * (modal._card_size.y + modal.option_grid.get_theme_constant("v_separation"))
					t.check(panel.size.y < 480.0 + (190.0 if modal._stage_on else 0.0) + extra_height and panel.size.x <= wide + 1.0,
						"short decision is compact across its card rows", str(panel.size))
					t.check(modal.option_scroll.size.y - modal.body.size.y < 20.0, "short decision has no large blank body")
				if mode == "receipt":
					t.check(modal.options.is_empty() and not modal.confirm_button.disabled, "a receipt carries exactly one action (the gold Continue)")
				var overlap: Rect2 = panel.intersection(craft_rect)
				receipts.append({"viewport": [physical.x, physical.y], "canvas": [screen.size.x, screen.size.y], "lang": lang, "mode": mode,
					"panel": [panel.size.x, panel.size.y], "options": modal.options.size(), "columns": modal.option_grid.columns,
					"scroll_max": bar.max_value, "scroll_page": bar.page, "craft_open": craft_visible,
					"craft": [craft_rect.position.x, craft_rect.position.y, craft_rect.size.x, craft_rect.size.y],
					"craft_intersection": [overlap.size.x, overlap.size.y] if overlap.has_area() else [0.0, 0.0]})
				c._close()
			await _boss_reward_layout(g, t, spare, physical, lang)
			# The same frame is anchored inside the logical canvas for camp and enemy bodies.
			g.select_camp(0); g.hud.refresh()
			await _settle(t)
			t.check(g.hud.ui_rect().encloses(g.hud.tower_card.get_global_rect()) and g.hud.tower_card.position.x < 30.0, "camp inspector remains bottom-left inside viewport")
			var cp = g.hud.camp_inspector
			t.check(g.hud.tower_card.get_global_rect().encloses(cp.scroll.get_global_rect()), "inspector text clips within shared frame")
			t.check(_native_sizes(cp), "camp inspector art drawn at native sizes (factory wells, enemy44 renders, tight glyphs)")
			g.select_enemy(enemy); g.hud.refresh()
			await _settle(t)
			t.check(g.selected_enemy == enemy and g.hud.ui_rect().encloses(g.hud.tower_card.get_global_rect()) and g.hud.tower_card.get_global_rect().encloses(cp.scroll.get_global_rect()), "enemy shares the same bounded bottom-left frame")
			t.check(_native_sizes(cp), "enemy inspector art drawn at native sizes (portrait render, status glyphs)")
			var blessed_slot: Control = cp._labels["st:blessed"][0]
			var blessed_icon: TextureRect = blessed_slot.get_child(1)
			t.check(blessed_icon.texture == preload("res://ui/skin.gd").tex("icon_st_blessed"), "inspector uses the factory-only blessed status glyph")
			t.check(cp.scroll.get_v_scroll_bar().max_value > cp.scroll.get_v_scroll_bar().page, "long active status/support list scrolls")
			cp.scroll.scroll_vertical = 100000
			await _settle(t)
			t.check(cp.scroll.scroll_vertical > 0 and cp.detail.get_global_rect().end.y <= cp.scroll.get_global_rect().end.y + 1.0, "end of live enemy status list is reachable")
			g.select_tower(null); g.hud.refresh()
	viewport.size = Vector2i(940, 1080)
	viewport.size_2d_override = viewport.size
	await _settle(t)
	t.context = "ui_inspect_layout/seraph_title_fallback"
	g.hud.select_tab("craft", false)
	c._open({"mode": "seraph", "poi": ids.caravan})
	await _settle(t)
	var fallback_panel: Rect2 = modal.panel.get_global_rect()
	t.check(not modal._stage_holder.is_visible_in_tree() and modal.cancel_button.is_visible_in_tree()
		and fallback_panel.encloses(modal.cancel_button.get_global_rect())
		and not fallback_panel.intersects(g.hud.right_panel.get_global_rect()),
		"Seraph keeps the title and close key when the native stage exceeds the free width")
	c._close()
	T.load_lang(language)
	Motion.restore(g.hud.right_panel)
	g.hud.reparent(parent)
	viewport.queue_free()
	await _settle(t)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/artifacts/ui-inspect"))
	var out := FileAccess.open("res://tests/artifacts/ui-inspect/geometry.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(receipts, "\t"))
	out.close()
	Motion.reduced_motion = old_reduced_motion
	t.finish()

func _boss_reward_layout(g, t, offers: Array, physical: Vector2i, lang: String) -> void:
	for phase: String in ["pick", "replace"]:
		t.context = "ui_inspect_layout/%dx%d/%s/boss_%s" % [physical.x, physical.y, lang, phase]
		await Scenarios.boss_reward(g, t, offers, phase)

## Every visible TextureRect under the inspector is sized exactly to its texture (1:1, UI_RULES §1).
func _native_sizes(cp: Control) -> bool:
	for n in cp.find_children("*", "TextureRect", true, false):
		var tr := n as TextureRect
		if tr.texture == null or not tr.is_visible_in_tree():
			continue
		if not tr.size.is_equal_approx(tr.texture.get_size()):
			return false
	return true


func _settle(t) -> void:
	await t.process_frame
	await t.process_frame
	await t.process_frame
