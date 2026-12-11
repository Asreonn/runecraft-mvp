extends SceneTree
## Host capture: from the project root, with the shared Godot lock and a hard timeout:
## godot --rendering-method gl_compatibility --fixed-fps 60 --path . --resolution 1920x1080 --script res://tools/vfx/vfx_v2_shot.gd -- \
##   --out tests/artifacts/vfx_v2_shots [--elements fire,ice] [--zooms 24,8] [--effects hit_after,crit] [--quality high]
## Use --headless with --dry-run for the same case/clock validation without images.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const STEP := 1.0 / 60.0
const CAPTURE_TICKS := [4, 11, 22]
const DEFAULT_EFFECTS := [
	"hit_before", "hit_after", "crit", "area_before", "area_g1", "area_g5",
	"death_normal", "death_boss", "spawn_normal", "spawn_boss",
]

var out_dir := "res://tests/artifacts/vfx_v2_shots"
var elements: Array = Styles.data().elements.keys()
var effects: Array = DEFAULT_EFFECTS.duplicate()
var abilities: Array = []
var zooms: Array[float] = [24.0, 8.0]
var quality := "high"
var dry_run := false
var unbatched := false
var game
var center := Vector3.ZERO
var road_dir := Vector3(1.0, 0.0, 0.0)
var actors: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _parse_args() -> bool:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var flag := args[i]
		i += 1
		if flag == "--dry-run":
			dry_run = true
			continue
		if flag == "--unbatched":
			unbatched = true
			continue
		if i >= args.size() or args[i].is_empty() or args[i].begins_with("--"):
			return false
		var value := args[i]
		i += 1
		match flag:
			"--out": out_dir = value
			"--quality": quality = value
			"--elements": elements = Array(value.split(","))
			"--effects": effects = Array(value.split(","))
			"--abilities":
				abilities = Styles.abilities().keys() if value == "all" else Array(value.split(","))
			"--zooms":
				zooms.clear()
				for z in value.split(","):
					if not z.is_valid_float() or not is_finite(float(z)) or float(z) <= 0.0 or float(z) in zooms:
						return false
					zooms.append(float(z))
			_: return false
	if not out_dir.is_absolute_path():
		out_dir = "res://".path_join(out_dir)
	out_dir = ProjectSettings.globalize_path(out_dir).simplify_path()
	var project := ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/")
	var ab_ok := abilities.is_empty() or _valid_selection(abilities, Styles.abilities().keys())
	return out_dir.begins_with(project + "/") and Styles.QUALITY_RANKS.has(quality) \
		and ab_ok and _valid_selection(elements, Styles.data().elements.keys()) and _valid_selection(effects, DEFAULT_EFFECTS)


func _valid_selection(values: Array, allowed: Array) -> bool:
	var seen := {}
	for value in values:
		if value not in allowed or seen.has(value):
			return false
		seen[value] = true
	return not seen.is_empty()


func _fail(message: String) -> void:
	push_error("VFX_V2_SHOT: " + message)
	quit(2)


func _run() -> void:
	if not _parse_args():
		_fail("Invalid selection or output outside the project")
		return
	if DisplayServer.get_name() == "headless":
		if not dry_run:
			print("HOST_GATE: real GPU renderer required for vfx_v2_shot capture (use --dry-run for headless check)")
			quit(77)
			return
		root.size = Vector2i(1920, 1080)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var err := DirAccess.make_dir_recursive_absolute(out_dir)
	if err != OK:
		_fail("Cannot create output directory (%d): %s" % [err, out_dir])
		return

	seed(3)
	game = load("res://main.tscn").instantiate()
	game.sandbox = true
	root.add_child(game)
	_setup_stage()

	var manifest := {
		"tool": "tools/vfx/vfx_v2_shot.gd",
		"quality": quality,
		"dry_run": dry_run,
		"renderer": RenderingServer.get_current_rendering_method(),
		"zooms": zooms,
		"elements": elements,
		"effects": effects,
		"shots": [],
	}
	if abilities.is_empty():
		for el: String in elements:
			var el_dir := out_dir.path_join(el)
			err = DirAccess.make_dir_recursive_absolute(el_dir)
			if err != OK:
				_fail("Cannot create element directory (%d): %s" % [err, el_dir])
				return
			for zoom: float in zooms:
				game.cam_rig.min_size = minf(game.cam_rig.min_size, zoom)
				game.cam_rig.focus(center, zoom)
				game.cam_rig.snap_now()
				if not is_equal_approx(game.cam.size, zoom):
					_fail("Camera clamped requested zoom %s to %s" % [zoom, game.cam.size])
					return
				for effect: String in effects:
					var record := await _capture_case(el, effect, zoom)
					if record.is_empty():
						return
					manifest.shots.append(record)
	else:
		manifest["abilities"] = abilities
		var ab_dir := out_dir.path_join("abilities")
		err = DirAccess.make_dir_recursive_absolute(ab_dir)
		if err != OK:
			_fail("Cannot create abilities directory (%d): %s" % [err, ab_dir])
			return
		for zoom: float in zooms:
			game.cam_rig.min_size = minf(game.cam_rig.min_size, zoom)
			game.cam_rig.focus(center, zoom)
			game.cam_rig.snap_now()
			if not is_equal_approx(game.cam.size, zoom):
				_fail("Camera clamped requested zoom %s to %s" % [zoom, game.cam.size])
				return
			for ab_id: String in abilities:
				var ab_row: Dictionary = Styles.ability(ab_id)
				var variants: Array = [false, true] if ab_row.has("crit") else [false]
				for is_crit: bool in variants:
					for grade: int in [1, 5]:
						var record := await _capture_ability(ab_id, grade, is_crit, zoom)
						if record.is_empty():
							return
						manifest.shots.append(record)

	var index_path := out_dir.path_join("index.json")
	var file := FileAccess.open(index_path, FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(manifest, "\t") + "\n"):
		_fail("Cannot write " + index_path)
		return
	file.close()
	print("VFX_V2_SHOT ", JSON.stringify({"shots": manifest.shots.size(), "dry_run": dry_run, "out": index_path}))
	quit(0)


func _setup_stage() -> void:
	game.paused = false
	game.speed = 1.0
	game.set_process(false)
	game.set_physics_process(false)
	game.settings["numbers"] = false
	game.settings["graphics"] = quality
	game.vfx.set_process(false)
	game.vfx.set_quality(quality)
	game.vfx.set_cosmetics(true)
	if unbatched:
		game.vfx.kit.uber_mesh_batched = false
	game.hud.visible = false
	for kind in ["normal", "boss"]:
		game._spawn(kind, 0.0)
		var actor = game.enemies.back()
		var route_len: float = actor.path.get_baked_length() * 0.5 if actor.path != null else float(game.map.path.size()) * 0.5
		# Open unobstructed road segment away from the castle gate archway and river bridge.
		var s: float = clampf(route_len * 0.48, 2.0, maxf(2.0, route_len - 5.0))
		actor.s = s
		actor.lateral_offset = 0.0
		actor.sync_position()
		actor.refresh_visual(game.now, 0.0)
		actor.visible = false
		actors[kind] = actor
	center = actors.normal.global_position
	var n_path: Curve3D = actors.normal.path
	if n_path != null:
		var s0: float = float(actors.normal.s)
		var p_fwd: Vector3 = n_path.sample_baked(minf(n_path.get_baked_length(), (s0 + 0.5) * 2.0)) - n_path.sample_baked(maxf(0.0, (s0 - 0.5) * 2.0))
		p_fwd.y = 0.0
		road_dir = p_fwd.normalized() if p_fwd.length_squared() > 1e-4 else Vector3(1.0, 0.0, 0.0)
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 18.0), false)
	game.vfx.monitor.step(0.01) # Do not let the observer introduce an unrelated spawn during the sample.
	game.vfx.kit.clear_all()


func _before_layers(layers: Array) -> Array:
	return layers.filter(func(layer): return not bool(layer.get("v2_pass", false)))


func _trigger_effect(el: String, effect: String) -> void:
	var v = game.vfx
	var kit: Kit = v.kit
	var actor = actors.boss if effect.ends_with("_boss") else actors.normal
	actors.normal.visible = false
	actors.boss.visible = false
	actor.visible = true
	var pt: Vector3 = v.hit_point(actor)
	match effect:
		"hit_before":
			var layers: Array = _before_layers(Styles.layers(el, "impact") if el == "shield" else Styles.hit_accent(el))
			if layers.is_empty():
				layers = _before_layers(Styles.layers(el, "impact")).slice(0, 2)
			kit.play(layers, pt, el, v._target_opts(actor, {"intensity": 0.7 if el == "shield" else 0.95}))
		"hit_after", "crit":
			v.damage_number(actor, float(actor.max_hp) / 5.0, el, effect == "crit")
		"area_before":
			var ground := Vector3(center.x, kit.ground_y(center), center.z)
			kit.play(_before_layers(Styles.layers(el, "area")), ground, el, {"mode": "area", "R": 2.0})
		"area_g1", "area_g5":
			v.area(center, 1.0, el, 5 if effect == "area_g5" else 1)
		"death_normal", "death_boss":
			actor.set_meta("vfx_last_element", el)
			v.death(actor)
			actor.visible = false
		"spawn_normal", "spawn_boss":
			v.spawn_appear(actor.global_position, el, actor.kind == "boss", actor.kind)


func _capture_case(el: String, effect: String, zoom: float) -> Dictionary:
	var v = game.vfx
	var kit: Kit = v.kit
	v.drop_movers()
	v._accents.clear()
	kit.clear_all()
	var before := kit.total_emits()
	var before_embers := kit.embers.emitted
	_trigger_effect(el, effect)
	var emitted := kit.total_emits() - before
	if emitted <= 0 or not kit.missing.is_empty():
		_fail("No valid effect for %s/%s: %s" % [el, effect, str(kit.missing)])
		return {}
	var ember_count := kit.embers.emitted - before_embers
	var max_anims := kit.anims.size()
	var saw_distort := kit._live_distort > 0
	var frames: Array = []
	var start_time := kit.time
	var tick := 0
	for target_tick: int in CAPTURE_TICKS:
		while tick < target_tick:
			tick += 1
			game.now += STEP
			v._process(STEP)
			max_anims = maxi(max_anims, kit.anims.size())
			saw_distort = saw_distort or kit._live_distort > 0
			await process_frame
		var age := kit.time - start_time
		if not is_equal_approx(age, tick * STEP):
			_fail("Unexpected VFX clock for %s/%s: %f seconds after %d ticks" % [el, effect, age, tick])
			return {}
		var frame := {"age": age, "tick": tick, "anims": kit.anims.size()}
		if not dry_run:
			var name := "%s/%s_z%s_f%02d.png" % [el, effect, str(zoom), tick]
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if image == null or image.is_empty() or image.save_png(out_dir.path_join(name)) != OK:
				_fail("Cannot save " + name)
				return {}
			frame["file"] = name
		frames.append(frame)
	return {"element": el, "effect": effect, "zoom": zoom, "camera_size": game.cam.size,
		"emitted": emitted, "embers": ember_count, "max_anims": max_anims, "saw_distort": saw_distort, "frames": frames}


func _capture_ability(ab_id: String, grade: int, is_crit: bool, zoom: float) -> Dictionary:
	var v = game.vfx
	var kit: Kit = v.kit
	var ab_row: Dictionary = Styles.ability(ab_id)
	var el := str(ab_row.get("element", "fire"))
	var mode := str(ab_row.get("mode", "target"))
	v.drop_movers()
	v._accents.clear()
	kit.clear_all()
	actors.normal.visible = true
	actors.boss.visible = false
	var before := kit.total_emits()
	var before_embers := kit.embers.emitted
	var pt: Vector3 = v.hit_point(actors.normal) if mode == "target" else center
	var opts := {"dir": road_dir}
	if mode == "area":
		opts["R"] = float(ab_row.get("default_R", 2.0))
	var ok: bool = v.ability_fx(ab_id, pt, el, grade, is_crit, opts)
	var emitted := kit.total_emits() - before
	if not ok or emitted <= 0 or not kit.missing.is_empty():
		_fail("No valid ability effect for %s G%d crit=%s: %s" % [ab_id, grade, str(is_crit), str(kit.missing)])
		return {}
	var ember_count := kit.embers.emitted - before_embers
	var max_anims := kit.anims.size()
	var saw_distort := kit._live_distort > 0
	var frames: Array = []
	var start_time := kit.time
	var tick := 0
	var tag := "%s_g%d_%s" % [ab_id, grade, "crit" if is_crit else "normal"]
	for target_tick: int in CAPTURE_TICKS:
		while tick < target_tick:
			tick += 1
			game.now += STEP
			v._process(STEP)
			max_anims = maxi(max_anims, kit.anims.size())
			saw_distort = saw_distort or kit._live_distort > 0
			await process_frame
		var age := kit.time - start_time
		var frame := {"age": age, "tick": tick, "anims": kit.anims.size()}
		if not dry_run:
			var name := "abilities/%s_z%s_f%02d.png" % [tag, str(zoom), tick]
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if image == null or image.is_empty() or image.save_png(out_dir.path_join(name)) != OK:
				_fail("Cannot save " + name)
				return {}
			frame["file"] = name
		frames.append(frame)
	return {"ability": ab_id, "element": el, "grade": grade, "crit": is_crit, "zoom": zoom,
		"camera_size": game.cam.size, "emitted": emitted, "embers": ember_count, "max_anims": max_anims,
		"saw_distort": saw_distort, "frames": frames}
