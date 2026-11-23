extends SceneTree
## Captures ONE real rendered 1920x1080 gameplay screenshot showcasing the updated inventory icon scale
## (~10% tighter breathing room inside octagonal wells) and centralized G1-G5 grade-tiered slot backdrops
## for both Rune and Tower inventory slots (plus empty/locked neutral slots and one selected G5 slot).

const Audit := preload("res://tools/ui_boundary_audit.gd")

var out := "tests/artifacts/inventory_grades/inventory_grades_1920x1080.png"
var lang := "en"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
		if a[i] == "--lang" and i + 1 < a.size(): lang = a[i + 1]
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var T = load("res://ui/i18n.gd")
	T.load_lang(lang)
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
	await _frames(8)

	# Build a few live towers so the playfield and bottom-left tower card feel authentic
	g.stones = 200
	g.mana = 1240
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var built: Array = []
	for spec in [["hunter", 3, "fire4"], ["bell", 4, "electric3"], ["prism", 2, "ice3"]]:
		for c in cells:
			if g.try_build(c):
				var tw = g.tower_at_cell(c)
				tw.configure_body(str(spec[0]), int(spec[1]))
				tw.set_rune(g.rl.parse(str(spec[2])))
				built.append(tw)
				break
	if not built.is_empty():
		g.cam_rig.focus(built[0].global_position, 10.0)
		g.cam_rig.snap_now()
		g.select_tower(built[0])

	# Representative multi-grade Rune inventory:
	# Row 1 (cols 0..4): clear G1 -> G5 progression across fire/water/electric/poison/ice + cols 5..7 G5 showcase across families
	# Row 2 (cols 8..15): varied G1..G5 across remaining families (stone, blood, light, meteor, volcano, golem, hive, mana)
	# Row 3: 2 filled + 6 neutral empty slots so empty slots stay clearly neutral
	g.inventory.fill(null)
	var sample_runes := [
		"fire1", "fire2", "fire3", "fire4", "fire5", "water5", "electric5", "ice5",
		"stone1", "blood2", "light3", "volcano4", "meteor5", "golem2", "hive3", "mana4",
		"poison1", "poison4",
	]
	for i in sample_runes.size():
		g.inventory[i] = g.rl.parse(sample_runes[i])

	# Representative multi-grade + multi-rarity Tower inventory (G1..G5 clearly distinguishable alongside separate rarity collars!):
	#   sentinel (common) G1, hunter (uncommon) G2, prism (rare) G3, bell (epic) G4, executioner (legendary) G5,
	#   plus cross-mix: sentinel (common) G4 & harvest (uncommon) G5 to prove rarity and grade stay cleanly separate!
	g.armory.fill(null)
	var sample_towers := [
		{"tower": "sentinel", "grade": 1},
		{"tower": "hunter", "grade": 2},
		{"tower": "prism", "grade": 3},
		{"tower": "bell", "grade": 4},
		{"tower": "executioner", "grade": 5},
		{"tower": "sentinel", "grade": 4},
		{"tower": "harvest", "grade": 5},
	]
	for i in sample_towers.size():
		g.armory[i] = sample_towers[i]

	if g.artifacts != null:
		for aid in ["C01", "R01"]:
			if g.artifacts.data().artifacts.has(aid) and not g.artifacts.has(aid):
				g.artifacts.add(aid)

	# Representative multi-grade crafting recipe on the craft table (showcasing G2/G3/G4/G5 + empty '+' + locked G5!)
	g.craft.base = {"rune": "fire", "grade": 4, "grafts": {
		"fire_hit": [{"rune": "water", "grade": 5, "grafts": {"water_hit": [{"rune": "ice", "grade": 3, "grafts": {}}]}}],
		"burn": [{"rune": "electric", "grade": 4, "grafts": {}}],
	}}
	g.craft.pending = {"ember_splash": [{"rune": "poison", "grade": 2, "grafts": {}}]}
	g.store.invalidate()
	g.store.invalidate_armory()

	g.hud.set_panel_collapsed(false, false, false)
	g.hud.select_tab("craft", false)
	# Highlight one G5 rune slot (index 4 = fire5) to confirm selected state stands out clearly on G5 gold!
	g.hud.sel_inv = 4
	g.hud.refresh(true)
	await _frames(12)

	var vp := root.get_visible_rect().size
	var ba: Dictionary = Audit.audit(g.hud.root, vp, "inventory_grades_%s" % lang)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("INV_GRADES_SHOT %s issues=%d" % [out, int(ba.issue_count)])
	for iss in ba.issues:
		print("  ISSUE: %s" % str(iss))
	quit(0 if int(ba.issue_count) == 0 else 1)
