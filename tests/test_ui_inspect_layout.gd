extends RefCounted
## Real Control geometry only; no rendering claim. Exercise every decision mode in both locales.
const T := preload("res://ui/i18n.gd")
const A := preload("res://scripts/artifacts.gd")
const Pools := preload("res://scripts/merchant_pools.gd")
const Motion := preload("res://ui/ui_motion.gd")
const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1440, 1080), Vector2i(2560, 1080), Vector2i(1080, 1920)]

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
	g.hud.reparent(viewport)
	g._spawn("support", g.camps.camps[0].s)
	var enemy = g.enemies.back()
	g.world_rt.vis.explore(enemy.cell()); enemy.visible = true
	for status in ["burn", "poison", "cold", "wet", "bleed", "slow", "blind", "lit", "shred", "charge", "mana_mark", "trailing"]:
		enemy.st[status + "|probe"] = {"left": 3.0, "pct": 0.05}
	var language: String = T.lang
	var receipts: Array = []
	for physical: Vector2i in SIZES:
		var factor := minf(float(physical.x) / 1920.0, float(physical.y) / 1080.0)
		viewport.size = physical
		viewport.size_2d_override = Vector2i(roundi(physical.x / factor), roundi(physical.y / factor))
		await _settle(t)
		for lang: String in ["en", "tr"]:
			T.load_lang(lang)
			for mode: String in ["cave", "altar", "caravan", "runestone", "tribe", "seraph", "receipt", "long_receipt", "reveal", "artifact", "artifact_single", "replace", "keeper"]:
				t.context = "ui_inspect_layout/%dx%d/%s/%s" % [physical.x, physical.y, lang, mode]
				var d: Dictionary
				match mode:
					"seraph": d = {"mode": "seraph", "poi": ids.caravan}
					"receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": [T.t("structure_seraph_loss")], "story": T.t("story_seraph_loss_0")}
					"long_receipt": d = {"mode": "receipt", "poi": ids.caravan, "lines": Array((T.t("structure_line_caravan") + "\n").repeat(35).split("\n")), "story": T.t("story_seraph_loss_1")}
					"reveal": d = {"mode": "reveal", "offers": [ids.cave, ids.altar, ids.tribe]}
					"artifact": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "pick"}
					"artifact_single": d = {"mode": "artifact", "ids": spare.slice(0, 1), "source": "cave", "phase": "pick"}
					"replace": d = {"mode": "artifact", "ids": spare, "source": "cave", "phase": "replace", "picked": spare[0]}
					"keeper": d = {"mode": "artifact", "ids": stock.map(func(o): return o.artifact), "merchant": "layout-keeper", "offer_ids": stock.map(func(o): return o.id), "phase": "pick"}
					_: d = {"mode": "structure", "poi": ids[mode]}
				c._open(d)
				await _settle(t)
				var screen: Rect2 = g.hud.ui_rect()
				var panel: Rect2 = modal.panel.get_global_rect()
				# Upper bound kept in screen terms (round 2, review #12): the absolute 600 px cap was removed
				# because the panel now hugs real content (the 35-line stress receipt measures ~1169 logical px
				# at the 1350 px logical canvas) — but a panel taller than the free screen would mean the
				# hidden-bar fallback engaged, so that regression gate stays.
				t.check(screen.encloses(panel) and panel.size.y <= screen.size.y - 48.0, "bounded panel inside logical viewport", str(panel))
				# HUD v3 (30 Nov): a panel never rises over the top HUD (y >= 116): a full-height one centres in the free area below it
				t.check(absf(panel.get_center().x - screen.get_center().x) <= 1.5 and (panel.get_center().distance_to(screen.get_center()) <= 1.5 or panel.position.y <= 116.5), "centered after container layout (below the HUD)", str(panel))
				t.check(panel.encloses(modal.confirm_button.get_global_rect()) and (not modal.cancel_button.visible or panel.encloses(modal.cancel_button.get_global_rect())), "actions remain visible")
				t.check(panel.encloses(modal.option_scroll.get_global_rect()), "body clips inside frame")
				var fit := true
				for option: Button in modal.options:
					var r := option.get_global_rect()
					fit = fit and r.position.x >= panel.position.x and r.end.x <= panel.end.x and r.size.x > 0.0
					for label: Label in option.get_meta("text_labels"):
						fit = fit and r.grow(1.0).encloses(label.get_global_rect())
				t.check(fit, "wrapped card labels/costs fit each card horizontally and vertically")
				var bar: VScrollBar = modal.option_scroll.get_v_scroll_bar()
				t.check(not bar.visible, "the decision panel never shows a scroll bar", mode)
				t.check(bar.max_value <= bar.page + 0.5, "the body fits its panel (nothing to scroll)", str([bar.max_value, bar.page]))
				if mode in ["cave", "caravan", "receipt"]:
					# the cave shows its depth + bag well (560), the caravan its three chests side by side
					var wide: float = {"cave": 572.0, "caravan": 640.0}.get(mode, 440.0)   # 30 Nov: v3 buttons are a few px wider
					t.check(panel.size.y < 480.0 + (190.0 if modal._stage_on else 0.0) and panel.size.x <= wide + 1.0, "short decision is compact (+ its in-panel diorama)", str(panel.size))     # +1 px: fractional container rounding
					t.check(modal.option_scroll.size.y - modal.body.size.y < 20.0, "short decision has no large blank body")
				if mode == "receipt":
					t.check(modal.options.is_empty() and not modal.confirm_button.disabled, "a receipt carries exactly one action (the gold Continue)")
				receipts.append({"viewport": [physical.x, physical.y], "lang": lang, "mode": mode, "panel": [panel.size.x, panel.size.y], "options": modal.options.size(), "scroll_max": bar.max_value, "scroll_page": bar.page})
				c._close()
			# The same frame is anchored inside the logical canvas for camp and enemy bodies.
			g.select_camp(0); g.hud.refresh()
			await _settle(t)
			t.check(g.hud.ui_rect().encloses(g.hud.tower_card.get_global_rect()) and g.hud.tower_card.position.x < 30.0, "camp inspector remains bottom-left inside viewport")
			var cp = g.hud.camp_inspector
			t.check(g.hud.tower_card.get_global_rect().encloses(cp.scroll.get_global_rect()), "inspector text clips within shared frame")
			g.select_enemy(enemy); g.hud.refresh()
			await _settle(t)
			t.check(g.selected_enemy == enemy and g.hud.ui_rect().encloses(g.hud.tower_card.get_global_rect()) and g.hud.tower_card.get_global_rect().encloses(cp.scroll.get_global_rect()), "enemy shares the same bounded bottom-left frame")
			t.check(cp.scroll.get_v_scroll_bar().max_value > cp.scroll.get_v_scroll_bar().page, "long active status/support list scrolls")
			cp.scroll.scroll_vertical = 100000
			await _settle(t)
			t.check(cp.scroll.scroll_vertical > 0 and cp.detail.get_global_rect().end.y <= cp.scroll.get_global_rect().end.y + 1.0, "end of live enemy status list is reachable")
			g.select_tower(null); g.hud.refresh()
	T.load_lang(language)
	g.hud.reparent(parent)
	viewport.queue_free()
	await _settle(t)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/artifacts/ui-inspect"))
	var out := FileAccess.open("res://tests/artifacts/ui-inspect/geometry.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(receipts, "\t"))
	out.close()
	Motion.reduced_motion = old_reduced_motion
	t.finish()

func _settle(t) -> void:
	await t.process_frame
	await t.process_frame
	await t.process_frame
