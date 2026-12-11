extends SceneTree
## Pack-opening recording (Claude, 9 Dec 2026; user: "polish the pack opening and send the animation and the choice as
## a GIF"). Opens a large tower chest and a mega artifact chest in a run-v3 game and saves every frame of the ritual,
## the reveals, a hover sweep and the pick into DIR/<pack>/f%04d.png. Run with --fixed-fps 30 so tweens advance one
## fixed step per saved frame (real speed in the GIF). tools/pack_gif.py assembles the GIFs.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --audio-driver Dummy --fixed-fps 30 \
##     --resolution 1920x1080 --script res://tools/pack_gif.gd -- DIR

var dir := "tests/artifacts/pack_gif"
var g
var n := 0
var sub := ""


func _initialize() -> void:
	create_timer(400.0).timeout.connect(func(): quit(1))
	_run.call_deferred()


func _frame() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s/f%04d.png" % [dir, sub, n]))
	n += 1


func _frames(count: int) -> void:
	for i in count:
		await _frame()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: dir = args[0]
	preload("res://ui/i18n.gd").load_lang("tr")
	var GameScript := load("res://scripts/game.gd")
	GameScript.new_runs_v3 = true
	GameScript.new_runs_all_unlocked = true
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	for i in 20: await process_frame
	if g.structures != null and g.structures.is_open(): g.structures._close()
	g.stones = 900
	g.paused = true
	var stage = g.hud.get("pack_stage")
	var specs: Array = []
	var pi := args.find("--packs")                         # e.g. --packs tower:small,rune:large,artifact:mega
	for tok in (args[pi + 1].split(",") if pi >= 0 and pi + 1 < args.size() else PackedStringArray(["tower:large", "artifact:mega"])):
		var kv := tok.split(":")
		var kind: String = {"tower": "body", "rune": "rune", "artifact": "artifact"}.get(kv[0], "body")
		var it := {"kind": kind, "size": kv[1]}
		if kind == "body": it["role"] = "any"
		if kind == "rune": it["family"] = "any"
		specs.append(["%s_%s" % [kv[0], kv[1]], it])
	for spec in specs:
		sub = spec[0]
		n = 0
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://%s/%s" % [dir, sub]))
		var bz = g.merchants._bazaar_v3()
		var pend: Dictionary = bz._open_v3_pack(spec[1], "castle", "gif", 0)
		print("PACK ", sub, " options ", pend.get("options", []))
		g.hud.refresh()
		if stage == null: stage = g.hud.get("pack_stage")
		if stage != null: stage.sync()
		await _frames(70)                                    # chest drop, shake, lid opens, fan deal (all face down)
		# the held (rare+) cards: click each, best last
		var order: Array = []
		for i in stage.cards.size():
			if not stage._revealed_indices.has(i): order.append(i)
		order.sort_custom(func(a, b): return stage._rank(g.merchants.pending.options[a]) < stage._rank(g.merchants.pending.options[b]))
		for i in order:
			stage._charge_flip(i)
			await _frames(18)
		await _frames(20)
		# hover sweep across the cards (two cards are enough)
		for i in mini(2, stage.cards.size()):
			var c: Control = stage.cards[i]
			var at: Vector2 = c.get_global_rect().get_center() + Vector2(c.size.x * 0.25, 0)
			root.warp_mouse(at)
			var mm := InputEventMouseMotion.new()
			mm.position = at
			mm.global_position = at
			root.push_input(mm)
			await _frames(12)
		# pick the best card: it lifts, then flies to the craft tab
		var best := 0
		for i in stage.cards.size():
			if stage._rank(g.merchants.pending.options[i]) > stage._rank(g.merchants.pending.options[best]): best = i
		stage._select(best)                                  # a click chooses; Keep lights up
		await _frames(18)
		stage._resolve_selected()                            # the Keep button
		await _frames(30)
		print("FRAMES ", sub, " ", n, " frame_rect ", stage._frame.get_global_rect())
	quit(0)
