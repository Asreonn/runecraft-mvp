extends SceneTree
## Captures all 12 GPU screenshots for Playtest 9 Dec UI overhaul (D1-D12, H1-H25)
## into tests/artifacts/playtest_1209/ui/ at 1920x1080 in TR.

const T := preload("res://ui/i18n.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const V3Transition := preload("res://ui/v3_transition.gd")
const MetaMenu := preload("res://ui/meta_menu.gd")
const ScaleAudit := preload("res://tools/ui_scale_audit.gd")

var out_dir := "res://tests/artifacts/playtest_1209/ui"
var scene: Node
var game: Node


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func():
		print("CAPTURE_TIMEOUT")
		quit(1))
	_run.call_deferred()


func _shot(fname: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var full := ProjectSettings.globalize_path(out_dir.path_join(fname))
	var err := img.save_png(full)
	print("SHOT %s ok=%s size=%s" % [fname, err == OK, img.get_size()])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	T.load_lang("tr")
	# Load v3 game with normal Run v3 starting unlocks (4 runes -> full 98x134 cards + chests + exchange visible)
	var GameScript := load("res://scripts/game.gd")
	GameScript.new_runs_v3 = true
	GameScript.new_runs_all_unlocked = false
	var packed: PackedScene = load("res://main.tscn")
	scene = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	game = scene
	# Ensure TR locale on live HUD
	if str(game.settings.get("lang", "en")) != "tr":
		game.settings["lang"] = "tr"
		game.rl.set_locale("res://scripts/locale/tr.json")
		T.load_lang("tr")
		game.hud.queue_free()
		await process_frame
		game.hud = load("res://ui/hud.gd").new()
		game.add_child(game.hud)
		game.hud.setup(game)
	game.paused = false
	game.countdown = 99.0
	game.mana = 1200.0
	game.stones = 65
	# Dismiss Run v3 opening relic offer without picking V3S_TRADER so normal capacity (8) & open-trade prices show
	if game.structures.is_open():
		game.structures._close()
	game.merchants.v3_on_map_start(2)
	game.hud.refresh()
	await create_timer(0.35).timeout

	# 01: Top bar (D1 + D2) with DoubleWave naturally visible
	game.hud.select_tab("craft", false, true)
	game.hud.refresh()
	game.hud.status._layout_wave_buttons()
	await _shot("01_top_bar.png")
	game.paused = true

	# 02: Merchant Castle page (D3, D4, D5)
	game.hud.select_tab("shop", false, true)
	game.hud.merchant_panel.merchant_id = "castle"
	game.hud.merchant_panel._v3_sig = ""
	game.hud.merchant_panel.refresh()
	await _shot("02_merchant_castle.png")

	# 05: Tower tooltip card (D6) on hover
	var stall_grid: Node = game.hud.merchant_panel._v3_box.find_child("V3StallGrid", true, false)
	if stall_grid != null and stall_grid.get_child_count() > 0:
		var first_card: Control = stall_grid.get_child(0)
		var item: Dictionary = first_card.get("item") if first_card.get("item") is Dictionary and not (first_card.get("item") as Dictionary).is_empty() else {"tower": "piercer", "grade": 2}
		game.hud.tips.show_body_tip(item, first_card)
	else:
		game.hud.tips.show_body_tip({"tower": "piercer", "grade": 2}, game.hud.right_panel)
	await _shot("05_tower_tooltip_card.png")
	game.hud.tips.close_all()

	# 03: Travelling merchant page (D4)
	var mids: Array = game.hud.merchant_panel.merchant_ids()
	if mids.size() > 1:
		game.hud.merchant_panel.merchant_id = str(mids[1])
		game.hud.merchant_panel._v3_sig = ""
		game.hud.merchant_panel.refresh()
	await _shot("03_merchant_travel.png")

	# 04: Castle Stall in-place replace mode (D4)
	game.hud.merchant_panel.merchant_id = "castle"
	game.hud.merchant_panel._v3_replace_pending = {"mid": str(mids[1]) if mids.size() > 1 else "smith", "idx": 0, "price": 14, "item": {"tower": "prism", "grade": 2}, "name": "Prizma G2"}
	game.hud.merchant_panel._v3_sig = ""
	game.hud.merchant_panel.refresh()
	await _shot("04_merchant_replace.png")
	game.hud.merchant_panel._v3_replace_pending = {}
	game.hud.merchant_panel._v3_sig = ""
	game.hud.merchant_panel.refresh()

	# 06: Event panel - Lonca Teklifi (D7)
	game.hud.set_panel_collapsed(true, false, false)
	if game.get("events") != null:
		if not ("guild_offer" in game.events.pending()):
			game.events._pending.append("guild_offer")
		game.structures.open_event("guild_offer")
		game.hud.refresh()
	await create_timer(0.25).timeout
	await _shot("06_event_guild.png")
	game.structures._close()
	game.hud.refresh()

	# 07: Event panel - Rün Ustası with Rune Badge (D7)
	if game.get("events") != null:
		if not ("rune_master" in game.events.pending()):
			game.events._pending.append("rune_master")
		game.structures.open_event("rune_master")
		game.hud.refresh()
	await create_timer(0.25).timeout
	await _shot("07_event_runesmith.png")
	game.structures._close()
	game.hud.refresh()

	# 08: Seal panel (D8) + Alt keyword tooltip open
	game.structures.open_seal()
	game.hud.refresh()
	await create_timer(0.25).timeout
	var sd: Node = game.hud.structure_decision
	var rt_list: Array = sd.find_children("*", "RichTextLabel", true, false)
	var owner_ctrl: Control = rt_list[0] if not rt_list.is_empty() else sd.panel
	game.hud.tips.set_alt(true)
	game.hud.tips._open_hovered_meta(owner_ctrl, "kw:tier", -1)
	await _shot("08_seal_alt_keyword.png")
	game.hud.tips.set_alt(false)
	game.hud.tips.close_all()
	game.structures._close()
	game.hud.refresh()

	# 09: Damage breakdown + Extra Details (D9)
	# Place a Piercer tower with Poison G3 rune and record real damage + artifact trail child
	var cell: Vector2i = Vector2i(-1, -1)
	for c in game.wb.buildable.keys():
		if game.cell_visible(c) and game.merchants.at_cell(c) == "":
			cell = c
			break
	if cell != Vector2i(-1, -1):
		var t = game.place_tower(cell, 0)
		if t != null:
			t.configure_body("piercer", 2)
			t.rune = {"rune": "poison", "grade": 3, "grafts": {}}
			game.damage_ledger.record(t.tid, 2450.0, 2450.0, "poison", {"src": "rune", "intent_uid": "r.poison3.poison"})
			game.damage_ledger.record(t.tid, 680.0, 680.0, "poison", {"src": "artifact", "intent_uid": "r.poison3.poison.v3_trail"})
			game.damage_ledger.record(t.tid, 420.0, 420.0, "physical", {"src": "body", "intent_uid": "body.pierce"})
			game.damage_ledger.cc(t.tid, "slow", 4.5, "r.poison3.poison")
			game.hud.set_damage_open(true)
			game.hud.damage_panel.refresh()
			game.hud.tower_details.open(t)
			game.hud.tower_details.refresh()
	await create_timer(0.25).timeout
	await _shot("09_damage_breakdown.png")
	game.hud.tower_details.close()
	game.hud.set_damage_open(false)

	# 10: Unified loading screen mid-load (D10)
	var tr_layer := CanvasLayer.new()
	tr_layer.layer = 200
	root.add_child(tr_layer)
	var tr_ui = V3Transition.new()
	tr_layer.add_child(tr_ui)
	tr_ui.open(2, {"tier_add": 1, "mods": ["fast_swarm", "shield_escort"]}, RunV3.biome_def("mountain"))
	tr_ui.set_map(game.map)
	tr_ui.set_progress(0.58, T.t("v3_loading_stage_terrain"))
	for _k in 8:
		tr_ui._process(0.05)
	await _shot("10_loading_mid.png")
	if is_instance_valid(tr_layer):
		tr_layer.queue_free()
	await process_frame

	# UI scale audit check on HUD root
	var findings: Array = ScaleAudit.audit(game.hud.root)
	print("SCALE_AUDIT_FINDINGS=%d" % findings.size())
	for f in findings:
		print("  SCALE_AUDIT: " + str(f))

	# 11 & 12: Main menu in v3 mode over two different v3 strip map seeds/biomes (D11 + D12)
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	var menu := MetaMenu.new()
	menu.autostart = false
	menu.lang_override = "tr"
	root.add_child(menu)
	await create_timer(0.45).timeout
	var bdrop: Node = null
	for ch in menu.get_children():
		if ch.has_method("rebuild"):
			bdrop = ch
			break
	if bdrop != null:
		bdrop.rebuild(120901, "mountain")
	await create_timer(0.25).timeout
	await _shot("11_menu_backdrop_seed1.png")

	if bdrop != null:
		bdrop.rebuild(440917, "volcano")
	await create_timer(0.25).timeout
	await _shot("12_menu_backdrop_seed2.png")

	menu.queue_free()
	await process_frame
	print("CAPTURE_DONE")
	quit(0)
