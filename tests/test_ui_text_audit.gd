extends RefCounted
## Headless UI text audit across the main HUD states in EN and TR (user 3 Dec).
## Fails on any real TEXT_OVERFLOW, OUT_OF_PANEL, TEXT_TIGHT, or TEXT_OVERLAP finding.

const Audit := preload("res://tools/ui_text_audit.gd")
const T := preload("res://ui/i18n.gd")
const K := preload("res://ui/keyword_text.gd")


static func _node(rid: String, grade: int = 1, grafts: Dictionary = {}) -> Dictionary:
	return {"rune": rid, "grade": grade, "grafts": grafts.duplicate(true)}


static func _deep() -> Dictionary:
	return _node("fire", 3, {
		"fire_hit": [_node("electric", 3, {"chain": [_node("ice", 2), _node("poison", 1, {"poison_tick": [_node("blood")]})]}),
			_node("water", 3, {"push": [_node("blood")]}), _node("stone", 2)],
		"burn": [_node("mana", 3), _node("stone", 2, {"armor_shred": [_node("light")]}), _node("light", 2), _node("ice", 1)],
		"fire_trail": [_node("ice", 3, {"freeze": [_node("electric", 2)]}), _node("golem"), _node("hive", 2), _node("meteor", 1)],
	})


func run(g, t) -> void:
	var prev_lang: String = T.lang
	var hud = g.hud
	var tower = t.build(g)
	if not t.check(tower != null, "test tower built"):
		t.finish()
		return
	tower.set_rune(_deep())
	g.select_tower(tower)
	g.mana = 100064.0
	g.stones = 99992
	g.wave = 24
	g.wave_state = "build"

	for i in g.INV_SIZE:
		g.inventory[i] = _node(["fire", "ice", "electric", "water", "golem", "mana"][i % 6], 1 + i % 5)
	g.craft.base = _deep()
	g.craft.pending = {"fire_hit": [_node("stone", 1)]}
	g.store.invalidate()

	for lang: String in ["en", "tr"]:
		T.load_lang(lang)
		g.changed.emit()
		hud.select_tab("craft", false)
		hud.refresh(true)
		hud.table.rebuild()
		hud.card_ui.refresh(tower)
		await t.process_frame
		await t.process_frame

		# 1. Main Craft HUD + Tower Card + Wave Medallion (wave 25 / 30) + Resources Plaque (100 064)
		var f_craft: Array[String] = Audit.audit(t.root)
		t.check(f_craft.is_empty(), "%s craft+tower HUD has zero text audit findings" % lang, "\n  ".join(f_craft))

		# Craft graph label collision audit (catches Fire Trail / Ateş İzi covered by G4 hex)
		var ga: Dictionary = hud.table.audit_graph()
		t.check(int(ga.label_node_collisions) == 0 and int(ga.label_label_collisions) == 0,
			"%s craft graph labels clear all sockets and each other" % lang, str(ga))

		# 2. Merchant / Shop tab
		hud.select_tab("shop", false)
		hud.refresh(true)
		await t.process_frame
		await t.process_frame
		var f_shop: Array[String] = Audit.audit(t.root)
		t.check(f_shop.is_empty(), "%s merchant HUD has zero text audit findings" % lang, "\n  ".join(f_shop))

		# 3. Settings / Menu modal
		hud.open_menu()
		await t.process_frame
		await t.process_frame
		var f_menu: Array[String] = Audit.audit(t.root)
		t.check(f_menu.is_empty(), "%s pause menu has zero text audit findings" % lang, "\n  ".join(f_menu))
		hud.show_settings(true)
		for tab_id in hud.settings_modal.tabs():
			hud.settings_modal.select_tab(tab_id)
			await t.process_frame
			await t.process_frame
			var f_set: Array[String] = Audit.audit(t.root)
			t.check(f_set.is_empty(), "%s settings %s tab has zero text audit findings" % [lang, tab_id], "\n  ".join(f_set))
		hud.close_menu()

		# 4. Graft choice ring open
		hud.select_tab("craft", false)
		g.craft.base = _node("ice", 3)
		g.craft.pending = {}
		g.inventory[1] = _node("electric", 2)
		g.store.invalidate()
		g.changed.emit()
		hud.table.rebuild()
		await t.process_frame
		hud.table.picker.open_for("freeze", 1, hud.table.CIRCLE_C)
		hud.table.picker.open_t = 1.0
		hud.table.picker._layout()
		await t.process_frame
		await t.process_frame
		var f_ring: Array[String] = Audit.audit(t.root)
		t.check(f_ring.is_empty(), "%s graft ring has zero text audit findings" % lang, "\n  ".join(f_ring))
		hud.table.picker.close()
		await t.process_frame

		# 5. Locked drag hint + tooltip non-overlap & bounds inside right panel
		var locked_slot: Control = null
		var locked_ab: Dictionary = {}
		for a in hud.table.ab_slots:
			if a.locked:
				locked_slot = a.slot
				locked_ab = a.ability
				break
		if locked_slot != null:
			hud.show_tip(hud.table._slot_tip(locked_ab, true), locked_slot)
			hud.set_drag_hint(locked_slot, T.t("drop_locked", {"g": int(locked_ab.grade)}), false)
			await t.process_frame
			await t.process_frame
			var f_drag: Array[String] = Audit.audit(t.root)
			t.check(f_drag.is_empty(), "%s locked drag hint has zero text audit findings" % lang, "\n  ".join(f_drag))
			if hud.drag_hint_panel != null and hud.drag_hint_panel.visible:
				var dr: Rect2 = hud.drag_hint_panel.get_global_rect()
				var rr: Rect2 = hud.right_panel.get_global_rect()
				t.check(rr.encloses(dr), "%s locked drag hint stays inside craft right panel" % lang, "chip=%s panel=%s" % [dr, rr])
				if hud.tip.visible:
					t.check(not dr.intersects(hud.tip.get_global_rect()), "%s locked drag hint does not sit under tooltip" % lang, "chip=%s tip=%s" % [dr, hud.tip.get_global_rect()])
			hud.clear_drag_hint(locked_slot)
			hud.hide_tip(locked_slot)

		# 6. Combine drag hint shows real CostPill with mana fee
		var slot0: Control = hud.inv_slots[0]
		var fee: int = int(g.combine_fee(1))
		var raw_comb: String = T.t("drop_combine", {"g": 2, "n": fee})
		hud.set_drag_hint(slot0, raw_comb.get_slice("(", 0).strip_edges(), true, fee, "mana")
		await t.process_frame
		await t.process_frame
		var cp: Control = hud.drag_hint_panel.find_child("CostPill", true, false)
		t.check(hud.drag_hint_panel.visible and cp != null and cp.visible, "%s combine drag hint renders visible CostPill" % lang)
		var f_comb: Array[String] = Audit.audit(t.root)
		t.check(f_comb.is_empty(), "%s combine drag hint has zero text audit findings" % lang, "\n  ".join(f_comb))
		hud.clear_drag_hint(slot0)

		# 7. Nested Alt keyword tooltips (3 levels deep must not overlap each other)
		var kw_owner: Control = hud.inv_slots[0]
		hud.show_tip(K.glossary().burn[lang].name, kw_owner)
		await t.process_frame
		hud.tips.set_alt(true)
		hud.tips.open_keyword("burn", 0)
		await t.process_frame
		await t.process_frame
		hud.tips.open_keyword("trail", 1)
		await t.process_frame
		await t.process_frame
		hud.tips.open_keyword("field", 2)
		await t.process_frame
		await t.process_frame
		var f_kw: Array[String] = Audit.audit(t.root)
		t.check(f_kw.is_empty(), "%s nested keyword tooltips have zero overlaps" % lang, "\n  ".join(f_kw))
		hud.tips.set_alt(false)
		hud.tips.close_all()
		await t.process_frame

		# Restore deep craft state for next locale iteration
		g.craft.base = _deep()
		g.craft.pending = {"fire_hit": [_node("stone", 1)]}
		g.store.invalidate()

	# 8. Meta TreesView at narrow 1080x1920 width (FIT button must stay inside top bar)
	var TreesView := preload("res://ui/meta_trees_view.gd")
	var tv = TreesView.new()
	var host := Control.new()
	host.position = Vector2.ZERO
	host.size = Vector2(1080, 1920)
	t.root.add_child(host)
	host.add_child(tv)
	tv.setup(g.account)
	tv.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tv.position = Vector2.ZERO
	tv.size = Vector2(1080, 1920)
	for lang: String in ["en", "tr"]:
		T.load_lang(lang)
		tv.refresh()
		await t.process_frame
		await t.process_frame
		var f_tv: Array[String] = Audit.audit(host)
		t.check(f_tv.is_empty(), "%s TreesView at 1080px width has zero text audit findings" % lang, "\n  ".join(f_tv))
	host.queue_free()
	await t.process_frame

	# 9. Audit detector self-test: verify all 4 real finding classes are actively caught
	var probe := Control.new()
	probe.size = Vector2(400, 200)
	t.root.add_child(probe)
	var plate := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#202438")
	plate.add_theme_stylebox_override("panel", sb)
	plate.position = Vector2(10, 10)
	plate.size = Vector2(60, 26)
	probe.add_child(plate)
	var l_ov := Label.new()
	l_ov.text = "SuperLongOverflowingTowerName"
	l_ov.clip_text = true
	l_ov.position = Vector2(4, 2)
	l_ov.size = Vector2(50, 22)
	plate.add_child(l_ov)
	var l_out := Label.new()
	l_out.text = "SpillsOutOfPlate"
	l_out.position = Vector2(4, 2)
	l_out.size = Vector2(50, 22)
	plate.add_child(l_out)
	var l_a := Label.new()
	l_a.text = "Alpha"
	l_a.position = Vector2(100, 100)
	l_a.size = Vector2(80, 24)
	probe.add_child(l_a)
	var l_b := Label.new()
	l_b.text = "Bravo"
	l_b.position = Vector2(105, 102)
	l_b.size = Vector2(80, 24)
	probe.add_child(l_b)
	var tight_plate := Panel.new()
	tight_plate.add_theme_stylebox_override("panel", sb)
	tight_plate.position = Vector2(220, 10)
	tight_plate.size = Vector2(44, 24)
	probe.add_child(tight_plate)
	var l_tight := Label.new()
	l_tight.text = "Tight"
	l_tight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_tight.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_tight.position = Vector2(0, 0)
	l_tight.size = Vector2(44, 24)
	tight_plate.add_child(l_tight)
	await t.process_frame
	var f_probe: Array[String] = Audit.audit(probe)
	var joined := "\n".join(f_probe)
	t.check(joined.contains("TEXT_OVERFLOW"), "audit detector catches TEXT_OVERFLOW", joined)
	t.check(joined.contains("OUT_OF_PANEL"), "audit detector catches OUT_OF_PANEL", joined)
	t.check(joined.contains("TEXT_TIGHT"), "audit detector catches TEXT_TIGHT", joined)
	t.check(joined.contains("TEXT_OVERLAP"), "audit detector catches TEXT_OVERLAP", joined)
	probe.queue_free()
	await t.process_frame

	T.load_lang(prev_lang)
	t.finish()
