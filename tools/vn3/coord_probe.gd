extends SceneTree
## Coordinate-space probe (round 4): settles which space a centre panel's `get_global_rect()` lives in —
## design (2400×1350), logical canvas (1920×1080) or physical window — so GPU-frame crops and geometry
## evidence name the right space. Run headless under the shared lock:
##   XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data-gpu" …/godot_sim_slot.sh \
##     godot --headless --path . --script res://tools/vn3/coord_probe.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for _f in 8:
		await process_frame
	var g = scene
	var castle: Vector2i = g.map.castle
	var cells: Array = g.wb.buildable.keys()
	cells.sort_custom(func(a, b): return (a - castle).length_squared() < (b - castle).length_squared())
	var tower = null
	for c in cells:
		if g.try_build(c):
			tower = g.tower_at_cell(c)
			break
	g.damage_ledger.record(tower.tid, 620.0, 540.0, "ice", {"src": "rune", "intent_uid": "r.ice3.frost_nova"})
	g.hud.tower_details.open(tower)
	for _f in 10:
		await process_frame
	var card: PanelContainer = g.hud.tower_details.card
	print("COORD hud.scale=", g.hud.scale, " root.scale=", g.hud.root.scale)
	print("COORD viewport=", root.get_visible_rect().size, " window=", DisplayServer.window_get_size())
	print("COORD card.position=", card.position, " card.size=", card.size)
	print("COORD card.global_rect=", card.get_global_rect(), " card.screen=", card.get_screen_position())
	print("COORD ui_rect=", g.hud.ui_rect())
	quit(0)
