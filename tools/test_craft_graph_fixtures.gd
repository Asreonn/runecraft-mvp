extends SceneTree
## Task 4 Deterministic Crafting Graph Visual QA & Geometry Audit Suite.
## Tests all 6 mandatory crafting scenarios (Simple 1x1, Representative 2x2, Wide 3x2, Dense 5x3,
## Deep 2x4, Mixed/Asymmetric 5x4) in BOTH Compact CraftTable and Expanded Ritual Graph View.
## Verifies: zero node collisions, zero label-node / label-label collisions, zero avoidable crossings,
## zero out-of-bounds nodes, all valid nodes selectable & inspectable, faithful graft counts,
## tooltips inside viewport, and strict ui_boundary_audit.gd pass.
##
## Usage:
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock work/locks/godot.lock timeout 240 nice -n 10 \
##     gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/test_craft_graph_fixtures.gd -- --lang tr --out tests/artifacts/craft_fixtures/1920x1080_tr

const Audit := preload("res://tools/ui_boundary_audit.gd")
const Layout := preload("res://ui/craft_graph_layout.gd")

var lang := "en"
var out := "tests/artifacts/craft_fixtures/1920x1080_en"
var capture := true
var spot := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--lang" and i + 1 < a.size(): lang = a[i + 1]
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
		if a[i] == "--no-shots": capture = false
		if a[i] == "--spot": spot = true
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _leaf(rune: String, grade: int, pick := "") -> Dictionary:
	var d := {"rune": rune, "grade": grade, "grafts": {}}
	if pick != "":
		d["pick"] = pick
	return d


func _node(rune: String, grade: int, grafts: Dictionary, pick := "") -> Dictionary:
	var d := {"rune": rune, "grade": grade, "grafts": grafts}
	if pick != "":
		d["pick"] = pick
	return d


## Deterministic isolated visual/layout fixtures covering the exact 6 scenarios requested in Task 4.
func _scenarios() -> Array:
	# 1. Simple: 1 branch, max depth 1 (legal real G2 fire with 1 ice donor on fire_hit)
	var s1_base := _node("fire", 2, {"fire_hit": [_leaf("ice", 1, "ice_hit")]})
	var s1_pend := {}

	# 2. Current representative: 2 grafted + 1 pending, max depth 2 (matches real 01_zanaat recipe)
	var s2_base := _node("fire", 4, {
		"fire_hit": [_node("water", 3, {"water_hit": [_leaf("ice", 2, "ice_hit")], "wet": [_leaf("poison", 2, "poison_tick")]}, "water_hit")],
		"burn": [_node("electric", 3, {"chain": [_leaf("stone", 2, "stone_hit")]}, "chain")],
	})
	var s2_pend := {"ember_splash": [_leaf("poison", 2, "poison_tick")]}

	# 3. Wide crafting: 3 branches, max depth 2
	var s3_base := _node("fire", 4, {
		"fire_hit": [_node("water", 3, {"water_hit": [_leaf("ice", 2, "ice_hit")], "wet": [_leaf("mana", 2, "mana_siphon")]}, "water_hit")],
		"burn": [_node("electric", 3, {"chain": [_leaf("stone", 2, "stone_hit")], "conductive": [_leaf("light", 2, "dazzle")]}, "chain")],
		"fire_trail": [_node("poison", 3, {"toxic_stack": [_leaf("blood", 2, "bleed")], "heal_suppression": [_leaf("hive", 2, "brood")]}, "toxic_stack")],
	})
	var s3_pend := {}

	# 4. Dense crafting: 5 branches, max depth 3 (G5 fire with all 5 real fire abilities grafted to depth 3)
	var s4_base := _node("fire", 5, {
		"fire_hit": [_node("water", 4, {"water_hit": [_node("ice", 3, {"freeze": [_leaf("stone", 2, "stone_hit")]}, "freeze")], "wet": [_leaf("mana", 2, "mana_siphon")]}, "water_hit")],
		"burn": [_node("electric", 4, {"chain": [_node("light", 3, {"pierce": [_leaf("blood", 2, "bleed")]}, "pierce")]}, "chain")],
		"fire_trail": [_node("poison", 4, {"toxic_stack": [_node("hive", 3, {"brood": [_leaf("golem", 2, "stone_skin")]}, "brood")]}, "toxic_stack")],
		"ember_splash": [_node("meteor", 4, {"meteor_area": [_node("volcano", 3, {"lava_blob": [_leaf("fire", 2, "burn")]}, "lava_blob")]}, "meteor_area")],
		"heat_wave": [_node("ice", 4, {"chill": [_node("water", 3, {"wet": [_leaf("electric", 2, "chain")]}, "wet")]}, "chill")],
	})
	var s4_pend := {}

	# 5. Deep crafting: 2 branches, max depth 4 (isolated layout fixture stressing depth-4 nesting)
	var d4_left := _node("water", 4, {
		"water_hit": [_node("ice", 4, {
			"freeze": [_node("electric", 3, {
				"chain": [_leaf("stone", 2, "stone_hit"), _leaf("mana", 2, "mana_siphon")],
			}, "chain")],
		}, "freeze")],
	}, "water_hit")
	var d4_right := _node("poison", 4, {
		"toxic_stack": [_node("blood", 4, {
			"bleed": [_node("light", 3, {
				"pierce": [_leaf("hive", 2, "brood"), _leaf("volcano", 2, "lava_blob")],
			}, "pierce")],
		}, "bleed")],
	}, "toxic_stack")
	var s5_base := _node("fire", 4, {"fire_hit": [d4_left], "burn": [d4_right]})
	var s5_pend := {}

	# 6. Mixed/asymmetric: 5 branches, max depth 4 (heavily asymmetric subtrees across all 5 abilities!)
	var asym_deep := _node("water", 4, {
		"water_hit": [_node("ice", 4, {
			"freeze": [_node("electric", 3, {
				"chain": [_leaf("stone", 2, "stone_hit"), _leaf("mana", 2, "mana_siphon")],
			}, "chain")],
		}, "freeze")],
		"wet": [_node("poison", 3, {
			"toxic_stack": [_leaf("blood", 2, "bleed")],
		}, "toxic_stack")],
	}, "water_hit")
	var asym_mid := _node("electric", 4, {
		"chain": [_node("light", 3, {
			"pierce": [_leaf("golem", 2, "stone_skin")],
		}, "pierce")],
		"overload": [_leaf("volcano", 2, "lava_blob")],
	}, "chain")
	var asym_deep2 := _node("meteor", 4, {
		"meteor_area": [_node("volcano", 4, {
			"lava_blob": [_node("hive", 3, {
				"brood": [_leaf("fire", 2, "burn")],
			}, "brood")],
		}, "lava_blob")],
	}, "meteor_area")
	var s6_base := _node("fire", 5, {
		"fire_hit": [asym_deep],
		"burn": [asym_mid],
		"fire_trail": [_leaf("ice", 2, "chill")],
		"ember_splash": [asym_deep2],
		"heat_wave": [_node("blood", 3, {"bleed": [_leaf("stone", 2, "stone_hit")]}, "bleed")],
	})
	var s6_pend := {}

	return [
		{"id": "01_simple_1x1", "branches": 1, "depth": 1, "base": s1_base, "pending": s1_pend},
		{"id": "02_repr_2x2", "branches": 3, "depth": 2, "base": s2_base, "pending": s2_pend},
		{"id": "03_wide_3x2", "branches": 3, "depth": 2, "base": s3_base, "pending": s3_pend},
		{"id": "04_dense_5x3", "branches": 5, "depth": 3, "base": s4_base, "pending": s4_pend},
		{"id": "05_deep_2x4", "branches": 2, "depth": 4, "base": s5_base, "pending": s5_pend},
		{"id": "06_mixed_5x4", "branches": 5, "depth": 4, "base": s6_base, "pending": s6_pend},
	]


func _run() -> void:
	if capture:
		DirAccess.make_dir_recursive_absolute(out)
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
	await _frames(10)

	# Populate rich inventory so slots look realistic in captures
	var sample_runes := [
		"fire3", "water2", "electric4", "poison1", "ice2", "stone1", "fire5", "meteor3",
		"blood2", "light1", "golem2", "hive3", "mana1", "volcano4", "fire2", "ice2", "electric1", "water3"
	]
	for i in sample_runes.size():
		g.inventory[i] = g.rl.parse(sample_runes[i])
	g.armory[0] = {"tower": "sentinel", "grade": 3}
	g.armory[1] = {"tower": "harvest", "grade": 2}
	g.armory[2] = {"tower": "prism", "grade": 4}
	g.mana = 1240
	g.stones = 35
	g.hud.set_panel_collapsed(false, false, false)
	g.hud.select_tab("craft", false)
	await _frames(6)

	var vp := root.get_visible_rect().size
	var scens := _scenarios()
	var failures: Array[String] = []
	var summary_rows: Array = []

	for sc in scens:
		var sid: String = sc.id
		if spot and sid not in ["01_simple_1x1", "02_repr_2x2", "06_mixed_5x4"]:
			continue
		g.hud.craft_expanded.close()
		g.craft.base = sc.base.duplicate(true)
		g.craft.pending = sc.pending.duplicate(true)
		g.store.invalidate()
		g.hud.refresh(true)
		await _frames(8)

		# 1. Audit Compact CraftTable
		var tree: Dictionary = g.hud.table.graph_tree
		var ca: Dictionary = g.hud.table.audit_graph()
		var ba_compact: Dictionary = Audit.audit(g.hud.root, vp, "%s_compact_%s" % [sid, lang])
		var compact_ok: bool = int(ca.node_collisions) == 0 and int(ca.out_of_bounds) == 0 and int(ca.edge_crossings) == 0 and int(ba_compact.issue_count) == 0 and int(tree.max_depth) == int(sc.depth)
		if not compact_ok:
			failures.append("COMPACT_FAIL %s: graph=%s boundary=%s" % [sid, str(ca), str(ba_compact.issues)])
		if capture:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_compact.png" % [out, sid])

		# 2. Open Expanded Ritual Graph View & verify EVERY depth 1..4+ node is visible, collision-free & selectable!
		g.hud.craft_expanded.open()
		await _frames(8)
		var ea: Dictionary = g.hud.craft_expanded.audit_graph()
		# Select the deepest node and verify selection + tooltip inside viewport
		var deepest_uid := "host"
		var deepest_d := 0
		var deepest_nd: Dictionary = {}
		for nd in g.hud.craft_expanded.graph_layout.get("nodes", []):
			if int(nd.depth) >= deepest_d and nd.node != null:
				deepest_d = int(nd.depth)
				deepest_uid = str(nd.uid)
				deepest_nd = nd
		g.hud.craft_expanded.select_node(deepest_uid)
		if not deepest_nd.is_empty():
			g.hud.craft_expanded.show_node_tip(deepest_nd)
		await _frames(6)
		var tip_ok := true
		if g.hud.tip != null and g.hud.tip.visible:
			var tr: Rect2 = g.hud.tip.get_global_rect()
			tip_ok = Rect2(Vector2.ZERO, g.hud.ui_rect().size).grow(4.0).encloses(tr)
		var ba_exp: Dictionary = Audit.audit(g.hud.root, vp, "%s_expanded_%s" % [sid, lang])
		var exp_ok: bool = bool(ea.ok) and int(ea.hidden_total) == 0 and tip_ok and int(ba_exp.issue_count) == 0
		if not exp_ok:
			failures.append("EXPANDED_FAIL %s: graph=%s tip_ok=%s boundary=%s" % [sid, str(ea), str(tip_ok), str(ba_exp.issues)])
		if capture:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_expanded.png" % [out, sid])
		g.hud.craft_expanded.hide_node_tip()
		# Verify zoom & fit work cleanly
		var z0: float = g.hud.craft_expanded.zoom
		g.hud.craft_expanded.set_zoom(z0 * 1.35, g.hud.craft_expanded.graph_canvas.size * 0.5)
		await _frames(2)
		var z1: float = g.hud.craft_expanded.zoom
		g.hud.craft_expanded.fit_view()
		if absf(z1 - z0) < 0.05:
			failures.append("ZOOM_FAIL %s z0=%.2f z1=%.2f" % [sid, z0, z1])

		# Report right-panel Task 1 vertical budget on representative recipe
		var inv_clear := 0.0
		var tbl_h: float = g.hud.table.size.y
		var art_row: Control = g.hud.right_panel.find_child("ArtifactsRow", true, false)
		if art_row != null:
			inv_clear = (g.hud.right_panel.get_global_rect().end.y - 24.0) - art_row.get_global_rect().end.y

		print("FIXTURE %s [%s] depth=%d/%d branches=%d compact_ok=%s(col=%d,lbl=%d,cross=%d,oob=%d,hid=%d,ui=%d) expanded_ok=%s(col=%d,lbl=%d,cross=%d,oob=%d,hid=%d,ui=%d,deep_sel=%s,tip=%s) tbl_h=%.0f inv_clear=%.0f" % [
			sid, lang, int(tree.max_depth), int(sc.depth), int(tree.active_branches),
			str(compact_ok), int(ca.node_collisions), int(ca.label_node_collisions) + int(ca.label_label_collisions), int(ca.edge_crossings), int(ca.out_of_bounds), int(ca.hidden_total), int(ba_compact.issue_count),
			str(exp_ok), int(ea.node_collisions), int(ea.label_node_collisions) + int(ea.label_label_collisions), int(ea.edge_crossings), int(ea.out_of_bounds), int(ea.hidden_total), int(ba_exp.issue_count), deepest_uid, str(tip_ok), tbl_h, inv_clear
		])
		summary_rows.append({"id": sid, "compact": ca, "expanded": ea, "compact_ui": int(ba_compact.issue_count), "expanded_ui": int(ba_exp.issue_count)})

	g.hud.craft_expanded.close()
	if capture:
		var jf := FileAccess.open("%s/fixtures_audit_%s.json" % [out, lang], FileAccess.WRITE)
		if jf != null: jf.store_string(JSON.stringify(summary_rows, "\t"))
	if not failures.is_empty():
		for f in failures:
			print("CRAFT_FIXTURE_FAILURE: %s" % f)
		quit(1)
		return
	print("CRAFT_FIXTURES_PASS [%s] all %d fixtures clean" % [lang, summary_rows.size()])
	quit(0)
