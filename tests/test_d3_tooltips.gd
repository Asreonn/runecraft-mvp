extends RefCounted
const T := preload("res://ui/i18n.gd")
const M := preload("res://ui/merchant_skin.gd")
const A := preload("res://scripts/artifacts.gd")
const Towers := preload("res://scripts/towers.gd")
const Bodies := preload("res://scripts/bodies.gd")
const SD := preload("res://scripts/support/support_data.gd")
const HT := preload("res://ui/hud_towers.gd")
const Decor := preload("res://ui/stone_decor.gd")
const Plain := preload("res://tests/test_tips_v2.gd")

func run(g, t) -> void:
	var lang: String = T.lang
	var tower = t.build(g)
	for locale: String in ["en", "tr"]:
		T.load_lang(locale)
		for cls: String in Towers.data().classes:
			var item := {"tower": cls, "rarity": "epic", "rolls": {"attack": 1.17, "power": 1.21, "range_add": 0.75}}
			tower.body_id = ""                 # legacy class tower (pre-v12 saves before migration)
			tower.configure(cls, item.rarity, item.rolls)
			var tip := M.body_tip(item)
			t.check(not tip.contains("{") and tip.contains(M.number(1.17)) and tip.contains(M.number(1.21)), locale + "/" + cls + " resolves own rolls")
			t.check(Plain.new().plain(g.hud.tip_for(item)) == Plain.new().plain(tip) and g.hud.card_ui._tower_tip(tower) == tip, locale + "/" + cls + " inventory and placed inspector share exact content")
			t.check(tip.contains(M.exact_number(tower.attack_speed())) and tip.contains(M.exact_number(tower.power_mult())), locale + "/" + cls + " combined multipliers match runtime")
			var common := item.duplicate(true)
			common.rarity = "common"; common.rolls = {"attack": 1.0, "power": 1.0, "range_add": 0.0}
			t.check(M.body_tip(common) != tip, locale + "/" + cls + " rarity is per card")
		# VN3-2b: a v2 body card describes its data identity (name, rarity, G, rune power/APS, mechanic).
		for id: String in Bodies.data().bodies:
			var body_tip := M.body_tip({"tower": id, "grade": 3})
			t.check(not body_tip.contains("{") and body_tip.contains(HT.body_name(id)) and body_tip.contains(T.t("rarity_" + Bodies.rarity(id))), locale + "/" + id + " resolves its body identity")
			if Bodies.role(id) == "supporter":
				var potency := float(Bodies.def(id).get("potency", 1.0)) * SD.grade_potency(3)
				t.check(body_tip.contains(M.exact_number(potency)) and not body_tip.contains(T.t("v8_stat_aps")), locale + "/" + id + " support potency matches runtime data; no fake APS")
			else:
				t.check(body_tip.contains(M.number(Bodies.rune_mult(id, 3))) and body_tip.contains(M.number(Bodies.aps(id, 3))), locale + "/" + id + " rune power and APS match runtime data")   # no basic attack (2026-11-19)
			tower.configure_body(id, 3)
			t.check(g.hud.card_ui._tower_tip(tower) == body_tip, locale + "/" + id + " placed body inspector shares the card content")
		for id: String in A.known_ids():
			var desc := A.text(id, "desc")
			t.check(not desc.contains("{") and desc != id and not desc.contains("artifact_"), locale + "/" + id + " artifact params resolved")
		# Prove descriptions react to params, rather than merely repeating default data.
		var p: Dictionary = A.data().artifacts.C04.params
		var saved: int = p.boss_stones
		p.boss_stones = 17
		t.check(A.text("C04", "desc").contains("17"), locale + " C04 description follows live catalog")
		p.boss_stones = saved
		t.check(A.text("R05", "desc").contains("70"), locale + " R05 exact refund")
		# The same description appears in actual offer and replacement controller rows.
		g.structures.meta().decision = {"mode": "artifact", "ids": ["C04"], "phase": "pick"}
		t.check(g.structures.decision_view().options[0].reason == g.artifacts.tooltip("C04"), locale + " offer controller uses numeric description")
		g.structures.meta().decision = {}
		g.artifacts.restore()
		for id: String in ["C01", "C03", "R01", "E04", "R08", "C04"]: g.artifacts.add(id)
		g.hud.refresh()
		var artifact_slot: Control = g.hud.get_meta("artifact_slots")[0]
		artifact_slot.mouse_entered.emit()
		await t.process_frame
		t.check(g.hud.tip_owner == artifact_slot and g.artifacts.tooltip("C01").contains(T.t("artifact_state_supply_ready")), locale + " owned slot opens ready resupply")
		t.check(g.artifacts.choose_supply(0) and g.artifacts.tooltip("C01").contains(T.t("artifact_state_supply_used")), locale + " real resupply consumes displayed right")
		g.hud.refresh()
		t.check(g.hud.tip_text.get_parsed_text().contains(T.t("artifact_state_supply_used")), locale + " open owned tooltip refreshes consumed right")
		g.hud.tips.close_all()
		g.artifacts.map_state.first_placed = false
		g.artifacts.tower_placed(tower)
		t.check(g.artifacts.tooltip("C03").contains(T.t("artifact_state_first_tower", {"n": tower.tid})), locale + " identifies first tower")
		var before: int = g.stones
		t.check(g.artifacts.on_boss_defeated(5) and g.stones - before == int(saved), locale + " C04 actual boss payout equals displayed params")
		t.check(g.artifacts.tooltip("R01").contains(T.t("artifact_state_discount", {"n": "2"})), locale + " accumulated boss discount")
		var snapshot: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
		g._clear_run()
		t.check(g.restore(snapshot), locale + " full save roundtrip with artifacts")
		t.check(g.artifacts.tooltip("C01").contains(T.t("artifact_state_supply_used")) and g.artifacts.graft_bosses == 1, locale + " tooltip consumption and discount survive reload")
		# restore frees old towers; use the restored live actor for the next locale.
		tower = g.towers[0]
		t.check(g.artifacts.on_boss_defeated(10) and g.artifacts.reward_offers.size() == 1, locale + " E04 actual second-boss reward")
		t.check(g.artifacts.tooltip("E04").contains(T.t("artifact_state_reward", {"n": 0, "total": 2, "pending": 1})), locale + " E04 pending reward explained")
		g.artifacts.restore()
	T.load_lang(lang)
	for seed in range(32):
		var plan := Decor.moss_layout(seed, Vector2(440, 600))
		var names := {}; var edges := {}
		var unique := true
		for piece in plan:
			unique = unique and not names.has(piece.sprite)
			names[piece.sprite] = true; edges[piece.edge] = true
		t.check(unique and edges.size() == 4, "moss %d unique sprites across all four edges" % seed)
		var big := plan.filter(func(piece): return piece.sprite in Decor.MOSS_BIG_TOP or piece.sprite in Decor.MOSS_BIG_SIDE).size()
		var clear := plan.all(func(piece):
			var c: Vector2 = piece.rect.get_center()
			for corner in [Vector2.ZERO, Vector2(440, 0), Vector2(0, 600), Vector2(440, 600)]:
				if absf(c.x - corner.x) < Decor.CORNER_CLEAR - 8.0 and absf(c.y - corner.y) < Decor.CORNER_CLEAR - 8.0: return false
			return true)
		t.check(big <= 1 and clear, "moss %d at most one big piece, corners clear" % seed)
		t.check(plan == Decor.moss_layout(seed, Vector2(440, 600)), "moss %d deterministic redraw" % seed)
		t.check(plan != Decor.moss_layout(seed + 1, Vector2(440, 600)), "moss %d panel diversity" % seed)
	await _layout(g, t)
	t.finish()

func _layout(g, t) -> void:
	var sizes := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1440, 1080), Vector2i(2560, 1080), Vector2i(1080, 1920)]
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.size_2d_override_stretch = true
	t.root.add_child(viewport)
	var parent: Node = g.hud.get_parent()
	g.hud.reparent(viewport)
	var language: String = T.lang
	for physical: Vector2i in sizes:
		var factor := minf(float(physical.x) / 1920.0, float(physical.y) / 1080.0)
		viewport.size = physical
		viewport.size_2d_override = Vector2i(roundi(physical.x / factor), roundi(physical.y / factor))
		await t.process_frame
		await t.process_frame
		for locale: String in ["en", "tr"]:
			T.load_lang(locale)
			var item := {"tower": "trapper", "rarity": "legendary", "rolls": {"attack": 1.3, "power": 1.3, "range_add": 1.25}}
			var owner: Control = g.hud.inv_slots[0]
			for text: String in [M.body_tip(item), A.text("R07", "desc"), M.body_tip(item).repeat(6)]:
				g.hud.show_tip(text, owner)
				await t.process_frame
				await t.process_frame
				await t.process_frame
				t.check(g.hud.ui_rect().encloses(g.hud.tip.get_global_rect()), "%s/%s tooltip inside viewport" % [physical, locale])
				t.check(g.hud.tip.get_global_rect().encloses(g.hud.tip_text.get_global_rect()), "%s/%s text within frame" % [physical, locale])
				if text.length() > 2000:
					g.hud.tips.set_alt(true)
					g.hud.tip_text.scroll_to_line(g.hud.tip_text.get_line_count() - 1)
					await t.process_frame
					var scrolled: bool = g.hud.tip_text.get_v_scroll_bar().value > 0 if g.hud.tip.size.y >= (g.hud.ui_rect().size.y - 16.0) else true
					t.check(g.hud.tips.locked and scrolled, "%s/%s long tooltip scroll reachable with Alt" % [physical, locale])
					g.hud.tips.set_alt(false)
				g.hud.tips.close_all()
			var preview := Control.new()
			preview.set_script(load("res://ui/drag_preview.gd"))
			preview.game = g
			preview.node = item
			preview.size = Vector2(60, 60)
			preview.position = Vector2(600, 400)
			viewport.add_child(preview)
			await t.process_frame
			await t.process_frame
			t.check(g.hud.tip_owner == preview and g.hud.ui_rect().encloses(g.hud.tip.get_global_rect()), "%s/%s dragging shares bounded tooltip" % [physical, locale])
			preview.queue_free()
			await t.process_frame
			t.check(not g.hud.tip.visible, "%s/%s ending drag clears tooltip" % [physical, locale])
	T.load_lang(language)
	g.hud.reparent(parent)
	viewport.queue_free()
	await t.process_frame
