extends SceneTree
## VN3 in-game review shots: a real new run (layout v2, V2 merchants), three body towers with runes near the castle,
## one wave fought, then: the world (body models + rune glow), the HUD damage panel, a selected tower card, the
## "Extra Details" window, a V2 merchant page and an opened V2 pack.
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock …/godot.lock timeout 600 nice -n 10 \
##     gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 \
##     --script res://tools/vn3/vn3_ui_shot.gd -- --out tests/artifacts/vn3_polish/after2
## XDG_DATA_HOME is REQUIRED (guard below): the menu shot writes rolling autosaves and persists settings;
## without the export those land in the player's real user:// data (this actually happened on 19 Kas —
## ten fake autosave rows in the real menu, cleaned afterwards).
## Round 2 additions: a real-window geometry dump (physical window vs logical canvas vs hud.ui_rect — evidence for
## the 1280×720 layout claim), the won die's take button state, a blank DIE ritual frame and a long receipt frame.
## Run at 1600×900 (standard set) and once at 1280×720 (same script) for the small-window geometry evidence.

var out := "tests/artifacts/vn3_ui_shot"
var g


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		if a[i] == "--out": out = a[i + 1]
	# The menu shot writes rolling autosaves and persists settings — refuse to run against the player's real
	# user:// data. The invocation must export XDG_DATA_HOME into the repo's test artifacts (header above);
	# user:// resolves from it at engine startup, so this cannot be redirected later.
	if not OS.get_environment("XDG_DATA_HOME").contains("tests/artifacts"):
		print("VN3_ERROR XDG_DATA_HOME is not pointed at tests/artifacts — this script would write "
			+ "rolling autosaves and settings into the player's real user data. Export it and re-run.")
		quit(1)
		return
	_run.call_deferred()


func _frames(n: int) -> void:
	for _f in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("VN3_SHOT %s" % name)


## Real-window geometry evidence (round 2, review #9): the physical window, the engine's logical canvas after the
## canvas_items/expand stretch, the HUD's own design rect and — per scene — the live control rects, so the
## "bounded panel inside the logical viewport" claim can be checked against a real window, not a SubViewport.
## Every run appends one record to <out>/geometry.json.
func _dump(tag: String, rects: Dictionary = {}) -> void:
	await _frames(3)
	var window: Vector2i = DisplayServer.window_get_size()
	var canvas: Vector2 = root.get_visible_rect().size
	var ui: Rect2 = g.hud.ui_rect()
	var record: Dictionary = {"tag": tag, "window": [window.x, window.y], "canvas_logical": [canvas.x, canvas.y],
		"ui_rect": [ui.size.x, ui.size.y], "rects": {}}
	for key in rects:
		if rects[key] is Control:
			var r: Rect2 = rects[key].get_global_rect()
			record.rects[key] = [r.position.x, r.position.y, r.size.x, r.size.y]
	var path := "%s/geometry.json" % out
	var all: Array = []
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Array: all = parsed
	all.append(record)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "\t"))
	f.close()
	print("VN3_GEOM %s window=%s canvas=%s ui=%s rects=%s" % [tag, str(window), str(canvas), str(ui.size), str(record.rects)])


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(5)
	g = scene
	DirAccess.make_dir_recursive_absolute(out)
	await _dump("boot")
	# The probe reads and restores this value: a poked keep that leaked into runecraft_settings.json once
	# broke the next headless suite's default-5 checks (open_menu can persist the whole settings dict).
	var keep_before: int = int(g.settings.get("autosave_keep", 5))
	g.stones = 4000
	g.mana = 4000
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var towers: Array = []
	var bodies := ["hunter", "bell", "prism"]
	var runes := ["fire3", "electric3", "ice3"]
	for c in cells:
		if towers.size() >= 3: break
		if g.try_build(c):
			var t = g.tower_at_cell(c)
			t.configure_body(bodies[towers.size()], 2 + towers.size())
			t.set_rune(g.rl.parse(runes[towers.size()]))
			towers.append(t)
	print("VN3_SHOT towers ", towers.size())
	g.cam_rig.focus(towers[0].global_position, 6.0)
	g.set_speed(3.0)
	g.start_wave()
	for _i in 600:
		await process_frame
		if g.wave_state == "build": break
	g.set_speed(1.0)
	await _shot("world_bodies")
	g.select_tower(null)
	g.hud.refresh()
	await _shot("damage_panel")
	var best = towers[0]
	for t in towers:
		if float(g.damage_ledger.row(t.tid, "wave").total) > float(g.damage_ledger.row(best.tid, "wave").total): best = t
	g.select_tower(best)
	g.hud.refresh()
	await _shot("tower_card")
	g.hud.tower_details.open(best)
	await _shot("extra_details")
	g.hud.tower_details.close()
	# a V2 merchant joined to the castle, its page open
	var ms = g.merchants
	var made := 0
	for type in ["rune_trader", "gambler"]:
		var id := "vn3shot_%s" % type
		var m: Dictionary = ms._v2_merchant(id, castle)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5 + made
		m.v2 = preload("res://scripts/merchant_offers.gd").identity(rng, type, 2)
		m.archetype = ms.V2_ARCHETYPE[type]
		m.offers = ms._v2_offers(id, m.v2, rng, 0)
		ms.traveling[id] = m
		ms._join(id)
		made += 1
	g.hud.set_panel_collapsed(false, false, false)
	g.hud.select_tab("shop", false)
	g.hud.merchant_panel.show_merchant("vn3shot_rune_trader")
	g.hud.merchant_panel.refresh()
	await _shot("merchant_rune_trader")
	g.hud.merchant_panel.show_merchant("vn3shot_gambler")
	g.hud.merchant_panel.refresh()
	await _shot("merchant_gambler")
	# The header must fit its panel at both window sizes (round 2, review #1): level seat + restock line + pager.
	var header: Control = g.hud.merchant_panel.get_node("MerchantContents/MerchantSelector")
	print("VN3_HEADER min_x=%s contents_x=%s" % [str(header.get_combined_minimum_size().x), str(g.hud.merchant_panel._contents.size.x)])
	await _dump("merchant_gambler", {"header": header, "merchant_contents": g.hud.merchant_panel._contents})
	var pk = ms.traveling["vn3shot_rune_trader"].offers.filter(func(o): return o.type == "pack" and not o.sold)
	if not pk.is_empty() and ms.buy_offer("vn3shot_rune_trader", str(pk[0].id)):
		g.hud.pack_stage.sync()
		await _frames(150)
		await _shot("pack_open")
		ms.confirm_pack([0])                  # settle the escrow: later purchases stay unblocked
		g.hud.pack_stage.sync()
	# QoL round (19 Kas): the all-towers damage report opened from the bottom-left panel
	g.hud.damage_report.open()
	g.hud.damage_report.refresh()
	await _shot("damage_report")
	g.hud.damage_report.close()
	# The gambler die result no longer drops straight into the bag: the same opening ritual carries it.
	var gm: Dictionary = ms.traveling["vn3shot_gambler"]
	var die: Array = gm.offers.filter(func(o): return o.v2.type == "die" and not o.sold)
	if not die.is_empty():
		var won := -1
		for s in 400:
			die[0].v2.seed = s
			var r = preload("res://scripts/merchant_offers.gd").open(g, die[0].v2, gm.v2)
			if r is Array and not r.is_empty():
				won = s
				break
		if won >= 0:
			die[0].v2.seed = won
			if ms.buy_offer("vn3shot_gambler", str(die[0].id)):
				g.hud.pack_stage.sync()
				await _frames(6)
				await _shot("gambler_die_back")
				var wait := 0      # poll on the flip's own clock; never assume the frame rate
				while (not g.hud.pack_stage.keep_button.visible or g.hud.pack_stage.keep_button.disabled) and wait < 400:
					await process_frame
					wait += 1
				await _shot("gambler_die")          # flip landed: single card auto-selected, gold button live
				print("VN3_DIE take_button text='%s' disabled=%s" % [g.hud.pack_stage.keep_button.text, str(g.hud.pack_stage.keep_button.disabled)])
				g.hud.pack_stage.keep_button.pressed.emit()   # the real UI path delivers the escrow
				g.hud.pack_stage.sync()
	# Round 2 (review #8): a blank DIE gets its own frame — the die's stone face cracks, "Zar boş çıktı."
	if not die.is_empty():
		var blank_die_seed := -1
		for s in 400:
			die[0].v2.seed = s
			var r = preload("res://scripts/merchant_offers.gd").open(g, die[0].v2, gm.v2)
			if r is Array and r.is_empty():
				blank_die_seed = s
				break
		if blank_die_seed >= 0:
			die[0].v2.seed = blank_die_seed
			die[0].sold = false              # shot-only state: re-arm the same die offer for the blank frame
			if ms.buy_offer("vn3shot_gambler", str(die[0].id)):
				g.hud.pack_stage.sync()
				var blank_wait := 0           # the result line lands after the crack + settle beat
				while g.hud.pack_stage.blank_continue.disabled and blank_wait < 400:
					await process_frame
					blank_wait += 1
				await _frames(20)
				await _shot("gambler_blank_die")
				g.hud.pack_stage._close_blank()
	# A blank bet also opens as a ritual (dust, one Continue) — payment kept, nothing delivered.
	var bet: Array = gm.offers.filter(func(o): return o.v2.type == "pack" and not o.sold)
	if not bet.is_empty():
		var blank_seed := -1
		for s in 400:
			bet[0].v2.seed = s
			var r = preload("res://scripts/merchant_offers.gd").open(g, bet[0].v2, gm.v2)
			if r is Array and r.is_empty():
				blank_seed = s
				break
		if blank_seed >= 0:
			bet[0].v2.seed = blank_seed
			if ms.buy_offer("vn3shot_gambler", str(bet[0].id)):
				g.hud.pack_stage.sync()
				await _frames(80)
				await _shot("gambler_blank")
				g.hud.pack_stage._close_blank()
	# Craft sockets carry their rune's grade light (no right-click needed to read grades).
	var crafted: Dictionary = g.rl.parse("fire3{burn:[ice2:chill]}")
	if g.store.put(crafted):
		g.craft_set_base(g.inventory.find(crafted))
		g.hud.set_panel_collapsed(false, false, false)
		g.hud.select_tab("craft", false)
		g.hud.refresh()
		await _frames(20)
		await _shot("craft_grade_sockets")
		g.craft_clear()
	# A real receipt: the story block in its own style, the outcome line apart, ONE gold Continue.
	# Round 2: the long variant (35 outcome lines) + a geometry dump with the right panel open — in a real
	# window the decision panel must stay inside the free screen and overlap nothing.
	var poi_ids: Array = g.map.pois.filter(func(p): return p.kind in ["caravan", "runestone", "cave"])
	if not poi_ids.is_empty():
		g.structures._open({"mode": "receipt", "poi": str(poi_ids[0].id),
			"lines": ["+480 mana", "+3 mana taşı"], "story": preload("res://ui/i18n.gd").t("story_seraph_loss_0"),
			"rewards": [{"kind": "mana", "amount": 480}, {"kind": "stones", "amount": 3}]})
		await _frames(20)
		await _shot("structure_receipt")
		await _dump("receipt", {"decision_panel": g.hud.structure_decision.panel, "right_panel": g.hud.right_panel})
		g.structures._close()
		var long_lines: Array = Array((preload("res://ui/i18n.gd").t("structure_line_caravan") + "\n").repeat(35).split("\n"))
		g.structures._open({"mode": "receipt", "poi": str(poi_ids[0].id), "lines": long_lines,
			"story": preload("res://ui/i18n.gd").t("story_seraph_loss_1")})
		await _frames(20)
		await _shot("structure_receipt_long")
		var bar: VScrollBar = g.hud.structure_decision.option_scroll.get_v_scroll_bar()
		print("VN3_RECEIPT panel=%s scroll_max=%s page=%s" % [str(g.hud.structure_decision.panel.get_global_rect()), str(bar.max_value), str(bar.page)])
		await _dump("receipt_long", {"decision_panel": g.hud.structure_decision.panel, "right_panel": g.hud.right_panel,
			"confirm": g.hud.structure_decision.confirm_button})
		g.structures._close()
		await _frames(6)      # the coalesced HUD refresh hides the decision modal on a later frame
	# The menu hugs a full autosave list (round 2, review #4): ten rolling rows with Quit and the help line
	# inside the modal. Safe only because the GPU run exports XDG_DATA_HOME under tests/artifacts
	# (like tests/rendered.sh) — these files never touch the real user data. The keep value is restored and
	# persisted afterwards: open_menu can flush the whole settings dict (panel collapse persists), and a
	# leaked keep = 10 once made the next headless suite's default-5 checks fail. (Round 3: the second
	# `var keep_before` here was a duplicate of the one read at the top of _run and broke the script's
	# parse — the value captured before any menu poke is the honest one to restore.)
	g.settings["autosave_keep"] = 10
	for w in range(1, 11):
		g.wave = w
		g.saves.autosave(true)
	g.hud.open_menu()
	await _frames(30)
	await _shot("menu_autosaves")
	var menu_scroll: ScrollContainer = g.hud.menu_modal.get_child(0)
	print("VN3_MENU modal=%s scroll_max=%s page=%s" % [str(g.hud.menu_modal.get_global_rect()),
		str(menu_scroll.get_v_scroll_bar().max_value), str(menu_scroll.get_v_scroll_bar().page)])
	await _dump("menu_autosaves", {"menu_modal": g.hud.menu_modal, "autosave_box": g.hud.autosave_box})
	g.hud.close_menu()
	g.apply_setting("autosave_keep", keep_before)      # leave the test settings exactly as found
	quit(0)
