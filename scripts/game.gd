extends Node3D

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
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
const RoadRoute := preload("res://scripts/world/road_route.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const EnemyV3 := preload("res://scripts/enemy_v3_runtime.gd")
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
const Unlocks := preload("res://scripts/unlocks.gd")
const Targeting := preload("res://scripts/targeting.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")
const Account := preload("res://scripts/meta/account.gd")
const MetaRewards := preload("res://scripts/meta/meta_rewards.gd")
const Bodies := preload("res://scripts/bodies.gd")
const DamageLedger := preload("res://scripts/damage_ledger.gd")

const COLOR_ID := {"fire": "ates", "ice": "buz", "electric": "elektrik", "poison": "zehir", "water": "su",
	"stone": "tas", "light": "isik", "blood": "kan", "meteor": "meteor", "volcano": "volkan", "golem": "golem",
	"hive": "kovan", "mana": "mana", "wind": "wind"}
const ELEMENT_RUNE := {"fire": "fire", "ice": "ice", "electric": "electric", "poison": "poison", "water": "water",
	"physical": "stone", "light": "light", "blood": "blood", "impact": "meteor", "lava": "volcano", "arcane": "mana", "wind": "wind"}
const INV_SIZE := 24                   # rune cells (user 2026-11-05: the 8 added rune cells removed again); `inv_unlocked` stays generic
# Placeholder capacity comes from shop data, independently of the rune inventory.
var post_mat: ShaderMaterial          # screen post-process (vignette + castle-hurt red edge)
var hurt_flash := 0.0                  # 0..1, castle hit → red screen edge, decays in _process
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
var audio: AudioDirector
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
var wave_state := "build"               # build | spawning | fighting | resolve | travel | lost
var countdown := 20.0
var to_spawn: Array = []
var spawn_gaps: Array = []               # lane-admitted cadence
var spawn_timer := 0.0
var spawn_release: Array = []            # per to_spawn entry: wave time (s) before which it is held (mixed release)
var spawn_clock := 0.0                   # wave time since start_wave (simulation time)
var director_queue: Array = []
var spawn_paid: Array = []               # per entry: its cadence slot was already spent while it was held
var lanes
var camps
var selected_camp := -1
var selected_enemy = null
var next_eid := 0
var next_tid := 0
var enemies: Array = []
var sandbox := false                     # tools/sandbox.gd: endless enemies, unkillable castle, no economy
var castle_leak_debt := 0.0
var bodies_migration: Dictionary = {}     # VN3: report of the last pre-v12 save migrated to tower bodies (save_system)
var vnext_migration: Dictionary = {}       # report of the last pre-vNext save loaded (save_system.migration_report)
var v4_migration: Dictionary = {}          # V4 (2026-11-22): report of the last pre-v13 save loaded (save_system)
var dev_map := false                     # Settings → Developer Mode → Developer Test Map (scripts/dev/dev_session.gd)
var dev_lab = null                       # ui/dev_lab.gd on the dev map
var step_once := false                   # dev lab "Step": advance one simulation frame while paused               # fractional leak cost under a Stone Skin castle ward (vNext)
var sandbox_hp := -1.0                   # sandbox: base HP of every spawned enemy (before the kind multiplier)

# towers / runes
var towers: Array = []
var enemy_v3_zones: Array = []
var enemy_v3_portals: Array = []
var enemy_v3_zone_seq := 0
var chosen_class := "sharpshooter"
## VN3-2b: legacy save key kept for format compatibility (pre-VN3 pack serials round-trip); no live producer.
var passive_pack_serial := 0
var base_tower_serial := 0
var merchants
var court                               # scripts/castle_court.gd (run v3): annexes + merchant wagons
var selected_body := -1
var selected_tower = null
var ghost: Node3D
var armory: Array = []                 # body items only (VN3-2b); legacy migration overflow is retained
var inventory: Array = []               # INV_SIZE entries: node dict or null
var craft := {"base": null, "pending": {}, "output": null, "root_replacement": null}
var unplaced_runes: Array = []         # runes a load could not place anywhere (never dropped; inventory takes them back)
var message := ""
var _message_until_usec := 0
var message_t: float:
	get: return maxf(0.0, (_message_until_usec - Time.get_ticks_usec()) * 0.000001)
	set(seconds): _message_until_usec = Time.get_ticks_usec() + roundi(seconds * 1000000.0)
var speed := 1.0
## Gameplay V2 Model A (user 2026-12-01, final): there is NO tactical pause — no Space key, no pause button, no
## budget. The simulation stops only while a modal owns it: the Esc pause menu ("menu", every gameplay action locked,
## see can_act) or a structure decision ("structure"). Each modal holds its own claim (set_menu_pause(on, owner)),
## so one closing can never resume the game behind another.
## `_tool_freeze` is not a player feature: tests, bots and probes write `paused` to freeze the simulation between
## their own steps; no player input reaches it.
var _tool_freeze := false
var _pause_owners: Dictionary = {}
var paused: bool:
	get: return _tool_freeze or not _pause_owners.is_empty()
	set(v): _tool_freeze = v

var dmg_log: Dictionary = {}           # tower id -> Array[[time, amount]]
# grid indicators
var range_ov                            # hovered tower / build ghost range
var cover_ov                            # faint coverage of all towers while building
var drop_ov                             # rune drag: candidate towers + the one under the cursor
var cell_ov                             # build preview: the one cell under the cursor
var _ghost_ok := -1                     # ghost material set in use (1 valid, 0 invalid)
var hovered_tower = null
var drop_tower = null                   # tower under the cursor while a rune is dragged
var drop_ghost: Node3D
var drop_ghost_key := ""
var args := {}
## New runs use map layout v2. The Godot invariant runner turns it off: its frozen fixtures and baselines were made on
## v1 maps; tests/test_layout_v2.gd turns it back on for its own v2 game.
static var new_runs_layout_v2 := true
## World composition v3 (2026-11-27): meandering rivers, natural woodland massifs, mountain-anchored plateaus and
## distinct camp archetype silhouettes. Opt-in for new runs only; flagless saves keep v1/v2 deterministically.
static var new_runs_layout_v3 := true
## World composition v4 (final polish 2026-11-27, Neon work/world_v3_accept): broad aperiodic river bends, L / U / stepped
## plateaus, non-repeating camp module sets. New runs only; v3 saves keep v3.
static var new_runs_layout_v4 := true
## Roomier roadside / wild layout, new road runs only. Loaded runs keep their own modifier.
static var new_runs_layout_v5 := true
static var new_runs_roads := true
## Wider dressing is opt-in so existing seeds/saves retain their reserved structure cells.
static var new_runs_structure_spread := true
## VN3-1b: new runs start with the data/unlocks_v1.json starting unlocks. The Godot invariant runner opens everything
## (its frozen fixtures buy any rune family); VN3 tests turn it back off. Developer Mode always opens everything.
## Tools and bots (`--script` runs: research, balance and measurement harnesses) start fully unlocked so their
## frozen procedures keep working; real play (no --script) starts with the Grace Tree's starting unlocks.
## VN3-4: new runs meet the four V2 merchants; the Godot test runner keeps V1 for its frozen fixtures (like layout_v2).
static var new_runs_merchants_v2 := true
static var new_runs_all_unlocked: bool = "--script" in OS.get_cmdline_args()
var unlocks                              # scripts/unlocks.gd: run snapshot of the Grace Tree unlocks
## F2/F3 (2026-11-20): the persistent account (hrp wallet, claims, stats; scripts/meta/account.gd) and the run's hrp
## reward resolver. The Developer Test Map plays on a memory sandbox copy; `--script` processes on a memory account.
## The Godot invariant runner turns rewards off (its frozen structure fixtures count options); meta tests turn them on.
static var new_runs_meta_rewards := true
## Set by the main menu (ui/meta_menu.gd): "Yeni Koşu" must start a fresh run even if a parked dev run exists.
static var menu_new_run := false
## F5 "Play again": the next new run uses this seed (-1 = random).
static var replay_seed := -1
var account
var measurement_run_id := ""             # deterministic reward stream for script tools
var meta                                 # scripts/meta/meta_rewards.gd or null
var spec_fx                              # scripts/meta/spec_effects.gd: this run's Specialization effects (F7)
var mods                                 # scripts/meta/build_mods.gd: this run's Specialization modifiers (ST3)
var crit_on := false                     # ST3 crits (campaign modifier crit_v1: new runs only)
## ST3: new runs roll crits (tests/run_all.gd keeps frozen fixtures off unless a crit test switches it on).
static var new_runs_crit := true
## Supporter system (2026-11-24): new runs draw supporter bodies into merchant / pack pools (modifier supporters_v1);
## older saves regenerate their offers without them. tests/run_all.gd keeps frozen fixtures off.
static var new_runs_supporters := true
## Compact large world (user 2026-11-26): new runs use a moderately smaller 52x52 large world (modifier compact_world_v1);
## old saves and frozen test fixtures keep 64x64.
static var new_runs_compact_world := true
## Run v3 (Claude, 2026-12-07; docs/design/RUN_V3_MASTER_PLAN.md): six small strip maps, tiers/seals, v3 economy.
## ON for real play since 2026-12-08 (acceptance green). Script runs (`--script`: tests, bots, tools) keep the old flow
## unless they set it themselves or pass `run_v3`; saves keep their own flag.
static var new_runs_v3 := not OS.get_cmdline_args().has("--script")
const RunV3 = preload("res://scripts/run_v3.gd")
const V3Terrain = preload("res://scripts/v3_terrain.gd")
var events = null                         # run v3 castle events (scripts/events.gd); null on other runs
var threat_focus: Dictionary = {}        # UT13: {eid, until, wave} of this wave's first seen elite
var damage_ledger = DamageLedger.new()   # VN3-5c/5d: per-tower damage for the HUD panel and Extra Details (display)
const TutorialWorld := preload("res://scripts/tutorial_world.gd")
static var tutorial_requested := false
var tutorial
var intros
var telemetry                                                    # scripts/telemetry.gd
var runlog = preload("res://scripts/run_log.gd").new(self)   # game log (user 30 Nov): actions + per-wave build report
var settings := {"lang": "en", "numbers": true, "fullscreen": false, "cam_speed": 1.0, "edge_pan": false, "camera_effects": true,
	"reduced_motion": false, "max_fps": FramePacing.DEFAULT, "show_fps": false, "panel_collapsed": true, "graphics": "high", "upscale": "off", "autosave_keep": 5,
	"vol_master": 100, "vol_music": 100, "vol_sfx": 100, "vol_ui": 100, "vol_ambience": 100, "mute": false, "audio_candidates": AudioDirector.DEFAULT_CANDIDATES,
	"game_log": true, "introductions": true, "mute_unfocused": true, "pause_unfocused": false}
## Frame-rate limit choices (Menu → Settings), scripts/frame_pacing.gd: "vsync" = the monitor's rate; a number = that
## cap with vsync off (lower input delay). No "unlimited" (2026-11-26: it ran the GPU at 100 %).
const FramePacing := preload("res://scripts/frame_pacing.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const FPS_LIMITS := FramePacing.LIMITS
const SETTINGS_PATH := "user://runecraft_settings.json"
const SAVE_PATH := "user://runecraft_save.json"


## 4 Dec playtest telemetry: the first spawn of each kind stalled a frame (`sim.waves` up to 170 ms, `glb.load`) while
## its GLB was parsed. Parse every enemy model once while the map loads (GLB keeps the prototype cached); script runs
## skip it (tests measure their own loads).
func _prewarm_enemy_models() -> void:
	if "--script" in OS.get_cmdline_args():
		return
	var seen := {}
	for kind in EnemyScript.get_types(spec):
		# Spawns resolve the legacy key to a Duet variant (a/b/c) or a boss phase (p1–p3); warm every one of them so
		# no first b/c spawn or phase crossing parses a GLB mid-wave.
		for rel in EnemyScript.Art.all_paths(str(EnemyScript.get_types(spec)[kind].get("glb", ""))):
			if rel == "" or seen.has(rel):
				continue
			seen[rel] = true
			var n: Node3D = GLB.instance(rel, true)
			if n != null:
				n.free()


func _ready() -> void:
	args = _parse_args(OS.get_cmdline_user_args())
	_load_settings()
	audio = AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)
	add_child(FramePacing.new())             # background-window throttle (scripts/frame_pacing.gd)
	telemetry = preload("res://scripts/telemetry.gd").new()   # playtest telemetry (user 3 Dec), same switch as the game log
	telemetry.setup(self)
	add_child(telemetry)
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
	if replay_seed >= 0 and not args.has("seed"):
		seed_value = replay_seed                 # F5 "Play again": same map seed, a new run (new run id, new claims)
	replay_seed = -1
	var training := tutorial_requested
	tutorial_requested = false
	var loaded = null if training else pending_load
	pending_load = null
	var DevSession := preload("res://scripts/dev/dev_session.gd")
	if not training and DevSession.pending != null:
		# Developer Test Map: an isolated fresh scene; the campaign stays parked in DevSession.
		dev_map = true
		DevSession.active_preset = str(DevSession.pending)
		var preset: Dictionary = DevSession.PRESETS[DevSession.active_preset]
		DevSession.pending = null
		loaded = null
		args["world"] = str(preset.world)
		args["seed"] = int(preset.seed)
		seed_value = int(preset.seed)
	elif not training and loaded == null and not menu_new_run and not args.has("seed") and not args.has("econ") and not args.has("demo"):
		loaded = DevSession.recover_parked()   # the app closed while the dev map ran: the parked run comes back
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
	if training:
		seed_value = int(TutorialWorld.config().seed)
		world_kind = "large"
	campaign.run.seed = seed_value
	if loaded == null and new_runs_layout_v2:
		campaign.run.modifiers["layout_v2"] = true    # new runs: v2 map layout (world_gen.gd); saves keep their own
	if loaded == null and new_runs_layout_v3:
		campaign.run.modifiers["layout_v3"] = true    # new runs: v3 world composition (rivers/forests/plateaus/camps)
	if loaded == null and new_runs_layout_v4:
		campaign.run.modifiers["layout_v4"] = true    # new runs: v4 (broad river bends, composite plateaus, varied camps)
	if loaded == null and new_runs_structure_spread:
		campaign.run.modifiers["structure_spread_v1"] = true
	if loaded == null and new_runs_crit:
		campaign.run.modifiers["crit_v1"] = true      # ST3 crits (older saves keep playing without)
	if loaded == null and new_runs_supporters:
		campaign.run.modifiers["supporters_v1"] = true   # supporter bodies in random body pools (new runs only)
	if loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3")):
		campaign.run.modifiers["run_v3"] = true      # run v3: strip maps (world_gen.gd branches to strip_gen.gd)
		var forced_biome := str(args.get("biome", "")).strip_edges().to_lower()
		if forced_biome != "" and RunV3.has_biome(forced_biome):
			v3_state()["biomes"] = [forced_biome, forced_biome, forced_biome]
		else:
			v3_state()["biomes"] = RunV3.pick_run_biomes(int(campaign.run.seed))
		# dev/render only (tools/duet_render --seals): start with these seal modifiers, on this map's layout
		var forced_seals := str(args.get("seals", "")).strip_edges()
		if forced_seals != "":
			v3_state()["seal_mods"] = Array(forced_seals.split(",", false))
		if args.has("v3_map"):
			campaign.run["map_index"] = clampi(int(args.get("v3_map", "1")), 1, RunV3.cfg().run.maps.size())
		campaign.run.modifiers["v3_map"] = v3_map_modifier(int(campaign.run.map_index) if args.has("v3_map") else 1)
	if (loaded == null and world_kind == "large" and not dev_map
		and not campaign.run.modifiers.has("run_v3")
		and str(args.get("roads", "1")) != "0"
		and (args.has("roads") or (new_runs_roads and world_size in [0, 64]))):
		campaign.run.modifiers["roads_v1"] = true
		campaign.run.modifiers["roads_rev"] = preload("res://scripts/world/world_rules.gd").ROADS_APPROACH
		if new_runs_layout_v5: campaign.run.modifiers["layout_v5"] = true
	if loaded == null and new_runs_compact_world and not campaign.run.modifiers.has("roads_v1") and not campaign.run.modifiers.has("run_v3"):
		campaign.run.modifiers["compact_world_v1"] = true   # compact 52x52 large world (new runs only; saves keep their size)
	if training:
		campaign.run.modifiers = TutorialWorld.modifiers()
	artifacts = preload("res://scripts/artifacts.gd").new(self)
	if loaded != null and loaded.get("run") is Dictionary:
		campaign.restore(SaveSystem.restore_run(loaded, mana, stones))
	elif loaded == null:
		# a new run's id keys its hrp claims (old saves without one use "legacy-<seed>", see meta_rewards.gd)
		campaign.run["run_id"] = ("dev-%s-%08x" % [DevSession.active_preset, randi()]) if dev_map else Account.new_run_id()
	if loaded == null and not dev_map and measurement_run_id != "" and "--script" in OS.get_cmdline_args():
		campaign.run["run_id"] = measurement_run_id
	menu_new_run = false
	if training:
		campaign.run.run_id = "tutorial-" + Account.new_run_id()
	account = Account.memory() if training else (Account.shared().sandbox_copy() if dev_map else Account.shared())
	if loaded == null and RunV3.active(self):            # run v3: the faith tree decides the open map elements
		campaign.run.modifiers["v3_map"] = v3_map_modifier(int(campaign.run.map_index))
		preload("res://scripts/meta/faith_tree.gd").migrate(account)          # once per old account (plan §9)
		var fresh := str(preload("res://scripts/meta/faith_tree.gd").state(account).get("fresh_mechanic", ""))
		if fresh != "":                                # the new mechanic of this run, introduced once
			var fnode: Dictionary = preload("res://scripts/meta/faith_tree.gd").node(fresh)
			notify_key.call_deferred("v3_new_mechanic", T.t("v3_new_mechanic", {"name": T.t(str(fnode.get("name_key", fresh)))}))
			preload("res://scripts/meta/faith_tree.gd").state(account).erase("fresh_mechanic")
		preload("res://scripts/meta/faith_tree.gd").on_run_start(account)
	_build_world()
	lanes = preload("res://scripts/enemy_lanes.gd").new(self)
	camps = preload("res://scripts/enemy_camps.gd").new(self)
	if camps.roads_v1:
		camps.preview(1)
		world_rt.update_rift()
	if loaded != null:
		unlocks = Unlocks.restore(loaded.get("unlocks"))     # pre-VN3 saves: everything open (no content loss)
	elif training:
		unlocks = Unlocks.from_account(account)
	# NOTE: in --script processes new_runs_all_unlocked defaults true (see :198), so script-mode run_v3 games get everything() unless the caller sets it false — court_shot.gd does, v3_ui_shot.gd does not. Player mode (no --script) always takes the faith branch below.
	elif dev_map or new_runs_all_unlocked:
		unlocks = Unlocks.everything()
	elif RunV3.active(self):
		unlocks = preload("res://scripts/meta/faith_tree.gd").build_unlocks(account)   # run v3: faith tree unlocks (K3)
		v3_state()["unlocked_event_groups"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "event_group")
		v3_state()["open_merchants"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "merchant")
	else:
		unlocks = Unlocks.from_account(account)               # F4: start + the account's owned Grace nodes
	spec_fx = SpecEffects.from_build(unlocks.spec_build)       # F7: the run's frozen Specialization build
	sync_build()
	if artifacts != null: artifacts.sync_effects()             # tree v2: owned artifacts' granted effects
	merchants = Merchants.new(self)
	merchants.v2 = training or loaded == null and new_runs_merchants_v2      # a save restores its own flag
	merchants.setup()
	if RunV3.active(self) and loaded == null:
		_setup_v3_events()
		merchants.v3_on_map_start(int(campaign.run.map_index))
	_setup_court(loaded == null)
	structures = preload("res://scripts/structures.gd").new(self)
	meta = MetaRewards.new(self, account) if new_runs_meta_rewards and not training else null
	structures.setup()
	hud = HudScript.new()
	add_child(hud)
	hud.setup(self)
	if not training:
		notify_key("msg_intro_wisp", T.t("msg_intro_wisp" if world_rt != null and not world_rt.no_scout else "msg_intro"))
	_apply_settings()
	if loaded != null:
		saves.restore(loaded)
		if court != null: court.arrive(false)          # the restored map's wagons stand parked
	elif RunV3.active(self):
		preload("res://scripts/v3_artifacts.gd").on_run_start(self)   # run v3 start + faith/artifact bonuses
	elif camps != null and camps.roads_v1 and camps.data.has("economy"):
		var v2e: Dictionary = camps.data.economy
		if v2e.has("start_mana"):
			mana = float(v2e.start_mana)
		if v2e.has("start_stones"):
			stones = int(v2e.start_stones)
	if training:
		var cfg := TutorialWorld.config()
		mana = float(cfg.start_mana)
		stones = int(cfg.start_stones)
		for family in cfg.starter_runes:
			store.put({"rune": family, "grade": 1, "grafts": {}})
		tutorial = preload("res://scripts/tutorial.gd").new()
		add_child(tutorial)
	if RunV3.active(self) and loaded != null:
		_setup_v3_events()
	intros = preload("res://scripts/intro_director.gd").new()
	add_child(intros)
	if RunV3.active(self) and int(campaign.run.map_index) == 1 and wave == 0 and not v3_state().has("start_artifact"):
		structures.open_run_start.call_deferred()
	intros.setup(self)
	if tutorial != null:
		tutorial.setup(self)
	if loaded != null:
		intros.observe_silently()     # a loaded run never replays intros for structures it already explored
	else:
		intros.discover()
	if hud != null:                   # the start wallet was set after hud.setup: no count-up animation on frame 1
		hud.shown_mana = mana
		hud.shown_stones = stones
	if dev_map:
		_setup_dev_map()
	if not training and (args.has("demo") or args.has("econ") or args.has("auto") or args.has("savetest")):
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
	if loaded == null and not training and not dev_map and account != null and account.persistent():
		saves.autosave()
		preload("res://scripts/meta/progression.gd").begin_run(account, str(campaign.run.get("run_id", "")))
	_loading_warmup.call_deferred()


func _setup_v3_events() -> void:
	events = preload("res://scripts/events.gd").new(self)
	var saved = v3_state().get("events")
	var index := int(campaign.run.map_index)
	if saved is Dictionary and not saved.is_empty():
		events.from_blob(saved)
	else:
		events.schedule(str(RunV3.map_info(index).kind), index, campaign.map_seed())


## Loading screen warm-up (user 4 Dec: "a loading screen at the start"; playtest telemetry: the first spawn of a kind
## and the first shot of an ability stalled a frame — GLB parse, material / pipeline compile). Under the cover every enemy model is shown once in front of the camera and every ability plays its VFX once, then the
## cover fades. The game is not paused (paused VFX would freeze and play after the cover); the run starts in its build
## phase, so nothing happens meanwhile. Script runs (tests, tools) skip it.
func _loading_cover_wanted() -> bool:
	return not (("--script" in OS.get_cmdline_args() and OS.get_environment("RC_FORCE_LOADING") != "1") or DisplayServer.get_name() == "headless")


func _loading_warmup() -> void:
	if not _loading_cover_wanted():
		return
	var is_v3 := RunV3.active(self)
	var ls
	if is_v3:
		var V3T := preload("res://ui/v3_transition.gd")
		var m_idx := int(campaign.run.map_index) if campaign != null else 1
		var bdef := RunV3.biome_def(v3_biome(m_idx))
		ls = V3T.current_root(get_tree())
		if ls == null:
			ls = V3T.open_root(get_tree(), m_idx, {}, bdef)
		else:
			ls.update_header(m_idx, {}, bdef)
			if not ls.visible:
				ls.open(m_idx, {}, bdef)
		_v3_ls = ls
		if ls != null:
			ls.set_map(map)
			ls.set_progress(0.30, T.t("v3_loading_stage_build"))
	else:
		var LS := preload("res://ui/loading_screen.gd")
		ls = LS.current(get_tree())
		if ls == null:
			ls = LS.open(get_tree())
	if ls == null:
		return
	await get_tree().process_frame
	if wb != null and wb.terrain != null:             # the staged first-load terrain (see _build_world)
		var slice_i := 0
		while not wb.terrain.ready_for_play:
			await get_tree().process_frame
			slice_i += 1
			if is_v3 and is_instance_valid(ls):
				ls.set_progress(minf(0.5, 0.30 + float(slice_i) * 0.01))
	var focus: Vector3 = cam_rig._target if cam_rig != null and cam_rig.get("_target") != null else wb.castle_pos
	var shown: Array = []
	var seen := {}
	var types: Dictionary = EnemyScript.get_types(spec)
	var i := 0
	for kind in types:
		var rel := EnemyScript.Art.resolve(str(types[kind].get("glb", "")))
		if rel == "" or seen.has(rel):
			continue
		seen[rel] = true
		# Variants b/c and boss phases share these material flags, so one compiled look per kind covers them.
		# three copies: the shared (emission-primed) look, a flashing copy and a fading death copy, so all three
		# material variants are compiled here and never mid-wave (6 Dec hitch probe)
		for variant in ["base", "flash", "fade"]:
			var n: Node3D = GLB.instance(rel, true)
			if n == null:
				break
			EnemyScript.prime_model(n)
			if variant != "base":
				for mi in n.find_children("*", "MeshInstance3D", true, false):
					var m := mi as MeshInstance3D
					if m.mesh == null: continue
					for si in m.mesh.get_surface_count():
						var src := m.get_active_material(si)
						if src is BaseMaterial3D:
							var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
							if variant == "flash":
								mat.emission = Color.WHITE
								mat.emission_energy_multiplier = 1.0
							else:
								mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
								mat.albedo_color.a = 0.5
							m.set_surface_override_material(si, mat)
			add_child(n)
			n.position = focus + Vector3(float(i % 6) - 2.5, 0.0, float(i / 6) - 1.0)
			shown.append(n)
			i += 1
		if is_v3 and seen.size() % 3 == 0:
			await get_tree().process_frame
	if is_v3 and is_instance_valid(ls):
		ls.set_progress(0.58, T.t("v3_loading_stage_terrain"))
		await get_tree().process_frame
	# the dying enemy's own contact-shadow node (the batch draws it as a MultiMesh, a different pipeline)
	var cs := MeshInstance3D.new()
	EnemyScript._init_contact_shadow()
	cs.mesh = EnemyScript._shadow_mesh
	cs.material_override = EnemyScript._shadow_mat
	add_child(cs)
	cs.position = focus + Vector3(0.0, 0.02, 2.0)
	shown.append(cs)
	var k := 0
	if vfx != null and vfx.has_method("ability_fx"):
		vfx.prewarm(focus,shown)
		for rid in spec.get("runes", {}):
			var r: Dictionary = spec.runes[rid]
			var el := str(r.get("element", "arcane"))
			for ab in r.get("abilities", []):
				vfx.ability_fx(str(ab.get("id", "")), focus + Vector3(float(k % 8) - 3.5, 0.3, float(k / 8 % 4) - 1.5), el, int(ab.get("grade", 1)))
				k += 1
				if k % 12 == 0:
					await get_tree().process_frame
			vfx.hit(focus, el, false)
	if is_v3 and is_instance_valid(ls):
		ls.set_progress(0.84, T.t("v3_loading_stage_ready"))
	# Exercise the world and placement clocks under the loading cover.
	var was_muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	if vfx != null:
		var j := 0
		for ev in ["castle_leak", "camp_cleared", "camp_collapse", "death_wave", "tower_build", "tower_sell", "rune_socket"]:
			vfx.event(ev, focus + Vector3(float(j) - 3.0, 0.0, 2.5), "arcane")
			j += 1
	for _f in 3:
		await get_tree().process_frame
	for n in shown:
		n.queue_free()
	await get_tree().create_timer(0.6 if is_v3 else 1.0, true, false, true).timeout     # let the warm-up effects run out under the cover
	# user 14 Dec: "some effects play at the start point when the game begins" — the longer warm-up effects (trails,
	# collapses, lingering rings) outlived the cover. Nothing real is on screen yet: clear every display pool.
	if vfx != null and vfx.has_method("clear_display"):
		vfx.clear_display()
		vfx.drop_movers()
	AudioServer.set_bus_mute(0, was_muted)
	if is_instance_valid(ls):
		if is_v3:
			ls.set_progress(1.0, T.t("v3_loading_stage_ready"))
		ls.finish()


func _exit_tree() -> void:
	if account != null: account.flush_faith()
	runlog.flush()
	# Scene reload/quit never leaves a worker using script state after its owner is gone.
	if _map_worker != null and _map_worker.is_started():
		_map_worker.wait_to_finish()
	_map_worker = null
	# Delayed gameplay events are lambdas that capture combat/minis: drop them so that cycle cannot outlive the game.
	if combat != null:
		combat.scheduled.clear()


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
		var t_gen := Time.get_ticks_usec()
		map = prepared if not prepared.is_empty() else world_rt.generate(seed_value)
		world_rt.size = int(map.size.x)
		world_size = world_rt.size
		world_rt.make_visibility(map)
		var t_build := Time.get_ticks_usec()
		# User 13 Dec ("the loading screen must not freeze"): under the player's loading cover the first load stages
		# the terrain over frames like a map transition does (5.8 s of one frame before); tests stay synchronous.
		if prepared.is_empty() and _loading_cover_wanted():
			map["_staged_terrain"] = true
		wb.build(map, self, world_rt.vis)
		if prepared.is_empty() and campaign != null:      # first load (tools/load_freeze_probe.gd reads these)
			campaign.generation_ms = (t_build - t_gen) / 1000.0
			campaign.build_ms = (Time.get_ticks_usec() - t_build) / 1000.0
	else:
		map = prepared if not prepared.is_empty() else MapGen.generate(seed_value, 22, 14)
		wb.build(map, self)
	_setup_env()
	_setup_atmos()
	vfx = VfxScript.new()
	vfx.name = "Vfx"
	add_child(vfx)
	vfx.setup(self, cam)
	combat = Combat.new(self, spec)
	if world_rt != null:
		world_rt.attach()
	ghost = GLB.instance("units/tower.glb")
	ghost.scale = Vector3.ONE * preload("res://scripts/tower.gd").VIEW_SCALE
	_ghost_materials()
	ghost.visible = false
	add_child(ghost)
	range_ov = Overlay.new(); add_child(range_ov)
	cell_ov = Overlay.new(); add_child(cell_ov)
	cover_ov = Overlay.new(); add_child(cover_ov)
	drop_ov = Overlay.new(); add_child(drop_ov)
	drop_ov.pulse_amp = 0.45
	_world_nodes = get_children().filter(func(n): return not before.has(n))


var sun: DirectionalLight3D
var world_env: Environment


func _setup_env() -> void:
	sun = DirectionalLight3D.new()
	# VN2 look (2026-11-18, user reference: voxel diorama): key light from the front-right of the default view so one
	# face of every block is lit and the other sits in sky fill, long readable cast shadows; brighter key (was 0.58,
	# yaw -22). Penumbra comes from shadow_blur + the ultra soft-shadow filter (graphics.gd), not light_angular_distance
	# (PCSS turned voxel shadows grainy in tools/lookdev.gd variants ref_sun/vn2b).
	sun.rotation_degrees = preload("res://scripts/world/footprints.gd").SUN_ROTATION_DEG   # pre-rendered footprints match it
	sun.light_energy = float(args.get("sun", "0.94"))
	sun.light_color = Color(1.0, 0.94, 0.83)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.6       # 0.6 (visual v1) striped flat voxel faces with shadow acne; 1.0 still did (2026-11-08)
	# One sun, two cascades; shorter reach concentrates the existing shadow budget on voxel bodies.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 86.0      # AF12: cover distance 60 + half of the new size-52 view
	add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	world_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0E1410")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#A8CCF0")      # luminous sky-blue fill lifts cast shadows into cool painterly tone
	env.ambient_light_energy = float(args.get("amb", "0.46"))
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(args.get("exp", "1.02"))
	env.tonemap_white = 5.5
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# 3 Dec perf ("apply 2"): the half-resolution level 1 is the costly one and adds little on this scene; level 2
	# takes over its share (glow measured 0.65–0.7 ms in total, docs/research/static_world_perf_2026-12-03.md).
	env.set_glow_level(1, 0.0)
	env.set_glow_level(2, 1.25)
	env.set_glow_level(3, 0.55)
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.03
	we.environment = env
	add_child(we)
	Graphics.apply(args.get("gfx", settings.get("graphics", Graphics.DEFAULT)), env, sun, get_viewport())
	Graphics.apply_upscale(settings.get("upscale", "off"), args.get("gfx", settings.get("graphics", Graphics.DEFAULT)), get_viewport())
	sync_shadow_mode()
	var gnb: Node = preload("res://scripts/world/ground_noise_bake.gd").new()   # 3 Dec perf: static ground noise once
	gnb.setup(self)
	add_child(gnb)
	gnb.bake()
	_prewarm_enemy_models()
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
	sm.set_shader_parameter("vignette_strength", 0.13)
	post_mat = sm
	rect.material = sm
	post.add_child(rect)


var atmos: Node3D = null      # scripts/world/biome_atmos.gd: per-biome light, grade, wind, clouds, weather (display only)


## Biome atmosphere for the current map (asrin 2026-12-18). Classic/legacy maps (no v3 biome) keep the plain look.
func _setup_atmos() -> void:
	atmos = preload("res://scripts/world/biome_atmos.gd").new()
	add_child(atmos)
	var v3: Variant = map.get("v3") if map is Dictionary else null
	atmos.setup(self, str(v3.biome) if v3 is Dictionary and v3.has("biome") else "")


## Camera rig: fixed 45° pitch, diagonal view (never along a map axis), WASD/arrows arcade pan, wheel zoom at the
## cursor, middle-drag grab, Q/E smooth 90° turns to the next corner. It never shows anything outside the tiled area
## (map + apron), even fully zoomed out or mid-rotation.
func _frame_camera() -> void:
	var w: float = map.size.x * WorldBuilder.TILE
	var h: float = map.size.y * WorldBuilder.TILE
	var centre := Vector3((map.size.x - 1) * WorldBuilder.TILE * 0.5, 0.0, -(map.size.y - 1) * WorldBuilder.TILE * 0.5)
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / vp.y
	var free_w := 0.74                    # the right panel covers the rest
	var size := maxf(h * sin(deg_to_rad(45.0)) + 3.0, (w + 2.0) / (aspect * free_w))
	cam_rig = CameraRig.new()
	cam_rig.name = "CameraRig"
	cam_rig.input_gate = guide_gate
	cam_rig.player_moved.connect(_tutorial_camera_event.bind("camera_moved"))
	cam_rig.player_zoomed.connect(_tutorial_camera_event.bind("camera_zoomed"))
	add_child(cam_rig)
	cam_rig.min_size = 8.0
	cam_rig.max_size = size * 1.25
	var b: Rect2 = wb.bounds.grow(-0.6)
	var focus := centre
	if world_rt != null:
		# large world: start close to the castle, looking from the castle's side of the map so the path runs
		# away from the viewer; zooming out may show the whole (fogged) world
		size = 24.0
		cam_rig.max_size = clampf(cam_rig.max_size * 0.84, size, 52.0)      # AF12: +30%; the footprint still fits map + apron
		cam_rig.yaw_index = cam_rig.corner_facing(wb.castle_pos - centre)
		focus = wb.castle_pos + cam_rig.screen_up() * 1.0
	if map.get("v3") is Dictionary:
		# G5 / H12: v3 strip map camera bounds include every camp position + 3 tiles (6 world units) so every camp
		# centre can be panned into the visible play area at any zoom / corner.
		var pts: Array[Vector2] = [Vector2(wb.castle_pos.x, wb.castle_pos.z)]
		for camp in map.v3.get("camps", []):
			if camp is Dictionary and camp.has("cell"):
				var cp: Vector3 = cell_world(Vector2i(camp.cell))
				pts.append(Vector2(cp.x, cp.z))
		for camp in map.get("road_net", {}).get("camps", []):
			if camp is Dictionary and camp.has("cell"):
				var cp2: Vector3 = cell_world(Vector2i(camp.cell))
				pts.append(Vector2(cp2.x, cp2.z))
		var lo := pts[0]
		var hi := pts[0]
		for pt in pts:
			lo.x = minf(lo.x, pt.x)
			lo.y = minf(lo.y, pt.y)
			hi.x = maxf(hi.x, pt.x)
			hi.y = maxf(hi.y, pt.y)
		var must_reach := Rect2(lo, hi - lo).grow(6.0)
		cam_rig.min_target_bounds = must_reach
		b = b.merge(must_reach)
	# keep the focus in the part of the screen the right panel leaves free
	var shift := (size * aspect) * (1.0 - free_w) * 0.5
	cam_rig.setup(cam, b, focus + cam_rig.screen_right() * shift, size)
	audio.attach_listener(cam, cam_rig.distance)


# ------------------------------------------------------------------ grid helpers

func cell_level(c: Vector2i) -> int:
	return wb.level_of(c)


func cell_height(c: Vector2i) -> float:
	return float(wb.level_of(c)) * WorldBuilder.LEVEL_H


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


func path_point(s_tiles: float, route: Curve3D = null) -> Vector3:
	return RoadRoute.point(wb.curve if route == null else route, s_tiles)


# ------------------------------------------------------------------ colours

func color_id(rune_id: String) -> String:
	var custom := str(spec.get("runes", {}).get(rune_id, {}).get("color_id", ""))
	if not custom.is_empty() and colors.has(custom):
		return custom
	return COLOR_ID.get(rune_id, rune_id if colors.has(rune_id) else "mana")


func rune_colors(rune_id: String) -> Dictionary:
	var rdef: Dictionary = spec.get("runes", {}).get(rune_id, {})
	if rdef.get("colors") is Dictionary and rdef.colors.has("core"):
		return rdef.colors
	return colors.get(color_id(rune_id), colors["mana"])


func element_color(el: String, which := "mid") -> Color:
	var rid: String = ELEMENT_RUNE.get(el, el if spec.get("runes", {}).has(el) else "mana")
	var c: Dictionary = rune_colors(rid)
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
func is_tutorial() -> bool:
	return campaign != null and bool(campaign.run.modifiers.get("tutorial", false))

func time_mult() -> float:
	if paused or wave_state in ["lost", "travel", "tutorial_won"]:
		return 0.0
	return speed * (intros.HOLD if intros != null and intros.holding() else 1.0)


# ------------------------------------------------------------------ Gameplay V2 loop (docs/gameplay_v2, D1–D6)

## D2: waves start only on the player's command (no countdown, no early-call bonus).
func manual_start() -> bool:
	return is_tutorial() or bool(spec.waves.get("manual_start", false))

## D6: no mana from waiting. Old tools may still switch the regen back on through the spec.
func passive_mana() -> bool:
	return not is_tutorial() and bool(spec.economy.get("passive_mana", true))

## D3: combat is read-only. The one predicate every state-changing command checks (not only the UI), so shortcuts,
## drag-drop and callbacks obey it too. The Esc pause menu (the only player pause, Model A) refuses every gated
## action in any state; a structure decision's own modal pause does not (its choice is the action).
## Dev map and sandbox keep free control. `action` names the command for messages/telemetry only.
func can_act(_action := "") -> bool:
	if wave_state == "tutorial_won": return false
	if dev_map or sandbox or not bool(spec.waves.get("combat_lock", false)):
		return true                                   # dev tools, and the old loop (frozen fixtures, old tools)
	if genuinely_paused():
		return false
	return not wave_state in ["spawning", "fighting", "resolve", "travel", "lost"]

## can_act + the player-facing refusal (one short notice). Returns true when the action may run.
func gate(action: String, details: Dictionary = {}) -> bool:
	if intros != null and intros.holding():
		return false
	if not guide_gate(action, details):
		return false
	if can_act(action):
		return true
	notify_key("msg_combat_locked", T.t("msg_paused_locked" if genuinely_paused() else "msg_combat_locked"))
	return false


func guide_gate(action: String, details: Dictionary = {}, notify := true) -> bool:
	if action in ["shop", "merchant", "buy_body", "buy_rune"] and bazaar_closed():
		if notify: notify_key("v3_seal_bazaar_closed", T.t("v3_seal_bazaar_closed"))
		return false
	if intros != null and intros.holding():
		return false
	if tutorial == null or tutorial.allowed(action, details):
		return true
	if notify:      # preview predicates (hover, ghost, camera keys every frame) ask silently
		notify_key("tut_not_yet", T.t("tut_not_yet"))
	return false

const PerfS := preload("res://scripts/perf_sections.gd")

func _process(real_dt: float) -> void:
	PerfS.begin("game.pre")
	if intros != null:
		intros.advance(real_dt)
	if hurt_flash > 0.0 and post_mat != null:
		hurt_flash = maxf(0.0, hurt_flash - real_dt * 1.4)
		post_mat.set_shader_parameter("hurt", hurt_flash)
	if merchants != null:
		merchants.process()
	_update_audio(real_dt)
	_update_indicators()
	var dt := real_dt * time_mult()           # 0 while paused or lost (the one predicate)
	PerfS.end("game.pre")
	if dev_map:
		_dev_tick()
		if step_once and dt == 0.0:
			step_once = false
			dt = speed / 60.0                  # dev lab "Step": exactly one simulation frame
	PerfS.begin("world_rt")
	if world_rt != null:
		world_rt.process(real_dt, dt)
	PerfS.end("world_rt")
	if dt == 0.0:
		_update_ghost()
		return
	# ST3 5x speed: one simulation step never exceeds MAX_SIM_DT (the measured step-size equivalence bound,
	# tools/dt_equivalence.py). Speeds up to 3x keep the single step exactly as before (also on slow frames).
	var n := maxi(1, ceili(dt / MAX_SIM_DT - 1e-6)) if speed > 3.0 else 1
	for i in n:
		if i > 0 and time_mult() == 0.0:
			break                               # lost / travel / paused inside this frame: stop like a single step would
		_sim_step(dt / float(n))
	PerfS.begin("cleanup")
	_cleanup_dead()
	_update_ghost()
	PerfS.end("cleanup")


const MAX_SIM_DT := 0.05


func _sim_step(dt: float) -> void:
	now += dt
	# Passive income (old loop only, D6): preparation income ends with the countdown, early calls pay its unused part.
	if passive_mana():
		mana += effective_mana_regen() * (minf(dt, maxf(0.0, countdown)) if wave_state == "build" else dt)
	PerfS.begin("sim.waves")
	_waves(dt)
	PerfS.end("sim.waves")
	PerfS.begin("sim.auras")
	if lanes.has_method("begin_step"): lanes.begin_step()
	# Support pulses precede ordinary status aging/movement in both runtimes.
	for actor in enemies:
		if not actor.support.is_empty():
			preload("res://scripts/enemy_support.gd").step(actor, enemies, now, dt, combat.stats)
	EnemyV3.step(self, dt)
	aura_timer += dt
	if aura_timer >= 0.20:
		aura_timer = fmod(aura_timer, 0.20)
		preload("res://scripts/enemy_auras.gd").update_auras(enemies)
	PerfS.end("sim.auras")
	PerfS.begin("sim.sort")
	var movers := enemies.duplicate()
	if movers.size() > 1:
		if map.has("road_net"):
			# 3 Dec CPU pass: progress once per actor, then a native lexicographic sort of [-progress, eid, index] —
			# exactly the old order (progress descending, ties by eid) without a GDScript comparator per comparison.
			var keys: Array = []
			keys.resize(movers.size())
			for i in movers.size():
				keys[i] = [-RoadRoute.progress(movers[i]), int(movers[i].eid), i]
			keys.sort()
			var ordered: Array = []
			ordered.resize(movers.size())
			for i in keys.size():
				ordered[i] = movers[int(keys[i][2])]
			movers = ordered
		else:
			movers.sort_custom(func(a, b): return a.s > b.s)
	PerfS.end("sim.sort")
	PerfS.begin("sim.enemies")
	var base_speed_tiles: float = float(spec.reference.wave.speed_tiles_s)
	var curse_speed_mult: float = _roads_curse_mult("short_fuse")
	for e in movers:
		if not e.alive or (e.leaked and RoadRoute.is_network(e.path)):
			continue
		PerfS.begin("e.statuses")
		combat.tick_statuses(e, dt)
		PerfS.end("e.statuses")
		if not e.alive:
			continue
		var sf: float = e.speed_factor(now)
		var sp: float = e.base_speed * sf * base_speed_tiles * curse_speed_mult
		PerfS.begin("e.move")
		if sp > 0.0:
			combat.move(e, sp * dt, false)
		PerfS.end("e.move")
		PerfS.begin("e.visual")
		e.refresh_visual(now, dt, sf)
		PerfS.end("e.visual")
		PerfS.begin("e.world")
		if world_rt != null:
			world_rt.update_enemy(e)
		PerfS.end("e.world")
		var end_margin := 0.0001 if RoadRoute.is_network(e.path) else 0.4
		if e.alive and e.path != null and e.s * WorldBuilder.TILE >= e.path.get_baked_length() - end_margin:
			_leak(e)
	PerfS.end("sim.enemies")
	PerfS.begin("sim.fields")
	combat.update_fields(dt)
	PerfS.end("sim.fields")
	PerfS.begin("sim.scheduled")
	combat.step_scheduled(dt)
	PerfS.end("sim.scheduled")
	if dev_lab != null:
		dev_lab.lab.step(dt)
	PerfS.begin("sim.minis")
	combat.minis.step(dt)
	PerfS.end("sim.minis")
	PerfS.begin("sim.support")
	combat.support.step(dt)                    # supporters: coverage + automatic targets + aggregated support (5 Hz)
	PerfS.end("sim.support")
	PerfS.begin("sim.towers")
	for t in towers:
		t.step(dt)
	if lanes.has_method("end_step"): lanes.end_step()
	PerfS.end("sim.towers")
	if wave_state == "lost":
		return


func _cleanup_dead() -> void:
	if is_instance_valid(selected_enemy) and (not selected_enemy.alive or selected_enemy.leaked):
		selected_enemy = null
		changed.emit()
	var any_dead := false
	for e in enemies:
		if not e.alive or e.leaked:
			any_dead = true
			break
	if not any_dead:
		return
	for e in enemies.duplicate():
		if not e.alive or e.leaked:
			if dev_lab != null:
				dev_lab.lab.on_enemy_removed(e, e.leaked)
			combat.remove_field_enemy(e, "leaked" if e.leaked else "died")
			if telemetry != null: telemetry.enemy_removed(e)
			enemies.erase(e)
			if not e.leaked:
				vfx.death(e)
				e.play_death()
			else:
				e.queue_free()


func _leak(e) -> void:
	e.leaked = true
	if camps.roads_v1: camps.record_outcome(e.camp_id, e.kind, true)
	if not e.aura.is_empty(): preload("res://scripts/enemy_auras.gd").update_auras(enemies)
	combat.remove_field_enemy(e, "leaked")
	combat.count("leak")
	if sandbox:                               # tools/sandbox.gd: the castle never falls
		return
	# vNext Stone Skin support adapter: an active castle ward softens leaks (fractional debt, never a skipped leak).
	var cost := float(camps.champion_castle_damage(e.camp_id)) if (e.kind == "boss" and camps.roads_v1) else (2.0 if e.kind == "boss" else 1.0)
	if e.kind == "boss" and RunV3.active(self) and camps.roads_v1:      # run v3 / K9: proportional to the HP it kept
		var arch := str(camps.camps[e.camp_id].get("archetype", "camp")) if e.camp_id >= 0 and e.camp_id < camps.camps.size() else "camp"
		cost = float(RunV3.champion_leak(arch, float(e.hp) / maxf(1.0, float(e.max_hp)), int(events.ledger_delta("champion_leak_base")) if events != null else 0))
	if now < float(combat.castle_ward.until):
		cost *= 1.0 - clampf(float(combat.castle_ward.pct), 0.0, 1.0)
		combat.count("guard.castle_leak")
	castle_leak_debt += cost
	var whole := int(floor(castle_leak_debt + 1e-9))
	castle_leak_debt -= whole
	castle_hp -= whole
	cam_rig.impact(0.85 if e.kind == "boss" else 0.35)
	hurt_flash = minf(1.0, hurt_flash + (0.9 if e.kind == "boss" else 0.55))     # red screen edge (post shader `hurt`)
	var impact: Vector3 = e.path.get_point_position(e.path.point_count - 1) if RoadRoute.is_network(e.path) else wb.castle_pos
	if not vfx.event("castle_leak", impact + Vector3(0, 0.6, 0), "blood"):      # the castle takes the hit
		vfx.particles(impact + Vector3(0, 1.2, 0), Color(1, 0.6, 0.5), Color(0.8, 0.2, 0.2), 20, 3.0, 0.1, 0.6)
	if castle_hp <= 0:
		castle_hp = 0
		wave_state = "lost"
		vfx.event("defeat", wb.castle_pos, "blood")
		notify_key("msg_castle_fell", T.t("msg_castle_fell", {"n": wave}))
		saves.write_run_record()        # user 2026-11-19: a lost run stays inspectable (user://runecraft_last_run.json)
		runlog.wave_end("lost")
		runlog.add("run_end", {"result": "lost"})
		settle_run("lost")
	changed.emit()


# ------------------------------------------------------------------ waves

func _waves(dt: float) -> void:
	match wave_state:
		"build":
			if manual_start():
				return                              # D2: unlimited preparation; start_wave() comes from the player
			countdown -= dt
			if countdown > 0.0 and countdown <= 3.0 and ceili(countdown) != ceili(countdown + dt):
				audio.play("wave.countdown_tick")
			if countdown <= 0.0:
				start_wave()
		"spawning":
			spawn_clock += dt
			if camps.roads_v1 and not camps.streams.is_empty():
				for stream: Dictionary in camps.streams:
					if not stream.troops.is_empty(): _spawn_rank(stream, dt, 0.0)
				if camps.streams.all(func(stream): return stream.troops.is_empty()): wave_state = "fighting"
			else:
				var stream := {"id": -1, "route": camps.spawn_curve(), "troops": to_spawn,
					"gaps": spawn_gaps, "release": spawn_release, "paid": spawn_paid, "timer": spawn_timer}
				_spawn_rank(stream, dt, camps.spawn_s())
				spawn_timer = stream.timer
				if to_spawn.is_empty(): wave_state = "fighting"
		"resolve":
			_continue_director_resolve()
		"fighting":
			if enemies.is_empty():
				if camps.roads_v1 and not camps.launched.is_empty():
					_resolve_directed_wave()
					return
				wave_state = "build"
				countdown = 15.0 * structures.modifier("countdown")
				if not camps.finish_wave():
					wave -= 1
					camps.preview(wave + 1)
					notify_key("campaign_boss_retry", T.t("campaign_boss_retry"))
					changed.emit()
					return
				if meta != null: meta.on_wave_cleared()
				if events != null: events.on_wave_cleared(wave)      # run v3: castle letters (K19)
				economy.on_wave_cleared()
				merchants.on_wave_cleared()
				audio.play("wave.cleared")
				var reward := wave_clear_reward(wave)
				add_mana(reward, wb.castle_pos, "wave_clear")
				runlog.wave_end("cleared")
				var deciding: bool = structures.after_camp(wave)
				if wave >= camps.last_wave() and not deciding:
					wave_state = "travel"
					if hud != null:
						hud.veil.visible = true
						var focus: Control = get_viewport().gui_get_focus_owner()
						if focus != null: focus.release_focus()
					notify_key("campaign_won", T.t("campaign_won", {"n": campaign.run.map_index}))
					runlog.add("map_end", {"result": "won", "map": int(campaign.run.map_index)})
					_next_map.call_deferred()
					changed.emit()
					return
				camps.preview(wave + 1)
				if world_rt != null:
					world_rt.update_rift()
				notify_key("msg_wave_cleared_reward", T.t("msg_wave_cleared_reward", {"n": wave, "reward": roundi(reward)}))
				saves.autosave()                  # user 2026-11-19: every cleared wave, rolling backups
				changed.emit()



func _stream_released(troops: Array, release: Array, i: int) -> bool:
	# Hand-authored tool queues carry no release plan.
	return release.size() != troops.size() or float(release[i]) <= spawn_clock


func _stream_head(troops: Array, release: Array) -> int:
	for i in troops.size():
		if _stream_released(troops, release, i): return i
	return -1


func _spawn_rank(stream: Dictionary, dt: float, start: float) -> void:
	stream.timer -= dt
	var troops: Array = stream.troops
	var gaps: Array = stream.gaps
	var release: Array = stream.release
	var paid: Array = stream.paid
	var head := _stream_head(troops, release)
	if stream.timer <= 0.0 and head >= 0:
		var entry := start
		var route: Curve3D = stream.route
		var troop := str(troops[head])
		var kind := RunV3.troop_kind(troop)
		if _special_spawn_cap(kind, int(stream.id)) <= 0:
			# Older saves can carry a precomputed illegal escort. Keep its release slot and admit a regular.
			kind = "normal"
			troops[head] = kind
			troop = kind
		var count := 1
		while kind != "boss" and count < lanes.COUNT and head + count < troops.size() and troops[head + count] == troop and _stream_released(troops, release, head + count):
			count += 1
		# held units before the head still spend their cadence slot at their old moment, so the rest of the
		# army keeps the old timeline (no earlier slow units, no shorter wave)
		var held_gap := 0.0
		for i in head:
			if i < paid.size() and not bool(paid[i]):
				paid[i] = true
				held_gap += float(gaps[i]) if i < gaps.size() else 0.0
		var room: int = special_spawn_room(kind, int(stream.id))
		count = mini(count, room)
		var slots: Array = []
		if count > 0:
			slots = lanes.admit_rank(kind, count, entry, route) if camps.roads_v1 else lanes.admit_rank(kind, count, entry)
		if not slots.is_empty():
			if lanes.has_method("rank_entry"):
				entry = lanes.rank_entry(kind, slots, entry, route) if camps.roads_v1 else lanes.rank_entry(kind, slots, entry)
			var delay := 0.0
			for lane_id in slots:
				troops.remove_at(head)
				_spawn(kind, entry, int(lane_id), int(stream.id), null, int(stream.get("wave", wave)), true, troop == RunV3.ELITE_ESCORT)
				if head < release.size(): release.remove_at(head)
				var was_paid: bool = head < paid.size() and bool(paid[head])
				if head < paid.size(): paid.remove_at(head)
				var e = enemies.back()
				var base_lat: float = float(lane_id) * lanes.rank_offset(kind)
				var varied_lat: float = lanes.natural_lateral(e, base_lat)
				var stagger: float = EnemyScript.rank_stagger_for(e.eid, int(lane_id)) if slots.size() > 1 else 0.0
				var staggered_s: float = maxf(0.0, entry + stagger)
				var p_varied: Vector3 = lanes.position_on(staggered_s, varied_lat, route) if camps.roads_v1 else lanes.position_at(staggered_s, varied_lat)
				if lanes._motion_clear(e, p_varied, p_varied):
					e.s = staggered_s
					e.spawn_s = e.s
					e.lateral_offset = varied_lat
				else:
					var p_lat: Vector3 = lanes.position_on(entry, varied_lat, route) if camps.roads_v1 else lanes.position_at(entry, varied_lat)
					e.lateral_offset = varied_lat if lanes._motion_clear(e, p_lat, p_lat) else base_lat
				e.set_meta("army_rank", lanes.rank_serial)
				e.set_meta("army_rank_size", count)
				e.sync_position()
				if not camps.roads_v1: camps.sent()
				var gap: float = float(gaps.pop_at(head)) if head < gaps.size() else 0.0
				if not was_paid: delay += gap
			lanes.rank_serial += 1
			stream.timer += minf(delay, 0.6) + held_gap
		else:
			stream.timer = held_gap               # lanes full: retry next frame (after a slot just spent)


func _resolve_directed_wave() -> void:
	if RunV3.active(self) and not dev_map:
		var record_bonus := RunV3.pay_record_wave(account, campaign.run)
		if record_bonus > 0.0: runlog.add("faith_record", {"map": int(campaign.run.map_index), "faith": record_bonus})
	if account != null: account.flush_faith()
	wave_state = "resolve"
	director_queue = camps.resolve_directed()
	var waves_done: Array = [wave - 1, wave] if v3_double else [wave]
	var reward := 0.0
	for w in waves_done:
		if meta != null: meta.on_wave_cleared()
		if events != null: events.on_wave_cleared(w)
		economy.on_wave_cleared()
		merchants.on_wave_cleared()
		reward += wave_clear_reward(w)
	reward *= v3_double_mult()
	v3_double = false
	audio.play("wave.cleared")
	add_mana(reward, wb.castle_pos, "wave_clear")
	runlog.wave_end("cleared")
	notify_key("msg_wave_cleared_reward", T.t("msg_wave_cleared_reward", {"n": wave, "reward": roundi(reward)}))
	_continue_director_resolve()


func _continue_director_resolve() -> void:
	if structures.is_open(): return
	while not director_queue.is_empty():
		var offer: Dictionary = director_queue.pop_front()
		if structures.open_camp_resolution(offer): return
	wave_state = "build"
	countdown = 0.0
	if tutorial != null: tutorial.reveal_scheduled_camp(wave + 1)
	camps.preview(wave + 1)
	world_rt.update_rift()
	saves.autosave()
	if camps.schedule.is_empty():
		runlog.add("map_end", {"result": "won", "map": int(campaign.run.map_index)})
		complete_map()
	else:
		changed.emit()



func complete_map() -> void:
	if wave_state != "build" or wave < camps.last_wave() or structures.is_open(): return
	if is_tutorial():
		wave_state = "tutorial_won"
		if hud != null: hud.run_end.show_end(true)
		changed.emit()
		return
	if RunV3.active(self) and int(campaign.run.map_index) >= RunV3.map_count():
		vfx.event("victory", wb.castle_pos, "light")
		wave_state = "run_won"                         # run v3: the sixth map ends the run (K24)
		runlog.add("run_end", {"result": "won", "map": int(campaign.run.map_index)})
		if meta != null: meta.on_map_completed()
		settle_run("won")                              # a won run ends: kills credited, faith tree unlocks (10 Dec 2026)
		if hud != null and hud.get("run_end") != null: hud.run_end.show_end(true)
		changed.emit()
		return
	if RunV3.active(self) and str(v3_state().get("seal_chosen_for", "")) != str(int(campaign.run.map_index) + 1):
		if structures.open_seal(): return             # run v3 (K2): the player picks the next map's seal first
	wave_state = "travel"
	if hud != null and not RunV3.active(self): hud.veil.visible = true
	notify_key("campaign_won", T.t("campaign_won", {"n": campaign.run.map_index}))
	_next_map.call_deferred()
	changed.emit()

## A short victory beat, then release the old map before allocating the next one.
func _next_map() -> void:
	if meta != null: meta.on_map_completed()
	if events != null:                                 # run v3: unanswered letters take their ignore card
		events.expire_all()
		events.on_map_end()
	if RunV3.active(self):
		merchants.v3_on_map_end()
		# K2: beating the first biome's boss (map 2) at start tier N opens start tier N + 1 for the account
		if int(campaign.run.map_index) == 2 and account != null:
			var won_at := int(v3_state().get("start_tier", 0))
			RunV3.bestiary(account)
			account.data.v3["max_tier"] = clampi(maxi(int(account.data.v3.get("max_tier", 0)), won_at + 1), 0, int(RunV3.cfg().run.max_start_tier))
	if RunV3.active(self): _v3_salvage()               # K13/K41: towers and runes dissolve into mana and stones
	await get_tree().create_timer(1.6 if RunV3.active(self) else 1.0).timeout
	campaign.run.carry = {"mana": mana, "stones": stones, "artifacts": artifacts.ids()}
	# K2: pick the seal while map_index still names the finished map (the offers are keyed on the next one)
	var seal: Dictionary = v3_pick_seal() if RunV3.active(self) else {}
	campaign.run.map_index = int(campaign.run.map_index) + 1
	if RunV3.active(self):
		var info := RunV3.map_info(int(campaign.run.map_index))
		v3_apply_seal(seal)                            # the chosen seal sets tier step, modifiers and reward
		campaign.run.modifiers["v3_map"] = v3_map_modifier(int(campaign.run.map_index))   # after the seal: carries seal_mods
		var ls := _v3_loading()
		if ls != null:
			ls.open(int(campaign.run.map_index), seal, RunV3.biome_def(v3_biome(int(campaign.run.map_index))))   # K38 / D10
			ls.set_progress(0.15, T.t("v3_loading_stage_gen"))
			await get_tree().process_frame
		economy.tower_buys = 0                         # tower prices start from the base on every map
		if events != null: events.schedule(str(info.kind), int(campaign.run.map_index), campaign.map_seed())
		economy.supporter_buys = 0
	campaign.run.modifiers.erase("director_interim_layout")
	seed_value = campaign.map_seed()
	artifacts.on_new_map()
	damage_ledger.new_map()
	# One CPU worker computes pure map data while the main thread keeps the victory HUD responsive.
	# No scene nodes, GLBs, resources or shared RNG enter the worker.
	var started: int = Time.get_ticks_usec()
	_map_worker = Thread.new()
	var generate: Callable = preload("res://scripts/world/world_gen.gd").generate.bind(seed_value, world_size, world_size, int(world_rt.apron), true, campaign.run.modifiers.duplicate(true), int(campaign.run.map_index)) if world_rt != null else MapGen.generate.bind(seed_value, 22, 14)
	var prepared: Dictionary = {}
	if _map_worker.start(generate) == OK:
		while _map_worker.is_alive(): await get_tree().process_frame
		prepared = _map_worker.wait_to_finish()
	_map_worker = null
	campaign.generation_ms = (Time.get_ticks_usec() - started) / 1000.0
	if _v3_ls != null and _v3_ls.visible:
		_v3_ls.set_map(prepared)
		_v3_ls.set_progress(0.42, T.t("v3_loading_stage_build"))
		await get_tree().process_frame
	if not prepared.is_empty() and world_rt != null: prepared["_staged_terrain"] = true
	wave = 0 # merchant setup must roll the new map's wave-zero stock
	rebuild_map(prepared)
	if RunV3.active(self) and not dev_map:
		RunV3.note_map_reached(account, campaign.run)
	preload("res://scripts/v3_artifacts.gd").on_map_start(self)
	wave_state = "travel"
	if _v3_ls != null and _v3_ls.visible:
		_v3_ls.set_progress(0.70, T.t("v3_loading_stage_terrain"))
		await get_tree().process_frame
	var terrain_started: int = Time.get_ticks_usec()
	if world_rt != null:
		var slice_i := 0
		while not wb.terrain.ready_for_play:
			await get_tree().process_frame
			slice_i += 1
			if _v3_ls != null and _v3_ls.visible:
				_v3_ls.set_progress(minf(0.94, 0.70 + float(slice_i) * 0.04))
		campaign.max_terrain_slice_ms = wb.terrain.max_setup_slice_ms
	campaign.terrain_ms = (Time.get_ticks_usec() - terrain_started) / 1000.0
	wave = 0
	now = 0.0
	next_eid = 0
	next_tid = 0
	passive_pack_serial = 0
	wave_state = "build"
	countdown = 20.0 * structures.modifier("countdown")
	if hud != null: hud.veil.visible = false
	if _v3_ls != null and _v3_ls.visible:
		_v3_ls.set_progress(1.0, T.t("v3_loading_stage_ready"))
		_v3_ls.finish()
	castle_hp = castle_max
	camps.preview(1)
	notify_key("campaign_started", T.t("campaign_started", {"n": campaign.run.map_index}))
	changed.emit()

## Run v3 map modifier for the strip generator: kind, index, biome, open map elements and active seal modifiers.
func v3_map_modifier(index: int) -> Dictionary:
	var open: Array = preload("res://scripts/meta/faith_tree.gd").open_list(account, "map_element") if account != null else []
	var seal_mods: Array = []
	if campaign != null and campaign.run.get("v3") is Dictionary:
		var sm = campaign.run.v3.get("seal_mods", [])
		if sm is Array:
			seal_mods = sm.duplicate()
	return preload("res://scripts/v3_artifacts.gd").patch_map_modifier(self, {
		"kind": str(RunV3.map_info(index).kind),
		"index": index,
		"camps": (RunV3.map_info(index).get("camps", []) as Array).duplicate(),
		"biome": v3_biome(index),
		"elements_open": open,
		"seal_mods": seal_mods,
		"gen": 3,                                      # strip generator 3 (2: meandering rivers; 3: strip-only + detour barriers); saved maps keep theirs
	})


## Active biome id for map `index` (maps 1-2 = biomes[0], 3-4 = [1], 5-6 = [2]). Old saves without `biomes` stay on meadow.
func v3_biome(index: int = -1) -> String:
	if campaign == null or not (campaign.run.get("v3") is Dictionary):
		return RunV3.default_biome()
	var m_idx: int = int(campaign.run.map_index) if index < 1 else index
	return RunV3.biome_for_map(campaign.run.v3.get("biomes", []), m_idx)


## Run v3 run state (campaign.run["v3"]): seal / start tier, introduced kinds, pending events. Created on demand.
func v3_state() -> Dictionary:
	if not campaign.run.get("v3") is Dictionary: campaign.run["v3"] = {}
	var v: Dictionary = campaign.run.v3
	for key in ["seal_add", "start_tier", "introduced"]:
		if not v.has(key): v[key] = 0
	if not v.get("intro") is Dictionary: v["intro"] = {}
	return v


func v3_tier() -> int:
	var v := v3_state()
	return RunV3.tier(int(campaign.run.map_index), int(v.seal_add), int(v.start_tier))


var _v3_ls: Control = null
func _v3_loading() -> Control:
	var V3T := preload("res://ui/v3_transition.gd")
	var shared = V3T.current_root(get_tree()) if get_tree() != null else null
	if shared != null and is_instance_valid(shared):
		_v3_ls = shared
		return _v3_ls
	if _v3_ls != null and is_instance_valid(_v3_ls):
		return _v3_ls
	var opened = V3T.open_root(get_tree(), int(campaign.run.map_index) if campaign != null else 1) if get_tree() != null else null
	if opened != null:
		_v3_ls = opened
		return _v3_ls
	if hud == null: return null
	_v3_ls = V3T.new()
	_v3_ls.name = "V3Transition"
	hud.root.add_child(_v3_ls)
	return _v3_ls


## Run v3 elites (BALANCE.md §3.2): from tier 3 the first 1 (tier 5+: 2) regular spawns of a wave are elites —
## x3 HP, x1.1 size, x3 stones, faith weight 4 (read by enemy_camps record_outcome through e.v3_state.elite).
func _v3_maybe_elite(e, spawn_wave: int) -> void:
	var cfg: Dictionary = RunV3.cfg().wave.elite
	var k := v3_tier()
	if k < int(cfg.from_tier): return
	var quota := 0
	for row in cfg.per_wave:
		if k >= int(row[0]): quota = int(row[1])
	var v := v3_state()
	var key := "elites_%d_%d" % [int(campaign.run.map_index), spawn_wave]
	if int(v.get(key, 0)) >= quota: return
	v[key] = int(v.get(key, 0)) + 1
	_v3_apply_elite(e)


func _v3_apply_elite(e) -> void:
	var cfg: Dictionary = RunV3.cfg().wave.elite
	e.max_hp *= float(cfg.hp)
	e.stones = int(e.stones) * int(cfg.stones_mult)
	e.v3_state["elite"] = true
	e.scale *= float(cfg.scale)


## Run v3 gate element (MAPS.md §3): pay stones in prep; during the next wave the road around the gate is slowed.
## Run v3 double wave (MASTER_PLAN §5 / BALANCE.md §5; Claude 2026-12-08): the next two waves march together for
## +25 % mana, stones and Faith. Only when the two waves come from different camps (normal maps: W1+W2 and W4+W5;
## never on the boss map), so every camp still resolves exactly one attack.
var v3_double := false

func v3_double_mult() -> float:
	if not v3_double:
		return 1.0
	var bonus := float(RunV3.cfg().wave.double_wave_bonus)
	if events != null:
		for entry: Dictionary in events.ledger():
			if entry.type == "wave_preview":
				bonus += float(entry.params.get("double_wave_bonus_add", 0.0))
	return 1.0 + bonus


func v3_seal_reward_mult() -> float:
	return float(v3_state().get("seal_mult", 1.0)) if RunV3.active(self) else 1.0

## Run v3 (MAPS.md §2): a range ring drawn from high ground gets a gold edge, so the range bonus reads at a glance.
const HIGH_RING_EDGE := Color(0.91, 0.77, 0.42, 0.95)
func _range_edge(cell: Vector2i, base: Color) -> Color:
	return HIGH_RING_EDGE if RunV3.active(self) and V3Terrain.on_high(self, cell) else base

func can_double_wave() -> bool:
	if not RunV3.active(self) or wave_state != "build" or camps == null or not camps.roads_v1 or paused: return false
	if RunV3.is_boss_map(int(campaign.run.map_index)): return false
	if structures != null and structures.is_open(): return false
	var n := wave + 1
	if n + 1 > camps.last_wave(): return false
	if camps.is_final_attack(n) or camps.is_final_attack(n + 1): return false
	var a: Array = camps.plan(n)
	var b: Array = camps.plan(n + 1)
	if a.is_empty() or b.is_empty(): return false
	for id in a:
		if id in b: return false
	return true

func start_double_wave() -> void:
	if not can_double_wave(): return
	v3_double = true
	start_wave()
	if wave_state == "build": v3_double = false      # start refused


func v3_close_gate() -> bool:
	if not RunV3.active(self) or wave_state != "build" or V3Terrain.gate_road(self).is_empty(): return false
	if int(v3_state().get("gate_wave", -1)) == wave + 1: return false
	if stones < V3Terrain.GATE_STONES:
		notify_key("msg_need_stones", T.t("msg_need_stones", {"n": V3Terrain.GATE_STONES}))
		return false
	stones -= V3Terrain.GATE_STONES
	v3_state()["gate_wave"] = wave + 1
	runlog.add("gate_close", {"wave": wave + 1})
	changed.emit()
	return true


## Run v3 seals (K2): two offers for the next map (the first is always plain). The transition panel stores the
## player's pick in v3_state().seal_pick; without a pick the plain seal is used.
func v3_seal_offers() -> Array:
	var v := v3_state()
	var key := str(int(campaign.run.map_index) + 1)
	var extra := 0
	if events != null:
		for entry: Dictionary in events.ledger():
			if entry.type == "seal_preview": extra += maxi(0, int(entry.params.get("extra_choices", 1)))
	if not v.get("seal_offers") is Dictionary or str(v.seal_offers.get("for", "")) != key or int(v.seal_offers.get("extra", 0)) != extra:
		var run_seed := int(campaign.run.seed)
		var seals := RunV3.roll_seals(run_seed, int(key))
		for i in extra:
			seals.append(RunV3.roll_seals(hash([run_seed, "extra_seal", i]), int(key))[1])
		v["seal_offers"] = {"for": key, "extra": extra, "seals": seals}
	return v.seal_offers.seals


func v3_pick_seal() -> Dictionary:
	var v := v3_state()
	var picked = v.get("seal_picked")
	v.erase("seal_picked")
	var index := int(v.get("seal_pick", 0))
	v.erase("seal_pick")
	if picked is Dictionary:
		return picked
	# Older pending saves have only the index and the displayed offer list.
	var cached = v.get("seal_offers", {})
	var for_map := str(int(campaign.run.map_index) + 1)
	var offers: Array = cached.seals if cached is Dictionary and str(cached.get("for", "")) == for_map and cached.get("seals") is Array and not cached.seals.is_empty() else v3_seal_offers()
	return offers[clampi(index, 0, offers.size() - 1)]


func v3_apply_seal(seal: Dictionary) -> void:
	var v := v3_state()
	v["seal_add"] = int(seal.get("tier_add", 0))
	v["seal_mods"] = (seal.get("mods", []) as Array).duplicate()
	v["seal_mult"] = 1.0 + float(seal.get("reward", 0.0))
	v["seal_relic_choices"] = int(seal.get("relic_choices", 0))   # Seals v2: doom = one more card per champion relic pick
	castle_max = preload("res://scripts/v3_artifacts.gd").castle_max_hp(self)


## One currently active coupon per successful craft, including crafts with a zero fee.
func _v3_active_coupon() -> Dictionary:
	if not RunV3.active(self) or not campaign.run.get("v3") is Dictionary: return {}
	for e in campaign.run.v3.get("ledger", []):
		if e is Dictionary and str(e.get("type", "")) == "graft_coupon":
			var p: Dictionary = e.get("params", {})
			if not bool(p.get("starts_next_map", false)) and int(p.get("count", 1)) > 0:
				return e
	return {}


func v3_coupon_mult() -> float:
	var coupon := _v3_active_coupon()
	return 1.0 if coupon.is_empty() else 1.0 - float(coupon.params.get("discount", 0.5))


func v3_use_coupon() -> void:
	var coupon := _v3_active_coupon()
	if coupon.is_empty(): return
	var ledger: Array = campaign.run.v3.get("ledger", [])
	var left := int(coupon.params.get("count", 1)) - 1
	if left <= 0: ledger.erase(coupon)
	else: coupon.params["count"] = left


## Run v3 map end (K13, K41): only mana and stones carry. Every tower, rune and body on this map is returned as a share
## of what it cost (data/run_v3.json economy.salvage), plus the map-victory bonus. The dissolve animation is view only.
func _v3_salvage() -> void:
	var paid_mana := 0.0
	var paid_stones := 0.0
	var share := float(RunV3.cfg().economy.salvage)
	for t in towers:
		if not is_instance_valid(t): continue
		var tm := RunV3.rune_value(t.rune, economy)
		var ts := float(t.get_meta("paid", 0))
		paid_stones += ts
		if vfx != null:                                # K41: the build animation in reverse + what this tower returns
			vfx.event("tower_sell", t.position, "physical")
			if tm * share >= 1.0: vfx.float_text(t.position + Vector3(0, 0.9, 0), "+%d" % floori(tm * share), Color("#7FD3FF"), 28)
			if ts * share >= 1.0: vfx.float_text(t.position + Vector3(0, 1.4, 0), "+%d ◆" % floori(ts * share), Color("#C69CFF"), 28)
	for item in store.all_items():
		if item is Dictionary and item.has("rune"): paid_mana += RunV3.rune_value(item, economy)
	for item in armory:
		if item is Dictionary and item.has("tower"): paid_stones += float(item.get("paid", 0))
	var back := RunV3.salvage(paid_mana, paid_stones)
	var k := v3_tier()
	var bonus: Dictionary = RunV3.cfg().economy.map_bonus
	mana += back.mana + float(bonus.mana) * RunV3.money_mult(k)
	stones += int(back.stones) + roundi(float(bonus.stones) * RunV3.money_mult(k))
	runlog.add("salvage", {"mana": back.mana, "stones": back.stones, "bonus": bonus, "map": int(campaign.run.map_index)})
	if account != null:                               # bestiary + first-run flag live in the account (K6)
		RunV3.bestiary(account)
		account.data.v3["maps_won"] = int(account.data.v3.get("maps_won", 0)) + 1
		if account.persistent(): account.save()

## Also used when restoring a save of a different campaign map to an existing game.
func rebuild_map(prepared: Dictionary = {}) -> void:
	var started: int = Time.get_ticks_usec()
	if intros != null:                # review 2026-12-02: no intro survives into the next map
		intros.cancel_all()
		intros.observed_pois.clear()
	if structures != null: structures.dispose()
	audio.reset()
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
	camps = null
	world_rt = null
	_build_world(prepared)
	lanes = preload("res://scripts/enemy_lanes.gd").new(self)
	camps = preload("res://scripts/enemy_camps.gd").new(self)
	if camps.roads_v1:
		camps.preview(1)
		world_rt.update_rift()
	var merchants_v2: bool = merchants.v2
	var bazaar: Dictionary = merchants.v3_to_blob() if RunV3.active(self) else {}   # run v3: bazaar lines persist
	merchants = Merchants.new(self)
	merchants.v2 = merchants_v2
	merchants.setup()
	if RunV3.active(self):
		if not bazaar.is_empty(): merchants.v3_from_blob(bazaar)
		merchants.v3_on_map_start(int(campaign.run.map_index))
	_setup_court(true)
	structures = preload("res://scripts/structures.gd").new(self)
	structures.setup()
	if hud != null:
		hud.merchant_panel.merchant_id = "castle"
	if intros != null: intros.discover()
	campaign.rebuild_ms = (Time.get_ticks_usec() - started) / 1000.0

func wave_clear_reward(n: int) -> float:
	var reward: Dictionary = spec.economy.wave_clear_mana
	var folded := 0.0 if passive_mana() else float(spec.economy.mana_regen_per_s) * float(reward.get("regen_equivalent_s", 0.0))
	var total := RunV3.wave_clear_mana(n, v3_tier()) if RunV3.active(self) else float(reward.base) + float(reward.per_wave) * n + folded
	total *= v3_seal_reward_mult()
	if not passive_mana():
		if artifacts != null:
			total *= artifacts.wave_clear_mana_mult()
		total *= _roads_curse_mult("dry_spring")
	if events != null: total *= events.ledger_mult("wave_clear_mana")
	return total


## Stage E: roads_v1 retargets two curses (Model A has no passive mana / countdown): data/structures_v1.json
## curses.<id>.roads_multiplier. 1.0 off roads or without the curse.
func _roads_curse_mult(id: String) -> float:
	if camps == null or not camps.roads_v1 or structure_run == null or not id in structure_run.curses:
		return 1.0
	return float(preload("res://scripts/structures.gd").data().curses.get(id, {}).get("roads_multiplier", 1.0))


func start_wave() -> void:
	if not guide_gate("start_wave"): return
	if structures != null and structures.is_open(): return
	if wave_state != "build":
		return
	if camps.roads_v1 and (paused or camps.plan(wave + 1).is_empty()): return
	if RunV3.active(self) and not dev_map:
		v3_state()
		RunV3.note_map_reached(account, campaign.run)
	var bonus := early_call_bonus()       # before the state leaves "build"
	var step := 2 if v3_double else 1
	wave += step
	V3Terrain.gate_cells = V3Terrain.gate_road(self) if RunV3.active(self) and int(v3_state().get("gate_wave", -1)) in range(wave - step + 1, wave + 1) else {}
	damage_ledger.start_wave(wave)
	combat.ability_events_last = combat.ability_events      # F7 UC01: the craft page reads the last wave's counts
	combat.ability_events = {}
	if camps.roads_v1:
		runlog.wave_start(camps.begin_directed(wave - step + 1, step == 2))
	else:
		var sched := wave_schedule(wave)
		to_spawn = sched[0]
		spawn_gaps = sched[1]
		camps.prepare(wave, to_spawn, true)
		runlog.wave_start(to_spawn)
		spawn_release = mix_release_plan(to_spawn, spawn_gaps, camps.spawn_s(), hash([int(campaign.run.seed) if campaign != null else 0, wave, 4127]))
		spawn_paid = []
		spawn_paid.resize(to_spawn.size())
		spawn_paid.fill(false)
	spawn_clock = 0.0
	audio.play("wave.start")
	wave_state = "spawning"
	if vfx != null:
		var entry := path_point(camps.spawn_s())
		if cell_visible(WorldBuilder.world_to_cell(entry)):
			vfx.event("wave_start", entry, "arcane")
	spawn_timer = 0.0
	if bonus > 0.0:
		mana += bonus
		notify_key("msg_early_call", T.t("msg_early_call", {"n": snappedf(bonus, 0.01)}))
		# M05 (user 2026-11-09: "atlanan sürenin mana kazancını peşin ver ve miktarı göster"): the amount also rises
		# over the castle; the start button showed it before the click (hud.gd)
		if vfx != null and map.has("castle"):
			vfx.float_text(cell_world(map.castle) + Vector3(0, 2.4, 0), "+%d" % roundi(bonus), Color(0.55, 0.8, 1.0))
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

const REAR_KINDS := ["support", "mage"]

func _wave_schedule_v2(n: int) -> Array:
	var camp_idx: int = maxi(0, n - 1) / 5
	var wave_in_camp: int = (maxi(0, n - 1) % 5) + 1
	var run_seed: int = int(campaign.run.seed) if campaign != null else 0
	var gen: Dictionary = preload("res://scripts/camp_threat.gd").generate_wave(camp_idx, wave_in_camp, n, campaign.map_seed() if campaign != null else run_seed, spec, campaign.multiplier(n, "count"))
	var planned := order_wave(gen.troops, n)
	return [planned, wave_gaps(n, planned.size())]


func order_wave(troops: Array, n: int, camp_id := -1) -> Array:
	# VN3 (user 2026-11-19: "supports ran ahead of the main enemies — shouldn't they stay behind?"): healers and
	# casters march at the rear of the army; everyone else keeps the drawn order (stable; the champion stays first).
	var planned: Array = []
	var rear: Array = []
	for k in troops:
		(rear if k in REAR_KINDS else planned).append(k)
	planned.append_array(rear)
	var run_seed: int = int(campaign.run.seed) if campaign != null else 0
	return spread_fast(planned, hash([run_seed, n, 4111] if camp_id < 0 else [run_seed, n, camp_id, 4111]))


func wave_gaps(n: int, size: int) -> Array:
	var army: Dictionary = army_rule(n)
	var rule: Array = spec.waves.packs[0]
	for r in spec.waves.packs:
		if n >= int(r[0]):
			rule = r
	var inner: float = float(army.get("cadence", rule[2]))
	var cap: float = float(army.get("gap_cap", ARMY_MAX_GAP))
	var gaps: Array = []
	gaps.resize(size)
	gaps.fill(minf(inner, cap))
	return gaps


## Mixed wave release (quality pass 2026-11-27, contract §6; spec waves.mix_release, absent = the old flow).
## Measured cause (tools/spawn_mix_probe.gd): a camp army leaves in a ~8-10 s burst, so fast units (1.45x) run
## ahead of it and meet the towers alone. Two display-free scheduling rules, counts and kinds untouched:
##  1. spread_fast(): the fast units of the front body are spread evenly through the army order (seeded jitter);
##     the champion stays first, healers/casters stay at the rear.
##  2. mix_release_plan(): each fast unit is held back by the time the normal army needs to gain on it, so it
##     meets its own place in the army at a meeting point of its path and then filters through it toward the castle.
##     v2 (final polish 2026-11-27): the meeting points are spread over `meet` [lo, hi] (stratified, seeded shuffle),
##     so different fast units meet different parts of the army at different stretches of the path — towers early,
##     mid-path and at the castle all see a mixed flow. `at` (one point) is the v1 fallback when `meet` is absent.
##     Slower kinds keep the exact old cadence; no speed, target, collision or reward change.
func _mix_rule() -> Dictionary:
	var m = spec.waves.get("mix_release", {})
	return m if m is Dictionary and bool(m.get("enabled", false)) else {}


func _fast_kind(kind: String, types: Dictionary, ratio: float) -> bool:
	var ref: float = float(types.get("normal", {}).get("speed", 1.0))
	return kind != "boss" and float(types.get(kind, {}).get("speed", ref)) >= ref * ratio


func spread_fast(planned: Array, mix_seed: int) -> Array:
	var rule := _mix_rule()
	if rule.is_empty(): return planned
	var types: Dictionary = EnemyScript.get_types(spec)
	var ratio: float = float(rule.get("fast_ratio", 1.15))
	var lead: Array = []
	var body: Array = []
	var rear: Array = []
	for k in planned:
		if k == "boss" and body.is_empty() and rear.is_empty(): lead.append(k)
		elif k in REAR_KINDS: rear.append(k)
		else: body.append(k)
	var fast: Array = body.filter(func(k): return _fast_kind(str(k), types, ratio))
	var rest: Array = body.filter(func(k): return not _fast_kind(str(k), types, ratio))
	if fast.is_empty() or rest.is_empty(): return planned
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed
	var slots := {}
	var size: int = body.size()
	var last := -1
	for j in fast.size():
		var want: int = clampi(floori((float(j) + 0.5 + rng.randf_range(-0.35, 0.35)) * size / float(fast.size())), last + 1, size - (fast.size() - j))
		slots[want] = true
		last = want
	var out: Array = lead.duplicate()
	var fi := 0
	var ri := 0
	for i in size:
		if slots.has(i):
			out.append(fast[fi]); fi += 1
		else:
			out.append(rest[ri]); ri += 1
	out.append_array(rear)
	return out


## Per-entry hold times (s after the wave starts) for `kinds` leaving at path distance `entry_s` (tiles).
func mix_release_plan(kinds: Array, gaps: Array, entry_s: float, mix_seed: int = 0, route: Curve3D = null) -> Array:
	var out: Array = []
	out.resize(kinds.size())
	out.fill(0.0)
	var rule := _mix_rule()
	if rule.is_empty() or wb == null or wb.curve == null: return out
	var types: Dictionary = EnemyScript.get_types(spec)
	var ratio: float = float(rule.get("fast_ratio", 1.15))
	var base: float = maxf(0.01, float(spec.reference.wave.speed_tiles_s))
	var v_ref: float = float(types.get("normal", {}).get("speed", 1.0)) * base
	if route == null: route = wb.curve
	var margin := 0.0 if RoadRoute.is_network(route) else 0.4
	var path_left: float = maxf(0.0, (float(route.get_baked_length()) - margin) * 0.5 - entry_s)
	var fast_i: Array = []
	for i in kinds.size():
		if _fast_kind(str(kinds[i]), types, ratio): fast_i.append(i)
	var meets: Array = mix_meet_points(fast_i.size(), rule, mix_seed)
	var t := 0.0
	var j := 0
	for i in kinds.size():
		if j < fast_i.size() and int(fast_i[j]) == i:
			var v: float = float(types[str(kinds[i])].get("speed", 1.0)) * base
			out[i] = t + path_left * float(meets[j]) * (1.0 / v_ref - 1.0 / v)
			j += 1
		t += float(gaps[i]) if i < gaps.size() else 0.0
	return out


## Meeting points (fractions of the path) for `n` fast units: `meet` [lo, hi] stratified into n equal strata with a
## seeded jitter and a seeded shuffle (which fast unit meets where), or every unit at `at` (v1 rule).
func mix_meet_points(n: int, rule: Dictionary, mix_seed: int) -> Array:
	var out: Array = []
	var band = rule.get("meet", null)
	if not (band is Array and band.size() == 2):
		for i in n: out.append(clampf(float(rule.get("at", 0.6)), 0.0, 1.0))
		return out
	var lo: float = clampf(float(band[0]), 0.0, 1.0)
	var hi: float = clampf(float(band[1]), lo, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = mix_seed
	for i in n:
		out.append(lo + (hi - lo) * (float(i) + rng.randf_range(0.15, 0.85)) / float(maxi(1, n)))
	for i in range(n - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var tmp = out[i]; out[i] = out[k]; out[k] = tmp
	return out


func wave_schedule(n: int) -> Array:
	if camps != null and camps.roads_v1:
		var troops := []
		var armies: Dictionary = camps.armies(n)
		for id: int in armies: troops.append_array(order_wave(armies[id].troops, n, id))
		return [troops, wave_gaps(n, troops.size())]
	if spec.waves.get("use_camp_templates", false) or spec.waves.get("enemy_system_v2", false):
		return _wave_schedule_v2(n)
	var army: Dictionary = army_rule(n)
	var count: int = army_base_count(n)
	var left := {"normal": 0, "fast": 0, "brute": 0}
	var planned: Array = []
	var available_types: Dictionary = EnemyScript.get_types(spec)
	var sequence: Array = army.get("sequence", [])
	for i in count:
		var k := "normal"
		if n >= int(army.get("fast_from", 2)) and i % maxi(1, int(army.get("fast_every", 3))) == maxi(1, int(army.get("fast_every", 3))) - 1:
			k = "fast"
		if n >= int(army.get("brute_from", 3)) and i % maxi(1, int(army.get("brute_every", 5))) == maxi(1, int(army.get("brute_every", 5))) - 1:
			k = "brute"
		if not sequence.is_empty(): k = str(sequence[i % sequence.size()])
		assert(available_types.has(k) and k != "boss", "army sequence must contain a non-champion enemy kind")
		if not left.has(k): left[k] = 0
		left[k] += 1
		planned.append(k)
	var kinds := []
	# One contiguous kind block: full ranks, then the remainder, then the next kind.
	for k in left:
		for j in int(left[k]):
			kinds.append(k)
	if str(army.get("formation", "blocks")) == "sequence":
		kinds = planned
	var gaps := wave_gaps(n, kinds.size())
	if campaign.boss_wave(n):
		kinds.append("boss")
		gaps.append(float(army.get("gap_cap", ARMY_MAX_GAP)))
	return campaign.schedule(n, kinds, gaps)


## Map index fed to the per-type enemy scaling (`Enemy.scaled_stats`, map^(m-1) per kind). Run v3 already grows HP
## by tier in wave_hp() (RunV3.hp_mult), so its per-type map exponent stays at map 1 — before 10 Dec 2026 both applied
## (×52 normal / ×335 brute extra on map 6; found by the free-model balance calculator, verified by Claude).
func enemy_map_index() -> int:
	if campaign == null or RunV3.active(self):
		return 1
	return int(campaign.run.map_index)


func enemy_hp_ratio(kind: String) -> float:
	return float(RunV3.cfg().bestiary.hp_override.get(kind, -1.0)) if RunV3.active(self) else -1.0


func wave_hp(n: int) -> float:
	if sandbox_hp > 0.0:
		return sandbox_hp * pace("enemy_hp")
	return float(spec.waves.get("hp_base", 14.0)) * hp_curve(n) * pace("enemy_hp") * (float(spec.waves.get("initial_hp_mult", 1.0)) if n == 1 else 1.0) * opening_hp(n)


## User 6 Dec: the roads director's opening ramp also softens the first waves' HP (camps_v2 director.opening.hp),
## so one G1 tower of any starter element holds wave 1. Classic maps and later waves: 1.
func opening_hp(n: int) -> float:
	if camps == null or not camps.roads_v1 or RunV3.active(self): return 1.0
	var hp: Array = camps.data.get("director", {}).get("opening", {}).get("hp", [])
	return float(hp[n - 1]) if n >= 1 and n <= hp.size() else 1.0


## Local-wave HP growth. Default: exponential hp_growth^(n-1). BA18 modes: "power" (1 + (n-1)/k)^power
## replaces it; "table" multiplies it by mult[n-1] (last value beyond the table; derived in
## docs/research/balance_v1/BALANCE_MODEL.md). map_mult[m-1] scales one map.
func hp_curve(n: int) -> float:
	if RunV3.active(self):
		return RunV3.hp_mult(v3_tier(), n) * RunV3.seal_value(v3_state().get("seal_mods", []), "hp_mult", 1.0)   # run v3 (BALANCE §3.3) x seal
	if camps != null and camps.roads_v1 and camps.data.get("director", {}).has("hp_curve"):
		var vc: Dictionary = camps.data.director.hp_curve
		var vmode := str(vc.get("mode", "power"))
		var vg := 1.0
		if vmode == "power":
			vg = pow(1.0 + float(maxi(1, n) - 1) / maxf(1.0, float(vc.get("k", 6.0))), float(vc.get("power", 1.75)))
		elif vmode == "bounded_exp":
			var r0 := float(vc.get("growth", 1.15))
			var cap_m := float(vc.get("cap_mult", 10.0))
			var raw := pow(r0, maxi(1, n) - 1)
			vg = cap_m * raw / (cap_m - 1.0 + raw)
		elif vmode == "piecewise":
			if n <= 5: vg = pow(1.12, n - 1)
			elif n <= 11: vg = pow(1.12, 4) * pow(1.15, n - 5)
			else: vg = pow(1.12, 4) * pow(1.15, 6) * pow(1.17, n - 11)
		else:
			vg = pow(float(vc.get("growth", 1.14)), maxi(1, n) - 1)
		var vmm: Array = vc.get("map_mult", [1.0, 2.2, 4.6])
		var vm: int = int(campaign.run.map_index) if campaign != null else 1
		if vm >= 1 and vm <= vmm.size():
			vg *= float(vmm[vm - 1])
		return vg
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
	if camps != null and camps.roads_v1:
		for stream: Dictionary in camps.streams: n += stream.troops.size()
	for e in enemies:                        # no filtered copy (the HUD reads this every frame)
		if e.alive and not e.leaked:
			n += 1
	return n


func wave_plan_count(n: int) -> int:
	return wave_schedule(n)[0].size()


func _special_spawn_cap(kind: String, camp_id: int) -> int:
	if kind not in ["mage", "shielded", "support"]: return lanes.COUNT
	var cap: int
	if camps != null and camps.roads_v1:
		if camp_id < 0: camp_id = camps.active
		if camp_id < 0: return lanes.COUNT
		var profile: String = camps.camps[camp_id].composition
		cap = int(camps.data.compositions[profile].caps.get(kind, 0))
	else:
		if not (spec.waves.get("use_camp_templates", false) or spec.waves.get("enemy_system_v2", false)): return lanes.COUNT
		var profile: int = maxi(0, wave - 1) / 5
		var local: int = maxi(0, wave - 1) % 5 + 1
		var template: Dictionary = preload("res://scripts/camp_threat.gd").template_for(profile, local, spec)
		cap = int(template.get("caps", {}).get(kind, 0))
	return cap


## Admission API for custom streams; per-kind population caps still queue callers.
func special_spawn_room(kind: String, camp_id := -1) -> int:
	if kind not in ["mage", "shielded", "support"]: return lanes.COUNT
	if camp_id < 0 and camps != null and camps.roads_v1: camp_id = camps.active
	var cap := _special_spawn_cap(kind, camp_id)
	var count := 0
	for actor in enemies:
		if actor.alive and not actor.leaked and actor.kind == kind and (camp_id < 0 or actor.camp_id == camp_id):
			count += 1
	return maxi(0, cap - count)


func try_spawn(kind: String, entry := -1.0) -> bool:
	if special_spawn_room(kind) <= 0: return false
	var at: float = entry if entry >= 0.0 else (world_rt.entry_s(wave) if world_rt != null else camps.camps[0].s)
	var route: Curve3D = camps.spawn_curve()
	var lane_id: int = lanes.admission(kind, at, route) if camps.roads_v1 else lanes.admission(kind, at)
	if lane_id == 99: return false
	if lanes.has_method("rank_entry"):
		at = lanes.rank_entry(kind, [lane_id], at, route) if camps.roads_v1 else lanes.rank_entry(kind, [lane_id], at)
	_spawn(kind, at, lane_id)
	enemies.back().lateral_offset = lane_id * lanes.rank_offset(kind)
	enemies.back().sync_position()
	return true


## Low-level creation is also used by fixture tests that deliberately stack actors.
func _spawn(kind: String, entry := -1.0, lane_id := 99, camp_id := -1, route_override: Curve3D = null, spawn_wave := -1, allow_elite := true, force_elite := false, inherited_variant := -1) -> void:
	if spawn_wave < 0: spawn_wave = wave
	var e := Node3D.new()
	e.set_script(EnemyScript)
	add_child(e)
	if camps.roads_v1 and camp_id < 0: camp_id = camps.active
	var route: Curve3D = route_override if route_override != null else camps.spawn_curve(camp_id)
	var hp := wave_hp(spawn_wave)
	var appearance := {"variant": inherited_variant if inherited_variant >= 0 else posmod(next_eid, 3)}
	if camps.roads_v1:
		e.camp_id = camp_id
		if kind == "boss" and camp_id >= 0:
			var champion: Dictionary = camps.champion_info(camp_id)
			appearance = {"glb": champion.get("glb", "units/enemy_boss.glb"), "name_key": champion.get("name_key", "")}
		camps.record_spawn(camp_id, kind)
	else:
		hp *= campaign.multiplier(spawn_wave, "hp", kind == "boss")
	var enemy_batch = vfx.enemy_batch() if vfx.has_method("enemy_batch") else null
	e.setup(next_eid, kind, hp, route, spec, spawn_wave, enemy_map_index(), enemy_batch, appearance, enemy_hp_ratio(kind))
	e.set_meta("spawn_wave", spawn_wave)
	if RunV3.active(self): e.armor = minf(e.armor_cap, e.armor + RunV3.armor_add(v3_tier()))
	if kind == "boss" and camps.roads_v1: e.max_hp = camps.champion_hp(camp_id, hp, e.max_hp)
	if force_elite:
		_v3_apply_elite(e)
	elif allow_elite and RunV3.active(self) and kind != "boss":
		_v3_maybe_elite(e, spawn_wave)   # run v3 (BALANCE §3.2): elites from tier 3
	e.hp = e.max_hp
	e.v3_state["summon_next_at"] = now + float(e.behavior.get("summon", {}).get("every", 6.0))
	e.v3_state["tower_pulse_next_at"] = now + float(e.behavior.get("tower_pulse", {}).get("every", 7.0))
	next_eid += 1
	e.s = entry if entry >= 0.0 else (world_rt.entry_s(wave) if world_rt != null else 0.0)
	e.spawn_s = e.s
	if lane_id == 99:
		lane_id = lanes.admission(kind, e.s, route) if camps.roads_v1 else lanes.admission(kind, e.s)
	# Low-level fixtures may overlap; managed waves choose a clear rank_entry first.
	if lane_id != 99:
		e.navigation = lanes
		e.lane = lane_id
		e.lateral_offset = lane_id * lanes.OFFSET
	e.refresh_visual(now, 0.0)
	if world_rt != null:
		world_rt.on_spawn(e)
	enemies.append(e)
	lanes.register(e)
	if telemetry != null: telemetry.enemy_spawned(e)
	if intros != null: intros.enemy(e)
	vfx.enemy_arrived(e)


func spawn_enemy_v3(kind: String, parent, entry: float, generation: int, root_hp: float, spawn_stats: Dictionary = {}) -> void:
	# Use this actor's actual route, including legacy fixtures, and ordinary lane admission.
	var lane_id: int = lanes.admission(kind, entry, parent.path)
	if lane_id == 99: lane_id = int(parent.lane)
	_spawn(kind, entry, lane_id, int(parent.camp_id), parent.path, int(parent.get_meta("spawn_wave", wave)), false, false,
		parent.art_variant if kind in ["mudling", "mudlet"] else -1)
	var child = enemies.back()
	child.v3_state["generation"] = generation
	child.v3_state["root_hp"] = root_hp
	if spawn_stats.has("hp_mult"):
		child.max_hp = maxf(0.001, float(parent.max_hp) * float(spawn_stats.hp_mult))
		child.hp = child.max_hp
	if spawn_stats.has("speed_mult"):
		child.base_speed = minf(child.speed_cap, float(parent.base_speed) * float(spawn_stats.speed_mult))
	child.v3_state["summon_next_at"] = now + float(child.behavior.get("summon", {}).get("every", 6.0))
	child.v3_state["tower_pulse_next_at"] = now + float(child.behavior.get("tower_pulse", {}).get("every", 7.0))
	child.sync_position()
	if world_rt != null: world_rt.update_enemy(child)


## ST3: credit this run's real kills to the account's player level, once per run id (scripts/meta/progression.gd).
## `reason`: lost | abandoned. Developer maps never touch the account (their account is a sandbox copy).
var last_settlement: Dictionary = {}

func settle_run(reason: String) -> Dictionary:
	if dev_map or is_tutorial() or account == null or campaign == null:
		return {}
	var P = preload("res://scripts/meta/progression.gd")
	var before: Dictionary = P.level_info(P.total_kills(account))
	var r: Dictionary = P.settle(account, str(campaign.run.get("run_id", "")), int(campaign.run.get("kills", 0)), reason)
	r["before"] = before
	r["after"] = P.level_info(P.total_kills(account))
	r["kills"] = int(campaign.run.get("kills", 0))
	last_settlement = r
	return r


## ST3: the run's build modifiers + crit switch from its frozen snapshot (new run, load, dev reset).
func sync_build() -> void:
	var b: Dictionary = unlocks.spec_build if unlocks != null else {}
	mods = preload("res://scripts/meta/build_mods.gd").from_ids(b.get("active_node_ids", []) if int(b.get("tree_version", 0)) == 3 else [])
	if RunV3.active(self):
		mods.add_entries(preload("res://scripts/meta/faith_tree.gd").mod_entries(account))      # run v3 faith tree (K1, K3)
		if artifacts != null:
			mods.add_entries(preload("res://scripts/v3_artifacts.gd").mod_entries(artifacts.ids()))   # run v3 artifact mods
	crit_on = campaign != null and bool(campaign.run.get("modifiers", {}).get("crit_v1", false))


## Baked shadow mode (scripts/graphics.gd `baked`): the static ground mask follows the preset.
var baked_shadows: Node
func sync_shadow_mode() -> void:
	if baked_shadows == null:
		baked_shadows = preload("res://scripts/world/baked_shadows.gd").new()
		baked_shadows.setup(self)
		add_child(baked_shadows)
	baked_shadows.set_enabled(Graphics.baked and wb != null and wb.root != null)


func on_enemy_killed(e) -> void:
	EnemyV3.on_death(self, e)
	var reward_mult := 1.0
	if camps.roads_v1: camps.record_outcome(e.camp_id, e.kind, false, bool(e.v3_state.get("elite", false)))
	if e.kind == "boss":
		if not camps.roads_v1: camps.champion_killed()
		reward_mult = structures.modifier("boss_reward")
		# Loot feel v1: the boss drops its loot in the world (display only, docs/design/LOOT_FEEL_V1.md §5)
		if not sandbox:
			vfx.event("loot", e.global_position, "light", {"reduced":preload("res://ui/ui_motion.gd").reduced_motion})
	if not e.aura.is_empty():
		preload("res://scripts/enemy_auras.gd").on_mage_death(e, enemies)
	reward_mult *= v3_double_mult()
	reward_mult *= v3_seal_reward_mult()
	var base_mana := RunV3.kill_mana(v3_tier()) if RunV3.active(self) and e.mana_reward > 0.0 else float(e.mana_reward)
	add_mana(base_mana * reward_mult * (mods.value("kill_mana", 1.0) if mods != null else 1.0) * V3Terrain.kill_mana_mult(self, e.global_position) * (events.ledger_mult("kill_mana") if events != null else 1.0), e.global_position, "kill")
	if campaign != null:
		campaign.run["kills"] = int(campaign.run.get("kills", 0)) + 1      # ST3: real kills of this run (player level XP)
	var stone_scale := float(RunV3.cfg().economy.stones_per_kill_scale) if RunV3.active(self) else 1.0
	add_stones(roundi(int(e.stones) * reward_mult * stone_scale), e.global_position)


func on_enemy_first_hit(e) -> void:
	EnemyV3.on_first_hit(self, e)


func add_mana(x: float, at: Vector3, why := "") -> void:
	if x > 0.0 and events != null: x *= events.ledger_mult("mana_gain")
	mana += x
	if telemetry != null: telemetry.income("mana", why, x)
	if why == "wave_clear" and vfx != null: vfx.event("wave_clear", at, "light")
	if why == "wave_clear" and x > 0.0:
		audio.play("eco.mana_gain")
	if why != "kill" and x >= 1.0:
		vfx.float_text(at + Vector3(0, 0.3, 0), "+%d" % roundi(x), Color("#7FD3FF"), 28)


func add_stones(n: int, at: Vector3) -> void:
	if n > 0 and events != null: n = roundi(float(n) * events.ledger_mult("stones_gain"))
	stones += n
	if telemetry != null: telemetry.income("stones", "", float(n))
	if n > 0:
		audio.play("eco.stone_gain")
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


## Notification type (HUD v3 toasts, user 30 Nov: "icons by notification kind"): blocked / spent / gain / warning /
## info — each has its own icon and accent. Messages that know their locale key go through notify_key.
const NOTICE_KIND := {
	"blocked": ["drop_max_grade", "grade_locked", "merchant_v2_unavailable", "msg_cant_build", "msg_combine_same",
		"msg_graft_rejected", "msg_inv_full", "msg_need_mana", "msg_need_stones", "msg_no_save", "msg_nothing_to_save",
		"msg_tower_cap", "probe_no_mana", "save_between_waves", "status_need_graft", "status_need_mana", "structure_full",
		"dev_need_build", "dev_leave_first", "dev_save_disabled", "dev_enter_failed", "merchant_stones", "merchant_mana"],
	"spent": ["msg_combine_cost", "msg_crafted", "msg_forged", "relic_discarded"],
	"gain": ["msg_wave_cleared_reward", "hrp_gained", "msg_early_call", "campaign_won", "artifact_charm_rune"],
	"warning": ["msg_castle_fell", "campaign_boss_retry", "msg_load_failed", "msg_save_failed", "structure_seraph_loss", "msg_ungrafted"],
}
var message_kind := "info"


static func notice_kind(key: String) -> String:
	for kind in NOTICE_KIND:
		if key in NOTICE_KIND[kind]:
			return kind
	if key.begins_with("need_") or key.ends_with("_full") or key.contains("_need_") or key.begins_with("merchant_"):
		return "blocked"
	return "info"


func notify_key(key: String, t: String) -> void:
	if key == "msg_castle_fell" and audio != null:
		audio.play("castle.fell")
	notify(t, notice_kind(key))


func notify(t: String, kind := "info") -> void:
	var cue: String = {"blocked": "ui.error", "gain": "ui.notice_gain", "warning": "ui.notice_warning"}.get(kind, "")
	if audio != null and cue != "":
		audio.play(cue)
	message = t
	message_kind = kind
	message_t = 3.5
	changed.emit()


# ------------------------------------------------------------------ building

func tower_cost() -> int:
	if mods != null and mods.any("tower_cost"):       # ST3 Swarm Doctrine
		return maxi(1, roundi(float(economy.tower_cost()) * mods.value("tower_cost", 1.0)))
	return economy.tower_cost()


func mouse_cell() -> Variant:
	return mouse_cell_at(get_viewport().get_mouse_position())


## Screen (viewport pixels) → grid cell, plateau tops first. Independent of aspect ratio and camera angle.
func mouse_cell_at(mp: Vector2) -> Variant:
	var from := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	if absf(dir.y) < 1e-4:
		return null
	# elevated cells first: a ray hitting the plateau top (y = WorldBuilder.LEVEL_H) on a level-1 cell wins
	var hi := from + dir * ((WorldBuilder.LEVEL_H - from.y) / dir.y)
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
	var c = hovered_tower.cell if hovered_tower != null else mouse_cell()
	if c == null:
		ghost.visible = false
		return
	ghost.visible = true
	ghost.position = cell_world(c)
	var ok := 1 if can_use_tower_body(idx, c) else 0
	if ok != _ghost_ok:
		_ghost_ok = ok
		for mi: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
			var set: Array = mi.get_meta("ghost_materials")[ok]
			for i in set.size():
				mi.set_surface_override_material(i, set[i])


## Build preview (G16, user 2026-11-09: "yarı saydam kule modeli; geçersiz hücrede yalnızca önizleme kırmızıya
## dönsün"): the tower keeps its own colours, half transparent; on a cell it cannot use it turns red. Two material
## sets per surface, made once.
func _ghost_materials() -> void:
	for mi: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sets := [[], []]
		for i in mi.mesh.get_surface_count():
			var base := mi.get_active_material(i)
			for ok in 2:
				var m: BaseMaterial3D = base.duplicate() if base is BaseMaterial3D else StandardMaterial3D.new()
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(1.0, 1.0, 1.0, 0.55) if ok == 1 else Color(1.0, 0.32, 0.28, 0.6)
				if ok == 0:
					m.emission_enabled = true
					m.emission = Color(0.55, 0.06, 0.04)
				sets[ok].append(m)
		mi.set_meta("ghost_materials", sets)


func build_range(c: Vector2i) -> float:
	return body_range({"tower": chosen_class, "rolls": Towers.roll_stats(seed_value, next_tid, "common")}, c)


func body_range(item: Dictionary, c: Vector2i) -> float:
	if Bodies.role(str(item.get("tower", ""))) == "supporter":     # supporter: its coverage reach (build preview)
		return preload("res://scripts/support/support_data.gd").reach(str(item.tower)) + (mods.flat("support_radius") if mods != null else 0.0)
	var cls: Dictionary = Towers.data().classes.get(str(item.tower), {})
	var r: float = tower_range(cell_level(c))
	# VN3 (v2 bodies): no body range modifiers; the cell level sets the base range
	if not Towers.is_v2_body(item) and item.has("rolls"):
		r = (r + float(cls.get("range_add", 0.0)) + float(item.rolls.range_add)) * float(cls.get("range_mult", 1.0))
	# Same bonuses as the placed tower (tower.gd range_tiles): build-mod range, run v3 terrain (high ground, rock
	# ridge, night seal), event ledger — the build preview ring showed none of them (effect audit 11 Dec 2026:
	# TW_SPEC_K1, EV_N2, V3S_HEIGHTS).
	var body := str(item.get("tower", ""))
	if mods != null and mods.any("range"):
		var placed = tower_at_cell(c)
		var rune_id := str(placed.rune.rune) if placed != null and placed.rune != null else ""
		r = mods.value("range", r, {"body": body, "mechanic": Bodies.mechanic(body) if body != "" else "", "rune": rune_id})
	r += V3Terrain.range_add(self, {"cell": c})
	if events != null: r += events.ledger_delta("tower_range")
	return maxf(0.0, r)


## Compatibility predicate for bot builds; paid body placement does not need stones.
func can_place(c: Vector2i) -> bool:
	if structures != null and structures.at_cell(c) != "": return false
	return wb.buildable.has(c) and cell_visible(c) and merchants.at_cell(c) == "" and stones >= tower_cost()


const BODY_RARITY_PRICE := {"common": 1.0, "uncommon": 1.25, "rare": 1.65, "epic": 2.4, "legendary": 3.75}
const BODY_GRADE_PRICE := [1.0, 1.85, 3.4, 6.4, 12.0]


## Mana Stone price of a body item (merchant spec V2 §4 multipliers on the current base tower cost; provisional).
func body_price(body_id: String, grade := 1, apply_discount := true) -> int:
	var undiscounted: int = economy.tower_cost(-1, true, false, Bodies.role(body_id))
	var price: float = float(undiscounted) * (mods.value("tower_cost", 1.0) if mods != null else 1.0) * float(BODY_RARITY_PRICE[Bodies.rarity(body_id)]) * float(BODY_GRADE_PRICE[clampi(grade, 1, 5) - 1])
	return ceili(price * economy.tower_body_price_mult() if apply_discount else price)


## Castle shop price of a body after any active N18 Trade Favour (-30%, floor, min 1).
func castle_body_price(body_id: String, grade := 1) -> int:
	if RunV3.active(self) and merchants != null:
		return merchants.v3_castle_body_price(body_id, grade)   # run v3: the bazaar's price is the one charged
	var p := body_price(body_id, grade)
	return artifacts.trade_favour_price(p) if artifacts != null else p


func buy_body_reason(body_id: String, grade := 1) -> String:
	if not Bodies.has(body_id) or (unlocks != null and not unlocks.body_open(body_id, Bodies.rarity(body_id))):
		return "merchant_invalid"
	if armory_free_slots("tower") < 1:
		return "merchant_full"
	if stones < castle_body_price(body_id, grade):
		return "merchant_stones"
	return ""


func buy_body(body_id: String, grade := 1) -> bool:
	if not gate("buy_body", {"body": body_id, "grade": grade}):
		return false
	var reason := buy_body_reason(body_id, grade)
	if reason != "":
		notify_key(reason, T.t(reason))
		return false
	var cost := castle_body_price(body_id, grade)
	if not store.put_armory({"tower": body_id, "grade": grade, "paid": cost}):
		return false
	stones -= cost
	if artifacts != null:
		artifacts.consume_trade_favour()
	economy.note_body_bought(Bodies.role(body_id))
	runlog.add("buy_body", {"body": body_id, "grade": grade, "cost": cost})
	return _done(true)


## Stage E (N15 Ancient Foundation): combine two different same-grade bodies in the armory; target_slot survives at +1 grade.
func combine_bodies_cross_type(target_slot: int, donor_slot: int) -> bool:
	return store.combine_armory(target_slot, donor_slot)


## Compatibility for bots/tools written against the class shelf: the old class buys its G1 body
## (tower_bodies_v2 legacy_class_map). Never produces a legacy class item.
func buy_base_tower_reason(cls: String) -> String:
	return buy_body_reason(str(Bodies.data().legacy_class_map.get(cls, "")), 1)


func buy_base_tower(cls: String) -> bool:
	return buy_body(str(Bodies.data().legacy_class_map.get(cls, "")), 1)


## VN3-2b: the original `buy_base_tower` / `buy_base_tower_reason` (legacy class single producer) were removed with the
## passive-era shelf — a legacy class item purchased now could never become a body without the load-time
## migration. The castle shelf sells v2 bodies at G1 through buy_body; the neutral class tower stays for
## the balance sims (tools/vnext) and inside old-save migration only.


func try_build(c: Vector2i) -> bool:
	if not gate("try_build") or not guide_gate("build_cell", {"cell": c}):
		return false
	if not wb.buildable.has(c) or not cell_visible(c) or merchants.at_cell(c) != "":
		notify_key("msg_cant_build", T.t("msg_cant_build"))
		return false
	if tower_cap_reached():
		return false
	var cost := roundi(float(tower_cost()) * V3Terrain.stone_mult(self, c))   # run v3: old foundation
	if stones < cost:
		notify_key("msg_need_stones", T.t("msg_need_stones", {"n": cost}))
		return false
	stones -= cost
	economy.note_body_bought("attacker")
	var t = place_tower(c, cost)
	# VN3: every built tower is a G1 body; the legacy class choice maps to its body (tower_bodies_v2 legacy_class_map)
	t.configure_body(str(Bodies.data().legacy_class_map.get(chosen_class, "hunter")), 1)
	t.pop_in()
	if not vfx.event("tower_build", t.position, "light"):
		vfx.ring(t.position, Color("#EECB8E"), 2.2, 0.5, true)
		vfx.particles(t.position + Vector3(0, 0.3, 0), Color(1, 0.95, 0.8), Color(0.7, 0.6, 0.45), 16, 2.0, 0.1, 0.5, -5.0, 180.0, Vector3.UP, true)
	select_tower(t)
	base_tower_serial = maxi(base_tower_serial, next_tid)
	_body_placed(t, c)
	changed.emit()
	return true


## F7 Specialization UT22 Single Crown: a tower cap for this run (no cap otherwise). `say` = tell the player.
func tower_cap_reached(say := true) -> bool:
	var cap: int = preload("res://scripts/meta/spec_towers.gd").cap(self)
	if mods != null and mods.any("tower_limit"):      # ST3 Single Crown: the lowest limit of the build
		var lim := roundi(mods.value("tower_limit", 99.0))
		cap = lim if cap < 0 else mini(cap, lim)
	if cap < 0 or towers.size() < cap:
		return false
	if say: notify_key("msg_tower_cap", T.t("msg_tower_cap", {"n": cap}))
	return true


## Supporter Dost/Düşman switch (the tower card button); returns false for attackers / unknown modes.
func set_support_mode(t, mode: String) -> bool:
	if t == null or not t in towers or not t.set_support_mode(mode):
		return false
	combat.count("support.mode.%s" % mode)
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
	combat.support.invalidate()
	if not campaign.run.has("first_tower_tid"):
		campaign.run["first_tower_tid"] = t.tid          # UT01: the run's first tower (kept in the run save)
	t.target_policy = new_tower_policy(c)
	artifacts.tower_placed(t)
	return t


# ------------------------------------------------------------------ targeting policies (F7: Grace DT15, U06/U09/U11)

## The per-tower selector exists once Grace DT15 is owned (dev map / old saves: everything open).
func policies_open() -> bool:
	return unlocks != null and (bool(unlocks.all_open) or bool(unlocks.flag("targeting_policies")))


## A new tower's policy: U09 splits inner/outer lines by distance to the castle, else U06's run default, else "first".
func new_tower_policy(c: Vector2i) -> String:
	if not policies_open() or spec_fx == null:
		return Targeting.DEFAULT
	if spec_fx.has("target.two_lines"):
		var w: Vector3 = cell_world(c) - wb.castle_pos
		var tiles := Vector2(w.x, w.z).length() * 0.5
		return "first" if tiles <= float(spec_fx.p("target.two_lines", "inner_tiles", 4.0)) else "last"
	if spec_fx.has("target.run_default"):
		return str(campaign.run.get("target_default", Targeting.DEFAULT))
	return Targeting.DEFAULT


## The rules this tower may use: the four base rules, + UP01's poison rules when its rune applies poison.
func tower_policies(t) -> Array:
	var out: Array = Targeting.POLICIES.duplicate()
	if spec_fx != null and spec_fx.has("target.poison_modes") and t != null and t.hit_ops.any(func(o): return str(o.get("family", "")) == "ApplyStatus" and str(o.params.get("status", "")) == "poison"):
		out.append_array(Targeting.POISON_POLICIES)
	return out


func set_tower_policy(t, policy: String) -> bool:
	if not gate("set_tower_policy"):
		return false
	if t == null or not policies_open() or not policy in tower_policies(t):
		return false
	t.target_policy = policy
	t.target = null                                  # the next pick follows the new policy
	t.ui_version += 1                                # the open tower card shows the new policy at once
	changed.emit()
	return true


## U06: the run's default for towers built from now on.
func set_run_policy(policy: String) -> bool:
	if not gate("set_run_policy"):
		return false
	if spec_fx == null or not spec_fx.has("target.run_default") or not policies_open() or not Targeting.valid(policy):
		return false
	campaign.run["target_default"] = policy
	for t in towers:
		t.ui_version += 1          # live card / tooltip refresh, like set_tower_policy (QA claude_ui_pass1 P6)
	changed.emit()
	return true


## Overrides of the tower's own choice (null = none):
##   UT13 first threat: the first elite seen in a wave (in any tower's range) is focused by every tower that has it in
##        range for focus_s seconds, once per wave;
##   UT01 site plan: the run's first tower always takes a boss in its range.
func priority_target(t, tg: Array):
	if spec_fx == null or tg.is_empty():
		return null
	if spec_fx.has("tower.first_threat"):
		if int(threat_focus.get("wave", -1)) != wave:
			var e = Targeting.first_of(tg, Targeting.ELITE_KINDS)
			if e != null:
				threat_focus = {"eid": e.eid, "until": now + float(spec_fx.p("tower.first_threat", "focus_s", 2.0)), "wave": wave}
				combat.count("target.first_threat")
		if int(threat_focus.get("wave", -1)) == wave and now <= float(threat_focus.until):
			for e in tg:
				if e.eid == int(threat_focus.eid):
					if t.target != e: combat.count("target.focus")
					return e
	var sib = preload("res://scripts/meta/spec_towers.gd").sibling_target(self, t, tg)      # UT11 sibling mark
	if sib != null:
		if t.target != sib: combat.count("tower.sibling_mark")
		return sib
	if spec_fx.has("tower.site_plan") and t.tid == int(campaign.run.get("first_tower_tid", -1)):
		var b = Targeting.first_of(tg, ["boss"])
		if b != null:
			if t.target != b: combat.count("target.site_plan")
			return b
	return null


## U11: once per build phase (between waves), every tower at once.
func bulk_policy_ready() -> bool:
	return spec_fx != null and spec_fx.has("target.bulk_change") and policies_open() \
		and not wave_state in ["spawning", "fighting"] and int(campaign.run.get("target_bulk_wave", -1)) != wave


func bulk_set_policy(policy: String) -> bool:
	if not gate("bulk_set_policy"):
		return false
	if not bulk_policy_ready() or not Targeting.valid(policy):
		return false
	for t in towers:
		t.target_policy = policy
		t.target = null
		t.ui_version += 1
	campaign.run["target_bulk_wave"] = wave
	combat.count("target.bulk")
	changed.emit()
	return true


func select_tower(t) -> void:
	var prev = selected_tower
	selected_enemy = null
	selected_camp = -1
	selected_tower = t
	if t != null and is_instance_valid(t) and t != prev and vfx != null:
		t.select_pulse()
		var col: Color = element_color(spec.runes[t.rune.rune].element, "glow") if t.rune != null and spec.runes.has(t.rune.rune) else Color("#F2C14E")
		vfx.ring(t.position, col, 1.35, 0.32)
	changed.emit()


func select_camp(id: int) -> void:
	if not guide_gate("inspect_camp", {"id": id}): return
	if camps.roads_v1 and camps.inspect(id).is_empty(): return
	selected_enemy = null
	selected_tower = null
	selected_body = -1
	selected_camp = id
	if hud != null:
		hud.set_panel_collapsed(true, true, false)
	runlog.add("camp_inspected", {"id": id})
	changed.emit()


func select_enemy(enemy) -> void:
	if not guide_gate("select_enemy"): return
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
	# Build preview (G16, user 2026-11-09: "çok sayıda yerleştirme dairesi aynı anda hem çirkin hem gereksiz"):
	# one soft cell under the cursor, the ghost tower and its range; the whole map's free cells and the other
	# towers' coverage only while Shift is held.
	var show_all := has_body and Input.is_key_pressed(KEY_SHIFT)
	if has_body and over_world:
		var c = hovered_tower.cell if hovered_tower != null else mouse_cell()
		if c != null and in_map(c):
			var ok := can_use_tower_body(body_idx, c)
			cell_ov.show_cells([c], hf, Color(1.0, 1.0, 0.92, 0.16) if ok else Color(1.0, 0.4, 0.35, 0.16),
				Color(1.0, 1.0, 0.92, 0.55) if ok else Color(1.0, 0.45, 0.4, 0.6))
			if ok:
				range_ov.show_circles([[c, body_range(armory[body_idx], c)]], hf, Color(1.0, 0.95, 0.8, 0.07),
					_range_edge(c, Color(1.0, 0.95, 0.8, 0.5)))
			else:
				range_ov.clear()
		else:
			cell_ov.clear()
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
		if show_all:
			cover_ov.show_circles(_cover_circles, hf, Color(1.0, 0.95, 0.8, 0.05), Color(1.0, 0.95, 0.8, 0.28), sig)
		else:
			cover_ov.clear()
	else:
		cover_ov.clear()
		if selected_tower != null and is_instance_valid(selected_tower):
			var scol: Color = element_color(spec.runes[selected_tower.rune.rune].element, "glow") if selected_tower.rune != null and spec.runes.has(selected_tower.rune.rune) else Color("#F2C14E")
			cell_ov.show_circles([[selected_tower.cell, 0.72]], hf, Color(scol, 0.09), Color(scol, 0.62), hash([selected_tower.tid, selected_tower.cell, scol.to_html()]))
		else:
			cell_ov.clear()
		var show = drop_tower if drop_tower != null else hovered_tower
		if show != null and is_instance_valid(show):
			range_ov.show_circles([[show.cell, show.range_tiles()]], hf, Color(1.0, 0.93, 0.7, 0.13), _range_edge(show.cell, Color(1.0, 0.93, 0.7, 0.75)))
		else:
			range_ov.clear()
	# rune drag: every tower is a target (outlined); the one under the cursor shows the incoming rune
	var dd = vp.gui_get_drag_data() if dragging else null
	if show_all:
		var cells := []
		for c in wb.buildable:
			if can_use_tower_body(body_idx, c):
				cells.append(c)
		for t in towers:
			if can_use_tower_body(body_idx, t.cell):
				cells.append(t.cell)
		drop_ov.show_circles(cells.map(func(cc): return [cc, 0.22]), hf, Color(0.5, 0.9, 0.95, 0.18), Color(0.5, 0.9, 0.95, 0.55))
		_drop_ghost(null)
	elif has_body:
		drop_ov.clear()
		_drop_ghost(null)
	elif dd is Dictionary and dd.get("src", "") in ["inv", "output"] and not towers.is_empty():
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
		drop_ghost = GLB.instance("runes/%s_g%d.glb" % [color_id(node.rune), int(node.grade)], true)
		drop_ghost.scale = Vector3.ONE * 0.5 * drop_tower.VIEW_SCALE
		add_child(drop_ghost)
		drop_tower.preview_hide(true)
		vfx.ring(drop_tower.position, element_color(spec.runes[node.rune].element, "glow"), 1.4, 0.35)
	var t := Time.get_ticks_msec() * 0.001
	drop_ghost.position = drop_tower.position + Vector3(0, drop_tower.orbit.position.y + 0.35 + sin(t * 6.0) * 0.08, 0)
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
		var b: Vector2 = cam.unproject_position(t.global_position + Vector3(0, t.orbit.position.y + 0.45, 0))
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
	if not gate("sell_tower"):
		return false
	if t == null or not t in towers:
		return false
	if store.free_slots() < (1 if t.rune != null else 0):
		notify_key("msg_inv_full", T.t("msg_inv_full"))
		return false
	var refund: int = economy.tower_refund(t)
	runlog.add("sell", {"tid": int(t.tid), "body": str(t.body_id), "recipe": runlog.recipe(t.rune), "refund": refund})
	if t.rune != null:
		inv_put(t.inventory_rune())
		t.set_rune(null)
	stones += refund
	if vfx != null:
		vfx.event("tower_sell", t.position, "physical")       # collapse + stone refund (view only)
	audio.play("eco.sell")
	t.cleanup()
	towers.erase(t)
	combat.support.invalidate()                # coverage / partners / bond graph re-solve without the sold tower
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
	if intros != null and intros.holding(): return
	if wave_state in ["lost", "tutorial_won"]: return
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
		elif tower_under(screen_pos) == null and court != null and court.caravan_at_screen(screen_pos) != "":
			if guide_gate("shop") and hud != null: hud.open_merchant(court.caravan_at_screen(screen_pos))   # a merchant's wagon
		elif tower_under(screen_pos) == null and merchants.at_screen(screen_pos) != "":
			open_merchant(merchants.at_screen(screen_pos))     # user 2026-11-26: click the stall building itself
		elif structures != null and structures.at_cell(c) != "":
			structures.interact(structures.at_cell(c))
		elif camps.at_cell(c) >= 0:
			select_camp(camps.at_cell(c))
		elif merchants.at_cell(c) != "":
			open_merchant(merchants.at_cell(c))
		else:
			if guide_gate("select_tower"): select_tower(tower_under(screen_pos))
	elif button == MOUSE_BUTTON_RIGHT:
		if not guide_gate("clear_selection"): return
		var had := selected_tower != null or selected_body >= 0 or selected_camp >= 0 or is_instance_valid(selected_enemy)
		selected_body = -1
		select_tower(null)
		if not had and world_rt != null and c != null:
			world_rt.send_probe(c)


## C / Home: put the castle in the middle of the screen (as far as the camera bounds allow; the apron keeps it inside).
func _tutorial_camera_event(event: String) -> void:
	if tutorial != null and tutorial.step_id() == "camera":
		runlog.add(event)

func center_on_castle() -> void:
	if not guide_gate("camera"): return
	if cam_rig != null and wb != null:
		cam_rig.focus(wb.castle_pos)


## 6 Dec QoL (Settings › Game "Pause when the window loses focus", default off): alt-tab mid-wave opens the pause menu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and bool(settings.get("pause_unfocused", false)) and hud != null \
			and not hud.menu_open and wave_state in ["spawning", "fighting"] and not "--script" in OS.get_cmdline_args():
		hud.open_menu()


func _unhandled_input(ev: InputEvent) -> void:
	if structures != null and structures.is_open(): return
	if wave_state in ["travel", "tutorial_won"]: return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			world_click(ev.button_index, ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE:
			if not guide_gate("clear_selection"): return
			selected_body = -1
			select_tower(null)
			return
		# rebindable shortcuts (scripts/keybinds.gd, Settings › Controls)
		match Keybinds.action_of(ev):
			"shop":
				open_merchant()
			"start_wave":
				start_wave()
			"castle":
				center_on_castle()
			"speed1":
				set_speed(1.0)
			"speed2":
				set_speed(2.0)
			"speed3":
				set_speed(3.0)
			"speed5":
				set_speed(5.0)


# ------------------------------------------------------------------ speed

## While a modal owns a pause, speed keys only change the speed: the simulation never runs behind the menu or a
## decision. (A speed key also lifts a tool freeze, as tools always relied on.)
func set_speed(x: float) -> void:
	if not guide_gate("speed"): return
	if x > 3.0 and not speed5_open():
		return                                  # ST3: 5x is a Grace feature (Beşli Hız)
	speed = x
	if _pause_owners.is_empty():
		_tool_freeze = false
	changed.emit()


func speed5_open() -> bool:
	return RunV3.active(self) or (unlocks != null and unlocks.feature("speed5"))


## D4 (Model A): the Esc pause menu is the only player pause (not a tool freeze, not a structure decision's modal).
func genuinely_paused() -> bool:
	return _pause_owners.has("menu")


## A modal claims (on) or releases (off) its pause; `owner` keeps the menu and a structure decision apart.
func set_menu_pause(on: bool, owner := "menu") -> void:
	if on:
		_pause_owners[owner] = true
	else:
		_pause_owners.erase(owner)
	changed.emit()


# ------------------------------------------------------------------ settings / save

func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if d is Dictionary:
			settings.merge(d, true)
			settings.erase("ui_scale")       # the UI scale setting is gone (fixed design size, AO1)
			settings.erase("ui_scale_rev")
	Keybinds.load_from(settings)


func apply_setting(key: String, value) -> void:
	settings[key] = value
	ui_settings_version += 1
	changed.emit()
	_apply_settings()
	if key == "keys" and hud != null:
		hud.sync_hotkeys()
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func _apply_settings() -> void:
	Keybinds.load_from(settings)
	if audio != null:
		audio.apply_settings(settings)
	preload("res://ui/rune_ui.gd").reduced_motion = bool(settings.get("reduced_motion", false))
	if hud != null and hud.right_panel != null and hud.panel_collapsed != bool(settings.get("panel_collapsed", true)):
		hud.set_panel_collapsed(bool(settings.get("panel_collapsed", true)), true, false)
	if world_env != null:
		Graphics.apply(args.get("gfx", settings.get("graphics", Graphics.DEFAULT)), world_env, sun, get_viewport())
		Graphics.apply_upscale(settings.get("upscale", "off"), args.get("gfx", settings.get("graphics", Graphics.DEFAULT)), get_viewport())
		sync_shadow_mode()
		if is_instance_valid(atmos):
			atmos.refresh_quality()
	if cam_rig:
		cam_rig.pan_speed = 1.15 * float(settings.get("cam_speed", 1.0))
		cam_rig.edge_margin = 24.0 if settings.get("edge_pan", false) else 0.0
		cam_rig.impulse.enabled = bool(settings.get("camera_effects", true))
	if DisplayServer.get_name() != "headless" and not args.has("shots"):
		FramePacing.apply(settings.get("max_fps", FramePacing.DEFAULT))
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
	return saves.restore(d)


func save_game(path := "") -> bool:
	if path == "": path = preload("res://scripts/meta/slots.gd").at(SAVE_PATH)
	if is_tutorial(): return false
	if dev_map:
		notify_key("dev_save_disabled", T.t("dev_save_disabled"))      # sandbox actions never reach a save
		return false
	var ok: bool = saves.save(path)
	runlog.add("save", {"ok": ok})
	return ok


## Validates the file first; a bad file changes nothing. A save of the current map is applied in place; a save of
## another map reloads the scene with that seed.
func load_game(path := "") -> bool:
	if path == "": path = preload("res://scripts/meta/slots.gd").at(SAVE_PATH)
	if is_tutorial(): return false
	if dev_map:
		notify_key("dev_leave_first", T.t("dev_leave_first"))
		return false
	var candidate: Dictionary = saves.read_candidate(path)
	if candidate.is_empty():
		return false
	var d: Dictionary = candidate.data
	var saved_id := str(d.get("run", {}).get("run_id", ""))
	if saved_id != "" and bool(account.data.get("progress", {}).get("runs", {}).get(saved_id, {}).get("final", false)):
		notify_key("msg_nothing_to_save", T.t("msg_nothing_to_save"))
		return false
	runlog.add("load", {"wave": int(d.get("wave", 0))})
	if saves.is_same_map(d):
		return saves.restore_candidate(candidate, path)
	if not saves.backup_candidate(path, candidate):
		return false
	pending_load = d
	if get_tree().reload_current_scene() != OK:
		pending_load = null                  # a static: never let it hijack a later scene
		notify_key("msg_load_failed", T.t("msg_load_failed", {"why": "reload"}))
		return false
	return true


## F5 run end: "menu" → main menu, "new" → a fresh run, "replay" → a fresh run on the same seed. The account already
## holds everything the run earned (written when won); nothing here touches it.
func end_run(kind: String) -> void:
	set_menu_pause(false, "menu")
	match kind:
		"menu":
			get_tree().change_scene_to_file("res://ui/meta_menu.tscn")
		"new", "replay" when is_tutorial():
			# Review 2026-12-02: leaving the tutorial for a new run settles any saved normal run first (meta menu path).
			if kind == "replay":
				tutorial_requested = true
				preload("res://ui/loading_screen.gd").open(get_tree())
				get_tree().change_scene_to_file("res://main.tscn")
			else:
				load("res://ui/meta_menu.gd").start_new_run_on_ready = true
				get_tree().change_scene_to_file("res://ui/meta_menu.tscn")
		"new", "replay":
			menu_new_run = true
			replay_seed = int(campaign.run.seed) if kind == "replay" else -1
			if RunV3.active(self):
				preload("res://ui/v3_transition.gd").open_root(get_tree(), 1)
			get_tree().change_scene_to_file("res://main.tscn")


## Back to the main menu (ui/meta_menu.tscn). Between waves the run is saved first (Continue resumes it); the account
## (hrp) is written the moment it changes, so leaving mid-wave loses only that wave, never a won hrp.
func leave_to_menu() -> void:
	if not dev_map and not is_tutorial() and wave_state == "build" and (structures == null or not structures.is_open()):
		save_game()
	set_menu_pause(false, "menu")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/meta_menu.tscn")


## Remove everything a run owns (towers, summons, enemies, fields, items, prices) — the map stays.
func _clear_run() -> void:
	if vfx != null and vfx.has_method("clear_display"): vfx.clear_display()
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
	enemy_v3_zones.clear()
	enemy_v3_portals.clear()
	enemy_v3_zone_seq = 0
	to_spawn.clear()
	spawn_gaps.clear()
	spawn_release.clear()
	spawn_paid.clear()
	director_queue.clear()
	if combat != null:
		for f in combat.fields:
			vfx.field_end(f)
		combat.fields.clear()
		combat.membership.clear()
		combat.minis.clear()
	if combat != null and combat.has_method("reset"):
		combat.reset()
	for i in INV_SIZE:
		inventory[i] = null
	armory.clear()
	armory.resize(ARMORY_SIZE)
	store.invalidate_armory()
	base_tower_serial = 0
	craft = {"base": null, "pending": {}, "output": null, "root_replacement": null}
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


## bag: "inv" | "tower". Raises the usable cell count of that bag (clamped to its size).
## VN3-2b: the removed passive kind's count can still be restored from old saves but has no live meaning.
func unlock_slots(bag: String, n: int) -> void:
	if bag == "inv":
		inv_unlocked = clampi(inv_unlocked + n, 0, INV_SIZE)
	elif armory_unlocked.has(bag):
		armory_unlocked[bag] = clampi(int(armory_unlocked[bag]) + n, 0, ARMORY_PER_KIND)
	changed.emit()


## Mana an early wave call pays now: the preparation income of the countdown it skips (artifact multipliers included).
func early_call_bonus() -> float:
	if manual_start() or not passive_mana():
		return 0.0                                  # D2/D6: nothing to skip, nothing to pay
	return maxf(0.0, countdown) * effective_mana_regen() if wave_state == "build" else 0.0


func effective_mana_regen() -> float:
	return mana_regen * (artifacts.mana_regen_mult() if artifacts != null else 1.0) * (structures.modifier("mana_regen") if structures != null else 1.0)

## Base unlocks stay in the existing save field. Owned bonuses are derived once.
## VN3-2b: bodies only — the removed passive kind's cells no longer exist; the legacy per-kind save field
## "passive" is still restored (save compatibility) but never limits anything.
func armory_limit(kind: String = "tower") -> int:
	var held: int = 0
	for item in armory:
		if item != null and item.has("tower"): held += 1
	if RunV3.active(self): return ARMORY_PER_KIND   # run v3: every slot open (K37)
	return maxi(held, mini(ARMORY_PER_KIND, int(armory_unlocked.get(kind, 0)) + (artifacts.armory_bonus(kind) if artifacts != null else 0)))


func inventory_limit() -> int:
	if RunV3.active(self): return INV_SIZE       # run v3: every slot open, no slot locks (K37)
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


func buy_rune(rid: String, grade := 1) -> bool:
	if not gate("buy_rune", {"rune": rid, "grade": grade}):
		return false
	if not castle_rune_open(rid):
		return false                                  # VN3-1b: locked families are never sold; v4: only castle runes
	if grade < 1 or grade > shop_grade_cap():
		return false                                  # D21: only unlocked grades are sold directly
	var c := castle_rune_price(rid, grade)
	if mana < c:
		notify_key("msg_need_mana", T.t("msg_need_mana", {"n": c}))
		return false
	if not store.put({"rune": rid, "grade": grade, "grafts": {}, "paid_mana": c}):
		notify_key("msg_inv_full", T.t("msg_inv_full"))
		return false
	mana -= c
	if artifacts != null:
		artifacts.consume_trade_favour()
	economy.on_rune_bought(rid, 1 << (grade - 1))
	runlog.add("buy_rune", {"rune": rid, "grade": grade, "cost": c})
	return _done(true)


## Does the castle merchant sell rune family `rid`? Run v3: only the run's castle runes (MERCHANTS_V4 §1: at most 8,
## the others come from rune merchants); older runs: every unlocked family.
func castle_rune_open(rid: String) -> bool:
	if RunV3.active(self) and merchants != null:
		return rid in merchants.v3_castle_runes()
	return unlocks == null or unlocks.rune_open(rid)


## The blacksmith's dismantle (MERCHANTS_V4 §2): a placed tower comes back whole — its body (same grade, same paid
## stones) to the armory, its rune to the inventory. Returns the body item, {} when there is no room or no tower.
func recover_tower(tid: int) -> Dictionary:
	var t = null
	for tw in towers:
		if int(tw.tid) == tid:
			t = tw
	if t == null or str(t.body_id) == "":
		return {}
	if armory_free_slots("tower") < 1 or (t.rune != null and store.free_slots() < 1):
		notify_key("msg_inv_full", T.t("msg_inv_full"))
		return {}
	var item := {"tower": str(t.body_id), "grade": t.inventory_body_grade(), "paid": int(t.get_meta("paid", 0))}
	if t.role() == "supporter":
		item["support_mode"] = str(t.support_mode)
	if not store.put_armory(item):
		return {}
	if t.rune != null:
		inv_put(t.inventory_rune())
		t.set_rune(null)
	runlog.add("dismantle", {"tid": tid, "body": item.tower, "grade": item.grade})
	t.cleanup()
	towers.erase(t)
	combat.support.invalidate()
	wb.release_cell(t.cell)
	dmg_log.erase(t.tid)
	if selected_tower == t:
		selected_tower = null
	t.queue_free()
	changed.emit()
	return item


## D21: castle-shop price of a grade-g rune (= exact manual assembly cost). Grade 1 is rune_cost.
func rune_grade_cost(rid: String, grade := 1) -> int:
	return rune_cost(rid) if grade <= 1 else economy.rune_grade_cost(rid, grade)


## Castle-shop price of a grade-g rune after any active N18 Trade Favour (-30%, floor, min 1).
func castle_rune_price(rid: String, grade := 1) -> int:
	var p := rune_grade_cost(rid, grade)
	return artifacts.trade_favour_price(p) if artifacts != null else p


## Highest grade the castle shop sells directly: the account's rune grade cap (Grace unlocks), at most 5.
func shop_grade_cap() -> int:
	return mini(5, unlocks.rune_grade_cap()) if unlocks != null else 5


func combine_fee(grade: int) -> int:
	return roundi(float(int(spec.economy.combine.fee_mana_per_target_grade_minus_1) * grade) * preload("res://scripts/v3_artifacts.gd").combine_fee_mult(self))


func combine(a: int, b: int) -> bool:
	var before := [runlog.recipe(inventory[a]) if a >= 0 and a < inventory.size() else "", runlog.recipe(inventory[b]) if b >= 0 and b < inventory.size() else ""]
	if not guide_gate("combine", {"inputs": before}): return false
	var ok: bool = store.combine(a, b)
	if ok: runlog.add("combine", {"inputs": before})
	return _done(ok)


func _socket_fx(t) -> void:
	if t != null and t.rune != null:
		if get_viewport().gui_is_dragging():
			audio.play("ui.drag_drop")
		var el: String = spec.runes[t.rune.rune].element
		t.rune_socket_pop()
		if not vfx.event("rune_socket", t.position, el):
			vfx.ring(t.position, element_color(el, "glow"), 1.8, 0.45, true)
			vfx.particles(t.position + Vector3(0, 2.0, 0), element_color(el, "hot"), element_color(el), 16, 2.2, 0.08, 0.5, -5.0, 180.0, Vector3.UP, true)


func socket(t, idx: int, combine_same := true) -> bool:
	var item = inventory[idx] if idx >= 0 and idx < inventory.size() else null
	var target := "first" if is_instance_valid(t) and t.tid == int(campaign.run.get("first_tower_tid", -1)) else ""
	if not guide_gate("socket", {"tower": target, "recipe": runlog.recipe(item)}): return false
	if combine_same and store.tower_combine_ok(t, item):
		return combine_on_tower(t, idx)
	var ok: bool = store.socket(t, idx)
	if ok:
		_socket_fx(t)
		runlog.add("socket", {"tid": int(t.tid), "tower": target, "recipe": runlog.recipe(t.rune)})
	return _done(ok)


## A rune dropped on a tower holding the same rune combines there (user 9 Dec 2026); idx < 0 = the craft output.
func combine_on_tower(t, idx: int) -> bool:
	var before: Array = [runlog.recipe(t.rune), runlog.recipe(craft.output if idx < 0 else inventory[idx])]
	var ok: bool = store.combine_on_tower(t, idx)
	if ok:
		_socket_fx(t)
		if vfx != null and not vfx.event("rune_combine", t.position, str(spec.runes[t.rune.rune].element)):
			vfx.ring(t.position, element_color(str(spec.runes[t.rune.rune].element), "hot"), 2.4, 0.5, true)
		runlog.add("combine", {"inputs": before, "tid": int(t.tid), "where": "tower"})
	return _done(ok)


func socket_output(t) -> bool:
	var ok: bool = store.socket_output(t)
	if ok:
		_socket_fx(t)
		runlog.add("socket", {"tid": int(t.tid), "recipe": runlog.recipe(t.rune), "from": "craft"})
	return _done(ok)


func unsocket(t) -> bool:
	var ok: bool = store.unsocket(t)
	if ok and t != null and is_instance_valid(t):
		runlog.add("unsocket", {"tid": int(t.tid)})
	if ok and t != null and is_instance_valid(t) and vfx != null:
		if not vfx.event("rune_unsocket", t.position, "physical"):
			vfx.ring(t.position, Color("#B9B2C4"), 1.05, 0.28)
		t.select_pulse()
	return _done(ok)


func recipe(node) -> String:
	# VN3-2b: legacy passives are refunded at load and never reach the table; only bodies and runes label here.
	if Towers.is_body(node):
		return "body:%s:%s:%s" % [node.tower, node.rarity, JSON.stringify(node.rolls)]
	return rl.canonical(node)


# ------------------------------------------------------------------ craft table

func craft_set_base(idx: int) -> bool:
	var item = inventory[idx] if idx >= 0 and idx < inventory.size() else null
	if not guide_gate("craft_set_base", {"recipe": runlog.recipe(item)}): return false
	return _done(store.set_base(idx))


func craft_clear() -> bool:
	if not guide_gate("craft_clear"): return false
	return _done(store.clear_table())


func open_abilities(node) -> Array:
	var r: Dictionary = spec.runes[node.rune]
	return r.abilities.filter(func(a): return int(a.grade) <= int(node.grade))


var _graft_cache: Dictionary = {}


## [ok, reasons] for grafting `donor` onto the current base's `ability` (cached; used every frame while dragging).
func graft_check(ability: String, donor) -> Array:
	if Towers.is_body(donor):
		return [false, [T.t("armory_item_only")]]
	if craft.base == null or donor == null:
		return [false, ["no base rune"]]
	# VN3-1b / K7: a new graft may not create more graft layers than unlocked (donor layers + this one). Existing
	# deep runes keep working; only new depth is refused.
	if unlocks != null and rl.node_depth(donor) > int(unlocks.graft_depth_limit()) + preload("res://scripts/v3_artifacts.gd").graft_depth_bonus(self):
		return [false, [T.t("graft_depth_locked")]]
	var merged: Dictionary = store.merged()
	var host_recipe := recipe(merged)
	var donor_recipe := recipe(donor)
	var key := "%s|%s|%s" % [host_recipe, ability, donor_recipe]
	if not _graft_cache.has(key):
		_graft_cache[key] = rl.check_graft(host_recipe, ability, donor_recipe)
		if _graft_cache[key][0] and not store.graft_slots_open(merged, {ability: []}):
			_graft_cache[key] = [false, [T.t("incompatible")]]
	return _graft_cache[key]


func craft_add(ability: String, idx: int, pick := "") -> bool:
	var item = inventory[idx] if idx >= 0 and idx < inventory.size() else null
	if not guide_gate("craft_add", {"recipe": runlog.recipe(item), "ability": ability}): return false
	return _done(store.add_pending(ability, idx, pick))


func craft_remove_pending(ability: String, i: int) -> bool:
	if not guide_gate("craft_remove_pending"): return false
	return _done(store.remove_pending(ability, i))


func craft_ungraft(ability: String, i: int) -> bool:
	if not guide_gate("craft_ungraft"): return false
	return _done(store.ungraft(ability, i))


func can_root_replace(idx_or_node) -> Dictionary:
	var prepared = inventory[idx_or_node] if idx_or_node is int and idx_or_node >= 0 and idx_or_node < inventory.size() else idx_or_node
	return store.can_root_replace(craft.base, prepared)


func craft_set_root_replacement(idx: int) -> bool:
	if not guide_gate("craft_set_root_replacement"): return false
	return _done(store.set_root_replacement(idx))


func craft_remove_root_replacement() -> bool:
	if not guide_gate("craft_remove_root_replacement"): return false
	return _done(store.remove_root_replacement())


func craft_fee() -> int:
	return craft_fee_for(craft.base, craft.get("root_replacement"), craft.pending)


## Prices the staged or projected transaction. Mode C returns the carrier's old subtree.
func craft_fee_for(base, replacement, pending: Dictionary) -> int:
	if base == null:
		return 0
	var n: int = rl.node_size(base) if replacement == null else 1 + rl.node_size(replacement)
	var fee: float = rl.graft_fee(n) if replacement != null else 0.0
	for kids in pending.values():
		for donor in kids:
			n += rl.node_size(donor)
			fee += rl.graft_fee(n)
	return artifacts.graft_price(fee * (structures.modifier("graft") if structures != null else 1.0) * preload("res://scripts/v3_artifacts.gd").fee_mult(self) * v3_coupon_mult() * (events.ledger_mult("graft_fee") if events != null else 1.0))


func do_craft() -> bool:
	var parts := {"base": runlog.recipe(craft.base), "pending": craft.pending.keys().size()}
	var ok: bool = store.craft()
	if ok: runlog.add("craft", {"base": parts.base, "donor_slots": parts.pending, "output": runlog.recipe(store.last_crafted)})
	return _done(ok)


func take_output() -> bool:
	if not guide_gate("take_output"): return false
	return _done(store.take_output())


func output_to_slot(i: int) -> bool:
	if not guide_gate("output_to_slot"): return false
	return _done(store.output_to_slot(i))


## VN3-2b: `passive_pack_cost` / `buy_passive_pack` were removed with the passive pack kinds; the public
## bot pack API is the merchant's own stock (merchants.buy_offer) whose pack outputs are now v2 bodies.


## Run v3 castle court (user 9 Dec 2026): tree annexes + the map's merchant wagons around the castle.
func _setup_court(animate: bool) -> void:
	if court != null and is_instance_valid(court):
		court.queue_free()
	court = null
	if not RunV3.active(self) or not map.has("v3") or is_tutorial():
		return
	court = preload("res://scripts/castle_court.gd").new()
	add_child(court)
	court.setup(self)
	court.arrive(animate)


## Seals v2 (13 Dec 2026): no seal closes the bazaar any more ("Closed Bazaar" left every purchase blocked); its
## place is "Expensive Bazaar", a price multiplier (bazaar_v3 _shop_price_mult). Kept for callers and old saves.
func bazaar_closed() -> bool:
	return false


func open_merchant(id := "castle") -> void:
	if not guide_gate("shop"): return
	if merchants.active(id) and hud != null:
		hud.open_merchant(id)


func can_use_tower_body(idx: int, c: Vector2i) -> bool:
	if idx < 0 or idx >= armory.size() or not Towers.body_ok(armory[idx]) or not cell_visible(c):
		return false
	if not guide_gate("build_cell", {"cell": c}, false): return false     # read-only preview: never toasts
	var item: Dictionary = armory[idx]
	var t = tower_at_cell(c)
	var placed := t == null
	if Towers.is_v2_body(item):
		return _v2_body_action(item, t, c) != ""
	if t == null:
		return wb.buildable.has(c) and merchants.at_cell(c) == ""
	# Legacy class item on a placed tower: equal-or-higher rarity rule. VN3-2b: towers carry no passive slots,
	# so the old overflow-return check is gone with the passive system.
	return int(Towers.data().rarities[item.rarity].grade) >= int(Towers.data().rarities[t.rarity].grade)


## VN3 body item on cell `c`: "place" (empty buildable cell), "merge" (same body + same grade tower, below G5:
## the tower goes one grade up, its rune and graft tree stay), "swap" (another body on a tower: the old body returns to
## the armory as an item, the rune stays on the tower). "" = not possible. Never loses an item.
func _v2_body_action(item: Dictionary, t, c: Vector2i) -> String:
	if preload("res://scripts/v3_artifacts.gd").support_cap_reached(self, str(item.tower), t): return ""
	if t == null:
		return "place" if wb.buildable.has(c) and merchants.at_cell(c) == "" and not tower_cap_reached(false) else ""
	if t.body_id == str(item.tower) and t.inventory_body_grade() == int(item.grade):
		return "merge" if t.inventory_body_grade() < 5 and (unlocks == null or t.inventory_body_grade() < unlocks.body_grade_cap()) else ""
	return "swap"       # the consumed item frees its own cell for the returning body


func use_tower_body(idx: int, c: Vector2i) -> bool:
	if not gate("use_tower_body"):
		return false
	if not can_use_tower_body(idx, c):
		return false
	var item: Dictionary = armory[idx]
	var t = tower_at_cell(c)
	if Towers.is_v2_body(item):
		var act := _v2_body_action(item, t, c)
		var placed := act in ["place", "swap"]      # a body newly standing on the cell (tutorial step + first-sighting intro)
		armory[idx] = null
		match act:
			"place":
				t = place_tower(c, int(item.get("paid", 0)))
				var fmult := V3Terrain.stone_mult(self, c)   # run v3: an old foundation returns half the body's stones
				if fmult < 1.0 and int(item.get("paid", 0)) > 0:
					var back := int(floor(float(item.get("paid", 0)) * (1.0 - fmult)))
					stones += back
					t.set_meta("paid", int(item.get("paid", 0)) - back)
				t.pop_in()
				t.configure_body(str(item.tower), int(item.grade))
				if t.role() == "supporter":
					t.set_support_mode(str(item.get("support_mode", "ally")))
			"merge":
				t.configure_body(t.body_id, t.inventory_body_grade() + 1)
				t.set_meta("paid", int(t.get_meta("paid", 0)) + int(item.get("paid", 0)))
			"swap":
				var old := {"tower": t.body_id, "grade": t.inventory_body_grade(), "paid": int(t.get_meta("paid", 0))} if t.body_id != "" else {}
				if not old.is_empty() and t.role() == "supporter":
					old["support_mode"] = str(t.support_mode)
				armory[idx] = old if not old.is_empty() else null
				t.configure_body(str(item.tower), int(item.grade))
				if t.role() == "supporter":
					t.set_support_mode(str(item.get("support_mode", "ally")))
				t.set_meta("paid", int(item.get("paid", 0)))
		store.invalidate_armory()
		selected_body = -1
		select_tower(t)
		if placed: _body_placed(t, c)
		return _done(true)
	armory[idx] = null
	var placed: bool = t == null
	if t == null:
		t = place_tower(c, int(item.get("paid", 0)))
		t.pop_in()
	t.configure(str(item.tower), str(item.rarity), item.rolls)
	store.invalidate_armory()
	selected_body = -1
	select_tower(t)
	if placed: _body_placed(t, c)
	return _done(true)

func _body_placed(t, cell: Vector2i) -> void:
	var target := ""
	if tutorial != null:
		for key in ["build_0", "build_1"]:
			if tutorial.world_cell(key) == cell: target = key
	runlog.add("build", {"tid": int(t.tid), "cell": [cell.x, cell.y], "body": str(t.body_id), "target": target})
	if intros != null: intros.tower(t)


## VN3-2b: `equip_passive` / `remove_passive` were removed with the passive system (no sockets other than
## the rune; body items are applied through use_tower_body).


# ------------------------------------------------------------------ Developer Test Map (Settings → Developer Mode)

## The dev map is the real game with an unlimited wallet, a castle that never falls, no automatic waves and the
## Developer Lab panel. Its own campaign state is scratch; the player's run is parked in scripts/dev/dev_session.gd.
func _setup_dev_map() -> void:
	sandbox = true
	countdown = 1e9
	var DevSession := preload("res://scripts/dev/dev_session.gd")
	if world_rt != null and bool(DevSession.PRESETS.get(DevSession.active_preset, {}).get("reveal", true)):
		var cells: Array[Vector2i] = []
		var r: Rect2i = world_rt.rect()
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if world_rt.vis.explore(Vector2i(x, y)):
					cells.append(Vector2i(x, y))
		if not cells.is_empty():
			world_rt._on_revealed(cells)
	_dev_tick()
	dev_lab = load("res://ui/dev_lab.gd").new()
	dev_lab.name = "DevLab"
	add_child(dev_lab)
	dev_lab.setup(self)
	notify_key("dev_banner", T.t("dev_banner"))
	changed.emit()


func _dev_tick() -> void:
	if mana < 1e8:
		mana = 1e9
	if stones < 1 << 29:
		stones = 1 << 30
	if wave_state == "build":
		countdown = maxf(countdown, 1e8)
	castle_hp = maxi(castle_hp, 1)


func enter_dev_map(preset := "arena") -> void:
	var DevSession := preload("res://scripts/dev/dev_session.gd")
	if wave_state in ["spawning", "fighting", "resolve"]:
		notify_key("dev_need_build", T.t("dev_need_build"))
		return
	if not DevSession.enter(self, preset):
		notify_key("dev_enter_failed", T.t("dev_enter_failed"))


func exit_dev_map() -> void:
	if dev_map:
		preload("res://scripts/dev/dev_session.gd").leave(self)


var _audio_world_period := 0.0

func _update_audio(real_dt: float) -> void:
	_audio_world_period -= real_dt
	if _audio_world_period > 0.0 or not is_instance_valid(cam):
		return
	_audio_world_period = 0.25
	var combat_active := wave_state in ["spawning", "fighting"]
	var boss := false
	if combat_active:
		for enemy in enemies:
			if is_instance_valid(enemy) and enemy.alive and enemy.kind == "boss":
				boss = true
				break
	audio.music_state("boss" if boss else "combat" if combat_active else "explore")
	audio.bed("amb.forest", true)
	var focus = mouse_cell_at(get_viewport().get_visible_rect().get_center())
	if not focus is Vector2i:
		focus = map.get("castle", Vector2i.ZERO)
	# Wind bed removed (user 2026-12-02: harsh and distracting).
	audio.bed("amb.wind", false)
	var river := Vector3.INF
	var campfire := Vector3.INF
	var at := cell_world(focus)
	for cell in map.get("river", []):
		var pos := cell_world(cell)
		if (world_rt == null or world_rt.cell_visible(cell)) and at.distance_squared_to(pos) < at.distance_squared_to(river):
			river = pos
	for camp in camps.camps:
		var pos := cell_world(camp.cell)
		if camp.status not in ["destroyed", "routed"] and (world_rt == null or world_rt.cell_visible(camp.cell)) and at.distance_squared_to(pos) < at.distance_squared_to(campfire):
			campfire = pos
	var river_on := river.is_finite() and audio.on_screen(river)
	var campfire_on := campfire.is_finite() and audio.on_screen(campfire)
	# The two global beds leave one positional voice in the ambience budget.
	if river_on and campfire_on:
		river_on = at.distance_squared_to(river) <= at.distance_squared_to(campfire)
		campfire_on = not river_on
	if not river_on:
		audio.bed("amb.river", false)
	if not campfire_on:
		audio.bed("amb.campfire", false)
	if river_on:
		audio.bed("amb.river", true, river)
	if campfire_on:
		audio.bed("amb.campfire", true, campfire)
