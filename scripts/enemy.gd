extends Node3D
## One enemy walking the path. Position is driven by `s` (distance along the path, in tiles);
## forced moves (push / pull) change `s`. Statuses live here, keyed "status|op_uid".

const GLB := preload("res://scripts/glb.gd")

## View-only enemy size (user 2026-11-07: enemies read too small next to towers/runes). Scales the model and its
## HP/shield bars together; simulation, lanes, collision, range and targeting never read it.
const VIEW_SCALE := 1.6
const DEFAULT_TYPES := {
	"normal":   {"glb": "units/enemy_normal.glb", "hp": 1.0, "speed": 1.0, "armor": 0.10, "stones": 1, "scale": 1.0,
	             "scaling": {"hp": {"camp": 0.12, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 3.5}, "armor": {"camp": 0.01, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.60}}},
	"fast":     {"glb": "units/enemy_fast.glb", "hp": 0.55, "speed": 1.65, "armor": 0.0, "stones": 1, "scale": 1.0,
	             "scaling": {"hp": {"camp": 0.06, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 4.0}, "armor": {"camp": 0.01, "cap": 0.30}, "control_resist": {"camp": 0.02, "cap": 0.60}}},
	"brute":    {"glb": "units/enemy_brute.glb", "hp": 2.6, "speed": 0.7, "armor": 0.25, "stones": 3, "scale": 1.0,
	             "scaling": {"hp": {"camp": 0.09, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.5}, "armor": {"camp": 0.03, "cap": 0.65}, "control_resist": {"camp": 0.03, "cap": 0.75}}},
	"boss":     {"glb": "units/enemy_boss.glb", "hp": 12.0, "speed": 0.55, "armor": 0.2, "stones": 10, "scale": 1.15,
	             "scaling": {"hp": {"camp": 0.08, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 2.5}, "armor": {"camp": 0.02, "cap": 0.70}, "control_resist": {"camp": 0.03, "cap": 0.85}}},
	"mage":     {"glb": "units/enemy_mage.glb", "hp": 1.0, "speed": 0.95, "armor": 0.05, "control_resist": 0.10, "stones": 1, "scale": 1.0,
	             "aura": {"type": "haste", "radius": 3.0, "haste": 0.10},
	             "scaling": {"hp": {"camp": 0.08, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 3.0}, "armor": {"camp": 0.01, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"shielded": {"glb": "units/enemy_shielded.glb", "hp": 1.2, "speed": 0.85, "armor": 0.15, "control_resist": 0.10, "stones": 1, "scale": 1.05,
	             "shield": 1.2,
	             "scaling": {"hp": {"camp": 0.07, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "shield": {"camp": 0.10, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 3.0}, "armor": {"camp": 0.02, "cap": 0.60}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
	"support":  {"glb": "units/enemy_support.glb", "hp": 1.1, "speed": 0.9, "armor": 0.05, "control_resist": 0.05, "stones": 1, "scale": 1.0,
	             "support": {"period": 4.0, "radius": 3.0, "heal_fraction": 0.10, "heal_flat": 0.0, "buff_duration": 3.0, "armor_up": 0.10, "control_resist_up": 0.12},
	             "scaling": {"hp": {"camp": 0.06, "wave": 0.0, "map": 1.6, "cap": 100000.0}, "speed": {"camp": 0.0, "cap": 3.0}, "armor": {"camp": 0.01, "cap": 0.50}, "control_resist": {"camp": 0.02, "cap": 0.70}}},
}

static func get_types(spec: Dictionary = {}) -> Dictionary:
	# One loaded spec per game/process, never two JSON parses per spawned actor.
	var mechanics: Dictionary = spec
	if mechanics.is_empty():
		mechanics = preload("res://scripts/data_override.gd").load_json("res://data/rune_mechanics_v1.json")
	var out: Dictionary = DEFAULT_TYPES.duplicate(true)
	for k in mechanics.get("enemies", {}):
		if not out.has(k): out[k] = DEFAULT_TYPES.normal.duplicate(true)
		out[k].merge(mechanics.enemies[k], true)
	for k in mechanics.get("economy", {}).get("stones_per_kill", {}):
		if out.has(k): out[k]["stones"] = int(mechanics.economy.stones_per_kill[k])
	return out

static var TYPES: Dictionary = get_types()

var eid := 0
var kind := "normal"
var hp := 100.0
var max_hp := 100.0
var contact_dps := 0.0
var shield: float = 0.0
var max_shield: float = 0.0
var shield_broken: bool = false
var haste: float = 0.0
var aura: Dictionary = {}
var base_speed := 1.0
var speed_cap: float = 3.5
var armor := 0.1
var armor_cap: float = 1.0
var control_resist: float = 0.0
var control_resist_cap: float = 1.0
var mana_reward: float = 8.0
var support: Dictionary = {}
var support_next_at: float = -1.0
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
var stun_icd: Dictionary = {}
var path: Curve3D
var model: Node3D
var hp_bar: MeshInstance3D
var hp_back: MeshInstance3D
var shield_bar: MeshInstance3D
var flash := 0.0
var _mats: Array = []
var bob := 0.0
var bar_w := 0.12
var bar_home := 0.30
var bar_screen_rect := Rect2()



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

static func scaled_stats(t: Dictionary, hp_base: float, spec: Dictionary = {}, wave: int = 1, map_index: int = 1) -> Dictionary:
	var scaling: Dictionary = t.get("scaling", {})
	var waves: Dictionary = spec.get("waves", {})
	var enabled: bool = waves.get("per_type_scaling", false) or waves.get("scaling_mode", "") == "per_type" or t.get("scaling_mode", "") == "per_type"
	var per_camp: int = maxi(1, int(waves.get("waves_per_camp", 5)))
	var camp: int = maxi(0, wave - 1) / per_camp
	var within: int = maxi(0, wave - 1) % per_camp
	var map_idx: int = maxi(0, map_index - 1)
	var out: Dictionary = {"hp": hp_base * float(t.hp), "speed": float(t.speed), "armor": clampf(float(t.armor), 0.0, 1.0), "control_resist": clampf(float(t.get("control_resist", 0.0)), 0.0, 1.0), "aura": t.get("aura", {}).duplicate(true), "support": t.get("support", {}).duplicate(true), "speed_cap": 3.5, "armor_cap": 1.0, "control_resist_cap": 1.0}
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
	for family in ["aura", "support"]:
		var curves: Dictionary = scaling.get(family, scaling.get("special", {}).get(family, {}))
		for parameter in curves:
			if out[family].has(parameter) and (out[family][parameter] is float or out[family][parameter] is int):
				out[family][parameter] = scale_axis(float(out[family][parameter]), curves[parameter], camp, within, map_idx)
	return out


func setup(id: int, type: String, hp_base: float, curve: Curve3D, spec: Dictionary = {}, wave: int = 1, map_index: int = 1) -> void:
	eid = id
	kind = type
	var t: Dictionary = get_types(spec)[type] if not spec.is_empty() else TYPES[type]
	var stats := scaled_stats(t, hp_base, spec, wave, map_index)
	max_hp = stats.hp
	hp = max_hp
	contact_dps = float(t.get("contact_dps", 0.0))
	if not spec.is_empty():
		# The shared normal-HP ratio also drives summon durability (not this type's HP multiplier).
		var normal: Dictionary = get_types(spec).normal
		var first_base: float = float(spec.waves.hp_base) * float(spec.waves.get("initial_hp_mult", 1.0)) * float(spec.get("scale", {}).get("enemy_hp", 1.0))
		var current := scaled_stats(normal, hp_base, spec, wave, map_index)
		var first := scaled_stats(normal, first_base, spec, 1, 1)
		contact_dps *= float(current.hp) / maxf(0.001, float(first.hp))
	base_speed = stats.speed
	speed_cap = stats.speed_cap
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
	support_next_at = -1.0
	path = curve
	model = GLB.instance(t.glb)
	model.scale = Vector3.ONE * t.scale * preload("res://scripts/enemy_lanes.gd").MODEL_SCALE * VIEW_SCALE
	add_child(model)
	_add_contact_shadow()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for si in m.mesh.get_surface_count():
			var src := m.get_active_material(si)
			if src is BaseMaterial3D:
				var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				m.set_surface_override_material(si, mat)
				if t.has("tint"):
					mat.albedo_color *= Color(str(t.tint))
				_mats.append(mat)
	_make_bar()
	bob = float(id) * 0.7


func _make_bar() -> void:
	var v := VIEW_SCALE
	var w := (0.12 if kind != "boss" else 0.20) * v
	var top := (0.30 if kind != "boss" else 0.54) * v
	bar_home = top
	hp_back = MeshInstance3D.new()
	var qb := QuadMesh.new()
	qb.size = Vector2(w + 0.025 * v, 0.04 * v)
	hp_back.mesh = qb
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.1, 0.07, 0.06, 0.85)
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mb.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mb.no_depth_test = true
	mb.render_priority = 1
	hp_back.material_override = mb
	hp_back.position = Vector3(0, top, 0)
	add_child(hp_back)
	hp_bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, 0.025 * v)
	hp_bar.mesh = q
	bar_w = w
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.36, 0.33)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.render_priority = 2
	hp_bar.material_override = m
	hp_bar.position = Vector3(0, top, 0)
	add_child(hp_bar)
	hp_bar.visible = false
	hp_back.visible = false

	if max_shield > 0.0:
		shield_bar = MeshInstance3D.new()
		var qs := QuadMesh.new()
		qs.size = Vector2(w, 0.015 * v)
		shield_bar.mesh = qs
		var ms := StandardMaterial3D.new()
		ms.albedo_color = Color("#5dade2")
		ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ms.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		ms.no_depth_test = true
		ms.render_priority = 3
		shield_bar.material_override = ms
		shield_bar.position = Vector3(0, top + 0.03 * v, 0)
		add_child(shield_bar)
		shield_bar.visible = false


func world_pos() -> Vector3:
	if navigation != null:
		return navigation.position_at(s, lateral_offset)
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
	return clampf(armor + _strongest_status_value("armor_up") - maxf(reduction, sup_armor), 0.0, armor_cap)


func control_factor() -> float:
	return 1.0 - effective_control_resist()


func speed_factor(now: float) -> float:
	if now < frozen_until or now < stun_until:
		return 0.0
	var slow := 0.0
	for k in st:
		if k.begins_with("slow|"):
			slow = maxf(slow, st[k].pct)
		slow = maxf(slow, float(st[k].get("slow_pct", 0.0)))
	slow = maxf(slow, sup_slow)
	var slow_mult := maxf(0.2, 1.0 - slow * control_factor())
	var final_speed_factor := slow_mult * (1.0 + haste) * jolt_factor(now)
	if speed_cap > 0.0 and base_speed > 0.0:
		final_speed_factor = minf(final_speed_factor, speed_cap / base_speed)
	return final_speed_factor


## Sarsıntı: 0 during the micro stop, then a smoothstep back to 1 (the other effects still apply on top).
func jolt_factor(now: float) -> float:
	var t := now - jolt_t0
	if t < 0.0 or t >= jolt_stop + jolt_rec:
		return 1.0
	if t < jolt_stop:
		return 0.0
	return smoothstep(0.0, 1.0, (t - jolt_stop) / maxf(0.001, jolt_rec))


func refresh_visual(now: float, dt: float) -> void:
	if spawn_s < 0.0: spawn_s = s
	var p := world_pos()
	var ahead: Vector3 = navigation.position_at(s + 0.02, lateral_offset) if navigation != null else path.sample_baked(clampf(s * 2.0 + 0.3, 0.0, path.get_baked_length()))
	bob += dt * 9.0 * speed_factor(now)
	position = p + Vector3(0, absf(sin(bob)) * 0.015, 0)
	var d := ahead - p
	if d.length() > 0.01:
		rotation.y = atan2(-d.z, d.x)
	var frac := clampf(hp / max_hp, 0.0, 1.0)
	hp_bar.visible = frac < 0.999
	hp_back.visible = hp_bar.visible
	var qm := hp_bar.mesh as QuadMesh
	qm.size.x = maxf(bar_w * frac, 0.001)
	qm.center_offset.x = -(bar_w - qm.size.x) * 0.5
	if shield_bar != null:
		if shield > 0.0 and max_shield > 0.0:
			var s_frac := clampf(shield / max_shield, 0.0, 1.0)
			shield_bar.visible = true
			var qms := shield_bar.mesh as QuadMesh
			qms.size.x = maxf(bar_w * s_frac, 0.001)
			qms.center_offset.x = -(bar_w - qms.size.x) * 0.5
		else:
			shield_bar.visible = false
	# status tint: only frozen tints the model now; burn / poison / slow / wet read from their own status cues
	# (statuses.<kind>.cue, VFX critic 22 Nov) so the model keeps its colours. Hit flash unchanged.
	var tint := Color(0, 0, 0)
	var energy := 0.0
	if now < frozen_until:
		tint = Color(0.6, 0.85, 1.0); energy = 0.9
	elif has("burn"):
		tint = Color(1.0, 0.45, 0.15); energy = 0.0    # light cast; the status cue carries the read (VFX critic r1)
	elif has("poison"):
		tint = Color(0.45, 0.95, 0.3); energy = 0.0
	elif has("slow") or has("wet"):
		tint = Color(0.4, 0.7, 1.0); energy = 0.0
	if flash > 0.0:
		flash -= dt
		tint = Color(1, 1, 1); energy = 1.2 * flash / 0.12
	for m in _mats:
		var sm := m as BaseMaterial3D
		sm.emission_enabled = energy > 0.01
		sm.emission = tint
		sm.emission_energy_multiplier = energy


## Contact shadow under the feet (user 22 Nov: "enemies float"). The sun's shadow_normal_bias (1.6, game.gd) fights
## voxel shadow acne but lifts a small body's cast shadow off its feet; this soft dark ellipse (the decor's
## shaders/contact_shadow.gdshader) grounds every enemy. It sits a hair above the ground in the enemy's frame, so it
## does not ride the walk bob.
static var _shadow_mat: ShaderMaterial
static var _shadow_mesh: PlaneMesh
var contact_shadow: MeshInstance3D

func _add_contact_shadow() -> void:
	if _shadow_mat == null:
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = load("res://shaders/contact_shadow.gdshader")
		_shadow_mat.set_shader_parameter("strength", 0.5)
		_shadow_mesh = PlaneMesh.new()
		_shadow_mesh.size = Vector2.ONE
	var w := 0.3
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = (mi as MeshInstance3D).get_aabb()
		var sc: Vector3 = (mi as MeshInstance3D).global_transform.basis.get_scale() if mi.is_inside_tree() else model.scale
		w = maxf(w, maxf(bb.size.x * sc.x, bb.size.z * sc.z))
	contact_shadow = MeshInstance3D.new()
	contact_shadow.name = "ContactShadow"
	contact_shadow.mesh = _shadow_mesh
	contact_shadow.material_override = _shadow_mat
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact_shadow.scale = Vector3(w * 1.6, 1.0, w * 1.6)
	contact_shadow.position = Vector3(0.0, 0.012, 0.0)
	add_child(contact_shadow)

