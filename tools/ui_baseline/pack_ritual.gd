extends SceneTree
## Frame sequence of the loot ritual (pack opening v4, Claude 29 Nov) for review: one pack with a common, an
## uncommon, an epic and a legendary body, captured at fixed real-time marks.
## gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080
##   --script res://tools/ui_baseline/pack_ritual.gd -- --capture-dir DIR

const Account := preload("res://scripts/meta/account.gd")
const MARKS := [0.1, 0.35, 0.6, 0.9, 1.2, 1.5, 1.8, 2.2, 2.7, 3.4]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--capture-dir")
	var out := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	if out.is_empty() or DisplayServer.get_name() == "headless":
		push_error("pack_ritual needs a rendered display and --capture-dir")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	Account._shared = Account.memory()
	seed(42)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.sandbox = true
	game.set_process(false)
	game.stones = 500
	for _f in 6:
		await process_frame
	var ms = game.merchants
	ms.castle.offers = [{"id": "ritual_pack", "type": "pack", "pack": {"kind": "tower_any", "size": "large", "quality": "epic"}, "price": 10, "currency": "stones", "sold": false}]
	if not ms.buy_offer("castle", "ritual_pack"):
		push_error("pack purchase failed")
		quit(3)
		return
	ms.pending.options = [{"tower": "sentinel", "grade": 1}, {"tower": "executioner", "grade": 5}, {"tower": "hunter", "grade": 2}, {"tower": "bell", "grade": 4}]
	ms.pending.kept = 1
	var stage = game.hud.pack_stage
	stage.sync()
	var t0 := Time.get_ticks_msec()
	for k in MARKS.size():
		while Time.get_ticks_msec() - t0 < int(MARKS[k] * 1000.0):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/ritual_%02d_%.2fs.png" % [out, k, MARKS[k]])
	print("pack_ritual: revealed %d/%d" % [stage.revealed, stage.cards.size()])
	quit(0)
