extends RefCounted
const K := preload("res://ui/keyword_text.gd")
const T := preload("res://ui/i18n.gd")
const RV := preload("res://ui/rune_view.gd")
const UISkin := preload("res://ui/skin.gd")

func plain(text: String) -> String:
	var re := RegEx.new()
	re.compile("\\[[^\\]]*\\]")
	return re.sub(text, "", true)

func run(g, t) -> void:
	t.context = "tips-v2/content"
	var old_lang: String = g.rl.locale_id
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		T.load_lang(lang)
		for rid in g.spec.runes:
			for a in g.spec.runes[rid].abilities:
				for grade in range(int(a.grade), 6):
					var own: String = g.rl.ability_short(rid, a.id, grade)
					var combined: String = g.rl.ability_text(rid, a.id, grade)
					t.check(combined.begins_with(own + "\n") and not own.contains("?") and not own.contains("{"), "%s/%s/%s/G%d: own effect first, resolved values" % [lang, rid, a.id, grade])
					var it := {"kind": "ability", "rune": rid, "ability": a.id, "carrier": a.carrier, "state": "empty", "grade": grade, "kids": []}
					var caption := plain(RV.describe(g, it))
					t.check(caption.find(own) >= 0 and caption.find(own) < caption.find(g.rl.slot_trigger(rid, a.id)), "%s/%s/%s/G%d: caption own effect before graft" % [lang, rid, a.id, grade])
			var node := {"rune": rid, "grade": 5, "grafts": {}}
			var hover := plain(g.hud.tip_for(node))
			var desc: String = g.rl.describe(node)
			t.check(hover.contains(g.rl.rune_summary(node)), "%s/%s hover shows compact compiled effects" % [lang, rid])
			for a in g.spec.runes[rid].abilities:
				var graft: String = g.rl.slot_trigger(rid, a.id)
				var reference: String = g.rl.ability_desc(rid, a.id, 5)
				t.check(desc.find(reference) >= 0 and desc.find(reference) < desc.find(graft, desc.find(reference)), "%s/%s/%s: reference description own effect before graft" % [lang, rid, a.id])
		for id in K.glossary():
			var entry: Dictionary = K.glossary()[id][lang]
			var linked := K.format(entry.name + " 12.5", lang)
			t.check(linked.contains("[url=kw:%s]" % id) and linked.contains("[color=#F2C14E]12.5[/color]"), "%s/%s keyword and number" % [lang, id])
			t.check(K.format(linked, lang) == linked and not K.definition(id).is_empty(), "%s/%s idempotent, definition exists" % [lang, id])
		t.check(not K.format("fireplace manatee", lang).contains("[url="), "%s whole word matching" % lang)
		g.craft.base = {"rune": "fire", "grade": 3, "grafts": {}}
		var a: Dictionary = g.rl.spec.runes.fire.ability_by_id.fire_trail
		var host_tip := plain(g.hud.table._slot_tip(a, false))
		var own: String = g.rl.ability_short("fire", "fire_trail", 3)
		t.check(host_tip.find(own) >= 0 and host_tip.find(own) < host_tip.find(g.rl.slot_trigger("fire", "fire_trail")), "%s craft socket tooltip own effect first" % lang)
		var picker = g.hud.table.picker
		picker.donor = {"rune": "fire", "grade": 3, "grafts": {}}
		picker.host = {"rune": "ice", "grade": 3, "grafts": {}}
		picker.ability = "freeze"
		var picked_tip := plain(picker._tip("fire_trail", false, 3))
		var field: Dictionary = g.rl.compile_recipe("ice3{freeze:[fire3:fire_trail]}")
		var field_op: Dictionary = g.rl.walk(field.ops).filter(func(o): return o.family == "CreateGroundField")[0]
		var conversion_label := T.t("graft_conversion")
		var converted_text: String = g.rl.op_text(field_op)
		var conversion_at := picked_tip.find(conversion_label)
		t.check(conversion_at >= 0 and picked_tip.find(converted_text) > conversion_at and not picked_tip.contains(own),
			"%s ring preview shows the host conversion and compiled damage without the donor's native effect" % lang, picked_tip + " ### " + converted_text)
		# V4 (K-V4-02): Mode B G1 lava_blob exports Volcano G3's full native kit (life and native G3 blob count, no cooldown).
		var c: Dictionary = g.rl.compile_recipe("hive3{beetle_bite:[volcano3:lava_blob]}")
		var mini: Dictionary = g.rl.walk(c.ops).filter(func(o): return o.family == "SummonVolcano")[0]
		var vstats: Dictionary = g.rl.grade_stats("volcano", 3)
		t.check(is_equal_approx(float(mini.params.life), float(vstats.life)) and not mini.params.has("icd") and int(mini.params.blobs) == int(vstats.blobs), "%s hive-bite volcano: full G3 life, no cooldown, native G3 blob count" % lang)
		var line: String = g.rl.op_text(mini)
		t.check(line.contains(g.rl._f(float(vstats.life))) and line.contains("no limit" if lang == "en" else "sınır yok"), "%s unit wording: lifetime, every event, no limit" % lang, line)
		line = g.rl.op_text(field_op)
		var trail_stats: Dictionary = g.rl.grade_stats("fire", 3)
		t.check(line.contains(g.rl._f(float(trail_stats.trail_dur))) and field_op.params.dur == trail_stats.trail_dur and not field_op.params.has("off_carrier") and line.contains("no limit" if lang == "en" else "sınırı yok"), "%s threshold trail lifetime, no field cap or cooldown" % lang)
		var expected_dps: float = float(trail_stats.trail_dps) * float(field_op.params.pressure.m)
		t.check(is_equal_approx(float(field_op.params.native[0].amount), expected_dps) and line.contains(g.rl._f(expected_dps)), "%s threshold trail damage x the node's pressure multiplier" % lang)
	g.rl.set_locale("res://scripts/locale/%s.json" % old_lang)
	T.load_lang(old_lang)
	g.craft.base = null
	await _state_checks(g, t)
	t.finish()

func _state_checks(g, t) -> void:
	t.context = "tips-v2/state"
	var hud = g.hud
	var tips = hud.tips
	var owner: Control = hud.inv_slots[0]
	hud.show_tip("Burn 3", owner)
	await t.process_frame
	t.check(hud.tip.visible and not tips.locked and hud.tip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "ordinary tooltip ignores mouse")
	tips.open_keyword("burn", 0)
	t.check(tips.nested.is_empty(), "no nesting without Alt")
	var position: Vector2 = hud.tip.position
	tips.set_alt(true)
	hud.hide_tip(owner)
	hud.show_tip("replacement", hud.inv_slots[1])
	t.check(tips.locked and hud.tip.visible and hud.tip.position == position and not hud.tip_text.text.contains("replacement"), "Alt freezes position, owner, content")
	for id in ["burn", "trail", "field"]:
		var index: int = tips.nested.size()
		var label: RichTextLabel = hud.tip_text if index == 0 else tips.nested[index - 1].get_child(0)
		label.meta_hover_started.emit("kw:" + id)
		await t.process_frame
		t.check(tips.nested.size() == index + 1 and hud.ui_rect().encloses(tips.nested.back().get_global_rect()), "nested depth %d inside viewport" % (index + 1))
	tips.update(0.01, tips.nested.back().get_global_rect().get_center())
	t.check(tips.locked, "deepest tip retains branch")
	tips.set_alt(false)
	t.check(not tips.locked and not hud.tip.visible and tips.nested.is_empty(), "release Alt closes branch")
	hud.show_tip("Burn", owner)
	tips.set_alt(true)
	tips.update(0.3, Vector2(-100, -100))
	t.check(not hud.tip.visible and tips.nested.is_empty(), "pointer departure closes branch")
	tips.set_alt(false)
	# inspector caption: hovering a keyword FIRST and pressing Alt afterwards opens it (AM4)
	var caption: RichTextLabel = hud.inspector.detail
	hud.inspect(g.rl.parse("fire3"))
	await t.process_frame
	hud.tips.close_all()
	caption.meta_hover_started.emit("kw:burn")
	t.check(not hud.tip.visible or not tips.locked, "hovering a caption keyword without Alt opens nothing locked")
	tips.set_alt(true)
	await t.process_frame
	t.check(tips.locked and hud.tip.visible and hud.tip_owner == caption, "Alt pressed while already on a caption keyword opens and locks its tip")
	caption.meta_hover_ended.emit("kw:burn")
	caption.meta_hover_started.emit("kw:trail")
	await t.process_frame
	t.check(tips.locked and hud.tip_text.text == preload("res://ui/keyword_text.gd").definition("trail"), "with Alt held, moving to another caption keyword switches the tip")
	hud.tip_text.meta_hover_started.emit("kw:field")
	await t.process_frame
	t.check(tips.nested.size() == 1 and hud.tip_text.text == preload("res://ui/keyword_text.gd").definition("trail"), "a keyword inside the open tip opens a nested tip and keeps the parent")
	tips.set_alt(false)
	caption.meta_hover_ended.emit("kw:trail")
	tips.set_alt(true)
	t.check(not hud.tip.visible, "Alt after leaving the keyword opens nothing")
	tips.set_alt(false)
	hud.inspector.hide_inspector()
	t.check(not hud.tabs.has("menu") and hud.menu_button != null and hud.menu_button.visible, "menu button replaces tab")
	g.paused = false
	hud.menu_button.pressed.emit()
	t.check(hud.menu_open and hud.menu_modal.visible and g.time_mult() == 0, "button opens paused modal")
	g.set_speed(2)
	t.check(g.time_mult() == 0, "speed keys cannot resume behind the menu")
	(hud.pages.menu.get_child(1) as Button).pressed.emit()
	t.check(not hud.menu_open and not g.paused and g.time_mult() == 2, "Resume restores simulation")
	g.paused = true
	hud.open_menu()
	hud.close_menu()
	t.check(g.paused, "a tool freeze survives the menu")
	g.selected_body = -1
	g.select_tower(null)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	hud.set_panel_collapsed(true, false, false)
	hud._input(esc)
	t.check(hud.menu_open, "Esc opens menu with no overlay")
	hud._input(esc)
	t.check(not hud.menu_open, "Esc closes menu")
	await t.process_frame
	var screen: Rect2 = hud.ui_rect()
	t.check(screen.encloses(hud.menu_button.get_global_rect()) and not hud.menu_button.get_global_rect().intersects(hud.right_panel.get_global_rect()), "menu fits free top right area")
	var mrect: Rect2 = hud.menu_modal.get_global_rect()
	t.check(screen.encloses(mrect) and mrect.get_center().distance_to(screen.get_center()) < 2, "modal centered inside viewport", str([screen, mrect]))
	var tower = t.build(g)
	tower.set_rune(g.rl.parse("hive3{beetle_bite:[volcano3]}"))
	g.select_tower(tower)
	hud.refresh()
	await t.process_frame
	# VN3-2b: the world strip (tower_ring) is gone; the tower's actions live on the card only (Rune Language buttons).
	t.check(not "tower_ring" in hud and hud.card_ui.remove_btn.is_visible_in_tree() and hud.card_ui.sell_btn.is_visible_in_tree() and not hud.card_ui.sell_btn.text.is_empty(), "Remove rune and Sell on the tower card, no world buttons (AM12)")
	t.check(hud.tower_card.visible and not hud.tower_name.text.is_empty(), "automatic bottom-left tower identity")
	g.start_wave()
	g._spawn("normal")
	g._spawn("normal")
	var c: Dictionary = g.rl.compile_recipe("hive3{beetle_bite:[volcano3]}")
	var op: Dictionary = g.rl.walk(c.ops).filter(func(o): return o.family == "SummonVolcano")[0]
	var now: float = g.now
	g.combat.run_event([op], g.enemies[-1], g.enemies[-1].tile_pos(), tower.root_ctx())
	g.combat.run_event([op], g.enemies[-2], g.enemies[-2].tile_pos(), tower.root_ctx())
	# vNext: every bite spawns its own volcano for the donor grade's full life; no shared cooldown.
	t.check(g.combat.minis.list.size() == 2, "two bite targets spawn two volcanoes")
	var life: float = float(g.rl.grade_stats("volcano", 3).life)
	g.combat.minis.step(life + 0.01)
	g.now = now + life + 0.01
	t.check(g.combat.minis.list.is_empty(), "both end after their full life")
	g.combat.run_event([op], g.enemies[-1], g.enemies[-1].tile_pos(), tower.root_ctx())
	t.check(g.combat.minis.list.size() == 1, "the next event spawns again")
	g.combat.minis.clear()
