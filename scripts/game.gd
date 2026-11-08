extends Node3D
const Merchants := preload("res://scripts/merchants.gd")
const Packs := preload("res://scripts/packs.gd")
const Towers := preload("res://scripts/towers.gd")
const T := preload("res://ui/i18n.gd")
## RuneCraft MVP hub: random map, economy (mana / mana stone), waves, castle HP, tower
## building, rune inventory, combine (grade up), craft table (graft / ungraft) and the HUD.
## Command line (after "--"):  --seed N  --demo  --shots <dir>  --quit-after S

const MapGen := preload("res://scripts/map_gen.gd")
const Graphics := preload("res://scripts/graphics.gd")
const WorldBuilder := preload("res://scripts/world_builder.gd")
const Combat := preload("res://scripts/combat.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TowerScript := preload("res://scripts/tower.gd")
const VfxScript := preload("res://scripts/vfx.gd")
const HudScript := preload("res://ui/hud.gd")
const GLB := preload("res://scripts/glb.gd")
const Overlay := preload("res://scripts/grid_overlay.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const RuneStore := preload("res://scripts/rune_store.gd")
const Economy := preload("res://scripts/economy.gd")
const SaveSystem := preload("res://scripts/save_system.gd")
const WorldRuntime := preload("res://scripts/world/world_runtime.gd")
const SessionModes := preload("res://scripts/dev/session_modes.gd")
const LEVEL_H := 0.96                    # one terrain level (24 voxels)

const COLOR_ID := {"fire": "ates", "ice": "buz", "electric": "elektrik", "poison": "zehir", "water": "su",
	"stone": "tas", "light": "isik", "blood": "kan", "meteor": "meteor", "volcano": "volkan", "golem": "golem",
	"hive": "kovan", "mana": "mana"}
const ELEMENT_RUNE := {"fire": "fire", "ice": "ice", "electric": "electric", "poison": "poison", "water": "water",
	"physical": "stone", "light": "light", "blood": "blood", "impact": "meteor", "lava": "volcano", "arcane": "mana"}
const INV_SIZE := 24                   # rune cells (user 2026-11-05: the 8 added rune cells removed again); `inv_unlocked` stays generic
# Placeholder capacity comes from shop data, independently of the rune inventory.
var ARMORY_SIZE: int = int(Packs.data().get("armory", {}).get("size", 12))
## Lockable cells (user, 2026-11-05: "the last 8 of everything locked, openable by other means later"). A bag's
## cells past its unlocked count show the sealed look and never receive items; unlock_slots() is the one hook.
var inv_unlocked: int = int(Packs.data().get("inventory", {}).get("unlocked", INV_SIZE))
var armory_unlocked: Dictionary = (Packs.data().get("armory", {}).get("unlocked", {"tower": 99, "passive": 99}) as Dictionary).duplicate()
var ARMORY_PER_KIND: int = int(Packs.data().get("armory", {}).get("per_kind", 99))

signal changed

var spec: Dictionary
var colors: Dictionary
var rl                                  # rune_lib instance
var store                               # rune_store.gd: inventory / craft / socket operations
var artifacts                           # artifacts.gd: run ownership and economy effects
var economy                             # economy.gd: shop prices, mana income
var saves                               # save_system.gd
var seed_value := 0
var map: Dictionary
var wb
var world_kind := "large"               # "large" (64×64, fog, scout wisp) or "classic" (22×14, no fog)
var world_size := 0                      # 0 = data/world_v1.json
var campaign
var _world_nodes: Array[Node] = []
var _map_worker: Thread = null
var structures
var structure_run: Dictionary = {"curses": [], "artifact_tokens": []}
var world_rt = null                      # world_runtime.gd in the large world
var combat
var vfx
var hud
var cam: Camera3D
var cam_rig
var font_bold: Font
var now := 0.0
var aura_timer: float = 0.0

# economy
var ui_money_version := 0
var ui_settings_version := 0
var mana := 0.0:
	set(value):
		if mana != value:
			mana = value
			ui_money_version += 1
var stones := 0:
	set(value):
		if stones != value:
			stones = value
			ui_money_version += 1
var castle_hp := 20
var castle_max := 20
var mana_regen := 1.5

# waves
var wave := 0
var wave_state := "build"               # build | spawning | fighting | lost
var countdown := 20.0
var to_spawn: Array = []
var spawn_gaps: Array = []               # lane-admitted cadence
var spawn_timer := 0.0
var lanes
var camps
var selected_camp := -1
var selected_enemy = null
var next_eid := 0
var next_tid := 0
var enemies: Array = []
var sandbox := false                     # tools/sandbox.gd: endless enemies, unkillable castle, no economy
var sandbox_hp := -1.0                   # sandbox: base HP of every spawned enemy (before the kind multiplier)

# towers / runes
var towers: Array = []
var chosen_class := "sharpshooter"
var passive_pack_serial := 0
var base_tower_serial := 0
var merchants
var selected_body := -1
var selected_tower = null
var ghost: Node3D
var armory: Array = []                 # bodies and passives only; legacy overflow is retained
var inventory: Array = []               # INV_SIZE entries: node dict or null
var craft := {"base": null, "pending": {}, "output": null}
var unplaced_runes: Array = []         # runes a load could not place anywhere (never dropped; inventory takes them back)
var message := ""
var message_t := 0.0
var speed := 1.0
var paused := false

var dmg_log: Dictionary = {}           # tower id -> Array[[time, amount]]
# grid indicators
var range_ov                            # hovered tower / build ghost range
var cover_ov                            # faint coverage of all towers while building
var drop_ov                             # rune drag: candidate towers + the one under the cursor
var hovered_tower = null
var drop_tower = null                   # tower under the cursor while a rune is dragged
var drop_ghost: Node3D
var drop_ghost_key := ""
var args := {}
var settings := {"lang": "en", "numbers": true, "fullscreen": false, "cam_speed": 1.0, "edge_pan": false, "camera_effects": true,
	"max_fps": "vsync", "show_fps": false, "panel_collapsed": true, "graphics": "high"}
## Frame-rate limit choices (Menu → Settings): "vsync" = the monitor's rate; a number = that cap with vsync off
## (lower input delay); "0" = unlimited.
const FPS_LIMITS := ["vsync", "30", "60", "120", "144", "240", "0"]
const SETTINGS_PATH := "user://runecraft_settings.json"
const SAVE_PATH := "user://runecraft_save.json"


func _ready() -> void:
	args = _parse_args(OS.get_cmdline_user_args())
	_load_settings()
	if args.has("lang"):
		settings["lang"] = str(args["lang"])
	spec = preload("res://scripts/data_override.gd").load_json("res://data/rune_mechanics_v1.json")
	colors = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_colors_v4.json")).runes
	rl = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	rl.set_locale("res://scripts/locale/%s.json" % settings.get("lang", "en"))
	T.load_lang(str(settings.get("lang", "en")))
	font_bold = preload("res://ui/style.gd").font("bold")
	var e: Dictionary = spec.economy
	mana = float(e.start.mana)
	stones = int(e.start.mana_stone)
	castle_hp = int(e.start.castle_hp)
	castle_max = castle_hp
	mana_regen = float(e.mana_regen_per_s)
	inventory.resize(INV_SIZE)
	armory.resize(ARMORY_SIZE)
	store = RuneStore.new(self)
	economy = Economy.new(self)
	saves = SaveSystem.new(self)
	seed_value = int(args.get("seed", randi() % 100000))
	var loaded = pending_load
	pending_load = null
	if args.has("econ") and not args.has("world"):
		world_kind = "classic"            # the economy probe is defined on the classic map (comparable measurements)
	if args.has("world"):
		var wk := str(args["world"])
		world_kind = "classic" if wk == "classic" else "large"
		if wk.is_valid_int():
			world_size = int(wk)
	if loaded != null:
		seed_value = int(loaded.seed)
		var lw: Dictionary = loaded.get("world", {}) if loaded.get("world") is Dictionary else {}
		world_kind = str(lw.get("kind", "classic"))     # v1/v2 saves were made on the classic map
		world_size = int(lw.get("size", 0))
	campaign = preload("res://scripts/world/campaign.gd").new(self)
	campaign.run.seed = seed_value
	artifacts = preload("res://scripts/artifacts.gd").new(self)
	if loaded != null and loaded.get("run") is Dictionary:
		campaign.restore(loaded.run)
	_build_world()
	lanes = preload("res://scripts/enemy_lanes.gd").new(self)
	camps = preload("res://scripts/enemy_camps.gd").new(self)
	merchants = Merchants.new(self)
	merchants.setup()
	structures = preload("res://scripts/structures.gd").new(self)
	structures.setup()
	hud = HudScript.new()
	add_child(hud)
	hud.setup(self)
	notify(T.t("msg_intro_wisp" if world_rt != null else "msg_intro"))
	_apply_settings()
	if loaded != null:
		saves.restore(loaded)
	if args.has("demo") or args.has("econ") or args.has("auto") or args.has("savetest"):
		var dev := SessionModes.new()          # developer / verification modes (scripts/dev/session_modes.gd)
		dev.name = "SessionModes"
		add_child(dev)
		dev.setup(self)
		if args.has("demo") and loaded == null:
			dev._demo()
		if args.has("econ") and loaded == null:
			dev._econ_mode()
		if args.has("auto"):
			changed.connect(dev._auto_log)
		if args.has("savetest"):
			dev._savetest.call_deferred(loaded != null)
	if args.has("quit-after") and not args.has("shots"):
		var secs := float(args["quit-after"]) if str(args["quit-after"]).is_valid_float() else 3.0
		get_tree().create_timer(secs, true, false, true).timeout.connect(get_tree().quit)


func _exit_tree() -> void:
	# Scene reload/quit never leaves a worker using script state after its owner is gone.
	if _map_worker != null and _map_worker.is_started():
		_map_worker.wait_to_finish()
	_map_worker = null


func _parse_args(a: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 0
	while i < a.size():
		var k := a[i].trim_prefix("--")
		if i + 1 < a.size() and not a[i + 1].begins_with("--"):
			out[k] = a[i + 1]
			i += 2
		else:
			out[k] = true
			i += 1
	return out


# ------------------------------------------------------------------ world

func _build_world(prepared: Dictionary = {}) -> void:
	var before: Array[Node] = get_children()
	wb = WorldBuilder.new()
	if world_kind == "large":
		world_rt = WorldRuntime.new(self, world_size)
		world_size = world_rt.size
		map = prepared if not prepared.is_empty() else world_rt.generate(seed_value)
		world_rt.make_visibility(map)
		wb.build(map, self, world_rt.vis)
	else:
		map = prepared if not prepared.is_empty() else MapGen.generate(seed_value, 22, 14)
		wb.build(map, self)
	_setup_env()
	vfx = VfxScript.new()
	vfx.name = "Vfx"
	add_child(vfx)
	vfx.setup(self, cam)
	combat = Combat.new(self, spec)
	if world_rt != null:
		world_rt.attach()
	ghost = GLB.instance("units/tower.glb")
	ghost.scale = Vector3.ONE * preload("res://scripts/tower.gd").VIEW_SCALE
	for mi in ghost.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 1.0, 0.7, 0.45)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(mi as MeshInstance3D).material_override = m
	ghost.visible = false
	add_child(ghost)
	range_ov = Overlay.new(); add_child(range_ov)
	cover_ov = Overlay.new(); add_child(cover_ov)
	drop_ov = Overlay.new(); add_child(drop_ov)
	drop_ov.pulse_amp = 0.45
	_world_nodes = get_children().filter(func(n): return not before.has(n))


var sun: DirectionalLight3D
var world_env: Environment


func _setup_env() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -22, 0)
	sun.light_energy = float(args.get("sun", "0.58"))
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.6       # 0.6 (visual v1) striped flat voxel faces with shadow acne; 1.0 still did (2026-11-08)
	# One sun, two cascades; shorter reach concentrates the existing shadow budget on voxel bodies.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 85.0
	add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	world_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0E1410")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#DDE6F0")
	env.ambient_light_energy = float(args.get("amb", "0.24"))
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(args.get("exp", "1.0"))
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.5)
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.04
	we.environment = env
	add_child(we)
	Graphics.apply(args.get("gfx", settings.get("graphics", Graphics.DEFAULT)), env, sun, get_viewport())
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	_frame_camera()
	# screen-space grade + vignette (below the HUD layer)
	var post := CanvasLayer.new()
	post.layer = 0
	add_child(post)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FileAccess.get_file_as_string("res://shaders/runecraft_post.gdshader")
	sm.shader = sh
	sm.set_shader_parameter("vignette_strength", 0.22)
	rect.material = sm
	post.add_child(rect)


## Camera rig: fixed 45° pitch, diagonal view (never along a map axis), WASD/arrows arcade pan, wheel zoom at the
## cursor, middle-drag grab, Q/E smooth 90° turns to the next corner. It never shows anything outside the tiled area
## (map + apron), even fully zoomed out or mid-rotation.
func _frame_camera() -> void:
	var w: float = map.size.x * 2.0
	var h: float = map.size.y * 2.0
	var centre := Vector3((map.size.x - 1) * 1.0, 0.0, -(map.size.y - 1) * 1.0)
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / vp.y
	var free_w := 0.74                    # the right panel covers the rest
	var size := maxf(h * sin(deg_to_rad(45.0)) + 3.0, (w + 2.0) / (aspect * free_w))
	cam_rig = CameraRig.new()
	cam_rig.name = "CameraRig"
	add_child(cam_rig)
	cam_rig.min_size = 8.0
	cam_rig.max_size = size * 1.25
	var b: Rect2 = wb.bounds.grow(-0.6)
	var focus := centre
	if world_rt != null:
		# large world: start close to the castle, looking from the castle's side of the map so the path runs
		# away from the viewer; zooming out may show the whole (fogged) world
		size = 24.0
		cam_rig.max_size = clampf(cam_rig.max_size * 0.84, size, 40.0)      # zoom-out cap: bounds the worst case
		cam_rig.yaw_index = cam_rig.corner_facing(wb.castle_pos - centre)
		focus = wb.castle_pos + cam_rig.screen_up() * 1.0
	# keep the focus in the part of the screen the right panel leaves free
	var shift := (size * aspect) * (1.0 - free_w) * 0.5
	cam_rig.setup(cam, b, focus + cam_rig.screen_right() * shift, size)


# ------------------------------------------------------------------ grid helpers

func cell_level(c: Vector2i) -> int:
	return wb.level_of(c)


func cell_height(c: Vector2i) -> float:
	return float(wb.level_of(c)) * LEVEL_H


func in_map(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < map.size.x and c.y < map.size.y


## Cells whose centre lies within r tiles of c (a grid disk). Towers target enemies standing in these cells.
func range_cells(c: Vector2i, r: float) -> Array:
	var out := []
	var k := int(ceil(r))
	for dy in range(-k, k + 1):
		for dx in range(-k, k + 1):
			if Vector2(dx, dy).length() <= r + 0.01:
				var cc := c + Vector2i(dx, dy)
				if in_map(cc):
					out.append(cc)
	return out


## Large world: towers only see (and target) explored cells. Always true on the classic map.
func cell_visible(c: Vector2i) -> bool:
	return world_rt == null or world_rt.cell_visible(c)


func tower_range(level: int) -> float:
	return float(spec.reference.tower_range_tiles) + (1.0 if level >= 1 else 0.0)   # high ground: +1 tile


## A free grid cell near `want` (world) for a temporary summon: not path / water / tower / blocked.
func summon_cell(want: Vector3, avoid_path := true) -> Vector2i:
	var c0 := WorldBuilder.world_to_cell(want)
	var best := c0
	var bd := 1e9
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := c0 + Vector2i(dx, dy)
			if not in_map(c) or not wb.summon_ok(c) or (avoid_path and wb.path_set.has(c)) or tower_at_cell(c) != null:
				continue
			var d := (WorldBuilder.cell_to_world(c) - Vector3(want.x, 0, want.z)).length()
			if d < bd:
				bd = d
				best = c
	return best


func cell_world(c: Vector2i) -> Vector3:
	return WorldBuilder.cell_to_world(c) + Vector3(0, cell_height(c), 0)


func path_point(s_tiles: float) -> Vector3:
	return wb.curve.sample_baked(clampf(s_tiles * 2.0, 0.0, wb.curve.get_baked_length()))


# ------------------------------------------------------------------ colours

func color_id(rune_id: String) -> String:
	return COLOR_ID.get(rune_id, "mana")


func rune_colors(rune_id: String) -> Dictionary:
	return colors[color_id(rune_id)]


func element_color(el: String, which := "mid") -> Color:
	var c: Dictionary = rune_colors(ELEMENT_RUNE.get(el, "mana"))
	match which:
		"hot":
			return Color(c.glow).lerp(Color.WHITE, 0.3)
		"dark":
			return Color(c.frame)
		"glow":
			return Color(c.glow)
	return Color(c.core)


# ------------------------------------------------------------------ loop

## Game speed only scales the simulation (enemies, towers, combat, world VFX). Engine.time_scale stays 1,
## so the HUD, craft table, camera and tweens always run in real time.
func time_mult() -> float:
	return 0.0 if paused or wave_state in ["lost", "travel"] else speed


func _process(real_dt: float) -> void:
	message_t -= real_dt
	if merchants != null:
		merchants.process()
	_update_indicators()
	var dt := real_dt * time_mult()           # 0 while paused or lost (the one predicate)
	if world_rt != null:
		world_rt.process(real_dt, dt)
	if dt == 0.0:
		_update_ghost()
		return
	now += dt
	# Preparation income ends with the countdown. Early calls pay its unused part.
	mana += effective_mana_regen() * (minf(dt, maxf(0.0, countdown)) if wave_state == "build" else dt)
	_waves(dt)
	if lanes.has_method("begin_step"): lanes.begin_step()
	# Support pulses precede ordinary status aging/movement in both runtimes.
	for actor in enemies:
		if not actor.support.is_empty():
			preload("res://scripts/enemy_support.gd").step(actor, enemies, now, dt, combat.stats)
	aura_timer += dt
	if aura_timer >= 0.20:
		aura_timer = fmod(aura_timer, 0.20)
		preload("res://scripts/enemy_auras.gd").update_auras(enemies)
	var movers := enemies.duplicate()
	movers.sort_custom(func(a, b): return a.s > b.s)
	for e in movers:
		if not e.alive:
			continue
		combat.tick_statuses(e, dt)
		if not e.alive:
			continue
		var sp: float = e.base_speed * e.speed_factor(now) * float(spec.reference.wave.speed_tiles_s)
		if sp > 0.0:
			combat.move(e, sp * dt, false)
		e.refresh_visual(now, dt)
		if world_rt != null:
			world_rt.update_enemy(e)
		if e.s * 2.0 >= wb.curve.get_baked_length() - 0.4 and e.alive:
			_leak(e)
	combat.update_fields(dt)
	combat.minis.step(dt)
	for t in towers:
		t.step(dt)
	if lanes.has_method("end_step"): lanes.end_step()
	_cleanup_dead()
	_update_ghost()


func _cleanup_dead() -> void:
	if is_instance_valid(selected_enemy) and (not selected_enemy.alive or selected_enemy.leaked):
		selected_enemy = null
		changed.emit()
	for e in enemies.duplicate():
		if not e.alive or e.leaked:
			combat.remove_field_enemy(e, "leaked" if e.leaked else "died")
			enemies.erase(e)
			if not e.leaked:
				vfx.death(e)
				var tw: Tween = e.create_tween()
				tw.tween_property(e, "scale", Vector3(1.3, 0.2, 1.3), 0.14)
				tw.tween_callback(e.queue_free)
			else:
				e.queue_free()


func _leak(e) -> void:
	e.leaked = true
	if not e.aura.is_empty(): preload("res://scripts/enemy_auras.gd").update_auras(enemies)
	combat.remove_field_enemy(e, "leaked")
	combat.count("leak")
	if sandbox:                               # tools/sandbox.gd: the castle never falls
		return
	castle_hp -= 2 if e.kind == "boss" else 1
	cam_rig.impact(0.85 if e.kind == "boss" else 0.35)
	vfx.particles(wb.castle_pos + Vector3(0, 1.2, 0), Color(1, 0.6, 0.5), Color(0.8, 0.2, 0.2), 20, 3.0, 0.1, 0.6)
	if castle_hp <= 0:
		castle_hp = 0
		wave_state = "lost"
		notify(T.t("msg_castle_fell", {"n": wave}))
	changed.emit()


# ------------------------------------------------------------------ waves

func _waves(dt: float) -> void:
	match wave_state:
		"build":
			countdown -= dt
			if countdown <= 0.0:
				start_wave()
		"spawning":
			spawn_timer -= dt
			if spawn_timer <= 0.0 and not to_spawn.is_empty():
				var entry: float = camps.spawn_s()
				var kind: String = str(to_spawn[0])
				var count := 1
				while kind != "boss" and count < lanes.COUNT and count < to_spawn.size() and to_spawn[count] == kind:
					count += 1
				var room: int = special_spawn_room(kind)
				count = mini(count, room)
				var slots: Array = lanes.admit_rank(kind, count, entry) if count > 0 else []
				if not slots.is_empty():
					if lanes.has_method("rank_entry"): entry = lanes.rank_entry(kind, slots, entry)
					var delay := 0.0
					for lane_id in slots:
						_spawn(str(to_spawn.pop_front()), entry, int(lane_id))
						var e = enemies.back()
						e.lateral_offset = float(lane_id) * lanes.rank_offset(kind)
						e.set_meta("army_rank", lanes.rank_serial)
						e.set_meta("army_rank_size", count)
						e.sync_position()
						camps.sent()
						delay += float(spawn_gaps.pop_front())
					lanes.rank_serial += 1
					spawn_timer += minf(delay, 0.6)
				else:
					spawn_timer = 0.0
			if to_spawn.is_empty():
				wave_state = "fighting"
		"fighting":
			if enemies.is_empty():
				wave_state = "build"
				countdown = 15.0
				if not camps.finish_wave():
					wave -= 1
					camps.preview(wave + 1)
					notify(T.t("campaign_boss_retry"))
					changed.emit()
					return
				economy.on_wave_cleared()
				merchants.on_wave_cleared()
				var reward := wave_clear_reward(wave)
				add_mana(reward, wb.castle_pos, "wave_clear")
				var deciding: bool = structures.after_camp(wave)
				if wave >= camps.last_wave() and not deciding:
					wave_state = "travel"
					if hud != null:
						hud.veil.visible = true
						var focus: Control = get_viewport().gui_get_focus_owner()
						if focus != null: focus.release_focus()
					notify(T.t("campaign_won", {"n": campaign.run.map_index}))
					_next_map.call_deferred()
					changed.emit()
					return
				camps.preview(wave + 1)
				if world_rt != null:
					world_rt.update_rift()
				notify(T.t("msg_wave_cleared_reward", {"n": wave, "reward": reward}))
				changed.emit()



func complete_map() -> void:
	if wave_state != "build" or wave < camps.last_wave(): return
	wave_state = "travel"
	if hud != null: hud.veil.visible = true
	notify(T.t("campaign_won", {"n": campaign.run.map_index}))
	_next_map.call_deferred()
	changed.emit()

## A short victory beat, then release the old map before allocating the next one.
func _next_map() -> void:
	await get_tree().create_timer(1.0).timeout
	campaign.run.carry = {"mana": mana, "stones": stones, "artifacts": artifacts.ids()}
	campaign.run.map_index = int(campaign.run.map_index) + 1
	seed_value = campaign.map_seed()
	artifacts.on_new_map()
	# One CPU worker computes pure map data while the main thread keeps the victory HUD responsive.
	# No scene nodes, GLBs, resources or shared RNG enter the worker.
	var started: int = Time.get_ticks_usec()
	_map_worker = Thread.new()
	var generate: Callable = preload("res://scripts/world/world_gen.gd").generate.bind(seed_value, world_size, world_size, int(world_rt.apron), true, campaign.run.modifiers.duplicate(true)) if world_rt != null else MapGen.generate.bind(seed_value, 22, 14)
	var prepared: Dictionary = {}
	if _map_worker.start(generate) == OK:
		while _map_worker.is_alive(): await get_tree().process_frame
		prepared = _map_worker.wait_to_finish()
	_map_worker = null
	campaign.generation_ms = (Time.get_ticks_usec() - started) / 1000.0
	if not prepared.is_empty() and world_rt != null: prepared["_staged_terrain"] = true
	wave = 0 # merchant setup must roll the new map's wave-zero stock
	rebuild_map(prepared)
	wave_state = "travel"
	var terrain_started: int = Time.get_ticks_usec()
	if world_rt != null:
		while not wb.terrain.ready_for_play: await get_tree().process_frame
		campaign.max_terrain_slice_ms = wb.terrain.max_setup_slice_ms
	campaign.terrain_ms = (Time.get_ticks_usec() - terrain_started) / 1000.0
	wave = 0
	now = 0.0
	next_eid = 0
	next_tid = 0
	passive_pack_serial = 0
	wave_state = "build"
	countdown = 20.0
	if hud != null: hud.veil.visible = false
	castle_hp = castle_max
	camps.preview(1)
	notify(T.t("campaign_started", {"n": campaign.run.map_index}))
	changed.emit()

## Also used when restoring a save of a different campaign map to an existing game.
func rebuild_map(prepared: Dictionary = {}) -> void:
	var started: int = Time.get_ticks_usec()
	if structures != null: structures.dispose()
	_clear_run()
	_drop_ghost(null)
	hovered_tower = null
	drop_tower = null
	_cover_sig = -1
	_cover_cells.clear()
	_cover_circles.clear()
	for node in camps.nodes + merchants.stalls.values() + _world_nodes:
		if is_instance_valid(node):
			remove_child(node)
			node.free()
	_world_nodes.clear()
	world_rt = null
	_build_world(prepared)
	lanes = preload("res://scripts/enemy_lanes.gd").new(self)
	camps = preload("res://scripts/enemy_camps.gd").new(self)
	merchants = Merchants.new(self)
	merchants.setup()
	structures = preload("res://scripts/structures.gd").new(self)
	structures.setup()
	if hud != null:
		hud.merchant_panel.merchant_id = "castle"
	campaign.rebuild_ms = (Time.get_ticks_usec() - started) / 1000.0

func wave_clear_reward(n: int) -> float:
	var reward: Dictionary = spec.economy.wave_clear_mana
	return float(reward.base) + float(reward.per_wave) * n


func start_wave() -> void:
	if structures != null and structures.is_open(): return
	if wave_state != "build":
		return
	wave += 1
	var sched := wave_schedule(wave)
	to_spawn = sched[0]
	spawn_gaps = sched[1]
	camps.prepare(wave, to_spawn, true)
	wave_state = "spawning"
	spawn_timer = 0.0
	if countdown > 0.0:
		var bonus := countdown * effective_mana_regen()
		mana += bonus
		notify(T.t("msg_early_call", {"n": snappedf(bonus, 0.01)}))
	countdown = 0.0
	if world_rt != null:
		world_rt.update_rift()
	changed.emit()


func wave_plan(n: int) -> Array:
	return wave_schedule(n)[0]


## Preserve W01 kind totals/order. AN9 removes long pack pauses: one continuous lane-admitted army.
const ARMY_MAX_GAP := 0.24

func army_rule(n: int) -> Dictionary:
	var rule: Dictionary = spec.waves.get("army", {}).duplicate(true)
	var patterns: Array = rule.get("camp_patterns", [])
	if not patterns.is_empty():
		var camp_index: int = maxi(0, n - 1) / 5
		rule.merge(patterns[camp_index % patterns.size()], true)
	return rule

func army_base_count(n: int) -> int:
	var rule: Dictionary = army_rule(n)
	return roundi(mini(int(rule.get("base_count", 6)) + n * int(rule.get("per_wave_count", 2)), int(rule.get("max_count", 34))) * pace("enemy_count"))

func _wave_schedule_v2(n: int) -> Array:
	var camp_idx: int = maxi(0, n - 1) / 5
	var wave_in_camp: int = (maxi(0, n - 1) % 5) + 1
	var run_seed: int = int(campaign.run.seed) if campaign != null else 0
	var gen: Dictionary = preload("res://scripts/camp_threat.gd").generate_wave(camp_idx, wave_in_camp, n, campaign.map_seed() if campaign != null else run_seed, spec, campaign.multiplier(n, "count"))
	var planned: Array = gen.troops
	var army: Dictionary = army_rule(n)
	var rule: Array = spec.waves.packs[0]
	for r in spec.waves.packs:
		if n >= int(r[0]):
			rule = r
	var inner: float = float(army.get("cadence", rule[2]))
	var cap: float = float(army.get("gap_cap", ARMY_MAX_GAP))
	var kinds: Array = planned
	var gaps: Array = []
	for _kind in kinds: gaps.append(minf(inner, cap))
	return [kinds, gaps] # Budget multiplier was applied before drawing; do not expand again.


func wave_schedule(n: int) -> Array:
	if spec.waves.get("use_camp_templates", false) or spec.waves.get("enemy_system_v2", false):
		return _wave_schedule_v2(n)
	var army: Dictionary = army_rule(n)
	var count: int = army_base_count(n)
	var left := {"normal": 0, "fast": 0, "brute": 0}
	var planned: Array = []
	var available_types: Dictionary = EnemyScript.get_types(spec)
	for i in count:
		var k := "normal"
		if n >= int(army.get("fast_from", 2)) and i % maxi(1, int(army.get("fast_every", 3))) == maxi(1, int(army.get("fast_every", 3))) - 1:
			k = "fast"
		if n >= int(army.get("brute_from", 3)) and i % maxi(1, int(army.get("brute_every", 5))) == maxi(1, int(army.get("brute_every", 5))) - 1:
			k = "brute"
		var sequence: Array = army.get("sequence", [])
		if not sequence.is_empty(): k = str(sequence[i % sequence.size()])
		assert(available_types.has(k) and k != "boss", "army sequence must contain a non-champion enemy kind")
		if not left.has(k): left[k] = 0
		left[k] += 1
		planned.append(k)
	var rule: Array = spec.waves.packs[0]
	for r in spec.waves.packs:
		if n >= int(r[0]):
			rule = r
	var inner: float = float(army.get("cadence", rule[2]))
	var cap: float = float(army.get("gap_cap", ARMY_MAX_GAP))
	
	var kinds := []
	var gaps := []
	# One contiguous kind block: full ranks, then the remainder, then the next kind.
	for k in left:
		for j in int(left[k]):
			kinds.append(k)
			gaps.append(minf(inner, cap))
	if str(army.get("formation", "blocks")) == "sequence":
		kinds = planned
		gaps.clear()
		for _kind in kinds: gaps.append(minf(inner, cap))
	if campaign.boss_wave(n):
		kinds.append("boss")
		gaps.append(cap)
	return campaign.schedule(n, kinds, gaps)


func wave_hp(n: int) -> float:
	if sandbox_hp > 0.0:
		return sandbox_hp * pace("enemy_hp")
	return float(spec.waves.get("hp_base", 14.0)) * hp_curve(n) * pace("enemy_hp") * (float(spec.waves.get("initial_hp_mult", 1.0)) if n == 1 else 1.0)


## Local-wave HP growth. Default: exponential hp_growth^(n-1). BA18 modes: "power" (1 + (n-1)/k)^power
## replaces it; "table" multiplies it by mult[n-1] (last value beyond the table; derived in
## docs/research/balance_v1/BALANCE_MODEL.md). map_mult[m-1] scales one map.
func hp_curve(n: int) -> float:
	var c: Dictionary = spec.waves.get("hp_curve", {})
	var g: float = pow(float(spec.waves.get("hp_growth", 1.22)), n - 1)
	var mode := str(c.get("mode", ""))
	if mode == "power":
		g = pow(1.0 + float(n - 1) / float(c.k), float(c.power))
	elif mode == "table" and not c.get("mult", []).is_empty():
		var t: Array = c.mult
		g *= float(t[clampi(n, 1, t.size()) - 1])
	var mm: Array = c.get("map_mult", [])
	var m: int = int(campaign.run.map_index) if campaign != null else 1
	if m >= 1 and m <= mm.size():
		g *= float(mm[m - 1])
	return g


## Global pace multipliers (spec "scale"; 1.0 = the classic pace).
func pace(key: String) -> float:
	return float(spec.get("scale", {}).get(key, 1.0))


func remaining() -> int:
	var n := to_spawn.size()
	for e in enemies:                        # no filtered copy (the HUD reads this every frame)
		if e.alive and not e.leaked:
			n += 1
	return n


## Same count as wave_plan(n).size(), without building the list.
func wave_plan_count(n: int) -> int:
	if spec.waves.get("use_camp_templates", false) or spec.waves.get("enemy_system_v2", false):
		return wave_schedule(n)[0].size()
	return roundi(army_base_count(n) * campaign.multiplier(n, "count")) + (1 if campaign.boss_wave(n) else 0)


## Admission API for custom streams; per-kind population caps still queue callers.
func special_spawn_room(kind: String) -> int:
	if not (spec.waves.get("use_camp_templates", false) or spec.waves.get("enemy_system_v2", false)) or kind not in ["mage", "shielded", "support"]:
		return lanes.COUNT
	var template: Dictionary = preload("res://scripts/camp_threat.gd").template_for(maxi(0, wave - 1) / 5, maxi(0, wave - 1) % 5 + 1, spec)
	var cap: int = int(template.get("caps", {}).get(kind, 0))
	var active := 0
	for actor in enemies:
		if actor.alive and not actor.leaked and actor.kind == kind: active += 1
	return maxi(0, cap - active)


func try_spawn(kind: String, entry := -1.0) -> bool:
	if special_spawn_room(kind) <= 0: return false
	var at: float = entry if entry >= 0.0 else (world_rt.entry_s(wave) if world_rt != null else camps.camps[0].s)
	var lane_id: int = lanes.admission(kind, at)
	if lane_id == 99: return false
	if lanes.has_method("rank_entry"): at = lanes.rank_entry(kind, [lane_id], at)
	_spawn(kind, at, lane_id)
	enemies.back().lateral_offset = lane_id * lanes.rank_offset(kind)
	enemies.back().sync_position()
	return true


## Low-level creation is also used by fixture tests that deliberately stack actors.
func _spawn(kind: String, entry := -1.0, lane_id := 99) -> void:
	var e := Node3D.new()
	e.set_script(EnemyScript)
	add_child(e)
	e.setup(next_eid, kind, wave_hp(wave) * campaign.multiplier(wave, "hp", kind == "boss"), wb.curve, spec, wave, int(campaign.run.map_index) if campaign != null else 1)
	next_eid += 1
	e.s = entry if entry >= 0.0 else (world_rt.entry_s(wave) if world_rt != null else 0.0)
	if lane_id == 99:
		lane_id = lanes.admission(kind, e.s)
	# Low-level fixtures may overlap; managed waves choose a clear rank_entry first.
	if lane_id != 99:
		e.navigation = lanes
		e.lane = lane_id
		e.lateral_offset = lane_id * lanes.OFFSET
	e.refresh_visual(now, 0.0)
	if world_rt != null:
		world_rt.on_spawn(e)
	enemies.append(e)


func on_enemy_killed(e) -> void:
	if e.kind == "boss": camps.champion_killed()
	if e.kind == "mage" or not e.aura.is_empty():
		preload("res://scripts/enemy_auras.gd").on_mage_death(e, enemies)
	add_mana(float(e.mana_reward), e.global_position, "kill")
	add_stones(int(e.stones), e.global_position)


func add_mana(x: float, at: Vector3, why := "") -> void:
	mana += x
	if why != "kill" and x >= 1.0:
		vfx.float_text(at + Vector3(0, 0.3, 0), "+%d" % roundi(x), Color("#7FD3FF"), 28)


func add_stones(n: int, at: Vector3) -> void:
	stones += n
	vfx.float_text(at + Vector3(0, 0.5, 0), "+%d ◆" % n, Color("#C69CFF"), 30)
	changed.emit()


const DPS_WINDOW := 8.0


## Pruned at the writer: every tower's log stays a DPS_WINDOW-second window (it used to grow for the whole
## session for towers that were never selected).
func record_damage(tower_id: int, amount: float) -> void:
	if not dmg_log.has(tower_id):
		dmg_log[tower_id] = []
	var lst: Array = dmg_log[tower_id]
	lst.append([now, amount])
	while lst[0][0] < now - DPS_WINDOW:
		lst.pop_front()


func tower_dps(t) -> float:
	var lst: Array = dmg_log.get(t.tid, [])
	while not lst.is_empty() and lst[0][0] < now - DPS_WINDOW:
		lst.pop_front()
	var tot := 0.0
	for x in lst:
		tot += x[1]
	return tot / DPS_WINDOW


func notify(t: String) -> void:
	message = t
	message_t = 3.5
	changed.emit()


# ------------------------------------------------------------------ building

func tower_cost() -> int:
	return economy.tower_cost()


func mouse_cell() -> Variant:
	return mouse_cell_at(get_viewport().get_mouse_position())


## Screen (viewport pixels) → grid cell, plateau tops first. Independent of aspect ratio and camera angle.
func mouse_cell_at(mp: Vector2) -> Variant:
	var from := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	if absf(dir.y) < 1e-4:
		return null
	# elevated cells first: a ray hitting the plateau top (y = LEVEL_H) on a level-1 cell wins
	var hi := from + dir * ((LEVEL_H - from.y) / dir.y)
	var ch := WorldBuilder.world_to_cell(hi)
	if wb.level_of(ch) >= 1:
		return ch
	var hit := from + dir * (-from.y / dir.y)
	return WorldBuilder.world_to_cell(hit)


## Active paid body, from an armory drag or click selection.
func preview_body_index() -> int:
	var vp := get_viewport()
	if vp.gui_is_dragging():
		var dd = vp.gui_get_drag_data()
		if dd is Dictionary and dd.get("src") == "armory" and Towers.body_ok(dd.get("node")):
			return int(dd.idx)
		return -1
	return selected_body


func _update_ghost() -> void:
	var idx := preview_body_index()
	var over_world: bool = hud != null and get_viewport().gui_get_hovered_control() == hud.world_input
	if idx < 0 or idx >= armory.size() or not Towers.body_ok(armory[idx]) or not over_world:
		ghost.visible = false
		return
	var c = mouse_cell()
	var target = tower_under(get_viewport().get_mouse_position())
	if target != null:
		c = target.cell
	if c == null:
		ghost.visible = false
		return
	ghost.visible = true
	ghost.position = cell_world(c)
	var ok := can_use_tower_body(idx, c)
	for mi in ghost.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		m.albedo_color = Color(0.55, 1.0, 0.65, 0.45) if ok else Color(1.0, 0.45, 0.4, 0.45)


func build_range(c: Vector2i) -> float:
	return body_range({"tower": chosen_class, "rolls": Towers.roll_stats(seed_value, next_tid, "common")}, c)


func body_range(item: Dictionary, c: Vector2i) -> float:
	var cls: Dictionary = Towers.data().classes[item.tower]
	return (tower_range(cell_level(c)) + float(cls.get("range_add", 0.0)) + float(item.rolls.range_add)) * float(cls.get("range_mult", 1.0))


## Compatibility predicate for bot builds; paid body placement does not need stones.
func can_place(c: Vector2i) -> bool:
	if structures != null and structures.at_cell(c) != "": return false
	return wb.buildable.has(c) and cell_visible(c) and merchants.at_cell(c) == "" and stones >= tower_cost()


func buy_base_tower_reason(cls: String) -> String:
	if not Towers.data().classes.has(cls):
		return "merchant_invalid"
	if armory_free_slots("tower") < 1:
		return "merchant_full"
	if stones < tower_cost():
		return "merchant_stones"
	return ""


func buy_base_tower(cls: String) -> bool:
	var reason := buy_base_tower_reason(cls)
	if reason != "":
		notify(T.t(reason))
		return false
	var cost := tower_cost()
	var serial := maxi(next_tid, base_tower_serial)
	var item := {"tower": cls, "rarity": "common", "rolls": Towers.roll_stats(seed_value, serial, "common"), "paid": cost}
	if not store.put_armory(item):
		return false
	stones -= cost
	economy.tower_buys += 1
	base_tower_serial = serial + 1
	return _done(true)


func try_build(c: Vector2i) -> bool:
	if not wb.buildable.has(c) or not cell_visible(c) or merchants.at_cell(c) != "":
		notify(T.t("msg_cant_build"))
		return false
	var cost := tower_cost()
	if stones < cost:
		notify(T.t("msg_need_stones", {"n": cost}))
		return false
	stones -= cost
	economy.tower_buys += 1
	var t = place_tower(c, cost)
	var quality := "common"
	t.configure(chosen_class, quality, Towers.roll_stats(seed_value, t.tid, quality))
	t.pop_in()
	vfx.ring(t.position, Color("#EECB8E"), 2.2, 0.5)
	vfx.particles(t.position + Vector3(0, 0.3, 0), Color(1, 0.95, 0.8), Color(0.7, 0.6, 0.45), 16, 2.0, 0.1, 0.5)
	select_tower(t)
	base_tower_serial = maxi(base_tower_serial, next_tid)
	changed.emit()
	return true


## Create a tower on cell `c` without charging (used by try_build and by loading a save). `paid` = its price.
func place_tower(c: Vector2i, paid: int):
	wb.take_cell(c)
	var t := Node3D.new()
	t.set_script(TowerScript)
	add_child(t)
	t.position = cell_world(c)
	t.setup(self, next_tid, c)
	t.set_meta("paid", paid)
	next_tid += 1
	towers.append(t)
	artifacts.tower_placed(t)
	return t


func select_tower(t) -> void:
	selected_enemy = null
	selected_camp = -1
	selected_tower = t
	changed.emit()


func select_camp(id: int) -> void:
	selected_enemy = null
	selected_tower = null
	selected_body = -1
	selected_camp = id
	if hud != null:
		hud.set_panel_collapsed(true, true, false)
	changed.emit()


func select_enemy(enemy) -> void:
	if not preload("res://scripts/enemy_selection.gd").selectable(self, enemy): return
	selected_tower = null
	selected_body = -1
	selected_camp = -1
	selected_enemy = enemy
	if hud != null:
		hud.set_panel_collapsed(true, true, false)
	changed.emit()


## Grid indicators, every frame in real time: range of the hovered tower or of the build ghost,
## faint coverage of all towers while building, and the rune drop target while dragging.
var _cover_sig := -1
var _cover_cells: Array = []
var _cover_circles: Array = []


func _update_indicators() -> void:
	var vp := get_viewport()
	var over_world: bool = hud != null and vp.gui_get_hovered_control() == hud.world_input
	var dragging := vp.gui_is_dragging()
	var body_idx := preview_body_index()
	var has_body := body_idx >= 0 and body_idx < armory.size() and Towers.body_ok(armory[body_idx])
	hovered_tower = null
	if over_world:
		hovered_tower = tower_under(vp.get_mouse_position())
	if not dragging:
		drop_tower = null
	var hf := func(cc): return cell_height(cc)
	if has_body and over_world:
		var c = hovered_tower.cell if hovered_tower != null else mouse_cell()
		if c != null and in_map(c):
			var ok := can_use_tower_body(body_idx, c)
			range_ov.show_circles([[c, body_range(armory[body_idx], c)]], hf,
				Color(0.55, 1.0, 0.65, 0.16) if ok else Color(1.0, 0.45, 0.4, 0.12),
				Color(0.75, 1.0, 0.8, 0.85) if ok else Color(1.0, 0.55, 0.5, 0.7))
		else:
			range_ov.clear()
		var sig := towers.size()                 # coverage changes only when a tower or its range changes
		for t in towers:
			sig = hash([sig, t.cell, t.range_tiles()])
		if sig != _cover_sig:
			_cover_sig = sig
			var cover := {}
			for t in towers:
				for cc in range_cells(t.cell, t.range_tiles()):
					cover[cc] = true
			_cover_cells = cover.keys()
			_cover_circles = towers.map(func(t): return [t.cell, t.range_tiles()])
		cover_ov.show_circles(_cover_circles, hf, Color(1.0, 0.95, 0.8, 0.05), Color(1.0, 0.95, 0.8, 0.28), sig)
	else:
		cover_ov.clear()
		var show = drop_tower if drop_tower != null else hovered_tower
		if show != null and is_instance_valid(show):
			range_ov.show_circles([[show.cell, show.range_tiles()]], hf, Color(1.0, 0.93, 0.7, 0.13), Color(1.0, 0.93, 0.7, 0.75))
		else:
			range_ov.clear()
	# rune drag: every tower is a target (outlined); the one under the cursor shows the incoming rune
	var dd = vp.gui_get_drag_data() if dragging else null
	if has_body:
		var cells := []
		for c in wb.buildable:
			if can_use_tower_body(body_idx, c):
				cells.append(c)
		for t in towers:
			if can_use_tower_body(body_idx, t.cell):
				cells.append(t.cell)
		drop_ov.show_circles(cells.map(func(cc): return [cc, 0.62]), hf, Color(0.5, 0.9, 0.95, 0.10), Color(0.5, 0.9, 0.95, 0.9))
		_drop_ghost(null)
	elif dd is Dictionary and dd.get("src") == "armory" and Towers.passive_ok(dd.get("node")):
		var cells := []
		for t in towers:
			if t.passives.has(null):
				cells.append(t.cell)
		drop_ov.show_circles(cells.map(func(cc): return [cc, 0.62]), hf, Color(0.5, 0.9, 0.95, 0.10), Color(0.5, 0.9, 0.95, 0.9))
		_drop_ghost(null)
	elif dd is Dictionary and dd.get("src", "") in ["inv", "output"] and not Towers.is_passive(dd.get("node")) and not Towers.is_body(dd.get("node")) and not towers.is_empty():
		var cells := []
		for t in towers:
			cells.append(t.cell)
		drop_ov.show_circles(cells.map(func(cc): return [cc, 0.62]), hf, Color(0.5, 0.9, 0.95, 0.10), Color(0.5, 0.9, 0.95, 0.9))
		_drop_ghost(dd.node if drop_tower != null else null)
	else:
		drop_ov.clear()
		_drop_ghost(null)


func _drop_ghost(node) -> void:
	if node == null or drop_tower == null:
		if drop_ghost != null:
			drop_ghost.queue_free()
			drop_ghost = null
			drop_ghost_key = ""
			# drop_tower is already null after a drop or when the cursor left the tower: unhide every rune,
			# not only the current target (that left the dropped-on tower's rune invisible for good)
			for t in towers:
				t.preview_hide()
		return
	var key := "%s%d|%d" % [node.rune, int(node.grade), drop_tower.tid]
	if key != drop_ghost_key:
		if drop_ghost != null:
			drop_ghost.queue_free()
		for t in towers:
			t.preview_hide()
		drop_ghost_key = key
		drop_ghost = GLB.instance("runes/%s_g%d.glb" % [color_id(node.rune), int(node.grade)])
		drop_ghost.scale = Vector3.ONE * 0.5 * drop_tower.VIEW_SCALE
		add_child(drop_ghost)
		drop_tower.preview_hide(true)
		vfx.ring(drop_tower.position, element_color(spec.runes[node.rune].element, "glow"), 1.4, 0.35)
	var t := Time.get_ticks_msec() * 0.001
	drop_ghost.position = drop_tower.position + Vector3(0, drop_tower.RUNE_Y + 0.35 + sin(t * 6.0) * 0.08, 0)
	drop_ghost.rotation.y = t * 2.5


## The tower drawn under a screen point. With the 45° diagonal camera a tower covers screen pixels well above its
## own cell (its body and the rune on top), so picking by the ground cell under the cursor missed most clicks.
## Each tower is tested as a screen-space capsule from its base to its rune; the one nearest the camera wins.
func tower_at_screen(mp: Vector2):
	if cam == null:
		return null
	var px_per_unit: float = get_viewport().get_visible_rect().size.y / maxf(cam.size, 0.001)
	var r := 0.85 * px_per_unit                       # tower half width (1.6 units) + a little slack
	var best = null
	var best_y := -INF
	for t in towers:
		var a: Vector2 = cam.unproject_position(t.global_position)
		var b: Vector2 = cam.unproject_position(t.global_position + Vector3(0, t.RUNE_Y + 0.45, 0))
		var ab := b - a
		var k := clampf((mp - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if mp.distance_to(a + ab * k) <= r and a.y > best_y:     # lower base on screen = nearer the camera
			best = t
			best_y = a.y
	return best


## Tower under the cursor: its drawn body first, then the ground cell.
func tower_under(mp: Vector2):
	var t = tower_at_screen(mp)
	if t != null:
		return t
	var c = mouse_cell_at(mp)
	return tower_at_cell(c) if c != null else null


func tower_at_cell(c: Vector2i):
	for t in towers:
		if t.cell == c:
			return t
	return null


## Sell a tower: its rune goes back to the inventory (the sale fails if the inventory is full) and a share of
## the price paid comes back as mana stones.
func sell_tower(t) -> bool:
	if t == null or not t in towers:
		return false
	var returns: int = t.passives.filter(func(p): return p != null).size()
	if store.free_slots() < (1 if t.rune != null else 0):
		notify(T.t("msg_inv_full"))
		return false
	if armory_free_slots("passive") < returns:
		notify(T.t("merchant_full"))
		return false
	for p in t.passives:
		if p != null:
			armory_put(p)
	t.passives.fill(null)
	var refund: int = economy.tower_refund(t)
	if t.rune != null:
		inv_put(t.rune)
		t.set_rune(null)
	stones += refund
	t.cleanup()
	towers.erase(t)
	wb.release_cell(t.cell)
	dmg_log.erase(t.tid)
	if selected_tower == t:
		selected_tower = null
	t.queue_free()
	changed.emit()
	return true


## One owner for world clicks (the HUD's full-screen world_input and _unhandled_input both call it).
## Left: build / select. Right: cancel the build mode or selection; with nothing to cancel, send the scout wisp.
func world_click(button: int, screen_pos: Vector2) -> void:
	if structures != null and structures.is_open(): return
	if wave_state == "travel": return
	if not merchants.pending.is_empty():
		return
	var c = mouse_cell_at(screen_pos)
	var enemy = preload("res://scripts/enemy_selection.gd").under_screen(self, screen_pos) if button == MOUSE_BUTTON_LEFT and selected_body < 0 else null
	if button == MOUSE_BUTTON_LEFT:
		if c == null:
			return
		if selected_body >= 0:
			var target = tower_under(screen_pos)
			use_tower_body(selected_body, target.cell if target != null else c)
		elif enemy != null and tower_under(screen_pos) == null:
			select_enemy(enemy)
		elif structures != null and structures.at_cell(c) != "":
			structures.interact(structures.at_cell(c))
		elif camps.at_cell(c) >= 0:
			select_camp(camps.at_cell(c))
		elif merchants.at_cell(c) != "":
			open_merchant(merchants.at_cell(c))
		else:
			select_tower(tower_under(screen_pos))
	elif button == MOUSE_BUTTON_RIGHT:
		var had := selected_tower != null or selected_body >= 0 or selected_camp >= 0 or is_instance_valid(selected_enemy)
		selected_body = -1
		select_tower(null)
		if not had and world_rt != null and c != null:
			world_rt.send_probe(c)


## C / Home: put the castle in the middle of the screen (as far as the camera bounds allow; the apron keeps it inside).
func center_on_castle() -> void:
	if cam_rig != null and wb != null:
		cam_rig.focus(wb.castle_pos)


func _unhandled_input(ev: InputEvent) -> void:
	if structures != null and structures.is_open(): return
	if wave_state == "travel": return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			world_click(ev.button_index, ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_SPACE:
				toggle_pause()
			KEY_B:
				open_merchant()
			KEY_ESCAPE:
				selected_body = -1
				select_tower(null)
			KEY_N:
				start_wave()
			KEY_HOME:
				center_on_castle()
			KEY_F:
				hud.select_tab("craft")
			KEY_T:
				hud.select_tab("shop")
			KEY_1:
				set_speed(1.0)
			KEY_2:
				set_speed(2.0)
			KEY_3:
				set_speed(3.0)


# ------------------------------------------------------------------ speed

## While the menu modal owns the pause (_menu_paused), speed keys only change the speed and Space does nothing:
## the simulation must not run behind the menu. Closing the modal resumes (set_menu_pause).
func set_speed(x: float) -> void:
	speed = x
	if not _menu_paused:
		paused = false
	changed.emit()


func toggle_pause() -> void:
	if _menu_paused:
		return
	paused = not paused
	changed.emit()


var _menu_paused := false
var _menu_was_paused := false


## The menu modal owns pause while open and restores the prior pause state.
func set_menu_pause(on: bool) -> void:
	if on and not _menu_paused:
		_menu_was_paused = paused
		_menu_paused = true
		paused = true
	elif not on and _menu_paused:
		paused = _menu_was_paused
		_menu_paused = false
	changed.emit()


# ------------------------------------------------------------------ settings / save

func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if d is Dictionary:
			settings.merge(d, true)
			settings.erase("ui_scale")       # the UI scale setting is gone (fixed design size, AO1)
			settings.erase("ui_scale_rev")


func apply_setting(key: String, value) -> void:
	settings[key] = value
	ui_settings_version += 1
	changed.emit()
	_apply_settings()
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func _apply_settings() -> void:
	if hud != null and hud.right_panel != null and hud.panel_collapsed != bool(settings.get("panel_collapsed", true)):
		hud.set_panel_collapsed(bool(settings.get("panel_collapsed", true)), true, false)
	if world_env != null:
		Graphics.apply(args.get("gfx", settings.get("graphics", Graphics.DEFAULT)), world_env, sun, get_viewport())
	if cam_rig:
		cam_rig.pan_speed = 1.15 * float(settings.get("cam_speed", 1.0))
		cam_rig.edge_margin = 24.0 if settings.get("edge_pan", false) else 0.0
		cam_rig.impulse.enabled = bool(settings.get("camera_effects", true))
	if DisplayServer.get_name() != "headless" and not args.has("shots"):
		var mf := str(settings.get("max_fps", "vsync"))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if mf == "vsync" else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0 if mf == "vsync" else int(mf)
	if not args.has("shots"):
		var fs: bool = settings.get("fullscreen", false)
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and DisplayServer.get_name() != "headless":
			DisplayServer.window_set_mode(want)


static var pending_load = null
const SAVE_VERSION := SaveSystem.VERSION


func serialize() -> Dictionary:
	return saves.serialize()


## Apply a save Dictionary to this (freshly built, same seed) game.
func restore(d: Dictionary) -> bool:
	return saves.restore(SaveSystem.ints(d)) if saves.check(d) == "" else false


func save_game(path := SAVE_PATH) -> bool:
	return saves.save(path)


## Validates the file first; a bad file changes nothing. A save of the current map is applied in place; a save of
## another map reloads the scene with that seed.
func load_game(path := SAVE_PATH) -> bool:
	var d = saves.read(path)
	if d == null:
		return false
	var dw: Dictionary = d.get("world", {}) if d.get("world") is Dictionary else {}
	var same_world: bool = str(dw.get("kind", "classic")) == world_kind and (world_rt == null or int(dw.get("size", 0)) == world_rt.size)
	if int(d.seed) == seed_value and same_world and int(d.get("run", {}).get("map_index", 1)) == int(campaign.run.map_index):
		_clear_run()
		return saves.restore(d)
	pending_load = d
	if get_tree().reload_current_scene() != OK:
		pending_load = null                  # a static: never let it hijack a later scene
		notify(T.t("msg_load_failed", {"why": "reload"}))
		return false
	return true


## Remove everything a run owns (towers, summons, enemies, fields, items, prices) — the map stays.
func _clear_run() -> void:
	selected_enemy = null
	merchants.pending = {}
	selected_body = -1
	store.invalidate()
	for t in towers.duplicate():
		t.cleanup()
		wb.release_cell(t.cell)
		t.queue_free()
	towers.clear()
	for e in enemies:
		e.queue_free()
	enemies.clear()
	to_spawn.clear()
	spawn_gaps.clear()
	for f in combat.fields:
		vfx.field_end(f)
	combat.fields.clear()
	combat.membership.clear()
	combat.minis.clear()
	for i in INV_SIZE:
		inventory[i] = null
	armory.clear()
	armory.resize(ARMORY_SIZE)
	store.invalidate_armory()
	base_tower_serial = 0
	craft = {"base": null, "pending": {}, "output": null}
	unplaced_runes.clear()
	dmg_log.clear()
	economy = Economy.new(self)
	selected_tower = null
	selected_camp = -1
	lanes.serial = 0
	camps.preview(wave + 1)
	wave_state = "build"


# ------------------------------------------------------------------ inventory / runes
# Rune moves live in rune_store.gd (all-or-nothing, never lose or duplicate a rune); these wrappers keep the
# public API and refresh the HUD. Every operation returns true on success.

func rune_cost(rid: String) -> int:
	return economy.rune_cost(rid)


func inv_put(node) -> bool:
	var ok: bool = store.put(node)
	if ok:
		changed.emit()
	return ok


func armory_put(item) -> bool:
	return _done(store.put_armory(item))


func armory_free_slots(kind: String = "") -> int:
	return store.free_armory_slots(kind)


func inv_free_slots() -> int:
	return store.free_slots()


## bag: "inv" | "tower" | "passive". Raises the usable cell count of that bag (clamped to its size).
func unlock_slots(bag: String, n: int) -> void:
	if bag == "inv":
		inv_unlocked = clampi(inv_unlocked + n, 0, INV_SIZE)
	elif armory_unlocked.has(bag):
		armory_unlocked[bag] = clampi(int(armory_unlocked[bag]) + n, 0, ARMORY_PER_KIND)
	changed.emit()


func effective_mana_regen() -> float:
	return mana_regen * (artifacts.mana_regen_mult() if artifacts != null else 1.0)

## Base unlocks stay in the existing save field. Owned bonuses are derived once.
func armory_limit(kind: String) -> int:
	var held: int = 0
	for item in armory:
		if item != null and (item.has("tower") if kind == "tower" else item.has("passive")): held += 1
	return maxi(held, mini(ARMORY_PER_KIND, int(armory_unlocked.get(kind, 0)) + (artifacts.armory_bonus(kind) if artifacts != null else 0)))


func inventory_limit() -> int:
	return maxi(0, inv_unlocked - (structures.locked_slots() if structures != null else 0))


func inv_open(i: int) -> bool:
	return i >= 0 and i < inventory_limit()


func first_free_inv() -> int:
	for i in mini(inventory_limit(), inventory.size()):
		if inventory[i] == null:
			return i
	return -1


func all_items() -> Array:
	return store.all_items()


func _done(ok: bool) -> bool:
	changed.emit()
	return ok


func buy_rune(rid: String) -> bool:
	var c := rune_cost(rid)
	if mana < c:
		notify(T.t("msg_need_mana", {"n": c}))
		return false
	if not store.put({"rune": rid, "grade": 1, "grafts": {}}):
		notify(T.t("msg_inv_full"))
		return false
	mana -= c
	economy.on_rune_bought(rid)
	return _done(true)


func combine_fee(grade: int) -> int:
	return int(spec.economy.combine.fee_mana_per_target_grade_minus_1) * grade


func combine(a: int, b: int) -> bool:
	return _done(store.combine(a, b))


func _socket_fx(t) -> void:
	if t != null and t.rune != null:
		var el: String = spec.runes[t.rune.rune].element
		vfx.ring(t.position, element_color(el, "glow"), 1.8, 0.45)
		vfx.particles(t.position + Vector3(0, 2.0, 0), element_color(el, "hot"), element_color(el), 16, 2.2, 0.08, 0.5)


func socket(t, idx: int) -> bool:
	var ok: bool = store.socket(t, idx)
	if ok:
		_socket_fx(t)
	return _done(ok)


func socket_output(t) -> bool:
	var ok: bool = store.socket_output(t)
	if ok:
		_socket_fx(t)
	return _done(ok)


func unsocket(t) -> bool:
	return _done(store.unsocket(t))


func recipe(node) -> String:
	if Towers.is_body(node):
		return "body:%s:%s:%s" % [node.tower, node.rarity, JSON.stringify(node.rolls)]
	return "%s T%d" % [node.passive, int(node.tier)] if Towers.is_passive(node) else rl.canonical(node)


# ------------------------------------------------------------------ craft table

func craft_set_base(idx: int) -> bool:
	return _done(store.set_base(idx))


func craft_clear() -> bool:
	return _done(store.clear_table())


func open_abilities(node) -> Array:
	var r: Dictionary = spec.runes[node.rune]
	return r.abilities.filter(func(a): return int(a.grade) <= int(node.grade))


var _graft_cache: Dictionary = {}


## [ok, reasons] for grafting `donor` onto the current base's `ability` (cached; used every frame while dragging).
func graft_check(ability: String, donor) -> Array:
	if Towers.is_passive(donor) or Towers.is_body(donor):
		return [false, [T.t("passive_only")]]
	if craft.base == null or donor == null:
		return [false, ["no base rune"]]
	var key := "%s|%s|%s" % [recipe(craft.base), ability, recipe(donor)]
	if not _graft_cache.has(key):
		_graft_cache[key] = rl.check_graft(recipe(craft.base), ability, recipe(donor))
	return _graft_cache[key]


func craft_add(ability: String, idx: int, pick := "") -> bool:
	return _done(store.add_pending(ability, idx, pick))


func craft_remove_pending(ability: String, i: int) -> bool:
	return _done(store.remove_pending(ability, i))


func craft_ungraft(ability: String, i: int) -> bool:
	return _done(store.ungraft(ability, i))


func craft_fee() -> int:
	if craft.base == null:
		return 0
	var n: int = rl.node_size(craft.base)
	var fee := 0.0
	for ab in craft.pending:
		for d in craft.pending[ab]:
			n += rl.node_size(d)
			fee += rl.graft_fee(n)
	return artifacts.graft_price(fee * (structures.modifier("graft") if structures != null else 1.0))


func do_craft() -> bool:
	return _done(store.craft())


func take_output() -> bool:
	return _done(store.take_output())


func output_to_slot(i: int) -> bool:
	return _done(store.output_to_slot(i))


func passive_pack_cost() -> int:
	var pack: Dictionary = {"kind": "passive_wild", "size": "small", "quality": "common"}
	if artifacts.has("C02"):
		return artifacts.merchant_price(Packs.price(pack, economy.tower_cost(0, false)) * (structures.modifier("merchant") if structures != null else 1.0))
	return Packs.price(pack, economy.tower_cost(0))


func buy_passive_pack() -> bool:
	# Public bot API: a small common wild pack, with its first choice kept automatically.
	var cost := passive_pack_cost()
	if stones < cost or armory_free_slots("passive") < 1 or not merchants.pending.is_empty():
		return false
	var pack := {"kind": "passive_wild", "size": "small", "quality": "common"}
	var options := Packs.generate(seed_value, passive_pack_serial, pack, towers, artifacts.pack_extra_options("castle"))
	if not store.put_armory(options[0]):
		return false
	passive_pack_serial += 1
	artifacts.pack_bought("castle")
	stones -= cost
	return _done(true)


func open_merchant(id := "castle") -> void:
	if merchants.active(id) and hud != null:
		hud.open_merchant(id)


func can_use_tower_body(idx: int, c: Vector2i) -> bool:
	if idx < 0 or idx >= armory.size() or not Towers.body_ok(armory[idx]) or not cell_visible(c):
		return false
	var item: Dictionary = armory[idx]
	var t = tower_at_cell(c)
	if t == null:
		return wb.buildable.has(c) and merchants.at_cell(c) == ""
	if int(Towers.data().rarities[item.rarity].grade) < int(Towers.data().rarities[t.rarity].grade):
		return false
	var slots := int(Towers.data().rarities[item.rarity].slots)
	var back := 0
	for i in range(slots, t.passives.size()):
		if t.passives[i] != null:
			back += 1
	# excess passives return to the passive cells (AV2 / AV11 per-kind capacity); the consumed body frees a cell too
	return back == 0 or back <= mini(store.free_armory_slots("passive"), armory.count(null) + 1 - merchants.reserved_slots())


func use_tower_body(idx: int, c: Vector2i) -> bool:
	if not can_use_tower_body(idx, c):
		return false
	var item: Dictionary = armory[idx]
	var t = tower_at_cell(c)
	var back := []
	if t != null:
		var slots := int(Towers.data().rarities[item.rarity].slots)
		for i in range(slots, t.passives.size()):
			if t.passives[i] != null:
				back.append(t.passives[i])
	# The consumed body frees a slot before overflow passives return.
	armory[idx] = null
	if t == null:
		t = place_tower(c, int(item.get("paid", 0)))
		t.pop_in()
	t.configure(str(item.tower), str(item.rarity), item.rolls)
	for passive in back:
		store.put_armory(passive)
	store.invalidate_armory()
	selected_body = -1
	select_tower(t)
	return _done(true)


func equip_passive(t, slot: int, idx: int) -> bool:
	return _done(store.equip_passive(t, slot, idx))


func remove_passive(t, slot: int, idx := -1) -> bool:
	return _done(store.remove_passive(t, slot, idx))
