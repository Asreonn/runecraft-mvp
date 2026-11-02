extends SceneTree
## Crafting v3, the user's example in REAL combat (user, 2026-11-02: "validate Freeze → Fire trail → Chill with real
## combat events"): one tower on the classic map fights a real wave (real spawner, real attacks, no injected stacks).
## Counts, per run: freezes, picked fire fields created, field ticks, enemies standing in a fire field that carry the
## FIELD's chill (its own op uid, not the host chill), fire damage dealt by field ticks, kills / leaks.
##   godot --headless --path . --script res://tools/crafting_v3_example.gd -- --recipe "<recipe>" [--wave 6] [--seconds 60] [--out FILE]

var game
var recipe := "ice4{freeze:[fire3:fire_trail{trail:[ice2:chill]}]}"
var wave := 6
var seconds := 60.0
var out := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 >= a.size():
			continue
		match a[i]:
			"--recipe": recipe = a[i + 1]
			"--wave": wave = int(a[i + 1])
			"--seconds": seconds = float(a[i + 1])
			"--out": out = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	seed(3)
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	if game.world_kind != "classic" and game.has_method("new_run"):
		pass
	game.mana = 1e6
	game.stones = 999
	var path: Array = game.map.path
	var built = null
	for i in range(6, path.size()):
		var p: Vector2i = path[i]
		for c in [p + Vector2i(1, 0), p + Vector2i(-1, 0), p + Vector2i(0, 1), p + Vector2i(0, -1)]:
			if built == null and game.wb.buildable.has(c) and game.cell_visible(c) and game.try_build(c):
				built = game.towers[game.towers.size() - 1]
		if built != null:
			break
	if built == null:
		print("EXAMPLE_ERROR no build cell")
		quit(1)
		return
	built.set_rune(game.rl.parse(recipe))
	# uids of the chill that sits INSIDE a ground field program (depth >= 2), to tell it from a host chill
	var field_chill := {}
	for o in game.rl.walk(built.compiled.ops):
		if o.family == "CreateGroundField":
			for s in o.slots.values():
				for c in game.rl.walk(s):
					if str(c.params.get("status", "")) == "slow":
						field_chill[c.uid] = true
	game.wave = wave - 1
	game.start_wave()
	game.set_speed(3)
	var t0: float = game.now
	var in_field_frames := 0
	var slowed_by_field_frames := 0
	var slowed_enemies := {}
	var burned_in_field := {}
	var hp_seen := {}
	while game.now - t0 < seconds:
		await physics_frame
		for f in game.combat.fields:
			if str(f.kind) not in ["fire_field", "fire_trail"]:
				continue
			for e in game.enemies:
				if not is_instance_valid(e) or not e.alive or game.combat._cellv(e.tile_pos()) != f.pos:
					continue
				in_field_frames += 1
				for k in e.st.keys():
					if k.begins_with("slow|") and field_chill.has(k.get_slice("|", 1)):
						slowed_by_field_frames += 1
						slowed_enemies[e.eid] = true
						break
				if hp_seen.has(e.eid) and float(e.hp) < float(hp_seen[e.eid]):
					burned_in_field[e.eid] = true
				hp_seen[e.eid] = e.hp
		if game.wave_state == "build" and game.now - t0 > 5.0:
			game.start_wave()
	var st: Dictionary = game.combat.stats
	var res := {"recipe": recipe, "wave": wave, "sim_seconds": snappedf(game.now - t0, 0.01),
		"attacks": int(st.get("attack.%d" % built.tid, 0)), "freezes": int(st.get("freeze", 0)),
		"fields_created_picked": int(st.get("field.created.fire_field", 0)), "field_hits": int(st.get("field.hit", 0)),
		"picked_field_ticks": int(st.get("field.picked_tick.fire_field", 0)),
		"trail_fields": int(st.get("field.created.fire_trail", 0)),
		"enemy_frames_in_fire_field": in_field_frames, "enemy_frames_slowed_by_field_chill": slowed_by_field_frames,
		"enemies_slowed_by_field_chill": slowed_enemies.size(), "enemies_losing_hp_in_field": burned_in_field.size(),
		"kills": int(game.kills) if "kills" in game else -1,
		"dmg_fire": snappedf(float(st.get("dmg.fire", 0.0)), 0.01), "real_fire": snappedf(float(st.get("real.fire", 0.0)), 0.01),
		"field_chill_uids": field_chill.keys()}
	print("EXAMPLE " + JSON.stringify(res))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	quit(0)
