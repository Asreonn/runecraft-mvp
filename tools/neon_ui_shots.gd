extends SceneTree
## Comprehensive 1920x1080 real-game screenshot probe for visual comparison against summary_r8_1..10.
## Supports dense merchant fixtures (matching summary_r8_2 & summary_r8_8), sparse natural merchant check,
## overview + zoomed Grace & Spec graphs, HUD overview, multi-branch Crafting, and multi-resolution spot checks.
## Requires XDG_DATA_HOME pointing inside tests/artifacts (never touches user:// saves/settings).
## Usage:
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock work/locks/godot.lock timeout 300 nice -n 10 \
##     gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/neon_ui_shots.gd -- --out tests/artifacts/neon_ui_shots --lang tr

var out := "tests/artifacts/neon_ui_shots"
var lang := "tr"
var spot_only := false
var only_craft := false
var audit_log: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
		if a[i] == "--lang" and i + 1 < a.size(): lang = a[i + 1]
		if a[i] == "--spot": spot_only = true
		if a[i] == "--only-craft": only_craft = true
	if not OS.get_environment("XDG_DATA_HOME").contains("tests/artifacts"):
		print("NEON_ERROR XDG_DATA_HOME must point inside tests/artifacts")
		quit(1)
		return
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(tag: String, audit_root: Node = null) -> void:
	await _frames(14)
	await RenderingServer.frame_post_draw
	var path := "%s/%s_%s.png" % [out, tag, lang]
	var err := root.get_texture().get_image().save_png(path)
	var vp := root.get_visible_rect().size
	var res: Dictionary = preload("res://tools/ui_boundary_audit.gd").audit(audit_root if audit_root != null else root, vp, "%s_%s" % [tag, lang])
	audit_log.append(res)
	print("NEON_SHOT %s err=%d issues=%d" % [path, err, int(res.issue_count)])
	for iss in res.issues:
		print("  BOUNDARY_ISSUE [%s_%s]: %s" % [tag, lang, str(iss)])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var T = load("res://ui/i18n.gd")
	T.load_lang(lang)
	var Account = load("res://scripts/meta/account.gd")
	var acc = Account.memory()
	Account._shared = acc
	# Seed realistic progression on memory account for meta screens
	acc.earn("shot:b1", 3, "camp_boss")
	acc.earn("shot:b2", 2, "camp_boss")
	acc.earn("shot:r1", 2, "poi_runestone")
	acc.earn("shot:c1", 2, "poi_caravan")
	acc.earn("shot:s1", 3, "poi_seraph")
	acc.earn("shot:m1", 4, "map_clear")
	acc.stat_add("families_used_in_combat", ["fire", "ice", "electric", "poison", "water", "stone"])
	acc.stat_add("bodies_used_in_combat", ["sentinel", "hunter", "piercer", "bell", "prism"])
	acc.stat_count("camp_bosses_defeated", 7)
	acc.stat_count("cross_family_crafts", 9)
	acc.stat_count("maps_completed", 3)
	var STree = load("res://scripts/meta/tree_engine.gd")
	load("res://scripts/meta/progression.gd").settle(acc, "shot-run", 40000, "lost")
	for nid in ["GR_poison", "GR_stone", "GT_piercer", "GA_first", "GF_targeting"]:
		STree.grace_purchase(acc, nid)
	acc.data.profiles[0].name = "Fırtına" if lang == "tr" else "Storm"
	var p0_id := str(acc.data.profiles[0].id)
	for nid in ["SC1", "SC2", "SC3", "SC4", "ST1"]:
		STree.allocate(acc, p0_id, nid)
	var p2: Dictionary = acc.create_profile()
	if not p2.is_empty(): acc.rename_profile(str(p2.id), "Ateş Hattı" if lang == "tr" else "Fire Line")
	var p3: Dictionary = acc.create_profile()
	if not p3.is_empty(): acc.rename_profile(str(p3.id), "Taş Kalesi" if lang == "tr" else "Stone Keep")
	var p4: Dictionary = acc.create_profile()
	if not p4.is_empty(): acc.rename_profile(str(p4.id), "Buz Yolu" if lang == "tr" else "Ice Road")
	acc.select_profile(p0_id)

	# ---- META SCREENS ----
	if not only_craft:
		var Menu = load("res://ui/meta_menu.gd")
		Menu.autostart = false
		Menu.lang_override = lang
		var menu = load("res://ui/meta_menu.tscn").instantiate()
		root.add_child(menu)
		await _frames(20)
		if not spot_only:
			await _shot("04_ana_menu", menu)

		menu._show("account")
		await _frames(10)
		await _shot("05_hesap", menu)

		if not spot_only:
			menu._show("grace")
			await _frames(10)
			menu._spec_view._select("g:GT_B4")
			await _frames(8)
			await _shot("06_lutuf_agaci", menu)
			menu._spec_view.set_zoom(1.1, menu._spec_view.web_canvas.size * 0.5)
			await _frames(8)
			await _shot("06b_lutuf_yakin", menu)

		menu._show("spec")
		await _frames(10)
		menu._spec_view._select("s:SC8")
		await _frames(8)
		await _shot("09_uzmanlik_agi", menu)

		if not spot_only:
			menu._spec_view.set_zoom(1.0, menu._spec_view._to_screen(menu._spec_view._pos["s:SC4"]))
			menu._spec_view._select("s:SC6")
			await _frames(8)
			await _shot("10_uzmanlik_yakin", menu)

		menu.queue_free()
		await _frames(4)

	# ---- IN-GAME SCREENS ----
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(8)
	var g = scene
	if str(g.settings.get("lang", "en")) != lang:
		g.settings["lang"] = lang
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		T.load_lang(lang)
		g.hud.queue_free()
		await _frames(2)
		g.hud = load("res://ui/hud.gd").new()
		g.add_child(g.hud)
		g.hud.setup(g)
	await _frames(15)

	g.stones = 84
	g.mana = 620
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var towers: Array = []
	var bodies := ["hunter", "bell", "prism", "piercer"]
	var runes := ["fire3{burn:[ice2:chill]}", "electric3{chain:[water2:wet]}", "ice3", "poison2"]
	for c in cells:
		if towers.size() >= 4: break
		if g.try_build(c):
			var t = g.tower_at_cell(c)
			t.configure_body(bodies[towers.size()], 2 + (towers.size() % 3))
			var parsed_r: Dictionary = g.rl.parse(runes[towers.size()])
			if not parsed_r.has("rune"):
				parsed_r = {"rune": "fire", "grade": 3, "grafts": {}}
			t.set_rune(parsed_r)
			towers.append(t)
	if not towers.is_empty():
		g.cam_rig.focus(towers[0].global_position, 10.0)
		g.cam_rig.snap_now()

	# Populate rich inventory, armory & live artifacts for Craft screenshot (comparable to summary_r8_1_zanaat.png)
	var sample_runes := [
		"fire3", "water2", "electric4", "poison1", "ice2", "stone1", "fire5", "meteor3",
		"blood2", "light1", "golem2", "hive3", "mana1", "volcano4", "fire2", "ice2", "electric1", "water3"
	]
	for i in sample_runes.size():
		g.inventory[i] = g.rl.parse(sample_runes[i])
	g.armory[0] = {"tower": "sentinel", "grade": 3}
	g.armory[1] = {"tower": "harvest", "grade": 2}
	g.armory[2] = {"tower": "prism", "grade": 4}
	g.armory[3] = {"tower": "bell", "grade": 1}
	g.armory[4] = {"tower": "rhythm", "grade": 2}
	if g.artifacts != null:
		for aid in ["C01", "R01"]:
			if g.artifacts.data().artifacts.has(aid) and not g.artifacts.has(aid):
				g.artifacts.add(aid)
	# Deterministic complex multi-branch, multi-graft REAL fire4 recipe (all real fire abilities + real nested grafts!):
	#   fire_hit -> water3{water_hit:[ice2], wet:[poison2]}
	#   burn     -> electric3{chain:[stone2]}
	#   fire_trail -> open (+)
	#   ember_splash -> pending poison2 (ready to craft!)
	#   heat_wave -> locked G5!
	var water_donor: Dictionary = {"rune": "water", "grade": 3, "grafts": {
		"water_hit": [{"rune": "ice", "grade": 2, "grafts": {}}],
		"wet": [{"rune": "poison", "grade": 2, "grafts": {}}],
	}}
	var elec_donor: Dictionary = {"rune": "electric", "grade": 3, "grafts": {
		"chain": [{"rune": "stone", "grade": 2, "grafts": {}}],
	}}
	var craft_base: Dictionary = {"rune": "fire", "grade": 4, "grafts": {
		"fire_hit": [water_donor],
		"burn": [elec_donor],
	}}
	g.craft.base = craft_base
	g.craft.pending = {"ember_splash": [{"rune": "poison", "grade": 2, "grafts": {}}]}
	g.mana = 1240
	g.stones = 35
	g.store.invalidate()
	g.store.invalidate_armory()

	# Run brief real combat + record realistic wave damage so DamagePanel has live bars
	g.set_speed(3.0)
	g.start_wave()
	for _w in 240:
		await process_frame
		if g.wave_state == "build": break
	g.set_speed(1.0)
	var dmg_vals := [2410.0, 1620.0, 910.0, 350.0]
	var seed_damage := func():
		var tids := towers.map(func(x): return x.tid)
		var existing: Array = g.damage_ledger.top(4, "wave", tids)
		if existing.size() < towers.size():
			for i in towers.size():
				g.damage_ledger.record(towers[i].tid, dmg_vals[i], dmg_vals[i] * 0.9, "fire", {"src": "rune", "intent_uid": "r.fire3.burn"})
	seed_damage.call()
	g.hud.damage_panel.refresh(true)

	# 01 Craft + Selected Tower Card (summary_r8_1_zanaat.png)
	if not towers.is_empty():
		g.select_tower(towers[0])
	g.hud.set_panel_collapsed(false, false, false)
	g.hud.select_tab("craft", false)
	g.hud.refresh()
	await _frames(15)
	_log_p0_metrics(g)
	await _shot("01_zanaat", g.hud.root)

	# Stress-verify constrained-height CraftInventoryScroll reachability & Top HUD max values without altering saved shots
	await _verify_p0_stress(g)

	if spot_only or only_craft:
		var af := FileAccess.open("%s/boundary_audit_%s.json" % [out, lang], FileAccess.WRITE)
		if af != null: af.store_string(JSON.stringify(audit_log, "\t"))
		Account.reset_shared()
		quit(0)
		return

	# 03 HUD Overview (build phase: Start Wave button + enemy mix + collapsed right panel + live DamagePanel + top plaques)
	g.select_tower(null)
	for e in g.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	g.enemies.clear()
	g.wave_state = "build"
	g.set_speed(0.0)
	if g.hud.banner != null:
		g.hud.banner.modulate.a = 0.0
	seed_damage.call()
	g.hud.set_panel_collapsed(true, false, false)
	g.hud.refresh()
	g.hud._update_live(0.016)
	g.hud.damage_panel.refresh(true)
	await _frames(12)
	await _shot("03_hud_olcek", g.hud.root)

	# 02 Rune Trader — DENSE representative fixture (8 runes + 3 packs, incl. sold + unaffordable states)
	var ms = g.merchants
	var Offers = preload("res://scripts/merchant_offers.gd")
	var m_dense_rune: Dictionary = ms._v2_merchant("neon_dense_rune", castle)
	m_dense_rune.v2 = {"type": "rune_trader", "level": 4, "rarity": "rare", "biome": 2}
	m_dense_rune.archetype = ms.V2_ARCHETYPE["rune_trader"]
	m_dense_rune.offers = [
		{"id": "dr0", "type": "rune", "item": {"rune": "ice", "grade": 2, "grafts": {}}, "price": 14, "currency": "stones", "sold": false, "v2": true},
		{"id": "dr1", "type": "rune", "item": {"rune": "electric", "grade": 3, "grafts": {}}, "price": 22, "currency": "stones", "sold": false, "v2": true},
		{"id": "dr2", "type": "rune", "item": {"rune": "stone", "grade": 1, "grafts": {}}, "price": 6, "currency": "stones", "sold": false, "v2": true},
		{"id": "dr3", "type": "rune", "item": {"rune": "fire", "grade": 4, "grafts": {}}, "price": 98, "currency": "stones", "sold": false, "v2": true},
		{"id": "dr4", "type": "rune", "item": {"rune": "water", "grade": 2, "grafts": {}}, "price": 10, "currency": "stones", "sold": true, "v2": true},
		{"id": "dr5", "type": "rune", "item": {"rune": "poison", "grade": 1, "grafts": {}}, "price": 6, "currency": "stones", "sold": false, "v2": true},
		{"id": "dr6", "type": "rune", "item": {"rune": "blood", "grade": 3, "grafts": {}}, "price": 16, "currency": "stones", "sold": false, "v2": true},
		{"id": "dr7", "type": "rune", "item": {"rune": "light", "grade": 2, "grafts": {}}, "price": 10, "currency": "stones", "sold": false, "v2": true},
		{"id": "dp0", "type": "pack", "pack": {"kind": "rune_any", "size": "2to1", "quality": "uncommon"}, "v2": {"type": "pack", "unit": "rune", "format": "2to1", "quality": "uncommon", "gambler": false, "seed": 101}, "price": 2, "currency": "stones", "sold": false},
		{"id": "dp1", "type": "pack", "pack": {"kind": "rune_any", "size": "3to1", "quality": "rare"}, "v2": {"type": "pack", "unit": "rune", "format": "3to1", "quality": "rare", "gambler": false, "seed": 102}, "price": 4, "currency": "stones", "sold": false},
		{"id": "dp2", "type": "pack", "pack": {"kind": "rune_any", "size": "4to2", "quality": "epic"}, "v2": {"type": "pack", "unit": "rune", "format": "4to2", "quality": "epic", "gambler": false, "seed": 103}, "price": 40, "currency": "stones", "sold": false},
	]
	ms.traveling["neon_dense_rune"] = m_dense_rune

	# Sparse REAL natural traveling merchant (2 offers + 1 pack from Offers.stock L1 -> verifies Round 6c bag dock!)
	var m_sparse_rune: Dictionary = ms._v2_merchant("neon_sparse_rune", castle)
	var rng_sp := RandomNumberGenerator.new()
	rng_sp.seed = 11
	m_sparse_rune.v2 = Offers.identity(rng_sp, "rune_trader", 1)
	m_sparse_rune.archetype = ms.V2_ARCHETYPE["rune_trader"]
	m_sparse_rune.offers = ms._v2_offers("neon_sparse_rune", m_sparse_rune.v2, rng_sp, 0)
	ms.traveling["neon_sparse_rune"] = m_sparse_rune

	# 08 Tower Architect — DENSE representative fixture (8 towers + 3 packs + KULELERİN bag dock, matching summary_r8_8_kule_mimari.png)
	var m_dense_tower: Dictionary = ms._v2_merchant("neon_dense_tower", castle)
	m_dense_tower.v2 = {"type": "tower_architect", "level": 4, "rarity": "epic", "biome": 2}
	m_dense_tower.archetype = ms.V2_ARCHETYPE["tower_architect"]
	m_dense_tower.offers = [
		{"id": "dt0", "type": "body", "item": {"tower": "trapper", "grade": 2}, "price": 9, "currency": "stones", "sold": false, "v2": true},
		{"id": "dt1", "type": "body", "item": {"tower": "bell", "grade": 4}, "price": 26, "currency": "stones", "sold": false, "v2": true},
		{"id": "dt2", "type": "body", "item": {"tower": "marker", "grade": 3}, "price": 6, "currency": "stones", "sold": false, "v2": true},
		{"id": "dt3", "type": "body", "item": {"tower": "executioner", "grade": 5}, "price": 98, "currency": "stones", "sold": false, "v2": true},
		{"id": "dt4", "type": "body", "item": {"tower": "piercer", "grade": 2}, "price": 15, "currency": "stones", "sold": true, "v2": true},
		{"id": "dt5", "type": "body", "item": {"tower": "rhythm", "grade": 1}, "price": 11, "currency": "stones", "sold": false, "v2": true},
		{"id": "dt6", "type": "body", "item": {"tower": "prism", "grade": 3}, "price": 17, "currency": "stones", "sold": false, "v2": true},
		{"id": "dt7", "type": "body", "item": {"tower": "current", "grade": 1}, "price": 9, "currency": "stones", "sold": false, "v2": true},
		{"id": "dtp0", "type": "pack", "pack": {"kind": "tower_any", "size": "2to1", "quality": "rare"}, "v2": {"type": "pack", "unit": "tower", "format": "2to1", "quality": "rare", "gambler": false, "seed": 201}, "price": 5, "currency": "stones", "sold": false},
		{"id": "dtp1", "type": "pack", "pack": {"kind": "tower_any", "size": "3to1", "quality": "epic"}, "v2": {"type": "pack", "unit": "tower", "format": "3to1", "quality": "epic", "gambler": false, "seed": 202}, "price": 9, "currency": "stones", "sold": false},
		{"id": "dtp2", "type": "pack", "pack": {"kind": "tower_any", "size": "4to2", "quality": "legendary"}, "v2": {"type": "pack", "unit": "tower", "format": "4to2", "quality": "legendary", "gambler": false, "seed": 203}, "price": 44, "currency": "stones", "sold": false},
	]
	ms.traveling["neon_dense_tower"] = m_dense_tower

	g.hud.set_panel_collapsed(false, false, false)
	g.hud.select_tab("shop", false)
	g.hud.merchant_panel.show_merchant("neon_dense_rune")
	seed_damage.call()
	g.hud.refresh()
	g.hud.damage_panel.refresh(true)
	await _frames(14)
	await _shot("02_tuccar_run", g.hud.root)

	# Sparse natural merchant shot
	g.hud.merchant_panel.show_merchant("neon_sparse_rune")
	g.hud.refresh()
	await _frames(12)
	await _shot("02b_tuccar_sparse", g.hud.root)

	# 08 Tower Architect + Selected Tower Card
	if not towers.is_empty():
		g.select_tower(towers[0])
	g.hud.merchant_panel.show_merchant("neon_dense_tower")
	g.hud.refresh()
	await _frames(14)
	await _shot("08_kule_mimari", g.hud.root)

	# 07 Run End modal (summary_r8_7_kosu_sonu.png) — verify DamagePanel & HUD overlays stay hidden!
	g.select_tower(null)
	g.hud.set_panel_collapsed(true, false, false)
	g.meta.on_camp_boss(0)
	g.meta.on_camp_boss(1)
	g.wave_state = "fighting"
	g.hud._last_wave_state = "fighting"
	g.wave_state = "lost"
	g.hud._update_live(0.016)
	await _frames(14)
	print("NEON_RUNEND_CHECK run_end=%s damage_panel=%s next_row=%s tower_card=%s" % [
		str(g.hud.run_end.visible), str(g.hud.damage_panel.visible),
		str(g.hud.next_row.visible), str(g.hud.tower_card.visible)])
	await _shot("07_kosu_sonu", g.hud.menu_layer)

	var af := FileAccess.open("%s/boundary_audit_%s.json" % [out, lang], FileAccess.WRITE)
	if af != null: af.store_string(JSON.stringify(audit_log, "\t"))
	Account.reset_shared()
	quit(0)


func _rect_str(c: Control) -> String:
	if c == null or not is_instance_valid(c):
		return "null"
	var r: Rect2 = c.get_global_rect()
	return "(%.0f,%.0f %.0fx%.0f)" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _log_p0_metrics(g) -> void:
	var h = g.hud
	var res_p: Control = h.root.find_child("ResourcesPlaqueV8", true, false)
	var wave_p: Control = h.root.find_child("WavePlaque", true, false)
	var tab_c: Control = h.tabs.get("craft", null)
	var tab_s: Control = h.tabs.get("shop", null)
	var menu_b: Control = h.root.find_child("MenuButton", true, false)
	if res_p != null and wave_p != null and tab_c != null:
		var gap_lc := wave_p.get_global_rect().position.x - res_p.get_global_rect().end.x
		var gap_cr := tab_c.get_global_rect().position.x - wave_p.get_global_rect().end.x
		print("P0_TOP_HUD [%s] res=%s wave=%s tab_c=%s tab_s=%s menu=%s gap_LC=%.1f gap_CR=%.1f" % [
			lang, _rect_str(res_p), _rect_str(wave_p), _rect_str(tab_c), _rect_str(tab_s), _rect_str(menu_b), gap_lc, gap_cr])
	var tc: Control = h.tower_card
	var foot: Control = tc.find_child("TowerFooter", true, false) if tc != null else null
	var d_btn: Control = h.card_ui.details_btn
	var s_btn: Control = h.card_ui.sell_btn
	if tc != null and d_btn != null and s_btn != null:
		var tc_r := tc.get_global_rect()
		var d_r := d_btn.get_global_rect()
		var s_r := s_btn.get_global_rect()
		var bottom_well_y := tc_r.end.y - 24.0
		var bot_clear := bottom_well_y - (maxf(d_r.end.y, s_r.end.y) + 5.0)
		var btn_gap := s_r.position.x - d_r.end.x
		print("P0_BOTTOM_LEFT [%s] card=%s footer=%s details=%s sell=%s btn_gap=%.1f rim_bot_clear=%.1f" % [
			lang, _rect_str(tc), _rect_str(foot), _rect_str(d_btn), _rect_str(s_btn), btn_gap, bot_clear])
	var rp: Control = h.right_panel
	var sc: ScrollContainer = h.craft_ui.inv_scroll
	var art_row: Control = rp.find_child("ArtifactsRow", true, false) if rp != null else null
	if rp != null and sc != null and art_row != null:
		var rp_r := rp.get_global_rect()
		var sc_r := sc.get_global_rect()
		var ar_r := art_row.get_global_rect()
		var rp_well_bot := rp_r.end.y - 24.0
		var art_clear := rp_well_bot - ar_r.end.y
		var sb := sc.get_v_scroll_bar()
		var scroll_max := sb.max_value - sb.page if sb != null else 0.0
		print("P0_RIGHT_INV [%s] panel=%s table=%s scroll=%s artifacts=%s rim_bot_clear=%.1f scroll_max=%.1f" % [
			lang, _rect_str(rp), _rect_str(h.table), _rect_str(sc), _rect_str(art_row), art_clear, scroll_max])


func _verify_p0_stress(g) -> void:
	var h = g.hud
	var vp := root.get_visible_rect().size
	var Audit = preload("res://tools/ui_boundary_audit.gd")
	h.set_process(false)
	# 1) Top HUD max-value & long-label stress test (7-digit mana, 4-digit stones, long boss wave caption)
	var old_mana: int = g.mana
	var old_stones: int = g.stones
	var old_wave_txt: String = h.wave_lbl.text
	g.mana = 9999999
	g.stones = 9999
	h.shown_mana = 9999999
	h.shown_stones = 9999
	h.status.update_counters(9999999.0, 9999.0)
	h.wave_lbl.text = "HARİTA IV · DALGA 20 · KIZIL İMPARATOR" if lang == "tr" else "MAP IV · WAVE 20 · CRIMSON EMPEROR"
	h.status.layout_top_bar(h.root.size.x)
	await _frames(4)
	var top_res: Dictionary = Audit.audit(h.root, vp, "stress_top_max_%s" % lang)
	print("P0_STRESS_TOP [%s] issues=%d res_w=%.0f wave_w=%.0f font=%d" % [
		lang, int(top_res.issue_count), h.status.resources_plaque.size.x, h.status.wave_plaque.size.x, h.wave_lbl.get_theme_font_size("font_size")])
	for iss in top_res.issues:
		print("  STRESS_TOP_ISSUE [%s]: %s" % [lang, str(iss)])
	g.mana = old_mana
	g.stones = old_stones
	h.shown_mana = old_mana
	h.shown_stones = old_stones
	h.wave_lbl.text = old_wave_txt
	h.status.update_counters(float(old_mana), float(old_stones))
	h.status.layout_top_bar(h.root.size.x)
	await _frames(2)

	# 2) Constrained-height RightPanel scroll reachability test (force CraftInventoryScroll to scroll to bottom Artifact slot)
	var sc: ScrollContainer = h.craft_ui.inv_scroll
	var rp: Control = h.right_panel
	var art_row: Control = rp.find_child("ArtifactsRow", true, false) if rp != null else null
	if sc != null and rp != null and art_row != null:
		var old_bot := rp.offset_bottom
		rp.offset_bottom = rp.offset_top + 680.0
		await _frames(4)
		var sb := sc.get_v_scroll_bar()
		var max_v := int(ceilf(sb.max_value)) if sb != null else 0
		sc.scroll_vertical = max_v
		await _frames(4)
		var sc_r: Rect2 = sc.get_global_rect()
		var ar_r: Rect2 = art_row.get_global_rect()
		var tbl: Control = h.table
		var table_r: Rect2 = tbl.get_global_rect()
		var rp_r: Rect2 = rp.get_global_rect()
		var last_reachable: bool = ar_r.end.y <= sc_r.end.y + 2.0 and ar_r.position.y >= sc_r.position.y - 2.0
		var table_fixed: bool = table_r.position.y >= rp_r.position.y + 12.0 and table_r.end.y <= sc_r.position.y + 2.0
		print("P0_STRESS_SCROLL [%s] constrained_h=%.0f sc_h=%.0f max_scroll=%d scroll_v=%d last_art_reachable=%s table_fixed=%s" % [
			lang, rp_r.size.y, sc_r.size.y, max_v, sc.scroll_vertical, str(last_reachable), str(table_fixed)])
		sc.scroll_vertical = 0
		rp.offset_bottom = old_bot
		h._fit_panel()
		await _frames(4)
	h.set_process(true)
