extends SceneTree
## Round-4 visual evidence for the Extra Details control sections: the LIVE ledger's real field shapes
## (main project damage audit C1–C4/A1 — `cc` {kind: {count, seconds}}, `cc_by_rune` {family: {kind: count}},
## always-filled `by_rune`/`by_node`) are injected into a real running game's ledger — this copy's combat.gd
## does not record them yet, the writers arrive with the merge — then the window opens and two frames are
## captured: the full control breakdown and the pure-support shape (zero damage, Marker credit only).
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" flock …/godot.lock timeout 600 nice -n 10 \
##     gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 \
##     --script res://tools/vn3/cc_details_shot.gd -- --out tests/artifacts/vn3_polish/cc_sections
## XDG_DATA_HOME is REQUIRED (guard below): no shot tool may ever run against the player's real user:// data.

var out := "tests/artifacts/vn3_polish/cc_sections"
var g


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		if a[i] == "--out": out = a[i + 1]
	if not OS.get_environment("XDG_DATA_HOME").contains("tests/artifacts"):
		print("CCSHOT_ERROR XDG_DATA_HOME is not pointed at tests/artifacts — refusing to run against "
			+ "the player's real user data. Export it and re-run.")
		quit(1)
		return
	_run.call_deferred()


func _frames(n: int) -> void:
	for _f in n:
		await process_frame


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(5)
	g = scene
	DirAccess.make_dir_recursive_absolute(out)
	g.stones = 4000
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var tower = null
	for c in cells:
		if g.try_build(c):
			tower = g.tower_at_cell(c)
			break
	tower.configure_body("hunter", 3)
	tower.set_rune(g.rl.parse("ice3"))
	# synthetic, upstream-shaped ledger content (the merge brings the real writers; these are the kinds
	# combat.gd actually records — slow/freeze/stun/conductive plus the instant push)
	g.damage_ledger.record(tower.tid, 620.0, 540.0, "ice", {"src": "rune", "intent_uid": "r.ice3.frost_nova"})
	g.damage_ledger.record(tower.tid, 310.0, 290.0, "electric", {"src": "rune", "intent_uid": "r.electric5.chain"})
	g.damage_ledger.kill(tower.tid)
	var row: Dictionary = g.damage_ledger.row(tower.tid, "wave")
	row.cc = {"slow": {"count": 2360, "seconds": 1842.5}, "freeze": {"count": 71, "seconds": 53.0},
		"stun": {"count": 9, "seconds": 12.5}, "conductive": {"count": 33, "seconds": 41.0},
		"push": {"count": 6, "seconds": 0.0}}
	row.cc_by_rune = {"ice": {"slow": 2360, "freeze": 71}, "electric": {"conductive": 33, "stun": 9}}
	row.by_ability = {"r.ice3.frost_nova": 510.0, "r.electric5.chain": 280.0}
	g.hud.tower_details.open(tower)
	await _frames(20)
	_dump("cc_details")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/cc_details.png" % out)
	print("CCSHOT cc_details")
	# the pure-support shape: zero damage of its own, only Marker credit — the old UI hid this behind
	# a blanket "no damage" line; the support section must now show alone.
	g.damage_ledger.start_wave(1)
	g.damage_ledger.support(tower.tid, 480.0)
	g.hud.tower_details.set_scope("wave")
	await _frames(20)
	_dump("cc_support")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/cc_support.png" % out)
	print("CCSHOT cc_support")
	quit(0)


## In-engine structural evidence (the pattern of round 2/3's geometry dumps): the card's real rect against
## the HUD design rect, and every label text inside the card — the sections, their rows and counts, checked
## against the frame instead of guessed from pixels.
func _dump(tag: String) -> void:
	var d = g.hud.tower_details
	var card: PanelContainer = d.card
	var labels: Array = []
	_collect(card, labels)
	var ui: Rect2 = g.hud.ui_rect()
	var r: Rect2 = card.get_global_rect()
	print("CCGEOM %s ui=[%s,%s] card=[%d,%d %d,%d] inside_ui=%s" % [tag, ui.size.x, ui.size.y,
		r.position.x, r.position.y, r.size.x, r.size.y,
		str(ui.has_point(r.position) and ui.has_point(r.position + r.size))])
	print("CCLABELS %s %s" % [tag, JSON.stringify(labels)])


func _collect(node, out: Array) -> void:
	for c in node.get_children():
		if c is Label and c.visible:
			out.append(str(c.text))
		_collect(c, out)

