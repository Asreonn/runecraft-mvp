extends Node3D
## One enemy walking the path. Position is driven by `s` (distance along the path, in tiles);
## forced moves (push / pull) change `s`. Statuses live here, keyed "status|op_uid".

const V3Gate := preload("res://scripts/v3_terrain.gd")
const Tokens := preload("res://ui/tokens.gd")
const SHIELD_BAR_SHADER := preload("res://shaders/vfx/shield_bar.gdshader")
const GLB := preload("res://scripts/glb.gd")
const Art := preload("res://scripts/enemy_art.gd")
const Rig := preload("res://scripts/vfx/enemy_rig.gd")
const EnemyBatch := preload("res://scripts/vfx/enemy_batch.gd")
const Fp := preload("res://scripts/world/footprints.gd")

## View-only enemy size (user 2026-11-07: enemies read too small next to towers/runes). Scales the model and its
## HP/shield bars together; simulation, lanes, collision, range and targeting never read it.
const VIEW_SCALE := 1.6
const BEHAVIOR_KEYS := ["on_death_children", "summon", "on_death_zone", "tower_aura", "tower_pulse", "on_first_hit", "on_death_portal"]
const DEFAULT_TYPES := {
	"normal":   {"glb": "units/enemy_normal.glb", "hp": 1.0, "speed": 1.0, "armor": 0.10, "stones": 1, "scale": 1.0,
	             "scaling": {"hp": {"camp": 0.12, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.01, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.60}}},
	"fast":     {"glb": "units/enemy_fast.glb", "hp": 0.55, "speed": 1.45, "armor": 0.0, "stones": 1, "scale": 1.0,
	             "scaling": {"hp": {"camp": 0.06, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.03, "cap": 2.2}, "armor": {"camp": 0.01, "cap": 0.30}, "control_resist": {"camp": 0.02, "cap": 0.60}}},
	"brute":    {"glb": "units/enemy_brute.glb", "hp": 2.6, "speed": 0.84, "armor": 0.25, "stones": 3, "scale": 1.0,
	             "scaling": {"hp": {"camp": 0.09, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.03, "cap": 0.65}, "control_resist": {"camp": 0.03, "cap": 0.75}}},
	"boss":     {"glb": "units/enemy_boss.glb", "hp": 12.0, "speed": 0.72, "armor": 0.2, "stones": 10, "scale": 1.15,
	             "scaling": {"hp": {"camp": 0.08, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.02, "cap": 0.70}, "control_resist": {"camp": 0.03, "cap": 0.85}}},
	"mage":     {"glb": "units/enemy_mage.glb", "hp": 1.1, "speed": 0.95, "armor": 0.05, "control_resist": 0.10, "stones": 2, "scale": 1.0,
	             "support": {"type": "marching", "radius": 2.0, "linger": 0.5, "speed_up": 0.15, "control_resist_up": 0.10},
	             "scaling": {"hp": {"camp": 0.08, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.01, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"shielded": {"glb": "units/enemy_shielded.glb", "hp": 1.2, "speed": 0.88, "armor": 0.15, "control_resist": 0.10, "stones": 1, "scale": 1.05,
	             "shield": 1.2,
	             "scaling": {"hp": {"camp": 0.07, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "shield": {"camp": 0.10, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.02, "cap": 0.60}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"support":  {"glb": "units/enemy_support.glb", "hp": 1.1, "speed": 0.90, "armor": 0.05, "control_resist": 0.05, "stones": 2, "scale": 1.0,
	             "support": {"type": "blessed", "radius": 2.0, "linger": 0.5, "hp_regen": 0.02, "armor_up": 0.08},
	             "scaling": {"hp": {"camp": 0.06, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.01, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"splitter": {"glb": "units/enemy_splitter.glb", "hp": 1.6, "speed": 0.90, "armor": 0.05, "stones": 2, "scale": 1.0,
	             "on_death_children": {"kind": "mudling", "count": 2, "generation": 1, "hp_mult": 0.45, "speed_mult": 1.15},
	             "scaling": {"hp": {"camp": 0.09, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.02, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.60}}},
	"mudling": {"glb": "units/enemy_mudling.glb", "hp": 0.45, "speed": 1.15, "armor": 0.05, "stones": 0, "scale": 1.0,
	            "on_death_children": {"kind": "mudlet", "count": 2, "generation": 2, "hp_mult": 0.20, "speed_mult": 1.30},
	            "scaling": {"hp": {"camp": 0.0, "wave": 0.0, "map": 1.0, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.0, "cap": 0.50}, "control_resist": {"camp": 0.0, "cap": 0.60}}},
	"mudlet": {"glb": "units/enemy_mudlet.glb", "hp": 0.20, "speed": 1.30, "armor": 0.05, "stones": 0, "scale": 1.0,
	           "scaling": {"hp": {"camp": 0.0, "wave": 0.0, "map": 1.0, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.0, "cap": 0.50}, "control_resist": {"camp": 0.0, "cap": 0.60}}},
	"necromancer": {"glb": "units/enemy_necromancer.glb", "hp": 1.4, "speed": 0.80, "armor": 0.10, "stones": 3, "scale": 1.0,
	               "summon": {"kind": "rattle", "count": 2, "every": 6.0, "pause": 1.0, "ahead": 0.3},
	               "scaling": {"hp": {"camp": 0.08, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.02, "cap": 0.60}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"rattle": {"glb": "units/enemy_rattle.glb", "hp": 0.25, "speed": 1.30, "armor": 0.0, "stones": 0, "scale": 1.0,
	           "scaling": {"hp": {"camp": 0.0, "wave": 0.0, "map": 1.0, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.0, "cap": 0.30}, "control_resist": {"camp": 0.0, "cap": 0.60}}},
	"portal": {"glb": "units/enemy_portal.glb", "hp": 1.2, "speed": 0.95, "armor": 0.05, "stones": 2, "scale": 1.0,
	          "on_death_portal": {"ahead": 4.0, "duration": 5.0},
	          "scaling": {"hp": {"camp": 0.08, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.02, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.60}}},
	"clockwright": {"glb": "units/enemy_clockwright.glb", "hp": 1.5, "speed": 0.80, "armor": 0.15, "stones": 3, "scale": 1.0,
	               "tower_pulse": {"type": "stop", "radius": 2.0, "every": 7.0, "duration": 1.2},
	               "scaling": {"hp": {"camp": 0.08, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.02, "cap": 0.65}, "control_resist": {"camp": 0.02, "cap": 0.75}}},
	"piper": {"glb": "units/enemy_piper.glb", "hp": 1.3, "speed": 0.90, "armor": 0.10, "stones": 2, "scale": 1.0,
	         "tower_aura": {"type": "slow_attack", "radius": 2.0, "value": 0.25},
	         "scaling": {"hp": {"camp": 0.07, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.02, "cap": 0.60}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"armadillo": {"glb": "units/enemy_armadillo.glb", "hp": 1.8, "speed": 0.85, "armor": 0.30, "stones": 2, "scale": 1.0,
	             "on_first_hit": {"haste": 0.80, "duration": 3.0},
	             "scaling": {"hp": {"camp": 0.09, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.03, "cap": 0.75}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"oiler": {"glb": "units/enemy_oiler.glb", "hp": 0.90, "speed": 1.15, "armor": 0.05, "stones": 1, "scale": 1.0,
	         "on_death_zone": {"type": "haste", "radius": 1.5, "duration": 4.0, "value": 0.35},
	         "scaling": {"hp": {"camp": 0.05, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.2}, "armor": {"camp": 0.01, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.60}}},
}

## Display-only procedural walk/idle/flinch profiles per kind (user 2026-11-26). Gameplay never reads any of these.
## `gait` (user 3 Dec: "the whole body moves like today, but each enemy its own way — mud crawls, others sway, some hop,
## bosses must feel heavy"):
##   step   today's footstep bob (lift on every step, side roll)        Bob, Hilda, Ollie
##   run    quick light steps, strong forward lean                         Pip
##   march  crisp upright steps, little roll                               Drummer Tobias
##   sway   robes: no step lift, a slow side-to-side rock and glide        Agnes, Mortimer, Wanda, Fergus
##   hop    one airborne hop per step, squash on landing, stretch in air   Rattle, Otto
##   crawl  belly on the ground: inchworm stretch-and-gather + slither     Mudlark, Mudling, Mudlet
##   trot   low four-legged rocking                                        Rollo
##   heavy  lingers on the ground, short lift, a squashing footfall and a big weight shift   Gorm, every boss
## `squash` for crawl is the stretch amount; `death` picks the death animation (play_death).
const ANIM := {
	"normal":      {"gait": "step",  "freq": 9.2,  "bob": 0.030, "lean": 0.09, "roll": 0.06, "yaw": 0.06, "squash": 0.04, "hover": 0.0, "flinch": 0.16, "idle_amp": 0.008, "idle_freq": 2.6, "death": "tip"},
	"fast":        {"gait": "run",   "freq": 14.5, "bob": 0.045, "lean": 0.20, "roll": 0.05, "yaw": 0.08, "squash": 0.07, "hover": 0.0, "flinch": 0.20, "idle_amp": 0.010, "idle_freq": 4.0, "death": "tumble"},
	"shielded":    {"gait": "step",  "freq": 7.8,  "bob": 0.022, "lean": 0.07, "roll": 0.05, "yaw": 0.04, "squash": 0.03, "hover": 0.0, "flinch": 0.11, "idle_amp": 0.006, "idle_freq": 2.2, "death": "tip"},
	"support":     {"gait": "sway",  "freq": 5.2,  "bob": 0.014, "lean": 0.05, "roll": 0.09, "yaw": 0.07, "squash": 0.03, "hover": 0.0, "flinch": 0.15, "idle_amp": 0.010, "idle_freq": 3.0, "death": "crumple"},
	"mage":        {"gait": "march", "freq": 8.0,  "bob": 0.026, "lean": 0.03, "roll": 0.03, "yaw": 0.03, "squash": 0.05, "hover": 0.0, "flinch": 0.15, "idle_amp": 0.010, "idle_freq": 2.6, "death": "tip"},
	"brute":       {"gait": "heavy", "freq": 5.0,  "bob": 0.040, "lean": 0.08, "roll": 0.13, "yaw": 0.08, "squash": 0.07, "hover": 0.0, "flinch": 0.09, "idle_amp": 0.008, "idle_freq": 1.8, "death": "topple"},
	"boss":        {"gait": "heavy", "freq": 3.6,  "bob": 0.050, "lean": 0.06, "roll": 0.15, "yaw": 0.08, "squash": 0.08, "hover": 0.0, "flinch": 0.06, "idle_amp": 0.012, "idle_freq": 1.4, "death": "topple"},
	"splitter":    {"gait": "crawl", "freq": 6.0,  "bob": 0.0,   "lean": 0.02, "roll": 0.04, "yaw": 0.14, "squash": 0.16, "hover": 0.0, "flinch": 0.12, "idle_amp": 0.010, "idle_freq": 2.0, "death": "melt"},
	"mudling":     {"gait": "crawl", "freq": 7.5,  "bob": 0.0,   "lean": 0.02, "roll": 0.04, "yaw": 0.16, "squash": 0.18, "hover": 0.0, "flinch": 0.14, "idle_amp": 0.010, "idle_freq": 2.4, "death": "melt"},
	"mudlet":      {"gait": "crawl", "freq": 9.5,  "bob": 0.0,   "lean": 0.02, "roll": 0.05, "yaw": 0.18, "squash": 0.20, "hover": 0.0, "flinch": 0.16, "idle_amp": 0.012, "idle_freq": 3.0, "death": "melt"},
	"necromancer": {"gait": "sway",  "freq": 4.2,  "bob": 0.012, "lean": 0.08, "roll": 0.08, "yaw": 0.06, "squash": 0.02, "hover": 0.0, "flinch": 0.14, "idle_amp": 0.010, "idle_freq": 2.0, "death": "crumple"},
	"rattle":      {"gait": "hop",   "freq": 11.0, "bob": 0.060, "lean": 0.10, "roll": 0.10, "yaw": 0.10, "squash": 0.10, "hover": 0.0, "flinch": 0.20, "idle_amp": 0.010, "idle_freq": 4.0, "death": "scatter"},
	"portal":      {"gait": "sway",  "freq": 4.8,  "bob": 0.014, "lean": 0.05, "roll": 0.08, "yaw": 0.06, "squash": 0.02, "hover": 0.0, "flinch": 0.14, "idle_amp": 0.010, "idle_freq": 2.4, "death": "crumple"},
	"clockwright": {"gait": "hop",   "freq": 8.0,  "bob": 0.045, "lean": 0.06, "roll": 0.06, "yaw": 0.06, "squash": 0.08, "hover": 0.0, "flinch": 0.16, "idle_amp": 0.010, "idle_freq": 3.0, "death": "tumble"},
	"piper":       {"gait": "sway",  "freq": 5.6,  "bob": 0.016, "lean": 0.04, "roll": 0.10, "yaw": 0.08, "squash": 0.03, "hover": 0.0, "flinch": 0.14, "idle_amp": 0.010, "idle_freq": 2.6, "death": "tip"},
	"armadillo":   {"gait": "trot",  "freq": 10.0, "bob": 0.022, "lean": 0.04, "roll": 0.07, "yaw": 0.05, "squash": 0.04, "hover": 0.0, "flinch": 0.08, "idle_amp": 0.006, "idle_freq": 1.8, "death": "roll_over"},
	"oiler":       {"gait": "step",  "freq": 8.6,  "bob": 0.028, "lean": 0.07, "roll": 0.09, "yaw": 0.06, "squash": 0.05, "hover": 0.0, "flinch": 0.16, "idle_amp": 0.008, "idle_freq": 2.4, "death": "tip"},
}

const SPEED_VARIANCE_HALF := 0.04     # +-4% stable per-enemy speed variance (natural group loosening)
const LATERAL_JITTER_MAX := 0.045     # stable per-enemy lateral lane variation (tiles)

static var _metrics_cache: Dictionary = {}   # [asset, effective scale] -> {bounds: Vector2, size: Vector3, radius_3d: float, radius_xz: float}
static var _types_spec_ref: Dictionary = {}
static var _types_spec_cache: Dictionary = {}
static var _types_spec_key := 0
static var _normal_first_hp_spec: Dictionary = {}
static var _normal_first_hp_val := -1.0
static var _shared_mats: Dictionary = {}     # "kind|mesh_id|si|tint" -> BaseMaterial3D
static var _bar_back_mat: StandardMaterial3D
static var _bar_hp_mat: StandardMaterial3D
static var _bar_shield_mat: ShaderMaterial
static var _bar_shield_flash_mat: ShaderMaterial
static var _bar_back_mesh_normal: QuadMesh
static var _bar_back_mesh_boss: QuadMesh

static func get_types(spec: Dictionary = {}) -> Dictionary:
	# One loaded spec per game/process, never two JSON parses or deep duplicates per spawned actor.
	var mechanics: Dictionary = spec
	if mechanics.is_empty():
		mechanics = preload("res://scripts/data_override.gd").load_json("res://data/rune_mechanics_v1.json")
	# keyed on the spec AND the content of its enemy rows: tests / Developer Mode change spec.enemies in place
	# (a stale cache ignored control_resist / mana edits — phase2_traits, quality pass 2026-11-27)
	var key := hash([mechanics.get("enemies", {}), mechanics.get("economy", {}).get("stones_per_kill", {})])
	if is_same(mechanics, _types_spec_ref) and key == _types_spec_key and not _types_spec_cache.is_empty():
		return _types_spec_cache
	var out: Dictionary = DEFAULT_TYPES.duplicate(true)
	for k in mechanics.get("enemies", {}):
		if not out.has(k): out[k] = DEFAULT_TYPES.normal.duplicate(true)
		out[k].merge(mechanics.enemies[k], true)
	for k in mechanics.get("economy", {}).get("stones_per_kill", {}):
		if out.has(k): out[k]["stones"] = int(mechanics.economy.stones_per_kill[k])
	_types_spec_ref = mechanics
	_types_spec_key = key
	_types_spec_cache = out
	return out

static var TYPES: Dictionary = get_types()

var eid := 0
var kind := "normal"
var camp_id := -1
var hp := 100.0
var max_hp := 100.0
var contact_dps := 0.0
var shield: float = 0.0
var max_shield: float = 0.0
var shield_broken: bool = false
var push_stacks := 0
var push_decay_at := 0.0
var haste: float = 0.0
var aura: Dictionary = {}
var base_speed := 1.0
var speed_variance := 1.0
var lateral_jitter := 0.0
var speed_cap: float = 3.5
var armor := 0.1
var armor_cap: float = 1.0
var control_resist: float = 0.0
var control_resist_cap: float = 1.0
var mana_reward: float = 8.0
var support: Dictionary = {}
var support_next_at: float = -1.0
var behavior: Dictionary = {}
var v3_state: Dictionary = {}
var display_name_key := ""
var stones := 1
var navigation = null
var lane := 0
var lateral_offset := 0.0
var spawn_s := -1.0              # assigned at spawn; never reset by route control
var route_id := ""               # empty means the current Curve3D identity
var rewind_credit := -1.0        # lazy initial spec credit, shared across all route sources
var s := 0.0                      # distance along the path (tiles)
var alive := true
var leaked := false
var st: Dictionary = {}           # "status|uid" -> Dictionary
## Continuous wet is one target state even when the status has multiple owners.
var wet_head := 0
var wet_head_acc := 0.0
var frozen_until := -1.0
var sup_slow := 0.0                  # Supporter enemy mode (scripts/support/support_runtime.gd): aura slow / armor down /
var sup_armor := 0.0                 # heal cut / longer control, rewritten every support refresh (view of the aggregate)
var sup_heal := 0.0
var sup_control := 0.0
var jolt_t0 := -INF                  # Sarsıntı (Jolt): stop at jolt_t0 for jolt_stop s, then ease back over jolt_rec s
var jolt_stop := 0.0
var jolt_rec := 0.0
var frozen_by = null
var frozen_tower := -1               # tower that froze it (owns the frozen-death shards)
var stun_until := -1.0
var path: Curve3D
var model: Node3D
var _model_base_scale := Vector3.ONE
var model_bounds := Vector2.ZERO     # rest-pose local Y [lo, hi] (world units)
var model_size := Vector3.ZERO       # rest-pose local (W, H, D) (world units)
var model_radius := 0.2              # rest-pose 3D enclosing radius (world units)
var hp_bar: MeshInstance3D
var hp_back: MeshInstance3D
var shield_bar: MeshInstance3D
var _shield_flash: Tween
var flash := 0.0
var _prev_flash := 0.0
var _flinch := 0.0
var _emissive_on := false
var _dying := false
var _mats: Array = []
var _mats_unique := false
var _tint_str := ""
var _asset := ""
var _source_asset := ""
var art_variant := 0
var art_phase := 1
var _rig: Rig
var _node_rig: Rig
var _clip: StringName = &"spawn"
var _clip_time := 0.0
var _rolling := false
var _stride_phase := 0.0
var _outside_view := false
var _sampled_pose: Array = []
var _limb_slots: Array[EnemyBatch.Slot] = []
var _model_pose := Transform3D.IDENTITY
var _contact_pose := Transform3D.IDENTITY
var _batched_root_pose := Transform3D.IDENTITY
var _batch: EnemyBatch
var _batch_group: EnemyBatch.Group
var _body_slot: EnemyBatch.Slot
var _contact_slot: EnemyBatch.Slot
var _fp_slot := EnemyBatch.Slot.new()      # pre-rendered sun shadow quad in the batch (scripts/world/footprints.gd)
var _fp_node: Node3D                       # the same quad as a node, for unbatched or dying enemies
var _skin_visual := false
var _last_hp_w := -1.0
var _last_sh_w := -1.0
var bob := 0.0
var idle_phase := 0.0
var _anim_cfg: Dictionary = ANIM.normal
var bar_w := 0.12
var bar_home := 0.30
var bar_screen_rect := Rect2()


## Stable deterministic per-enemy speed variance (~ +-4%, boss = 1.0) so ranks loosen naturally.
static func speed_variance_for(id: int, type: String) -> float:
	if type == "boss":
		return 1.0
	var h: int = posmod(id * 1103515245 + 12345, 10007)
	var u: float = float(h) / 10006.0 * 2.0 - 1.0
	return 1.0 + u * SPEED_VARIANCE_HALF


## Stable deterministic per-enemy lateral offset jitter (tiles, boss = 0.0).
static func lateral_jitter_for(id: int, type: String) -> float:
	if type == "boss":
		return 0.0
	var h: int = posmod(id * 214013 + 2531011, 10009)
	var u: float = float(h) / 10008.0 * 2.0 - 1.0
	return u * LATERAL_JITTER_MAX


## Stable small longitudinal stagger (tiles) for multi-wide rank spawning so groups do not march in a ruler line.
static func rank_stagger_for(id: int, lane_id: int) -> float:
	var h: int = posmod(id * 1664525 + lane_id * 1013904223 + 37, 1009)
	return float(h) / 1008.0 * 0.12


static func _measure_model_node(root: Node3D, base_scale: Vector3) -> Dictionary:
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	var base_xf := Transform3D(Basis.from_scale(base_scale), Vector3.ZERO)
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var cur: Node = m
		while cur != null and cur != root and cur is Node3D:
			xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		xf = base_xf * xf
		var box: AABB = m.get_aabb()
		for i in 8:
			var pt: Vector3 = xf * box.get_endpoint(i)
			mn.x = minf(mn.x, pt.x); mn.y = minf(mn.y, pt.y); mn.z = minf(mn.z, pt.z)
			mx.x = maxf(mx.x, pt.x); mx.y = maxf(mx.y, pt.y); mx.z = maxf(mx.z, pt.z)
	if not is_finite(mn.y) or mx.y - mn.y < 0.05:
		return {}
	var sz := mx - mn
	return {
		"bounds": Vector2(mn.y, mx.y),
		"size": sz,
		"radius_3d": 0.5 * sz.length(),
		"radius_xz": 0.5 * Vector2(sz.x, sz.z).length(),
	}


static func _model_scale(t: Dictionary) -> Vector3:
	return Vector3.ONE * float(t.get("scale", 1.0)) * preload("res://scripts/enemy_lanes.gd").MODEL_SCALE * VIEW_SCALE


static func _model_metrics(asset: String, base_scale: Vector3, existing: Node3D = null) -> Dictionary:
	var key := [asset, base_scale]
	if _metrics_cache.has(key):
		return _metrics_cache[key]
	var instance := existing if existing != null else GLB.instance(asset)
	var metrics := _measure_model_node(instance, base_scale)
	if existing == null:
		instance.free()
	if not metrics.is_empty():
		_metrics_cache[key] = metrics
	return metrics


## Cached rest-pose AABB metrics of the resolved GLB at its effective display scale.
static func metrics_for(type: String, spec: Dictionary = {}) -> Dictionary:
	var types: Dictionary = get_types(spec) if not spec.is_empty() else TYPES
	var t: Dictionary = types.get(type, DEFAULT_TYPES.normal)
	return _model_metrics(Art.resolve(str(t.glb)), _model_scale(t))


static func bounds_of(e) -> Vector2:
	if e != null:
		var b = e.get("model_bounds")
		if b is Vector2 and b.y - b.x >= 0.05:
			return b
		var m := metrics_for(str(e.get("kind")))        # get(): VFX also marks non-enemy nodes (castle)
		if not m.is_empty():
			return m.bounds
	return Vector2(0.0, (0.78 if e != null and str(e.get("kind")) == "boss" else 0.45) * preload("res://scripts/enemy_lanes.gd").MODEL_SCALE * VIEW_SCALE * 2.0)


static func size_of(e) -> Vector3:
	if e != null:
		var sz = e.get("model_size")
		if sz is Vector3 and sz.y >= 0.05:
			return sz
		var m := metrics_for(str(e.get("kind")))
		if not m.is_empty():
			return m.size
	var b := bounds_of(e)
	var h := maxf(0.1, b.y - b.x)
	return Vector3(h * 0.75, h, h * 0.75)



# Multiplicative axes use base*M(map)*(1+camp*c)*(1+wave*w).
# Fraction axes default additive growth: (base+camp*c+wave*w)*M(map).
# `mode` can override either default. Caps apply after all curves.
static func scale_axis(base: float, cfg: Dictionary, camp: int, wave: int, map_idx: int, additive: bool = false) -> float:
	var value: float = float(cfg.get("base", base))
	var c: float = float(cfg.get("camp", 0.0)) * camp
	var w: float = float(cfg.get("wave", 0.0)) * wave
	var mode: String = str(cfg.get("mode", "add" if additive else "multiply"))
	if mode == "add":
		value += c + w
	else:
		value *= maxf(0.0, 1.0 + c) * maxf(0.0, 1.0 + w)
	value *= pow(maxf(0.0, float(cfg.get("map", 1.0))), map_idx)
	return clampf(value, maxf(0.0, float(cfg.get("min", 0.0))), maxf(0.0, float(cfg.get("cap", INF))))

static func scaled_stats(t: Dictionary, hp_base: float, spec: Dictionary = {}, wave: int = 1, map_index: int = 1, hp_ratio := -1.0) -> Dictionary:
	var scaling: Dictionary = t.get("scaling", {})
	var waves: Dictionary = spec.get("waves", {})
	var enabled: bool = waves.get("per_type_scaling", false) or waves.get("scaling_mode", "") == "per_type" or t.get("scaling_mode", "") == "per_type"
	var per_camp: int = maxi(1, int(waves.get("waves_per_camp", 5)))
	var camp: int = maxi(0, wave - 1) / per_camp
	var within: int = maxi(0, wave - 1) % per_camp
	var map_idx: int = maxi(0, map_index - 1)
	var ratio := hp_ratio if hp_ratio >= 0.0 else float(t.hp)
	var out: Dictionary = {"hp": hp_base * ratio, "speed": float(t.speed), "armor": clampf(float(t.armor), 0.0, 1.0), "control_resist": clampf(float(t.get("control_resist", 0.0)), 0.0, 1.0), "aura": t.get("aura", {}).duplicate(true), "support": t.get("support", {}).duplicate(true), "speed_cap": 3.5, "armor_cap": 1.0, "control_resist_cap": 1.0}
	for key in BEHAVIOR_KEYS:
		if t.has(key): out[key] = t[key].duplicate(true)
	# Shield has its own curve from unscaled HP; never compound HP growth.
	out["shield"] = out.hp * float(t.get("shield", 0.0))
	if not enabled:
		return out
	for axis in ["hp", "speed", "armor", "control_resist", "shield"]:
		var cfg: Dictionary = scaling.get(axis, {})
		out[axis] = scale_axis(out[axis], cfg, camp, within, map_idx, axis in ["armor", "control_resist"])
		if axis in ["speed", "armor", "control_resist"]:
			var limit: float = float(cfg.get("cap", t.get(axis + "_cap", 3.5 if axis == "speed" else 0.95)))
			if axis != "speed": limit = clampf(limit, 0.0, 0.95)
			out[axis + "_cap"] = limit
			out[axis] = minf(out[axis], limit)
	for family in ["aura", "support"] + BEHAVIOR_KEYS:
		var curves: Dictionary = scaling.get(family, scaling.get("special", {}).get(family, {}))
		for parameter in curves:
			if out.get(family, {}).has(parameter) and (out[family][parameter] is float or out[family][parameter] is int):
				out[family][parameter] = scale_axis(float(out[family][parameter]), curves[parameter], camp, within, map_idx)
	return out


func setup(id: int, type: String, hp_base: float, curve: Curve3D, spec: Dictionary = {}, wave: int = 1, map_index: int = 1, batch: EnemyBatch = null, appearance: Dictionary = {}, hp_ratio := -1.0) -> void:
	eid = id
	kind = type
	var types_map: Dictionary = get_types(spec) if not spec.is_empty() else TYPES
	var t: Dictionary = types_map[type]
	var stats := scaled_stats(t, hp_base, spec, wave, map_index, hp_ratio)
	max_hp = stats.hp
	hp = max_hp
	contact_dps = float(t.get("contact_dps", 0.0))
	if not spec.is_empty():
		# The shared normal-HP ratio also drives summon durability (not this type's HP multiplier).
		var normal: Dictionary = types_map.normal
		var current := scaled_stats(normal, hp_base, spec, wave, map_index)
		if not is_same(spec, _normal_first_hp_spec) or _normal_first_hp_val <= 0.0:
			var first_base: float = float(spec.waves.hp_base) * float(spec.waves.get("initial_hp_mult", 1.0)) * float(spec.get("scale", {}).get("enemy_hp", 1.0))
			_normal_first_hp_val = float(scaled_stats(normal, first_base, spec, 1, 1).hp)
			_normal_first_hp_spec = spec
		contact_dps *= float(current.hp) / maxf(0.001, _normal_first_hp_val)
	speed_variance = speed_variance_for(id, type)
	lateral_jitter = lateral_jitter_for(id, type)
	speed_cap = stats.speed_cap
	base_speed = minf(stats.speed * speed_variance, speed_cap) if speed_cap > 0.0 else stats.speed * speed_variance
	armor = stats.armor
	armor_cap = stats.armor_cap
	control_resist = stats.control_resist
	control_resist_cap = stats.control_resist_cap
	max_shield = stats.shield
	shield = max_shield
	shield_broken = false
	aura = stats.aura
	haste = 0.0
	mana_reward = float(t.get("mana", spec.get("economy", {}).get("mana_per_kill", 8.0)))
	stones = t.stones
	support = stats.support
	behavior = {}
	for key in BEHAVIOR_KEYS:
		if stats.has(key): behavior[key] = stats[key].duplicate(true)
	v3_state = {"generation": 0, "root_hp": max_hp, "first_hit_used": false}
	display_name_key = str(appearance.get("name_key", ""))
	support_next_at = -1.0
	path = curve
	_source_asset = str(appearance.get("glb", t.glb))
	art_variant = int(appearance.get("variant", 0))
	_asset = Art.resolve(_source_asset, art_variant)
	_tint_str = str(t.tint) if t.has("tint") else ""
	_model_base_scale = _model_scale(t)
	_model_pose = Transform3D(Basis.from_scale(_model_base_scale), Vector3.ZERO)
	_load_visual(batch)
	_make_bar()
	# Golden-angle phase distribution: nearby enemies never bob in lockstep (any 7 consecutive ids >= 0.38 rad apart).
	bob = fposmod(float(id) * 2.39996323, TAU)
	idle_phase = fposmod(float(id) * 1.61803399, TAU)
	_stride_phase = bob / TAU


func portrait_id() -> String:
	return Art.portrait(kind, _source_asset)


func _load_visual(batch: EnemyBatch) -> void:
	if batch != null:
		_init_contact_shadow()
		_batch_group = batch.group_for("%s|%s|%s" % [kind, _asset, _tint_str],
			_new_model, _shadow_mesh, _shadow_mat, _asset if Fp.has(_asset) else "")
	if _batch_group != null:
		_batch = batch
		_rig = _batch_group.rig
		for limb in _batch_group.limbs:
			_limb_slots.append(EnemyBatch.Slot.new())
		_body_slot = _limb_slots[0]
		_contact_slot = EnemyBatch.Slot.new()
		set_notify_transform(true)
	else:
		_take_node_model()
		_rig = _node_rig
		_add_fp_node()
	var metrics := _model_metrics(_asset, _model_base_scale, null if _rig.player != null else model)
	if not metrics.is_empty():
		model_bounds = metrics.bounds
		model_size = metrics.size
		model_radius = float(metrics.radius_3d)
	else:
		var fallback_h := (0.54 if kind == "boss" else 0.30) * VIEW_SCALE
		model_bounds = Vector2(0.0, fallback_h)
		model_size = Vector3(fallback_h * 0.75, fallback_h, fallback_h * 0.75)
		model_radius = 0.5 * model_size.length()
	_anim_cfg = ANIM.get(kind, ANIM.normal)
	_contact_pose = Transform3D(Basis.from_scale(Vector3(maxf(0.24, model_size.x * 1.5), 1.0,
		maxf(0.24, model_size.z * 1.5))), Vector3(0.0, 0.012, 0.0))
	if _batch_group == null:
		_add_contact_shadow()


func _update_phase() -> void:
	var next := 3 if hp <= max_hp * 0.33 else (2 if hp <= max_hp * 0.66 else 1)
	if next <= art_phase or hp <= 0.0 or not _asset.ends_with("_p%d.glb" % art_phase):
		return
	var path := Art.resolve(_source_asset, 0, next)
	if path == _asset:
		return
	if GLB.Duet.binding(path).is_empty() and not GLB.Assets.exists("res://assets/" + path):
		art_phase = next               # no such phase model: keep the current body, do not retry every frame
		return
	_remove_batch_slots()
	_limb_slots.clear()
	_sampled_pose = []
	if model != null:
		model.free()
		model = null
		_node_rig = null
		remove_meta("st_skin_meshes")
		_mats = []
		_mats_unique = false
		_emissive_on = false
	if contact_shadow != null:
		contact_shadow.free()
		contact_shadow = null
	art_phase = next
	_asset = path
	_load_visual(_batch)
	if _skin_visual:
		_take_node_model()
	bar_home = model_bounds.y + 0.10
	for bar in [hp_bar, hp_back, shield_bar]:
		if bar != null:
			bar.position.y = bar_home
	play_clip(&"roar")


func play_clip(clip: StringName) -> void:
	if _rig != null and _rig.duration(clip) > 0.0:
		_clip = clip
		_clip_time = 0.0


func _advance_clip(now: float, dt: float, speed: float) -> void:
	if now < frozen_until or now < stun_until:
		return
	var rolling := st.has("haste|first_hit") and _rig.duration(&"roll") > 0.0
	if rolling != _rolling:
		_rolling = rolling
		play_clip(&"curl" if rolling else &"uncurl")
	elif flash > _prev_flash + 0.02 and not rolling and _clip not in [&"spawn", &"cast", &"roar", &"uncurl"]:
		play_clip(&"hit")
	var moving := speed > 0.02
	var loop: StringName = &"roll" if rolling else (&"walk" if moving else &"idle")
	var looping := _clip in [&"walk", &"idle", &"roll"]
	# Continue the gait clock during a one-shot, so a hit does not restart every
	# walk at the same footfall. Frozen and stunned poses retain their phase.
	var length := maxf(_rig.duration(loop), 0.001)
	_stride_phase = fposmod(_stride_phase + dt * (clampf(speed, 0.25, 2.0) if moving else 1.0) / length, 1.0)
	_clip_time += dt
	if looping or _clip_time >= _rig.duration(_clip):
		_clip = loop
		_clip_time = _stride_phase * length


func _pose_node() -> void:
	if _node_rig != null:
		_node_rig.pose(_clip, floorf(_clip_time * Rig.FPS) / Rig.FPS)


## 6 Dec perf (user's play logs: ~1 frame of 60–160 ms per second in waves; tools/hitch_probe.gd): toggling
## `emission_enabled` for the hit flash / freeze tint switched the StandardMaterial3D shader variant, and every switch
## compiled 2–3 render pipelines at draw time. Enemy materials now keep emission on, black at energy 0 (renders the
## same), so a flash only changes uniforms. The transparent death-fade variant is compiled under the loading screen
## (game.gd `_loading_warmup`).
static func prime_material(m: BaseMaterial3D) -> void:
	if not m.emission_enabled:
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_energy_multiplier = 0.0
	preload("res://scripts/material_keep.gd").keep(m)


static func prime_model(node: Node) -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null: continue
		for si in m.mesh.get_surface_count():
			var src := m.get_active_material(si)
			if src is BaseMaterial3D:
				prime_material(src as BaseMaterial3D)


func _new_model() -> Node3D:
	var node := GLB.instance(_asset)
	if Fp.has(_asset):
		# The pre-rendered footprint (batch slot or _fp_node) is this model's sun shadow; no per-limb planar copies.
		for planar in node.find_children("PlanarShadow", "", true, false):
			planar.get_parent().remove_child(planar)
			planar.free()
	prime_model(node)
	if _tint_str != "":
		var tint_col := Color(_tint_str)
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null: continue
			for si in m.mesh.get_surface_count():
				var src := m.get_active_material(si)
				if src is BaseMaterial3D:
					var sk := "%s|%d|%d|%s" % [kind, m.mesh.get_instance_id(), si, _tint_str]
					var smat: BaseMaterial3D = _shared_mats.get(sk)
					if smat == null:
						smat = (src as BaseMaterial3D).duplicate() as BaseMaterial3D
						smat.albedo_color *= tint_col
						_shared_mats[sk] = smat
					m.set_surface_override_material(si, smat)
	return node


func _take_node_model() -> void:
	if model != null:
		return
	if _batch_group != null:
		_remove_body()
		model = _batch.take_model(_batch_group, _new_model, self, _model_pose)
		_mats = model.get_meta("enemy_emission_materials", [])
		_mats_unique = not _mats.is_empty()
	else:
		model = _new_model()
		model.transform = _model_pose
		add_child(model)
	if not model.has_meta("enemy_rig"):
		model.set_meta("enemy_rig", Rig.new(model))
	_node_rig = model.get_meta("enemy_rig")
	_pose_node()


func _remove_body() -> void:
	for i in _limb_slots.size():
		_batch_group.limbs[i].remove(_limb_slots[i])


func _release_node_model() -> void:
	if _batch_group == null or model == null or _emissive_on or _skin_visual or _dying:
		return
	# The skin monitor clears its overlay before releasing the node.
	remove_meta("st_skin_meshes")
	_batch.put_model(_batch_group, model)
	model = null
	_node_rig = null
	_mats = []
	_mats_unique = false


## Status skin has per-actor shader parameters and stays on the node path while active.
func set_skin_visual(active: bool) -> void:
	if _batch_group == null or _skin_visual == active or _dying:
		return
	_skin_visual = active
	if active:
		_take_node_model()
	else:
		_release_node_model()
		_sync_batch()


func _sync_batch() -> void:
	if _batch_group == null or _dying or not is_inside_tree():
		return
	if not is_visible_in_tree():
		_remove_batch_slots()
		return
	var root_pose := global_transform
	if model == null:
		var transform_base := root_pose * _model_pose
		# Keep the last pose when outside the camera. A paused camera can
		# still pan back without another simulation step.
		if not _outside_view or _sampled_pose.is_empty():
			_sampled_pose = _rig.sample(_clip, _clip_time)
		var poses := _sampled_pose
		for i in _limb_slots.size():
			_batch_group.limbs[i].write(_limb_slots[i], transform_base * poses[i])
	if _contact_slot.index < 0 or _batched_root_pose != root_pose:
		_batch_group.contact.write(_contact_slot, root_pose * _contact_pose)
		_batched_root_pose = root_pose
		if _batch_group.footprint != null:
			var model_xf := root_pose * _model_pose
			var b := Fp.yaw_bucket(model_xf.basis, Fp.yaws(_batch_group.fp_key))
			if b < 0:
				_batch_group.footprint.remove(_fp_slot)
			else:
				var lift := 0.004 / maxf(model_xf.basis.y.length(), 0.0001)
				_batch_group.footprint.write(_fp_slot, model_xf * Fp.quad_local(_batch_group.fp_key, b, lift),
					Fp.uv_rect(_batch_group.fp_key, b))


func _remove_batch_slots() -> void:
	if _batch_group != null:
		_remove_body()
		_batch_group.contact.remove(_contact_slot)
		if _batch_group.footprint != null:
			_batch_group.footprint.remove(_fp_slot)


## Footprint shadow as a node (unbatched enemies, and the death animation after the batch slots are gone).
func _add_fp_node() -> void:
	if _fp_node != null:
		_fp_node.free()
		_fp_node = null
	if not Fp.has(_asset):
		return
	var sh := Fp.Shadow.new()
	sh.name = "FootprintShadow"
	sh.key = _asset
	sh.transform = _model_pose
	add_child(sh)
	_fp_node = sh


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_TRANSFORM_CHANGED:
			if is_inside_tree() and _batched_root_pose != global_transform:
				_sync_batch()
		NOTIFICATION_ENTER_TREE, NOTIFICATION_VISIBILITY_CHANGED:
			_sync_batch()
		NOTIFICATION_EXIT_TREE:
			_remove_batch_slots()


func _ensure_unique_mats() -> void:
	if _mats_unique or model == null:
		return
	_mats_unique = true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null: continue
		for si in m.mesh.get_surface_count():
			var src := m.get_active_material(si)
			if src is BaseMaterial3D:
				var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				m.set_surface_override_material(si, mat)
				mat.set_meta("base_glow", mat.emission)
				mat.set_meta("base_energy", mat.emission_energy_multiplier)
				_mats.append(mat)
	if _batch_group != null:
		model.set_meta("enemy_emission_materials", _mats)


func _make_bar() -> void:
	var v := VIEW_SCALE
	var is_boss := kind == "boss"
	var w := (0.20 if is_boss else 0.12) * v
	var top := model_bounds.y + (0.10 if is_boss else 0.08)
	bar_home = top
	if _bar_back_mat == null:
		_bar_back_mat = StandardMaterial3D.new()
		_bar_back_mat.albedo_color = Color(0.1, 0.07, 0.06, 0.85)
		_bar_back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bar_back_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_bar_back_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_bar_back_mat.no_depth_test = true
		_bar_back_mat.render_priority = 1
		_bar_hp_mat = StandardMaterial3D.new()
		_bar_hp_mat.albedo_color = Color(0.92, 0.36, 0.33)
		_bar_hp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bar_hp_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_bar_hp_mat.no_depth_test = true
		_bar_hp_mat.render_priority = 2
		_bar_shield_mat = ShaderMaterial.new()
		_bar_shield_mat.shader = SHIELD_BAR_SHADER
		_bar_shield_mat.set_shader_parameter("fill", Color(Tokens.color("color.bone.50"), 0.85))
		_bar_shield_mat.set_shader_parameter("edge", Tokens.color("color.rune.cyan"))
		_bar_shield_mat.render_priority = 3
		_bar_shield_flash_mat = _bar_shield_mat.duplicate() as ShaderMaterial
		_bar_shield_flash_mat.set_shader_parameter("fill", Color.WHITE)
		_bar_back_mesh_normal = QuadMesh.new()
		_bar_back_mesh_normal.size = Vector2(0.12 * v + 0.025 * v, 0.04 * v)
		_bar_back_mesh_boss = QuadMesh.new()
		_bar_back_mesh_boss.size = Vector2(0.20 * v + 0.025 * v, 0.04 * v)
	hp_back = MeshInstance3D.new()
	hp_back.mesh = _bar_back_mesh_boss if is_boss else _bar_back_mesh_normal
	hp_back.material_override = _bar_back_mat
	hp_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_back.position = Vector3(0, top, 0)
	add_child(hp_back)
	hp_bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, 0.025 * v)
	hp_bar.mesh = q
	bar_w = w
	_last_hp_w = w
	hp_bar.material_override = _bar_hp_mat
	hp_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_bar.position = Vector3(0, top, 0)
	add_child(hp_bar)
	hp_bar.visible = false
	hp_back.visible = false

	if max_shield > 0.0:
		shield_bar = MeshInstance3D.new()
		var qs := QuadMesh.new()
		qs.size = Vector2(w, 0.025 * v)
		shield_bar.mesh = qs
		_last_sh_w = w
		shield_bar.material_override = _bar_shield_mat
		shield_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shield_bar.position = Vector3(0, top, 0)
		add_child(shield_bar)
		shield_bar.visible = false


func flash_shield_bar() -> void:
	if shield_bar == null or not is_inside_tree():
		return
	if _shield_flash != null and _shield_flash.is_valid():
		_shield_flash.kill()
	shield_bar.material_override = _bar_shield_flash_mat
	_shield_flash = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_shield_flash.tween_interval(0.08)
	_shield_flash.tween_callback(func(): shield_bar.material_override = _bar_shield_mat)


func _lane_position(at: float) -> Vector3:
	if path != null and path.has_meta("road"):
		return navigation.position_on(at, lateral_offset, path)
	return navigation.position_at(at, lateral_offset)


func world_pos() -> Vector3:
	if navigation != null:
		return _lane_position(s)
	if path != null:
		return path.sample_baked(clampf(s * 2.0, 0.0, path.get_baked_length()))
	return global_position if is_inside_tree() else position


func cell() -> Vector2i:
	return Vector2i(roundi(global_position.x / 2.0), roundi(-global_position.z / 2.0))


## Snap the node onto its path distance right away (forced moves happen mid-event, before the next visual refresh).
func sync_position() -> void:
	if spawn_s < 0.0: spawn_s = s
	position = world_pos()


func tile_pos() -> Vector2:
	var p := global_position
	return Vector2(p.x, p.z) * 0.5


func has(status: String) -> bool:
	for k in st:
		if k.begins_with(status + "|"):
			return true
	return false


func get_all(status: String) -> Array:
	var out := []
	for k in st:
		if k.begins_with(status + "|"):
			out.append(st[k])
	return out


func _strongest_status_value(parameter: String) -> float:
	var strongest := 0.0
	for value in st.values():
		if float(value.get("left", 1.0)) <= 0.0: continue
		strongest = maxf(strongest, float(value.get(parameter, 0.0)))
	return strongest


func effective_control_resist() -> float:
	return clampf(control_resist + _strongest_status_value("control_resist_up") - _strongest_status_value("control_resist_down"), 0.0, control_resist_cap)


func effective_armor() -> float:
	var reduction := 0.0
	for value in get_all("shred"):
		if float(value.get("left", 1.0)) > 0.0: reduction = maxf(reduction, float(value.pct))
	var acid := 0.0
	var per_stack := 0.0
	var p_parent = get_parent()
	if p_parent != null and p_parent.get("mods") != null and p_parent.mods.any("v3_poison_acid_shred"):
		per_stack = p_parent.mods.flat("v3_poison_acid_shred", {"status": "poison"})
	for s in ["poison", "burn", "bleed", "imprint"]:          # Corrosion rides on any DoT host (user 9 Dec 2026)
		for pv in get_all(s):
			if float(pv.get("left", 1.0)) > 0.0:
				var ps := (per_stack if s == "poison" else 0.0) + float(pv.get("acid_shred", 0.0))   # = rules/python/sim.py
				if ps > 0.0:
					acid += float(int(pv.get("stacks", 0))) * ps
	return clampf(armor + _strongest_status_value("armor_up") - maxf(reduction, sup_armor) - acid, 0.0, armor_cap)


func control_factor() -> float:
	return 1.0 - effective_control_resist()


func speed_factor(now: float) -> float:
	if now < frozen_until or now < stun_until:
		return 0.0
	if float(v3_state.get("summon_cast_until", -1.0)) > now:
		return 0.0
	var slow := 0.0
	for k in st:
		if k.begins_with("slow|"):
			slow = maxf(slow, st[k].pct)
		slow = maxf(slow, float(st[k].get("slow_pct", 0.0)))
	slow = maxf(slow, sup_slow)
	var slow_mult := maxf(0.2, 1.0 - slow * control_factor())
	var final_speed_factor := slow_mult * (1.0 + haste + _strongest_status_value("speed_up")) * jolt_factor(now)
	if speed_cap > 0.0 and base_speed > 0.0:
		final_speed_factor = minf(final_speed_factor, speed_cap / base_speed)
	if not V3Gate.gate_cells.is_empty() and V3Gate.gate_cells.has(cell()):
		final_speed_factor *= V3Gate.GATE_SLOW               # run v3: a closed gate slows this road stretch
	return final_speed_factor


## Sarsıntı: 0 during the micro stop, then a smoothstep back to 1 (the other effects still apply on top).
func jolt_factor(now: float) -> float:
	var t := now - jolt_t0
	if t < 0.0 or t >= jolt_stop + jolt_rec:
		return 1.0
	if t < jolt_stop:
		return 0.0
	return smoothstep(0.0, 1.0, (t - jolt_stop) / maxf(0.001, jolt_rec))


## Screen test for the display-only refresh (a 120 px margin so bodies at the edge keep animating). Headless / no camera:
## always on screen, so tests and tools see the full refresh.
const SCREEN_MARGIN := 120.0
static var _screen_frame := -1
static var _screen_rect := Rect2()
static var _screen_cam: Camera3D


func _on_screen(p: Vector3) -> bool:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return true
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return true
	if Engine.get_process_frames() != _screen_frame or cam != _screen_cam:
		_screen_frame = Engine.get_process_frames()
		_screen_cam = cam
		_screen_rect = cam.get_viewport().get_visible_rect().grow(SCREEN_MARGIN)
	if cam.is_position_behind(p):
		return false
	return _screen_rect.has_point(cam.unproject_position(p))


func refresh_visual(now: float, dt: float, sf_override: float = -1.0) -> void:
	if spawn_s < 0.0: spawn_s = s
	var p := world_pos()
	# Root stays planted on the ground so contact shadows, aura rings, ground sigils and bars never ride the walk bob.
	position = p
	if _dying:
		return
	var ahead: Vector3 = _lane_position(s + 0.02) if navigation != null else path.sample_baked(clampf(s * 2.0 + 0.3, 0.0, path.get_baked_length()))
	var d := ahead - p
	if d.length_squared() > 0.0001:
		rotation.y = atan2(-d.z, d.x)
	if kind == "boss":
		_update_phase()
	var authored := _rig != null and _rig.player != null
	var was_spawning := _clip == &"spawn"
	if authored:
		_advance_clip(now, dt, (sf_override if sf_override >= 0.0 else speed_factor(now)) * base_speed)
	_outside_view = visible and not _on_screen(p)
	if not visible or _outside_view:
		if not visible:
			_remove_batch_slots()
		elif authored and was_spawning and _clip != &"spawn":
			_sampled_pose = []
			_pose_node()
			_sync_batch()
		# fogged or off screen (3 Dec CPU pass): keep the walk phases running so nothing pops when it comes into view,
		# skip the model transforms / bars / tint nobody can see
		if not authored and _asset != "" and now >= frozen_until:
			var sf0 := 0.0 if now < stun_until else (sf_override if sf_override >= 0.0 else speed_factor(now))
			if clampf(sf0 * base_speed, 0.0, 1.5) > 0.02 and now >= stun_until:
				bob = fmod(bob + dt * float(_anim_cfg.freq) * clampf(sf0 * base_speed, 0.25, 2.0), TAU * 1000.0)
			else:
				idle_phase = fmod(idle_phase + dt * float(_anim_cfg.idle_freq), TAU * 1000.0)
		if flash > 0.0:
			flash = maxf(0.0, flash - dt)
		_prev_flash = flash
		if _flinch > 0.0:
			_flinch = maxf(0.0, _flinch - dt * 7.14)
		return
	# Display-only procedural walk / idle / hit-flinch animation on `model` (zero allocations).
	if flash > _prev_flash + 0.02:
		_flinch = 1.0
	if _flinch > 0.0:
		_flinch = maxf(0.0, _flinch - dt * 7.14)      # 0.14 s recoil decay
	if authored:
		_pose_node()
	elif _asset != "":
		var frozen := now < frozen_until
		var stunned := now < stun_until
		var sf := 0.0 if (frozen or stunned) else (sf_override if sf_override >= 0.0 else speed_factor(now))
		var move_blend := clampf(sf * base_speed, 0.0, 1.5)
		var cfg := _anim_cfg
		var hover: float = float(cfg.hover)
		if not frozen:
			if move_blend > 0.02 and not stunned:
				bob += dt * float(cfg.freq) * clampf(sf * base_speed, 0.25, 2.0)
				if bob > TAU * 1000.0:
					bob = fmod(bob, TAU)
			else:
				idle_phase += dt * float(cfg.idle_freq)
				if idle_phase > TAU * 1000.0:
					idle_phase = fmod(idle_phase, TAU)
		var s1 := sin(bob)
		var c1 := cos(bob)
		var y_off := 0.0
		var pitch_z := 0.0     # negative Z rotation pitches nose forward into +X
		var roll_x := 0.0      # side-to-side step sway
		var yaw_y := 0.0       # subtle stride twist
		var sq := 0.0
		var fwd := 0.0         # stretch along the walking direction (crawl)
		var moving := not frozen and not stunned and move_blend > 0.02
		if hover > 0.0:
			# Mage: smooth arcane float above contact shadow even while idle (freezes solid when frozen).
			var ph := bob if moving else idle_phase
			var amp := float(cfg.bob) if moving else float(cfg.idle_amp)
			y_off = hover + sin(ph) * amp
			if moving:
				pitch_z = -float(cfg.lean) * clampf(move_blend, 0.0, 1.2)
				roll_x = sin(ph * 0.5) * float(cfg.roll)
				yaw_y = cos(ph * 0.5) * float(cfg.yaw)
				sq = sin(ph) * float(cfg.squash)
		elif moving:
			_gait_pose(str(cfg.get("gait", "step")), cfg, move_blend, s1, c1)
			y_off = _g_y; pitch_z = _g_pitch; roll_x = _g_roll; yaw_y = _g_yaw; sq = _g_sq; fwd = _g_fwd
		elif stunned and not frozen:
			var sh := sin(idle_phase * 5.0)
			roll_x = sh * 0.11
			yaw_y = cos(idle_phase * 4.0) * 0.07
		elif not frozen:
			# Idle breathing
			var br := sin(idle_phase)
			y_off = maxf(0.0, br) * float(cfg.idle_amp)
			sq = br * 0.025
		# Hit flinch: brief backward recoil + squash without touching gameplay transforms.
		if _flinch > 0.0:
			var fk := _flinch * _flinch
			pitch_z += float(cfg.flinch) * fk
			sq -= 0.09 * fk
		var sx := 1.0 - sq * 0.5
		var model_scale := Vector3(_model_base_scale.x * sx * (1.0 + fwd), _model_base_scale.y * (1.0 + sq), _model_base_scale.z * sx)
		var offset := Vector3(0.0, y_off, 0.0)
		var angles := Vector3(roll_x, yaw_y, pitch_z)
		if model == null:
			_model_pose = Transform3D(Basis.from_euler(angles).scaled_local(model_scale), offset)
		else:
			model.position = offset
			model.rotation = angles
			model.scale = model_scale
			_model_pose = model.transform
	var frac := clampf(hp / max_hp, 0.0, 1.0)
	hp_bar.visible = frac < 0.999 or shield > 0.0
	hp_back.visible = hp_bar.visible
	if hp_bar.visible:
		var nw := maxf(bar_w * frac, 0.001)
		if absf(nw - _last_hp_w) > 0.0005:
			_last_hp_w = nw
			var qm := hp_bar.mesh as QuadMesh
			qm.size.x = nw
			qm.center_offset.x = -(bar_w - nw) * 0.5
	if shield_bar != null:
		shield_bar.visible = shield > 0.0
		if shield_bar.visible:
			var sw := bar_w * shield / max_hp
			var qms := shield_bar.mesh as QuadMesh
			if not is_equal_approx(sw, _last_sh_w):
				_last_sh_w = sw
				qms.size.x = sw
			var center := bar_w * (frac - 0.5) + sw * 0.5
			if not is_equal_approx(center, qms.center_offset.x):
				qms.center_offset.x = center
	# status tint: only frozen tints the model now; burn / poison / slow / wet read from their own status cues
	# (statuses.<kind>.cue, VFX critic 22 Nov) so the model keeps its colours. Hit flash unchanged.
	var tint := Color(0, 0, 0)
	var energy := 0.0
	if now < frozen_until:
		tint = Color(0.6, 0.85, 1.0); energy = 0.9
	if flash > 0.0:
		flash = maxf(0.0, flash - dt)
		tint = Color(1, 1, 1); energy = 1.2 * flash / 0.12
	_prev_flash = flash
	var want_emissive := energy > 0.01
	if want_emissive or _emissive_on:
		if want_emissive:
			_take_node_model()
			_ensure_unique_mats()
		for m in _mats:
			var sm := m as BaseMaterial3D
			sm.emission = tint if want_emissive else sm.get_meta("base_glow")
			sm.emission_energy_multiplier = energy if want_emissive else sm.get_meta("base_energy")
		_emissive_on = want_emissive
		if not want_emissive:
			_release_node_model()
	_sync_batch()


var _g_y := 0.0
var _g_pitch := 0.0
var _g_roll := 0.0
var _g_yaw := 0.0
var _g_sq := 0.0
var _g_fwd := 0.0


## One frame of a gait (see ANIM): writes _g_* (no allocations). `bob` is the walk phase, s1/c1 its sine/cosine.
func _gait_pose(gait: String, cfg: Dictionary, move_blend: float, s1: float, c1: float) -> void:
	var lean := float(cfg.lean) * clampf(move_blend, 0.0, 1.2)
	var amp := float(cfg.bob)
	var k := float(cfg.squash)
	_g_fwd = 0.0
	match gait:
		"crawl":
			# belly on the ground: stretch forward while flattening, then gather up; the front sways like a slug
			var w := s1
			_g_y = 0.0
			_g_fwd = w * k
			_g_sq = -w * k * 0.6
			_g_yaw = sin(bob * 0.5) * float(cfg.yaw)
			_g_roll = sin(bob * 0.5 + 0.8) * float(cfg.roll)
			_g_pitch = -lean * 0.3
		"hop":
			var u := fposmod(bob, PI) / PI                   # one hop per step
			var air := 4.0 * u * (1.0 - u)
			var land := 1.0 - smoothstep(0.0, 0.16, u)
			var side := 1.0 if fposmod(bob, TAU) < PI else -1.0
			_g_y = air * amp
			_g_sq = air * k * 0.5 - land * k
			_g_pitch = -lean * (0.5 + air)
			_g_roll = side * air * float(cfg.roll)
			_g_yaw = side * float(cfg.yaw) * 0.5
		"sway":
			# robes glide: no step lift, a slow side-to-side rock
			_g_y = (0.5 - 0.5 * cos(bob * 2.0)) * amp
			_g_roll = s1 * float(cfg.roll)
			_g_yaw = sin(bob + 0.6) * float(cfg.yaw)
			_g_pitch = -lean
			_g_sq = cos(bob * 2.0) * k
		"heavy":
			# lingers on the ground, a short lift, then a squashing footfall and a big weight shift
			var a := absf(s1)
			var lift := pow(a, 2.2)
			var impact := pow(1.0 - a, 6.0)
			_g_y = lift * amp
			_g_sq = lift * k * 0.3 - impact * k
			_g_roll = c1 * float(cfg.roll)
			_g_yaw = s1 * float(cfg.yaw)
			_g_pitch = -lean - impact * 0.05
		"trot":
			var a2 := absf(sin(bob * 2.0))
			_g_y = a2 * amp
			_g_pitch = -lean + sin(bob * 2.0) * float(cfg.roll)    # rocking nose-to-tail
			_g_roll = c1 * float(cfg.roll) * 0.4
			_g_yaw = s1 * float(cfg.yaw)
			_g_sq = (a2 * 2.0 - 1.0) * k
		_:
			# step / run / march: a lift on every footstep
			var step_arc := absf(s1)
			_g_y = step_arc * amp
			_g_pitch = -lean - (1.0 - step_arc) * 0.03
			_g_roll = c1 * float(cfg.roll)
			_g_yaw = s1 * float(cfg.yaw)
			_g_sq = (step_arc * 2.0 - 1.0) * k
			if gait == "march":
				_g_sq = pow(step_arc, 4.0) * k - k * 0.3    # a crisp knee-up on each beat


## Display-only death sink/tip/fade after removal from game.enemies. Gameplay never waits on it.
func play_death() -> void:
	_dying = true
	_remove_batch_slots()
	if hp_bar != null: hp_bar.visible = false
	if hp_back != null: hp_back.visible = false
	if shield_bar != null: shield_bar.visible = false
	var badges := get_node_or_null("StatusIcons")
	if badges != null: badges.visible = false
	if not visible or not is_inside_tree() or _asset == "":
		queue_free()
		return
	_take_node_model()
	if contact_shadow == null:
		_add_contact_shadow()
	if _fp_node == null:
		_add_fp_node()
	_ensure_unique_mats()
	if _node_rig.duration(&"death") > 0.0:
		for m in _mats:
			m.emission = m.get_meta("base_glow")
			m.emission_energy_multiplier = m.get_meta("base_energy")
		var death := create_tween()
		if kind == "portal" and _node_rig.duration(&"cast") > 0.0:
			death.tween_method(func(v: float): _node_rig.pose(&"cast", v), 0.0, _node_rig.duration(&"cast"), _node_rig.duration(&"cast"))
		var end := _node_rig.duration(&"death")
		death.tween_method(func(v: float): _node_rig.pose(&"death", v), 0.0, end, end)
		death.tween_callback(_finish_death)
		return
	var style := str(_anim_cfg.get("death", "tip"))
	var tip_dir := -1.0 if eid % 2 == 0 else 1.0
	var h := model_bounds.y
	var bx := _model_base_scale.x
	var by := _model_base_scale.y
	var bz := _model_base_scale.z
	var yaw0 := model.rotation.y
	var dur := 0.24
	var fade_at := 0.0                # fraction of dur before the fade starts
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	match style:
		"melt":
			# mud: spreads into a puddle and sinks
			dur = 0.42
			fade_at = 0.4
			tw.tween_property(model, "scale", Vector3(bx * 1.7, by * 0.06, bz * 1.7), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(model, "rotation", Vector3(0.0, yaw0, 0.0), dur * 0.3)
			tw.tween_property(model, "position:y", -h * 0.05, dur)
		"crumple":
			# robes: fold down on the spot with a slow twist
			dur = 0.36
			fade_at = 0.3
			tw.tween_property(model, "scale", Vector3(bx * 1.25, by * 0.12, bz * 1.25), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(model, "rotation", Vector3(0.0, yaw0 + tip_dir * 1.2, 0.0), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		"scatter":
			# little skeleton: pops up, spins and drops flat
			dur = 0.3
			tw.tween_property(model, "position:y", h * 0.35, dur * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(model, "position:y", -h * 0.3, dur * 0.65).set_delay(dur * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(model, "rotation", Vector3(tip_dir * 1.6, yaw0 + tip_dir * 2.4, 0.9), dur)
			tw.tween_property(model, "scale", Vector3(bx * 1.2, by * 0.5, bz * 1.2), dur).set_delay(dur * 0.5)
		"tumble":
			# runners: carried forward by the momentum, roll over the nose
			dur = 0.3
			tw.tween_property(model, "position", Vector3(h * 0.5, -h * 0.25, 0.0), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(model, "rotation", Vector3(tip_dir * 0.3, yaw0, -2.2), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(model, "scale", Vector3(bx, by * 0.4, bz), dur).set_delay(dur * 0.5)
		"roll_over":
			# armadillo: flips onto its back
			dur = 0.34
			fade_at = 0.45
			tw.tween_property(model, "rotation", Vector3(tip_dir * PI, yaw0, 0.0), dur * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(model, "position:y", h * 0.15, dur * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(model, "position:y", -h * 0.25, dur * 0.4).set_delay(dur * 0.6)
		"topple":
			# heavy: a slow lean, then the whole weight crashes forward
			dur = 0.62 if kind == "boss" else 0.46
			fade_at = 0.55
			tw.tween_property(model, "rotation", Vector3(tip_dir * 0.12, yaw0, -1.45), dur * 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tw.tween_property(model, "scale", Vector3(bx * 1.12, by * 0.85, bz * 1.12), dur * 0.15).set_delay(dur * 0.7)
			tw.tween_property(model, "position:y", -h * 0.3, dur * 0.3).set_delay(dur * 0.7)
		_:
			# today's death: sink, tip and flatten
			dur = 0.24
			tw.tween_property(model, "position:y", -h * 0.45, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(model, "rotation", Vector3(tip_dir * 0.45, yaw0, 0.55), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(model, "scale", Vector3(bx * 1.15, by * 0.14, bz * 1.15), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if contact_shadow != null:
		tw.tween_property(contact_shadow, "scale", Vector3(0.01, 1.0, 0.01), dur)
	for m in _mats:
		var sm := m as BaseMaterial3D
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		preload("res://scripts/material_keep.gd").keep(sm)       # the fade variant outlives the last dying enemy
		tw.tween_property(sm, "albedo_color:a", 0.0, dur * (1.0 - fade_at)).set_delay(dur * fade_at)
	tw.set_parallel(false)
	tw.tween_callback(_finish_death)


## The faded node model goes back to its batch pool (6 Dec perf: a freed model made the next flash / death build a new
## model + material copies mid-wave, which compiled render pipelines — tools/hitch_probe.gd). Materials are reset to
## the live look first, so a pooled model is indistinguishable from a fresh one.
func _finish_death() -> void:
	if _batch_group != null and model != null and _batch != null and is_instance_valid(_batch):
		for m in _mats:
			var sm := m as BaseMaterial3D
			sm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			sm.albedo_color.a = 1.0
			sm.emission = sm.get_meta("base_glow")
			sm.emission_energy_multiplier = sm.get_meta("base_energy")
		# A pooled model must not carry this enemy's status skin to the next taker.
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.material_overlay is ShaderMaterial:
				mi.material_overlay = null
				mi.remove_meta("st_skin_values")
				mi.set_instance_shader_parameter("st_pulse", 0.0)
		_batch.put_model(_batch_group, model)
		model = null
	queue_free()


## Contact shadow under the feet (user 22 Nov: "enemies float"). The sun's shadow_normal_bias (1.6, game.gd) fights
## voxel shadow acne but lifts a small body's cast shadow off its feet; this soft dark ellipse (the decor's
## shaders/contact_shadow.gdshader) grounds every enemy. It sits a hair above the ground in the enemy's frame, so it
## does not ride the walk bob.
static var _shadow_mat: ShaderMaterial
static var _shadow_mesh: PlaneMesh
var contact_shadow: MeshInstance3D

static func _init_contact_shadow() -> void:
	if _shadow_mat == null:
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = load("res://shaders/contact_shadow.gdshader")
		_shadow_mat.set_shader_parameter("strength", 0.5)
		_shadow_mesh = PlaneMesh.new()
		_shadow_mesh.size = Vector2.ONE


func _add_contact_shadow() -> void:
	_init_contact_shadow()
	contact_shadow = MeshInstance3D.new()
	contact_shadow.name = "ContactShadow"
	contact_shadow.mesh = _shadow_mesh
	contact_shadow.material_override = _shadow_mat
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact_shadow.transform = _contact_pose
	add_child(contact_shadow)

