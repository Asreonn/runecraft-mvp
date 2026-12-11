extends Node3D
## RuneCraft VFX kit: the shared, pooled, budgeted machinery under scripts/vfx.gd.
##   * five stateless GPU particle/decal batches (scripts/vfx/vfx_batch.gd): one draw call each
##   * shared element materials (energy meshes, ribbons, halos) built once from data/vfx_styles_v1.json
##   * pooled mesh effects (domes, bands, spikes, debris, projectile heads) with instance-uniform animation
##   * a layer interpreter: every effect is a list of layers (flash / burst / soft / decal / soft_decal /
##     mesh / arcs) played at an anchor in one of three unit systems (target body, true area, world)
##   * quality presets, zoom LOD, a per-frame particle budget and generation intensity (composition rules)
##   * contact effects use readable world units at zoom 24, capped at 0.9 radius;
##     attached auras keep their independent body bound (tools/vfx_size_probe.gd checks both)
## R9 (REVIEW_8-1): take() resets a pooled card's status atlas window (loop_first/last/uv_crop/loop_phase)
## unconditionally, so a single shot or looping head never inherits a previous status window; flow
## layers accept "air" (face the travel direction) and fx records support the held "loop_flip" card.
## Everything here is view-only: no gameplay state is read for decisions or written, no global RNG is used.

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const PerfS := preload("res://scripts/perf_sections.gd")
const Batch := preload("res://scripts/vfx/vfx_batch.gd")
const UberMeshBatch := preload("res://scripts/vfx/uber_mesh_batch.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const GLB := preload("res://scripts/glb.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const P_ADD := preload("res://shaders/vfx/vfx_particle_add.gdshader")
const P_SOFT := preload("res://shaders/vfx/vfx_particle_soft.gdshader")
const G_ADD := preload("res://shaders/vfx/vfx_ground_add.gdshader")
const G_SOFT := preload("res://shaders/vfx/vfx_ground_soft.gdshader")
const ENERGY := preload("res://shaders/vfx/vfx_energy.gdshader")
const ENERGY_MIX := preload("res://shaders/vfx/vfx_energy_mix.gdshader")
const RIBBON := preload("res://shaders/vfx/vfx_ribbon.gdshader")
const RIBBON_MIX := preload("res://shaders/vfx/vfx_ribbon_mix.gdshader")
const GLOW := preload("res://shaders/vfx/vfx_glow.gdshader")
const AURA := preload("res://shaders/vfx/vfx_aura.gdshader")
const PackFX := preload("res://scripts/vfx/vfx_packfx.gd")
const FLIP := preload("res://shaders/vfx/vfx_flipbook.gdshader")
const FLIP_MIX := preload("res://shaders/vfx/vfx_flipbook_mix.gdshader")
const Sculpt := preload("res://scripts/vfx/vfx_sculpt.gd")
const AREA_SCULPT := preload("res://shaders/vfx/vfx_area_sculpt.gdshader")
const AREA_SURFACE := preload("res://shaders/vfx/vfx_area_surface.gdshader")
const UBER := preload("res://shaders/vfx/uber_particle.gdshader")
const UBER_APB := preload("res://shaders/vfx/uber_particle_apb.gdshader")
const UBER_DEPTH := preload("res://shaders/vfx/uber_particle_depth.gdshader")
const UBER_APB_DEPTH := preload("res://shaders/vfx/uber_particle_apb_depth.gdshader")
const UBER_MV := preload("res://shaders/vfx/uber_particle_mv.gdshader")
const UBER_MV_APB := preload("res://shaders/vfx/uber_particle_mv_apb.gdshader")
const UBER_MV_DEPTH := preload("res://shaders/vfx/uber_particle_mv_depth.gdshader")
const UBER_MV_APB_DEPTH := preload("res://shaders/vfx/uber_particle_mv_apb_depth.gdshader")
const UBER_FB := preload("res://shaders/vfx/uber_particle_fb.gdshader")
const UBER_FB_APB := preload("res://shaders/vfx/uber_particle_fb_apb.gdshader")
const DISTORT := preload("res://shaders/vfx/screen_distort_ring.gdshader")
const UBER_SHADERS := [UBER, UBER_APB, UBER_DEPTH, UBER_APB_DEPTH, UBER_MV, UBER_MV_APB, UBER_MV_DEPTH, UBER_MV_APB_DEPTH, UBER_FB, UBER_FB_APB]

const ADD_SHAPES := {"glow": 0, "spark": 1, "ember": 2, "star": 3, "snow": 4, "bubble": 5, "drop": 6, "glyph": 7, "shard": 8, "crackle": 9, "ring": 10}
const SOFT_SHAPES := {"smoke": 0, "dust": 1, "goo": 2, "mist": 3}
const GROUND_ADD := {"shock": 0, "flash": 1, "cracks": 2, "frost": 3, "splash": 4, "ripples": 5, "runes": 6, "telegraph": 7, "wave": 8, "dashes": 9, "hexagram": 10, "footprint": 11, "area_edge": 12}
const GROUND_SOFT := {"scorch": 0, "dustring": 1, "wet": 2, "shadow": 3}
const MESH_FILES := ["crystal", "spike", "rock", "dome", "band", "swirl", "crescent", "slash", "impact", "crown", "funnel"]
const MESH_KIT_FILES := ["shock_ring_band", "thin_ring", "ico_sphere", "cone", "ground_disc", "twisted_curve", "fake_trail_strip"]
const MESH_KIT_SET := {"shock_ring_band": true, "thin_ring": true, "ico_sphere": true, "cone": true, "ground_disc": true, "twisted_curve": true, "fake_trail_strip": true}
const GATEKEEPER_MESHES := [
	"Echo_Pulse_Mesh", "FakeTrail_02", "VFXCircle_03", "VFXCurveCenter02",
	"VFXCurveSpecial_01", "VFXCurveSpecial_02", "VFXMesh_04", "VFXMesh_05",
	"VFXMesh_06", "VFXMesh_07v2", "VFXMesh_Meteor_01v2", "VFXOptiCircle_01",
	"VFXOptiCircle_02", "VFXOptiCircle_03", "VFXOptiCircle_03v4",
	"VFXOptiCircle_05", "VFXOptiCircle_06", "VFXRing_01",
	"VFXSphereICO_02", "VFXSphere_04add3",
]
const UBER_TEXTURES := ["noise_cellular", "noise_perlin", "noise_smooth", "noise_contrasted", "noise_packed", "mask_radial", "mask_edge", "mask_ring_soft", "mask_slash_arc", "mask_trail", "ember_stretched", "glow_dot", "star_core", "flipbook_sparks_2x2", "flipbook_lightning_4x4"]
const MAX_DISTORT := 4
## Body margin belongs to attached auras; contact VFX have an independent visual unit.
const MARGIN := 0.03
const TARGET_UNIT := 0.72
const CONTACT_LIMIT := 0.9
const IMPACT_PEAK := 1.18    # impact card's largest scale: 0.3 + 0.8 x ease-out-back peak (1.10)
const SLASH_PEAK := 1.1      # slash card grows 0.9 -> 1.1 over its life
const CROWN_REACH := 1.67    # crown ring radius 1 + 0.45 lean, spread to 1.15 x size
const UP := Vector3.UP

signal cleared

var vfx
var game
var quality := "high"
var q: Dictionary = {}
## Off by default under the headless dummy renderer (bots, sims): nothing would be seen and CPU is precious.
## Tests switch it on explicitly to exercise the emission logic.
var cosmetics := true
var time := 0.0
var rng := RandomNumberGenerator.new()
var add: Batch
var soft: Batch
var ground: Batch
var ground_soft: Batch
var embers: Batch
var noise: Texture2D
var meshes: Dictionary = {}
var _mesh_radii: Dictionary = {}
var _energy: Dictionary = {}
var _ribbon: Dictionary = {}
var _glow: Dictionary = {}
var _lit: Dictionary = {}
var _aura: Dictionary = {}
var packfx                         # PackFX: the user's BinbunVFX scenes (scripts/vfx/vfx_packfx.gd)
var _flipm: Dictionary = {}
var _fliptex: Dictionary = {}
var _area_materials: Dictionary = {}
var _uber_tex: Dictionary = {}
var _uber_ramps: Dictionary = {}
var _uber_mats: Dictionary = {}
var _uber_batch_mats: Dictionary = {}
var _uber_batches: Dictionary = {}
var _uber_recipe_cache: Dictionary = {}
var _active_uber_batches: Array = []
var uber_mesh_batched := true
var _distort_mats: Dictionary = {}
var _live_distort := 0
var _pool: Dictionary = {}
var anims: Array = []
## Largest single-target envelope emitted since reset_extent() (world units, relative to each anchor).
var extent := 0.0
## Same envelope over every mode, including true-area and world effects (actor-scope measurements).
var extent_all := 0.0
var lod := 1.0
var frame_emitted := 0
var counts: Dictionary = {}
var element_plays: Dictionary = {}  # bounded by palette keys; headless emission diagnostics
var last_play: Dictionary = {}
var missing: Array = []
## Recent area impacts [{p, R, el, t}] for AoE overlap merging and load-based degradation.
var _areas: Array = []
var _last_area_merge := false     # the element's own area pass decides; its family overlay (o.overlay) follows it
var merged_areas := 0
var dropped_motes := 0
var cards_emitted := 0          # flip + pack layers played (cumulative)
var _pending_packs: Array = []  # {delay, L, at, el, lmode, unit, R, lim, o}: staged pack spawns


func setup(owner_vfx, g, shared = null) -> void:
	vfx = owner_vfx
	game = g
	name = "Kit"
	rng.seed = 1108
	cosmetics = DisplayServer.get_name() != "headless"
	if shared != null:
		noise = shared.noise
		meshes = shared.meshes
		_mesh_radii = shared._mesh_radii
		_uber_tex = shared._uber_tex
		_uber_ramps = shared._uber_ramps
	else:
		noise = _load_texture("res://assets/vfx/vfx_noise.png")
		for m in MESH_FILES:
			meshes[m] = _load_mesh(m)
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 14
		sphere.rings = 7
		meshes["sphere"] = sphere
		var box := BoxMesh.new()
		meshes["box"] = box
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		meshes["quad"] = quad
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		meshes["plane"] = plane
		meshes["area_sculpt"] = Sculpt.area_mesh()
		meshes["area_flames"] = Sculpt.flame_mesh()
		meshes["area_water"] = Sculpt.water_mesh()
		meshes["area_poison"] = Sculpt.poison_mesh()
		meshes["area_runes"] = Sculpt.rune_mesh()
		meshes["area_pillar"] = Sculpt.pillar_mesh()
		meshes["field_vortex"] = Sculpt.vortex_mesh()
	q = Styles.quality(quality)
	_build_batches()
	packfx = PackFX.new()
	packfx.setup(self)
	add_child(packfx)


func _load_texture(path: String) -> Texture2D:
	var img: Image = Assets.png(path)
	if img == null:
		missing.append(path)
		img = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 0.5, 0.5))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _load_mesh(m: String) -> Mesh:
	return _load_mesh_rel("vfx/meshes/%s.glb" % m)


func _load_mesh_rel(rel: String, fallback := true) -> Mesh:
	if not Assets.exists("res://assets/" + rel):
		missing.append("res://assets/" + rel)
		return BoxMesh.new() if fallback else null
	var root := GLB.instance(rel)
	var mesh: Mesh = null
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		mesh = (mi as MeshInstance3D).mesh
		break
	root.free()
	if mesh == null:
		missing.append("res://assets/" + rel)
		return BoxMesh.new() if fallback else null
	# glTF import shares one vertex-colour material; VFX meshes always use their own material.
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, null)
	return mesh


## Load geometry only when a recipe uses it (headless runs normally have cosmetics disabled).
func uber_mesh(mesh_id: String) -> Mesh:
	var key := "mk_" + mesh_id
	if not meshes.has(key):
		meshes[key] = _load_mesh_rel(Styles.mesh_kit_path(mesh_id), false)
	return meshes[key]


func _load_ramp_texture(path: String) -> Texture2D:
	var img: Image = Assets.png(path)
	if img == null:
		missing.append(path)
		img = Image.create(4, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


func uber_tex(name: String) -> Texture2D:
	if not _uber_tex.has(name):
		_uber_tex[name] = _load_texture(Styles.texture_path(name))
	return _uber_tex[name]


func uber_ramp(el: String) -> Texture2D:
	if not _uber_ramps.has(el):
		_uber_ramps[el] = _load_ramp_texture(Styles.ramp_path(el))
	return _uber_ramps[el]


func _build_batches() -> void:
	for b in [add, soft, ground, ground_soft, embers]:
		if b != null:
			remove_child(b)
			b.free()
	add = Batch.new(); add.name = "Sparks"; add.setup(P_ADD, int(q.get("capacity", 4096)), false, noise); add_child(add)
	soft = Batch.new(); soft.name = "Smoke"; soft.setup(P_SOFT, int(q.get("soft_capacity", 1024)), false, noise); add_child(soft)
	ground = Batch.new(); ground.name = "Ground"; ground.setup(G_ADD, int(q.get("ground_capacity", 448)), true, noise); add_child(ground)
	ground_soft = Batch.new(); ground_soft.name = "GroundSoft"; ground_soft.setup(G_SOFT, int(q.get("ground_capacity", 448)) / 2, true, noise); add_child(ground_soft)
	embers = Batch.new(); embers.name = "Embers"
	embers.setup_uber(UBER, int(q.get("ember_capacity", 1024)), uber_tex("gk:Embers/BetterEmbers07"), uber_tex("gk:Noises/NoiseCell01_inverted_nomip"), uber_ramp("luminance"))
	embers.mat.set_shader_parameter("flipbook_cols", 1.0)
	embers.mat.set_shader_parameter("flipbook_rows", 4.0)
	embers.mat.set_shader_parameter("flipbook_random_frame", true)
	add_child(embers)
	# Soft smoke draws before the additive sparks so embers stay bright on top of it.
	soft.material_override.render_priority = -1
	ground_soft.material_override.render_priority = -2
	ground.material_override.render_priority = -1
	embers.material_override.render_priority = 1


func set_quality(name: String) -> void:
	if name == "off":
		cosmetics = false
		return
	var row := Styles.quality(name)
	if row.is_empty():
		return
	var rebuild: bool = int(row.get("capacity", 0)) != int(q.get("capacity", 0)) \
		or int(row.get("ember_capacity", 1024)) != int(q.get("ember_capacity", 1024))
	quality = name if Styles.data().quality.has(name) else "high"
	q = row
	if not bool(q.get("distortion", false)) and _live_distort > 0:
		for i in range(anims.size() - 1, -1, -1):
			if anims[i].kind == "distort_ring":
				release(anims[i].node)
				anims.remove_at(i)
		_live_distort = 0
	if rebuild:
		_build_batches()


var _paused_synced := false

## Advance the VFX clock (game-speed aware: paused -> frozen) and every pooled animation.
func step(dt: float) -> void:
	# zoom LOD first: it follows the camera, also while paused (the pause fast path below returns early)
	if game != null and game.get("cam") != null and game.cam is Camera3D:
		var far: float = float(Styles.budget().get("far_zoom", 30.0))
		lod = float(Styles.budget().get("far_lod", 0.6)) if game.cam.size > far else 1.0
	if dt <= 0.0:
		if _paused_synced:
			return
		_paused_synced = true
		if packfx != null:
			packfx.step(0.0)
		return
	_paused_synced = false
	PerfS.begin("kit_mats")
	for mat in _flipm.values():
		mat.set_shader_parameter("sim_time", time + dt)
	time += dt
	frame_emitted = 0
	for b in [add, soft, ground, ground_soft, embers]:
		b.set_time(time)
	for m in _energy.values():
		m.set_shader_parameter("vfx_time", time)
	for m in _ribbon.values():
		m.set_shader_parameter("vfx_time", time)
	for m in _uber_mats.values():
		m.set_shader_parameter("vfx_time", time)
	var ub_live := 0
	for i in _active_uber_batches.size():
		var ub: UberMeshBatch = _active_uber_batches[i]
		if ub.set_time(time):
			if ub_live != i:
				_active_uber_batches[ub_live] = ub
			ub_live += 1
		else:
			ub.active = false
	if ub_live != _active_uber_batches.size():
		_active_uber_batches.resize(ub_live)
	PerfS.end("kit_mats")
	PerfS.begin("kit_anims")
	_update_anims(dt)
	PerfS.end("kit_anims")
	PerfS.begin("kit_packfx")
	_flush_pending_packs(dt)
	if packfx != null:
		packfx.step(dt)
	PerfS.end("kit_packfx")


## Staged pack spawns fire on the simulation clock once their delay elapses.
func _flush_pending_packs(dt: float) -> void:
	if _pending_packs.is_empty():
		return
	for i in range(_pending_packs.size() - 1, -1, -1):
		var rec: Dictionary = _pending_packs[i]
		rec.delay -= dt
		if rec.delay <= 0.0:
			_pending_packs.remove_at(i)
			var L: Dictionary = rec.L.duplicate()
			L.erase("delay")
			_pack_layer(L, rec.at, rec.el, rec.lmode, rec.unit, rec.R, rec.lim, rec.get("o", {}))


func busy() -> bool:
	return not anims.is_empty() or not _active_uber_batches.is_empty() or not _pending_packs.is_empty() or add.alive(time) or soft.alive(time) or ground.alive(time) or ground_soft.alive(time) or embers.alive(time) or (packfx != null and (not packfx._live.is_empty() or packfx.loops_live > 0))


func uber_live_count() -> int:
	var n := 0
	for ub in _active_uber_batches:
		n += (ub as UberMeshBatch).live_count(time)
	for a in anims:
		if a.kind == "uber_mesh":
			n += 1
	return n


func total_live_layers() -> int:
	var n := anims.size()
	for ub in _active_uber_batches:
		n += (ub as UberMeshBatch).live_count(time)
	return n


func has_active_uber_ramp(ramp_name: String) -> bool:
	var want := uber_ramp(ramp_name)
	for ub in _active_uber_batches:
		var b: UberMeshBatch = ub
		if b.alive(time) and b.mat != null and b.mat.get_shader_parameter("ramp") == want:
			return true
	for a in anims:
		if a.kind == "uber_mesh" and is_instance_valid(a.node) and a.node.material_override != null \
				and a.node.material_override.get_shader_parameter("ramp") == want:
			return true
	return false


func reset_extent() -> void:
	extent = 0.0
	extent_all = 0.0


# ------------------------------------------------------------------ units

## Drawn body radius of an enemy kind (world units): measured from the real scaled GLB model AABB.
static func body(kind: String) -> float:
	var m := EnemyScript.metrics_for(kind)
	if not m.is_empty():
		return float(m.radius_3d)
	return Lanes.radius(kind) * 2.0 * EnemyScript.VIEW_SCALE


## Contact radius is independent of the struck body's scale (23 Nov zoom-24 contract).
static func limit(_kind: String) -> float:
	return CONTACT_LIMIT


## Bound of attached status visuals (auras, shells, bubbles, reticles): always inside the drawn body + MARGIN.
static func aura_limit(kind: String) -> float:
	return body(kind) + MARGIN


## The smallest drawn body: the size bound of a cosmetic whose target is unknown or may change.
static func min_body() -> float:
	return body("fast")


func ground_y(at: Vector3) -> float:
	if game != null and game.has_method("cell_height"):
		return float(game.cell_height(Vector2i(roundi(at.x * 0.5), roundi(-at.z * 0.5)))) + 0.045
	return at.y


func _rand_dir(spread: float) -> Vector3:
	# spread 1 = full sphere, 0 = straight up
	var z := rng.randf_range(1.0 - 2.0 * clampf(spread, 0.0, 1.0), 1.0)
	var a := rng.randf() * TAU
	var r := sqrt(maxf(0.0, 1.0 - z * z))
	return Vector3(cos(a) * r, z, sin(a) * r)


func _count(n: float, intensity: float) -> int:
	var budget: int = int(Styles.budget().get("particles_per_frame", 900))
	var x: float = n * float(q.get("particles", 1.0)) * lod * clampf(sqrt(maxf(intensity, 0.0)), 0.0, 1.5)
	if frame_emitted > budget:
		x = minf(x, 1.0) * 0.5
	var k := int(floor(x))
	if rng.randf() < x - float(k):
		k += 1
	return k


func _color(el: String, key: String, o: Dictionary) -> Color:
	if key == "glow":
		return o.get("glow", Styles.color(el, "core"))
	return Styles.color(el, key)


# ------------------------------------------------------------------ layer interpreter

## Plays a layer list. o: {mode: "target"|"area"|"world", b: body radius, R: area radius (world units),
## limit: max envelope for target mode, intensity: 0..1+, dir: travel direction, glow: Color for "glow" keys}.
func play(layers, at: Vector3, el: String, o: Dictionary = {}) -> void:
	if not cosmetics or not (layers is Array):
		return
	if not layers.is_empty():
		last_play = {"el": el, "at": at, "mode": o.get("mode", "target")}
		element_plays[el] = int(element_plays.get(el, 0)) + 1
	var mode: String = o.get("mode", "target")
	var grade := clampi(int(o.get("grade", 1)), 1, 5)
	# AoE overlap optimisation (view only; every area's damage is untouched): an area of the same element landing
	# on top of one drawn in the last 0.15 s re-uses that picture (no second set of decals / meshes); under a flood
	# of areas (> 8 per second) secondary layers (scorch, meshes, extra decals) are skipped and bursts thinned.
	var area_merge := false
	var area_heavy := false
	if mode == "area" and o.get("overlay", false):
		# Family overlay drawn on the same spot in the same frame: follow the element pass instead of merging with it.
		area_merge = _last_area_merge
		area_heavy = _areas.size() >= 8
	elif mode == "area":
		var R0: float = float(o.get("R", 1.0))
		var keep := []
		for a in _areas:
			if time - float(a.t) < 1.0:
				keep.append(a)
				if grade <= int(a.grade) and a.el == el and is_equal_approx(R0, float(a.R)) and time - float(a.t) < 0.15 and Vector2(a.p.x - at.x, a.p.z - at.z).length() <= 0.04:
					area_merge = true
		_areas = keep
		area_heavy = _areas.size() >= 8
		if area_merge:
			merged_areas += 1
		else:
			_areas.append({"p": at, "R": R0, "el": el, "t": time, "grade": grade})
		_last_area_merge = area_merge
	var R: float = float(o.get("R", 1.0))
	var lim: float = minf(float(o.get("limit", CONTACT_LIMIT)), CONTACT_LIMIT)
	var inten: float = float(o.get("intensity", 1.0)) * (0.5 if area_merge or area_heavy else 1.0)
	var qrank := Styles.quality_rank(quality)
	counts[mode] = int(counts.get(mode, 0)) + 1
	for L in layers:
		var lname: String = str(L.get("layer", ""))
		var min_g: int = int(L.get("min_grade", 1))
		var max_g: int = int(L.get("max_grade", 5))
		if grade > max_g:
			continue
		if min_g > grade:
			var big_ok: bool = lname == "distort_ring" and mode == "area" and L.has("big_radius") and R >= float(L.get("big_radius", 999.0))
			if not big_ok:
				continue
		if L.has("min_quality") and qrank < Styles.quality_rank(str(L.min_quality)):
			continue
		if area_merge and lname in ["decal", "soft_decal", "mesh", "flash", "arcs", "flip", "pack", "area_surface", "uber_mesh", "distort_ring"]:
			continue
		if area_heavy and (lname in ["soft_decal", "mesh", "flip", "pack", "area_surface", "uber_mesh", "distort_ring"] or (lname == "decal" and L.get("blend", "") != "mix")):
			continue
		var lmode := mode
		if L.get("world", false):
			lmode = "world"
		var unit := TARGET_UNIT if lmode == "target" else 1.0
		var radius_scaled: bool = L.get("radius", false) or lmode == "area"
		match str(L.get("layer", "")):
			"area_surface":
				# Only true instantaneous areas may use a full-footprint surface.
				if lmode == "area":
					_area_surface(L, at, el, R, inten)
			"flash":
				var size: float = float(L.size) * (R * 2.0 if lmode == "area" else unit)
				if lmode == "target": size = minf(size, lim * 2.0 / 1.25)    # flashes swell to 1.25x over life
				var c := _color(el, str(L.get("color", "core")), o)
				if L.get("blend", "") == "mix":
					soft.emit(time, at, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, 1.25, float(L.life), size, 10 + int(ADD_SHAPES.get(L.get("shape", "glow"), 0)), rng.randf(), Color(c.r, c.g, c.b, float(L.get("alpha", 0.85)) * minf(inten, 1.0)))
				else:
					var hdr: float = float(L.get("hdr", 1.5)) * inten
					add.emit(time, at, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, 1.25, float(L.life), size, int(ADD_SHAPES.get(L.get("shape", "glow"), 0)), rng.randf(), Color(c.r, c.g, c.b, hdr))
				frame_emitted += 1
				if lmode != "area": extent = maxf(extent, size * 0.5 * 1.25)
				extent_all = maxf(extent_all, size * 0.5 * 1.25)
			"burst", "soft":
				_burst(L, at, el, o, lmode, unit, R, lim, inten)
			"decal", "soft_decal":
				var dia: float = float(L.size) * (R * 2.0 if radius_scaled else unit)
				if lmode == "target": dia = minf(dia, lim * 2.0)
				var c := _color(el, str(L.get("color", "core")), o)
				var pos := Vector3(at.x, ground_y(at), at.z)
				if L.layer == "decal" and L.get("blend", "") == "mix":
					ground_soft.decal(time, pos, rng.randf() * TAU, dia, float(L.life), 10 + int(GROUND_ADD.get(L.get("shape", "shock"), 0)), rng.randf(), Color(c.r, c.g, c.b, float(L.get("alpha", 0.8)) * minf(inten, 1.0)))
				elif L.layer == "decal":
					ground.decal(time, pos, rng.randf() * TAU, dia, float(L.life), int(GROUND_ADD.get(L.get("shape", "shock"), 0)), rng.randf(), Color(c.r, c.g, c.b, float(L.get("hdr", 1.2)) * inten))
				else:
					ground_soft.decal(time, pos, rng.randf() * TAU, dia, float(L.life), int(GROUND_SOFT.get(L.get("shape", "scorch"), 0)), rng.randf(), Color(c.r, c.g, c.b, float(L.get("alpha", 0.6)) * minf(inten, 1.0)))
				frame_emitted += 1
				if lmode != "area": extent = maxf(extent, dia * 0.5)
				extent_all = maxf(extent_all, dia * 0.5)
			"mesh":
				_mesh_layer(L, at, el, o, lmode, R, inten)
			"flow":
				_flow_layer(L, el, o.get("points", []))
			"flip":
				_flip_layer(L, at, el, lmode, unit, R, lim, inten, o)
			"pack":
				_pack_layer(L, at, el, lmode, unit, R, lim, o)
			"uber_mesh":
				PerfS.begin("kit_uber_emit")
				_uber_mesh_layer(L, at, el, o, lmode, unit, R, lim, inten)
				PerfS.end("kit_uber_emit")
			"uber_embers":
				_uber_embers_layer(L, at, el, o, lmode, unit, R, lim, inten)
			"distort_ring":
				_distort_ring_layer(L, at, el, o, lmode, unit, R, lim, inten)
			"arcs":
				if vfx != null and vfx.has_method("add_bolt"):
					var n := _count(float(L.get("n", 6)), inten)
					for i in n:
						var a := TAU * (float(i) + rng.randf() * 0.6) / maxf(1.0, float(n))
						var to := Vector3(at.x + cos(a) * R * rng.randf_range(0.7, 1.0), ground_y(at) + 0.12, at.z + sin(a) * R * rng.randf_range(0.7, 1.0))
						vfx.add_bolt(Vector3(at.x, ground_y(at) + 0.25, at.z), to, el, float(L.get("life", 0.22)), 0.06, 0.055)


func _burst(L: Dictionary, at: Vector3, el: String, o: Dictionary, lmode: String, unit: float, R: float, lim: float, inten: float) -> void:
	var is_soft: bool = L.layer == "soft" or L.get("blend", "") == "mix"
	var body_shape: bool = L.layer != "soft" and is_soft      # crisp shape drawn as an alpha colour body
	var n := _count(float(L.get("n", 4)), inten)
	if n <= 0:
		return
	var life: float = float(L.get("life", 0.4))
	var size: float = float(L.get("size", 0.1)) * (unit if lmode == "target" else 1.0)
	var speed_unit: float = R if lmode == "area" else unit
	var speed: float = float(L.get("speed", 1.0)) * speed_unit
	var up: float = float(L.get("up", 0.0)) * speed_unit
	var grav: float = float(L.get("gravity", 0.0)) * (unit / 0.2 if lmode == "target" else 1.0)
	var drag: float = float(L.get("drag", 0.0))
	var wob: float = float(L.get("wobble", 0.0)) * (unit / 0.2 if lmode == "target" else 1.0)
	var spread: float = float(L.get("spread", 1.0))
	var c := _color(el, str(L.get("color", "core")), o)
	var shape: int = int(ADD_SHAPES.get(L.get("shape", "glow"), 0)) + 10 if body_shape else int((SOFT_SHAPES if is_soft else ADD_SHAPES).get(L.get("shape", "glow"), 0))
	var alpha: float = (float(L.get("alpha", 0.6)) * (minf(inten, 1.0) if body_shape else 1.0)) if is_soft else float(L.get("hdr", 1.4)) * inten
	var dir: Vector3 = o.get("dir", Vector3.ZERO)
	var scale_k := 1.0
	var spd_max: float = speed * (1.5 if dir != Vector3.ZERO else 1.0)
	var end_r: float = float(L.get("end", 0.4 if not is_soft or body_shape else 1.6))
	var size_peak: float = size * 1.15 * maxf(1.0, end_r)
	var env: float = envelope(spd_max, up, grav, drag, life * 1.1) + wob
	if lmode == "target":
		# Bound the WHOLE life: farthest point of any trajectory + wobble + half the peak size <= limit.
		size = minf(size, lim * 1.6 / (1.15 * maxf(1.0, end_r)))     # peak (end-size growth) half-width <= 0.8 limit
		size_peak = size * 1.15 * maxf(1.0, end_r)
		if (shape in [1, 9] and not is_soft) or shape in [11, 19]:
			size_peak += spd_max * 0.045       # sparks / crackle stretch along their motion
		var room: float = maxf(0.0, lim - size_peak * 0.5)
		if env > room and env > 0.0:
			scale_k = room / env
	if lmode != "area": extent = maxf(extent, env * scale_k + size_peak * 0.5)
	extent_all = maxf(extent_all, env * scale_k + size_peak * 0.5)
	var batch: Batch = soft if is_soft else add
	for i in n:
		var v := _rand_dir(spread) * speed * rng.randf_range(0.45, 1.0) + Vector3(0, up, 0)
		if dir != Vector3.ZERO:
			v += dir * speed * 0.5
		var c2 := Color(c.r, c.g, c.b, alpha)
		if not is_soft:
			c2 = Color(c.r * rng.randf_range(0.85, 1.1), c.g * rng.randf_range(0.85, 1.1), c.b, alpha)
		batch.emit(time, at, v * scale_k, Vector3(0, grav * scale_k, 0), drag, wob * scale_k, float(L.get("end", 0.4 if not is_soft or body_shape else 1.6)),
			life * rng.randf_range(0.75, 1.1), size * rng.randf_range(0.75, 1.15), shape, rng.randf(), c2)
	frame_emitted += n



## Farthest distance from the birth point reached by a particle with speed `spd` in any direction plus `up`,
## constant vertical acceleration `grav` and linear drag, sampled over its life (exact for the shader's motion).
static func envelope(spd: float, up: float, grav: float, drag: float, life: float) -> float:
	var best := 0.0
	for dir in [Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0.7071, 0.7071, 0), Vector3(0.7071, -0.7071, 0)]:
		var v: Vector3 = dir * spd + Vector3(0, up, 0)
		for i in 9:
			var t := life * float(i) / 8.0
			var dsp: Vector3 = v * ((1.0 - exp(-drag * t)) / drag if drag > 1e-3 else t) + Vector3(0, 0.5 * grav * t * t, 0)
			best = maxf(best, dsp.length())
	return best


# ------------------------------------------------------------------ continuous emitters (wakes, statuses, fields)

## One-off particle with explicit kinematics (used by projectile wakes, status motes, field ambience).
func mote(pos: Vector3, vel: Vector3, acc: Vector3, life: float, size: float, shape_name: String, c: Color, hdr: float, soft_mote := false, drag := 0.0, wobble := 0.0, end := 0.4) -> void:
	if not cosmetics:
		return
	# Continuous emitters (wakes, statuses, field ambience, charge) yield first when the frame budget is spent.
	if frame_emitted > int(Styles.budget().get("particles_per_frame", 900)) * 0.6:
		dropped_motes += 1
		return
	var shape: int = int((SOFT_SHAPES if soft_mote else ADD_SHAPES).get(shape_name, 0))
	(soft if soft_mote else add).emit(time, pos, vel, acc, drag, wobble, end, life, size, shape, rng.randf(), Color(c.r, c.g, c.b, hdr))
	frame_emitted += 1


# ------------------------------------------------------------------ materials

func energy_mat(el: String, mode: int, hdr := -1.0, mix_body := false) -> ShaderMaterial:
	var key := "%s|%d|%.2f|%s" % [el, mode, hdr, mix_body]
	if not _energy.has(key):
		var m := ShaderMaterial.new()
		m.shader = ENERGY_MIX if mix_body else ENERGY
		m.set_shader_parameter("vfx_noise", noise)
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("c_hot", Styles.color(el, "hot"))
		m.set_shader_parameter("c_core", Styles.color(el, "core"))
		m.set_shader_parameter("c_mid", Styles.color(el, "mid"))
		m.set_shader_parameter("hdr", hdr if hdr > 0.0 else 2.0)
		_energy[key] = m
	return _energy[key]


## Toon flipbook material per (book, element, blend, hdr, ground): third-party sheets repacked to A coverage /
## R core / G light / B edge and coloured from the element palette (shaders/vfx/vfx_flipbook_body.gdshaderinc).
func flip_mat(id: String, el: String, mix_body := false, hdr := 1.6, on_ground := false, tone := "", alpha := 1.0, fps := 0.0, align := 999.0, ink := 0.0, erosion := 0.0) -> ShaderMaterial:
	var key := "%s|%s|%s|%.2f|%s|%s|%.2f|%.1f|%.1f|%.3f|%.2f" % [id, el, mix_body, hdr, on_ground, tone, alpha, fps, align, ink, erosion]
	if not _flipm.has(key):
		var fb := Styles.flipbook(id)
		if not _fliptex.has(id):
			_fliptex[id] = _load_texture("res://assets/vfx/flipbooks/%s.png" % id)
		var m := ShaderMaterial.new()
		m.shader = FLIP_MIX if mix_body else FLIP
		m.set_shader_parameter("vfx_noise", noise)
		m.set_shader_parameter("flip", _fliptex[id])
		var g: Array = fb.get("grid", [1, 1])
		m.set_shader_parameter("grid", Vector2(float(g[0]), float(g[1])))
		m.set_shader_parameter("frames", float(fb.get("frames", int(g[0]) * int(g[1]))))
		m.set_shader_parameter("ground", on_ground)
		if tone == "duo":
			# Pack silhouette in two saturated tones: no dark ink or near-white core.
			m.set_shader_parameter("c_hot", Styles.duo(el, true))
			m.set_shader_parameter("c_core", Styles.duo(el, true))
			m.set_shader_parameter("c_mid", Styles.duo(el))
			m.set_shader_parameter("c_body", Styles.duo(el))
		elif tone == "deep":
			# saturated, darker liquids / crusts: dark body, body-coloured mid, mid as the light band
			m.set_shader_parameter("c_hot", Styles.color(el, "core"))
			m.set_shader_parameter("c_core", Styles.color(el, "mid"))
			m.set_shader_parameter("c_mid", Styles.color(el, "body"))
			m.set_shader_parameter("c_body", Styles.color(el, "dark"))
		elif tone == "smoke":
			# dust / smoke cards: the element's smoke and dark colours, not its bright energy colours
			var sm := Styles.color(el, "smoke")
			m.set_shader_parameter("c_hot", sm.lightened(0.45))
			m.set_shader_parameter("c_core", sm.lightened(0.22))
			m.set_shader_parameter("c_mid", sm)
			m.set_shader_parameter("c_body", Styles.color(el, "dark").lerp(sm, 0.35))
		else:
			m.set_shader_parameter("c_hot", Styles.color(el, "hot"))
			m.set_shader_parameter("c_core", Styles.color(el, "core"))
			m.set_shader_parameter("c_mid", Styles.color(el, "mid"))
			m.set_shader_parameter("c_body", Styles.color(el, "body"))
		m.set_shader_parameter("hdr", hdr)
		m.set_shader_parameter("alpha_mul", alpha)
		m.set_shader_parameter("loop_fps", fps)
		m.set_shader_parameter("align_deg", align)
		m.set_shader_parameter("outline", ink)
		m.set_shader_parameter("erosion", erosion)
		_flipm[key] = m
	return _flipm[key]


## "pack" layer: one of the user's BinbunVFX effect scenes (PackFX), coloured by the element. size = visual radius in
## visual units (target, capped at CONTACT_LIMIT), area-radius units (area) or world units (world); lift raises it
## by size units; "ground": true keeps it on the terrain; "socket": true anchors the base at the caller's real
## socket height (o.socket_y, REVIEW_9-4) so aerial beats gather at / depart from the actual rune anchor.
func _pack_layer(L: Dictionary, at: Vector3, el: String, lmode: String, unit: float, R: float, lim: float, o: Dictionary = {}) -> void:
	var id := str(L.get("fx", ""))
	if packfx == null or not packfx.has_fx(id):
		missing.append("packfx " + id)
		return
	var delay: float = float(L.get("delay", 0.0))
	if delay > 0.0:
		# Staged ceremony beats (camp reward ladder) spawn on the kit clock, not at once.
		_pending_packs.append({"delay": delay, "L": L, "at": at, "el": el, "lmode": lmode,
			"unit": unit, "R": R, "lim": lim, "o": o})
		frame_emitted += 1
		cards_emitted += 1
		return
	var size: float = float(L.get("size", 1.0)) * (R if lmode == "area" or L.get("radius", false) else unit)
	var lift: float = float(L.get("lift", 0.0))
	if lmode == "target":
		size = minf(size, lim / (1.0 + absf(lift)))
	var pos := at
	if L.get("socket", false) and o.has("socket_y"):
		pos += UP * maxf(float(o.socket_y), 0.0)
	if L.get("ground", false):
		pos = Vector3(at.x, ground_y(at) + 0.02, at.z)
	pos += UP * size * lift
	var sp := {}
	if L.has("life"):
		sp["life"] = float(L.life)
	if L.get("face", false):
		sp["basis"] = _facing(pos, rng.randf() * TAU)
	if L.has("colors"):
		sp["colors"] = L.colors
	if L.has("squash"):
		sp["squash"] = float(L.squash)
	if L.has("hide"):
		sp["hide"] = L.hide
	if L.has("params"):
		sp["params"] = L.params
	packfx.spawn(id, pos, el, size, sp)
	frame_emitted += 1
	cards_emitted += 1
	var reach: float = size * (1.0 + absf(lift))
	if lmode != "area": extent = maxf(extent, reach)
	extent_all = maxf(extent_all, reach)


## "flip" layer: a camera-facing (or ground) toon flipbook card. Target size describes the whole card envelope
## in visual units, including diagonal, lift and scatter. Area/world sizes retain their authored half-width units.
## "socket": true anchors the base at the caller's real socket height (o.socket_y, REVIEW_9-4). "rise" moves the
## card upward in world units/second for its whole active life (REVIEW_9-8: smoke climbs instead of fading in place).
func _flip_layer(L: Dictionary, at: Vector3, el: String, lmode: String, unit: float, R: float, lim: float, inten: float, o: Dictionary = {}) -> void:
	var id := str(L.get("tex", ""))
	if Styles.flipbook(id).is_empty():
		missing.append("flipbook " + id)
		return
	var size: float = float(L.get("size", 1.0)) * (R if lmode == "area" or L.get("radius", false) else unit)
	var scatter: float = maxf(0.0, float(L.get("scatter", 0.0)))
	var lift: float = float(L.get("lift", 0.0))
	var rise: float = float(L.get("rise", 0.0))
	var life_for_reach: float = maxf(0.05, float(L.get("life", 0.3)))
	var reach_scale: float = sqrt(2.0) + scatter + absf(lift) + maxf(rise, 0.0) * life_for_reach
	if lmode == "target":
		size = minf(size, lim) / reach_scale
	var placement: String = str(L.get("placement", "")) if lmode == "area" else ""
	# Full card corners, not just its half-width, must fit inside a true-radius area.
	if lmode == "area": size = minf(size, R / sqrt(2.0))
	var on_ground: bool = L.get("ground", false)
	var mat := flip_mat(id, el, L.get("blend", "") == "mix", float(L.get("hdr", 1.6)) * minf(inten, 1.3), on_ground, str(L.get("tone", "")), float(L.get("alpha", 1.0)), 0.0, 999.0, float(L.get("ink", 0.0)), float(L.get("erosion", 0.0)))
	var copies: int = maxi(1, int(L.get("n", 1)))
	if placement != "": copies = _count(float(copies), inten)
	var drift: float = maxf(0.0, float(L.get("drift", 0.0))) * R if placement != "" else 0.0
	var points: Array = area_layout(copies, R, size, float(L.get("reach", 0.8)), placement == "rim", drift)
	var phase: float = rng.randf() * TAU if placement != "" else 0.0
	for ci in copies:
		var mi := take("quad", mat)
		var b := Basis.IDENTITY
		var base := at
		if L.get("socket", false) and o.has("socket_y"):
			base += UP * maxf(float(o.socket_y), 0.0)
		var pos := base + UP * size * lift
		var motion := Vector3(0.0, rise, 0.0)
		var life: float = float(L.get("life", 0.3)) * rng.randf_range(0.92, 1.08)
		if placement != "":
			var offset: Vector3 = points[ci].rotated(UP, phase)
			pos += offset
			motion += offset.normalized() * minf(drift, maxf(0.0, R - sqrt(2.0) * size)) / life
		var sc: float = scatter     # spread copies around the centre (asymmetric tongues, debris)
		if sc > 0.0 and placement == "":
			var sa := rng.randf() * TAU
			pos += Vector3(cos(sa), 0.0, sin(sa)) * size * sc * sqrt(rng.randf())
		if on_ground:
			b = Basis(Vector3.RIGHT, -PI * 0.5)
			pos = Vector3(pos.x, ground_y(pos) + 0.03, pos.z)
		var grow: float = float(L.get("grow", 0.0))     # sigils: start at (1 - grow) of their size and ease out to full
		mi.transform = Transform3D(b.scaled(Vector3.ONE * size * 2.0 * (1.0 - maxf(grow, 0.0))), pos)
		var roll0: float = (rng.randf() * TAU if on_ground else rng.randf_range(-0.4, 0.4)) if L.get("roll", true) else 0.0
		mi.set_instance_shader_parameter("progress", 0.0)
		mi.set_instance_shader_parameter("fade", 0.0 if ci > 0 or float(L.get("delay", 0.0)) > 0.0 else 1.0)
		mi.set_instance_shader_parameter("roll", roll0)
		mi.set_instance_shader_parameter("mirror", 1.0 if rng.randf() < 0.5 or not L.get("mirror", true) else -1.0)
		anims.append({"node": mi, "age": -float(L.get("delay", 0.0)) - float(L.get("delay_step", 0.04)) * float(ci), "life": life, "kind": "flip",
			"roll0": roll0, "spin": float(L.get("spin", 0.0)), "grow": grow, "basis": b, "size": size, "motion": motion})
	frame_emitted += 1
	cards_emitted += 1
	var reach: float = size * reach_scale
	if lmode == "area":
		reach = sqrt(2.0) * size
		for point in points:
			if placement != "": reach = maxf(reach, point.length() + sqrt(2.0) * size + minf(drift, maxf(0.0, R - sqrt(2.0) * size)))
	if lmode != "area": extent = maxf(extent, reach)
	extent_all = maxf(extent_all, reach)


## Pack cards travel along observed route samples, rather than growing in place.
## World-space geometry keeps its direction through every camera corner.
func _flow_layer(layer: Dictionary, el: String, points: Array) -> void:
	if points.size() < 2 or points[0].distance_squared_to(points.back()) < 0.000001:
		return
	var tex: String = str(layer.get("tex", ""))
	if Styles.flipbook(tex).is_empty():
		missing.append("flow flipbook " + tex)
		return
	var count: int = mini(3, maxi(1, int(layer.get("n", 3))))
	var size: float = float(layer.get("size", 0.2))
	var life: float = float(layer.get("life", 0.34))
	# "air" flows (chain-link bolt cards) face their travel direction instead of lying on the ground.
	var mat: ShaderMaterial = flip_mat(tex, el, true, 1.0, not bool(layer.get("air", false)), "duo", 1.0, 0.0, 999.0, 0.0, 0.65)
	for i in count:
		var node: MeshInstance3D = take("quad", mat)
		anims.append({"kind": "flow", "node": node, "points": points.duplicate(),
			"age": -0.045 * float(i), "life": life, "size": size})
		_update_flow(anims.back(), 0.0)
		if i > 0: node.set_instance_shader_parameter("fade", 0.0)
	frame_emitted += count
	cards_emitted += count
	# As for projectile tails, the envelope is transverse to the real travel.
	# Travel distance is gameplay motion, not a single-target impact radius.
	extent = maxf(extent, size * sqrt(2.0))
	extent_all = maxf(extent_all, size * sqrt(2.0))


func _update_flow(record: Dictionary, progress: float) -> void:
	var points: Array = record.points
	var cursor: float = progress * float(points.size() - 1)
	var index: int = mini(points.size() - 2, floori(cursor))
	var direction: Vector3 = (points[index + 1] - points[index]).normalized()
	var side: Vector3 = Vector3.UP.cross(direction).normalized()
	if side.length_squared() < 0.001: return
	var node: MeshInstance3D = record.node
	node.transform = Transform3D(Basis(direction, side, direction.cross(side)).scaled(Vector3.ONE * float(record.size) * 2.0),
		points[index].lerp(points[index + 1], cursor - float(index)) + Vector3.UP * 0.09)
	node.set_instance_shader_parameter("progress", progress)
	node.set_instance_shader_parameter("fade", 0.0 if float(record.age) < 0.0 else 1.0 - smoothstep(0.75, 1.0, progress))


## Even disk/rim layout in world-radius units. Reserves the whole card diagonal
## and its lifetime travel, so all horizontal corners remain inside the area.
static func area_layout(n: int, radius: float, card_radius: float, reach: float, rim: bool, travel := 0.0) -> Array:
	var points: Array = []
	var room: float = maxf(0.0, radius - sqrt(2.0) * card_radius)
	var r: float = maxf(0.0, minf(radius * clampf(reach, 0.0, 1.0), room) - maxf(0.0, travel))
	for i in n:
		var angle: float = TAU * float(i) / float(n) if rim else float(i) * 2.39996323
		var distance: float = r if rim else r * sqrt((float(i) + 0.5) / float(n))
		points.append(Vector3(cos(angle), 0.0, sin(angle)) * distance)
	return points


## A clipped disk, independent of the conservative square-card layout. The
## material is shared; progress belongs to each pooled impact, not wall time.
func _area_surface(layer: Dictionary, at: Vector3, el: String, radius: float, intensity: float) -> void:
	var id: String = str(layer.get("tex", ""))
	var fb: Dictionary = Styles.flipbook(id)
	if fb.is_empty():
		missing.append("area flipbook " + id)
		return
	var key: String = "%s|%s|%s" % [el, id, layer.get("flow", 0)]
	if not _area_materials.has(key):
		if not _fliptex.has(id):
			_fliptex[id] = _load_texture("res://assets/vfx/flipbooks/%s.png" % id)
		var mat := ShaderMaterial.new()
		mat.shader = AREA_SURFACE
		mat.set_shader_parameter("flip", _fliptex[id])
		mat.set_shader_parameter("breakup", noise)
		var grid: Array = fb.get("grid", [1, 1])
		mat.set_shader_parameter("grid", Vector2(grid[0], grid[1]))
		mat.set_shader_parameter("frames", float(fb.get("frames", 1)))
		mat.set_shader_parameter("flow", int(layer.get("flow", 0)))
		mat.set_shader_parameter("liquid_mode", 1 if el == "poison" else 0)
		mat.set_shader_parameter("body_color", Styles.duo(el))
		mat.set_shader_parameter("crest_color", Styles.duo(el, true))
		_area_materials[key] = mat
	var node: MeshInstance3D = take("plane", _area_materials[key])
	node.position = Vector3(at.x, ground_y(at) + 0.012, at.z)
	node.scale = Vector3(radius * 2.0, 1.0, radius * 2.0)
	node.set_instance_shader_parameter("progress", 0.0)
	node.set_instance_shader_parameter("fade", minf(intensity, 1.0))
	anims.append({"node": node, "age": 0.0, "life": float(layer.get("life", 0.6)), "kind": "area_surface"})
	if el in ["fire", "ice", "water", "poison", "lava", "wind", "light", "arcane"]:
		var sculpt_key := key + "|raised"
		if not _area_materials.has(sculpt_key):
			var raised: ShaderMaterial = (_area_materials[key] as ShaderMaterial).duplicate()
			raised.shader = AREA_SCULPT
			# R11 (GLM-10-4, TASK 17:00): light gets its vertical volume too — the radial
			# book rises as a straight shimmering pillar next to the hexagram on the ground.
			# R12 (REVIEW_11-2): arcane rises as stacked TURNING rune rings (element_mode 6)
			# so the raised silhouette is a sigil tower, not one upright blob.
			var raised_book: String = {"fire": "flames", "lava": "flames", "water": "splash_up", "ice": "bb_shatter", "poison": "splash_up", "wind": "bb_swing", "light": "radial", "arcane": "rune_ring"}[el]
			if not _fliptex.has(raised_book):
				_fliptex[raised_book] = _load_texture("res://assets/vfx/flipbooks/%s.png" % raised_book)
			var raised_meta: Dictionary = Styles.flipbook(raised_book)
			raised.set_shader_parameter("flip", _fliptex[raised_book])
			raised.set_shader_parameter("grid", Vector2(raised_meta.grid[0], raised_meta.grid[1]))
			raised.set_shader_parameter("frames", float(raised_meta.frames))
			raised.set_shader_parameter("element_mode", {"fire": 0, "ice": 1, "water": 2, "poison": 3, "lava": 0, "wind": 4, "light": 5, "arcane": 6}[el])
			_area_materials[sculpt_key] = raised
		var mesh_name: String = {"fire": "area_flames", "lava": "area_flames", "water": "area_water", "poison": "area_poison", "arcane": "area_runes", "light": "area_pillar"}.get(el, "area_sculpt")
		var crest: MeshInstance3D = take(mesh_name, _area_materials[sculpt_key])
		crest.position = node.position
		# R12 (REVIEW_11-2): the light pillar is TALL enough to read from the opening
		# zoom — the r11 game frames could not separate it from the ground disk.
		var tall: float = minf(radius * 1.15, 1.8) if el == "light" else minf(radius * 0.7, 1.25)
		crest.scale = Vector3(radius, tall, radius)
		crest.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1.2, 2))
		crest.set_instance_shader_parameter("progress", 0.0)
		crest.set_instance_shader_parameter("fade", minf(intensity, 1.0))
		anims.append({"node": crest, "age": 0.0, "life": float(layer.get("life", 0.6)), "kind": "area_sculpt"})
	cards_emitted += 1
	frame_emitted += 1
	extent_all = maxf(extent_all, radius)


func ribbon_mat(mode: int, hdr := 1.6, mix_body := false) -> ShaderMaterial:
	var key := "%d|%.2f|%s" % [mode, hdr, mix_body]
	if not _ribbon.has(key):
		var m := ShaderMaterial.new()
		m.shader = RIBBON_MIX if mix_body else RIBBON
		m.set_shader_parameter("vfx_noise", noise)
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("hdr", hdr)
		_ribbon[key] = m
	return _ribbon[key]


func glow_mat(c: Color, hdr: float, shape := 0) -> ShaderMaterial:
	var key := "%s|%.2f|%d" % [c.to_html(), hdr, shape]
	if not _glow.has(key):
		var m := ShaderMaterial.new()
		m.shader = GLOW
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("hdr", hdr)
		m.set_shader_parameter("shape", shape)
		_glow[key] = m
	return _glow[key]


func aura_mat(c: Color, hdr: float, dashes := 24.0, fill := 0.08) -> ShaderMaterial:
	var key := "%s|%.2f|%.0f|%.2f" % [c.to_html(), hdr, dashes, fill]
	if not _aura.has(key):
		var m := ShaderMaterial.new()
		m.shader = AURA
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("hdr", hdr)
		m.set_shader_parameter("dashes", dashes)
		m.set_shader_parameter("fill", fill)
		_aura[key] = m
	return _aura[key]


func lit_mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _lit.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.95
		_lit[key] = m
	return _lit[key]


## Cache keyed by the authored recipe and the same quantized power sent to the shader.
## When `batched` is true, returns a `particle_mode = 2` material with the recipe's GPU motion uniforms wired.
func uber_mat(el: String, L: Dictionary, inten := 1.0, batched := false) -> ShaderMaterial:
	var apb: bool = L.get("blend", "add") in ["apb", "mix"]
	var power := snappedf(float(L.get("power", 1.0 if apb else 2.2)) * (1.0 if apb else clampf(inten, 0.6, 1.4)), 0.1)
	var key := [el, L, power]
	var cache: Dictionary = _uber_batch_mats if batched else _uber_mats
	if not cache.has(key):
		var depth: float = float(L.get("depth_fade", 0.0))
		var variant: String = str(L.get("shader", ""))
		var m := ShaderMaterial.new()
		if variant == "mv":
			if depth > 0.0:
				m.shader = UBER_MV_APB_DEPTH if apb else UBER_MV_DEPTH
				m.set_shader_parameter("depth_fade_distance", depth)
				m.set_shader_parameter("depth_fade_flip", bool(L.get("depth_fade_flip", false)))
			else:
				m.shader = UBER_MV_APB if apb else UBER_MV
			m.set_shader_parameter("mv_velocity", uber_tex(str(L.get("mv_vel", "gk:FlamesMV/Flame12_Vel"))))
			m.set_shader_parameter("mv_distortion", float(L.get("mv_distort", 0.25)))
			m.set_shader_parameter("mv_srgb_decode", bool(L.get("mv_srgb_decode", true)))
			m.set_shader_parameter("mv_flip_y", bool(L.get("mv_flip_y", false)))
		elif variant == "fb":
			m.shader = UBER_FB_APB if apb else UBER_FB
		elif depth > 0.0:
			m.shader = UBER_APB_DEPTH if apb else UBER_DEPTH
			m.set_shader_parameter("depth_fade_distance", depth)
			m.set_shader_parameter("depth_fade_flip", bool(L.get("depth_fade_flip", false)))
		else:
			m.shader = UBER_APB if apb else UBER
		var bill_val = L.get("billboard", false)
		var bill_mode := 0
		if not bool(L.get("crossed", false)):
			if bill_val is String:
				bill_mode = 3 if bill_val == "upright" else (1 if bill_val == "camera" else 0)
			elif bill_val is int:
				bill_mode = int(bill_val)
			elif bool(bill_val):
				bill_mode = 1
		m.set_shader_parameter("billboard_mode", bill_mode)
		m.set_shader_parameter("main_mask", uber_tex(str(L.get("mask", "mask_ring_soft"))))
		m.set_shader_parameter("dissolve_noise", uber_tex(str(L.get("noise", "noise_cellular"))))
		m.set_shader_parameter("ramp", uber_ramp(str(L.get("ramp", el))))
		if L.has("secondary_mask"):
			m.set_shader_parameter("secondary_mask", uber_tex(str(L.secondary_mask)))
			m.set_shader_parameter("use_secondary_mask", true)
		else:
			m.set_shader_parameter("use_secondary_mask", false)
		if L.has("offset_noise") or float(L.get("offset_power", 0.0)) > 0.0:
			m.set_shader_parameter("offset_noise", uber_tex(str(L.get("offset_noise", "gk:Noises/NoiseICO2_02"))))
			m.set_shader_parameter("vertex_offset_power", float(L.get("offset_power", 0.0)))
			m.set_shader_parameter("offset_scale", _recipe_vec2(L.get("offset_scale", [1.0, 1.0])))
			m.set_shader_parameter("offset_scroll", _recipe_vec2(L.get("offset_scroll", [0.0, -0.35])))
		else:
			m.set_shader_parameter("vertex_offset_power", 0.0)
		m.set_shader_parameter("uv_distort_strength", float(L.get("uv_distort", 0.0)))
		m.set_shader_parameter("rim_mask_exp", float(L.get("rim_exp", 2.0)))
		m.set_shader_parameter("rim_mask_strength", float(L.get("rim_power", 0.0)))
		m.set_shader_parameter("rim_invert", bool(L.get("rim_invert", false)))
		m.set_shader_parameter("loop_life", bool(L.get("loop_life", false)))
		m.set_shader_parameter("mask_gain", float(L.get("mask_gain", 1.35 if variant == "mv" else 1.0)))
		var tint := Styles.color(el, str(L.get("color", "dark"))) if apb or L.has("color") else Color.WHITE
		tint.a = float(L.get("alpha", 0.78 if apb else 1.0))
		m.set_shader_parameter("final_color", tint)
		m.set_shader_parameter("final_power", power)
		m.set_shader_parameter("opacity_power", float(L.get("opacity_power", 1.0)))
		m.set_shader_parameter("keep_hue", bool(L.get("keep_hue", true)))
		m.set_shader_parameter("dissolve_softness", float(L.get("dissolve_softness", 0.08)))
		m.set_shader_parameter("dissolve_exp", float(L.get("dissolve_exp", 1.0)))
		m.set_shader_parameter("dissolve_reversed", bool(L.get("dissolve_reversed", false)))
		m.set_shader_parameter("dissolve_amount", float(L.get("dissolve_amount", 1.0)))
		m.set_shader_parameter("dissolve_noise_weight", float(L.get("noise_weight", 0.85)))
		m.set_shader_parameter("main_uv_scale", _recipe_vec2(L.get("main_uv_scale", [1.0, 1.0])))
		m.set_shader_parameter("main_scroll", _recipe_vec2(L.get("main_scroll", [0.0, 0.0])))
		m.set_shader_parameter("noise_scale", _recipe_vec2(L.get("noise_scale", [1.0, 1.0])))
		m.set_shader_parameter("noise_scroll", _recipe_vec2(L.get("noise_scroll", [0.0, -0.35])))
		m.set_shader_parameter("ramp_offset", float(L.get("ramp_offset", -0.25 if apb else 0.0)))
		m.set_shader_parameter("ramp_offset_exp", float(L.get("ramp_offset_exp", 1.0)))
		m.set_shader_parameter("ramp_age_shift", float(L.get("ramp_age_shift", 0.35)))
		m.set_shader_parameter("ramp_affected_by_dynamics", bool(L.get("ramp_affected_by_dynamics", true)))
		m.set_shader_parameter("toon_band_sharpness", float(L.get("toon_band_sharpness", 0.35)))
		m.set_shader_parameter("edge_glow", float(L.get("edge_glow", 0.0 if apb else 0.4)))
		var grid := _recipe_vec2(L.get("flipbook", [8, 8] if variant == "mv" else [1, 1]))
		m.set_shader_parameter("flipbook_cols", float(clampi(int(grid.x), 1, 16)))
		m.set_shader_parameter("flipbook_rows", float(clampi(int(grid.y), 1, 16)))
		m.set_shader_parameter("flipbook_fps", float(L.get("flipbook_fps", 0.0)))
		m.set_shader_parameter("flipbook_random_frame", bool(L.get("random_frame", variant == "fb")))
		if batched:
			var b_start_sc: float = float(L.get("start_scale", 0.35))
			var b_end_sc: float = float(L.get("end_scale", 1.0))
			var b_height: float = float(L.get("height", 1.0))
			var b_end_h: float = float(L.get("end_height", b_height))
			var b_scale_z: float = float(L.get("scale_z", 1.0))
			var b_tilt: float = deg_to_rad(float(L.get("tilt_deg", 0.0)))
			var b_end_tilt: float = deg_to_rad(float(L.get("end_tilt_deg", float(L.get("tilt_deg", 0.0)))))
			var b_spin: float = float(L.get("spin", 0.0))
			var b_rise: float = float(L.get("rise", 0.0))
			var b_ease_s := str(L.get("ease", "out"))
			var b_ease: float = 1.0 if b_ease_s == "out" else (2.0 if b_ease_s == "in" else 0.0)
			var b_fade: float = clampf(float(L.get("fade_start", 0.72)), 0.1, 0.95)
			var b_ospeed: float = float(L.get("orbit_speed", 0.0))
			var b_mmode := 0
			if float(L.get("orbit_r", 0.0)) > 0.0:
				b_mmode = 2
			elif float(L.get("arc_r", 0.0)) > 0.0 or float(L.get("converge_r", 0.0)) > 0.0 \
					or absf(float(L.get("fall_h", 0.0))) > 0.001 or absf(float(L.get("travel_len", 0.0))) > 0.001:
				b_mmode = 1
			m.set_shader_parameter("particle_mode", 2)
			m.set_shader_parameter("bm_scale_curve", Vector4(b_start_sc, b_end_sc, b_height, b_end_h))
			m.set_shader_parameter("bm_rot_params", Vector4(b_scale_z, b_tilt, b_end_tilt, b_spin))
			m.set_shader_parameter("bm_motion_params", Vector4(b_rise, b_ease, b_fade, b_ospeed))
			m.set_shader_parameter("bm_motion_mode", b_mmode)
			m.set_shader_parameter("bm_ramp_shift", float(L.get("ramp_shift", 0.0)))
		m.render_priority = int(L.get("priority", -1 if apb else 1))
		cache[key] = m
	return cache[key]


func _uber_batch_for(pool_key: String, mesh: Mesh, mat: ShaderMaterial) -> UberMeshBatch:
	var bkey := [pool_key, mat]
	var ub: UberMeshBatch = _uber_batches.get(bkey)
	if ub == null:
		ub = UberMeshBatch.new()
		ub.name = "UberBatch_%d" % _uber_batches.size()
		ub.setup(mesh, mat, pool_key)
		add_child(ub)
		_uber_batches[bkey] = ub
	return ub


func _recipe_vec2(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))


func distort_mat(el: String, L: Dictionary) -> ShaderMaterial:
	var key := [el, L]
	if not _distort_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = DISTORT
		m.set_shader_parameter("noise_tex", uber_tex("noise_perlin"))
		m.set_shader_parameter("rim_tint", Styles.color(el, "core"))
		m.set_shader_parameter("distort_strength", float(L.get("strength", 0.022)))
		m.set_shader_parameter("ring_width", float(L.get("ring_width", 0.24)))
		m.set_shader_parameter("rim_glow", float(L.get("rim_glow", 0.32)))
		# Screen reads contain the opaque scene. Composite distortion before the transparent impact layers.
		m.render_priority = -3
		_distort_mats[key] = m
	return _distort_mats[key]


func _uber_recipe(L: Dictionary) -> Dictionary:
	var cached = _uber_recipe_cache.get(L)
	if cached != null:
		return cached
	var mesh_id: String = str(L.get("mesh", "shock_ring_band"))
	var is_kit_or_gk: bool = MESH_KIT_SET.has(mesh_id) or mesh_id.begins_with("gk:")
	var pool_key := ("mk_" + mesh_id) if is_kit_or_gk else mesh_id
	var start_sc: float = float(L.get("start_scale", 0.35))
	var end_sc: float = float(L.get("end_scale", 1.0))
	var height: float = float(L.get("height", 1.0))
	var end_height: float = float(L.get("end_height", height))
	var scale_z: float = float(L.get("scale_z", 1.0))
	var crossed := bool(L.get("crossed", false))
	var bill_raw = L.get("billboard", false)
	var bill: bool = (not crossed) and ((bill_raw is String and bill_raw != "none") or (bill_raw is int and int(bill_raw) != 0) or (bill_raw is bool and bool(bill_raw)))
	var copies := maxi(1, int(L.get("n", 1)))
	var size_jitter := bool(L.get("size_jitter", true))
	var tilt: float = deg_to_rad(float(L.get("tilt_deg", 0.0)))
	var end_tilt: float = deg_to_rad(float(L.get("end_tilt_deg", float(L.get("tilt_deg", 0.0)))))
	var ease_str := str(L.get("ease", "out"))
	var ease_mode: int = 1 if ease_str == "out" else (2 if ease_str == "in" else 0)
	var spin_v: float = float(L.get("spin", 0.0))
	var has_sg: bool = L.has("scale_grade") and L.scale_grade is Array and (L.scale_grade as Array).size() >= 2
	var rec := {
		"mesh_id": mesh_id, "is_kit_or_gk": is_kit_or_gk, "pool_key": pool_key,
		"has_sg": has_sg, "sg0": float(L.scale_grade[0]) if has_sg else 1.0, "sg1": float(L.scale_grade[1]) if has_sg else 1.0,
		"start_sc": start_sc, "end_sc": end_sc, "peak_sc": maxf(start_sc, end_sc),
		"height": height, "end_height": end_height, "peak_h": maxf(absf(height), absf(end_height)),
		"scale_z": scale_z, "lift": float(L.get("lift", 0.0)), "crossed": crossed, "bill": bill,
		"radius": bool(L.get("radius", false)), "size": float(L.get("size", 0.9)), "copies": copies,
		"ring_r": float(L.get("ring_r", 0.0)), "scatter": float(L.get("scatter", 0.0)),
		"strip_len": float(L.get("strip_len", 0.0)), "arc_r": float(L.get("arc_r", 0.0)),
		"arc_h": float(L.get("arc_h", 0.0)), "converge_r": float(L.get("converge_r", 0.0)),
		"converge_h": float(L.get("converge_h", 0.0)), "orbit_r": float(L.get("orbit_r", 0.0)),
		"orbit_speed": float(L.get("orbit_speed", 0.0)), "travel_len": float(L.get("travel_len", 0.0)),
		"fall_h": float(L.get("fall_h", 0.0)), "fall_offset": float(L.get("fall_offset", 0.0)),
		"size_jitter": size_jitter, "jitter_max": 1.16 if (copies > 1 and size_jitter) else 1.0,
		"tilt": tilt, "end_tilt": end_tilt, "fade_start": clampf(float(L.get("fade_start", 0.72)), 0.1, 0.95),
		"delay0": float(L.get("delay", 0.0)), "delay_step": float(L.get("delay_step", 0.0)),
		"life0": maxf(float(L.get("life", 0.38)), 0.05), "orient_dir": bool(L.get("orient_dir", false)),
		"fan_rad": deg_to_rad(float(L.get("fan_deg", 0.0))), "on_ground": bool(L.get("ground", false)),
		"ground_off": float(L.get("ground_offset", 0.035)), "accent": bool(L.get("accent", false)),
		"ease_mode": ease_mode, "spin_v": spin_v, "rise_v": float(L.get("rise", 0.0)),
		"has_tilt_anim": not is_equal_approx(tilt, end_tilt),
		"has_rot_anim": spin_v != 0.0 or not is_equal_approx(tilt, end_tilt),
		"random_yaw": bool(L.get("random_yaw", true)), "ramp_shift": float(L.get("ramp_shift", 0.0)),
	}
	_uber_recipe_cache[L] = rec
	return rec


## "uber_mesh" layer: pooled 3D mesh-particle (Gatekeeper GLBs or mesh_kit) using shaders/vfx/uber_particle*.gdshader.
## Supports multi-copy radial/strip/orbit/converge/travel/fan layouts, crossed 90-degree upright pairs,
## parabolic droplet arcs, sky-fall trajectories, 3D tilt/pitch, independent Z stretch, and grade scaling.
func _uber_mesh_layer(L: Dictionary, at: Vector3, el: String, o: Dictionary, lmode: String, unit: float, R: float, lim: float, inten: float) -> void:
	var rc := _uber_recipe(L)
	var pool_key: String = rc.pool_key
	var mesh: Mesh = uber_mesh(rc.mesh_id) if rc.is_kit_or_gk else meshes.get(pool_key)
	if mesh == null:
		return
	var grade := clampi(int(o.get("grade", 1)), 1, 5)
	var grade_k: float = lerpf(rc.sg0, rc.sg1, float(grade - 1) / 4.0) if rc.has_sg else 1.0
	var start_sc: float = rc.start_sc
	var end_sc: float = rc.end_sc
	var height: float = rc.height
	var end_height: float = rc.end_height
	var scale_z: float = rc.scale_z
	var lift: float = rc.lift
	var crossed: bool = rc.crossed
	var bill: bool = rc.bill
	var base_unit: float = R if lmode == "area" or rc.radius else (unit if lmode == "target" else 1.0)
	var unit_g := base_unit * grade_k
	var size: float = rc.size * unit_g
	var copies: int = rc.copies
	var ring_r: float = rc.ring_r * unit_g
	var scatter: float = rc.scatter * unit_g
	var strip_len: float = rc.strip_len * unit_g
	var arc_r: float = rc.arc_r * unit_g
	var arc_h: float = rc.arc_h * unit_g
	var converge_r: float = rc.converge_r * unit_g
	var converge_h: float = rc.converge_h * unit_g
	var orbit_r: float = rc.orbit_r * unit_g
	var orbit_speed: float = rc.orbit_speed
	var travel_len: float = rc.travel_len * unit_g
	var fall_h: float = rc.fall_h * unit_g
	var fall_offset: float = rc.fall_offset * unit_g
	var reach_per_unit: float = rc.peak_sc * rc.jitter_max * maxf(1.0, absf(scale_z)) * _uber_mesh_radius(pool_key, mesh, rc.peak_h, bill)
	var max_offset := maxf(maxf(ring_r, scatter), maxf(absf(strip_len) * 0.5, arc_r))
	max_offset = maxf(max_offset, maxf(converge_r, orbit_r))
	max_offset = maxf(max_offset, maxf(absf(travel_len) * 0.5, absf(fall_offset)))
	if lmode != "world" and reach_per_unit > 0.0:
		var bound := R if lmode == "area" else lim
		var total_reach := size * reach_per_unit + max_offset
		if total_reach > bound and total_reach > 0.0001:
			var shrink := bound / total_reach
			size *= shrink
			ring_r *= shrink
			scatter *= shrink
			strip_len *= shrink
			arc_r *= shrink
			converge_r *= shrink
			orbit_r *= shrink
			travel_len *= shrink
			fall_offset *= shrink
			max_offset *= shrink
	if size <= 0.0:
		return
	var use_batch := uber_mesh_batched
	var mat := uber_mat(el, L, inten, use_batch)
	var ubatch: UberMeshBatch = _uber_batch_for(pool_key, mesh, mat) if use_batch else null
	var tilt: float = rc.tilt
	var end_tilt: float = rc.end_tilt
	var fade_start: float = rc.fade_start
	var delay0: float = rc.delay0
	var delay_step: float = rc.delay_step
	var life0: float = rc.life0
	var phase0: float = rng.randf() * TAU
	var strip_dir: Vector3 = o.get("dir", Vector3(1.0, 0.0, 0.0))
	strip_dir.y = 0.0
	strip_dir = strip_dir.normalized() if strip_dir.length_squared() > 1e-4 else Vector3(1.0, 0.0, 0.0)
	var strip_side := Vector3(-strip_dir.z, 0.0, strip_dir.x)
	var dir_yaw: float = atan2(strip_dir.x, strip_dir.z)
	var orient_dir: bool = rc.orient_dir
	var fan_rad: float = rc.fan_rad
	var gy := ground_y(at)
	var on_ground: bool = rc.on_ground
	var ground_off: float = rc.ground_off
	var base_pos := Vector3(at.x, gy + ground_off, at.z) if on_ground else at
	base_pos += UP * size * lift
	# Safety net only (user 3 Dec: "no visual loss to meet the 1.5 ms target"): far beyond any real wave — the batching
	# pass (PHASE C) is what keeps big crowds cheap, never thinning layers.
	var live_anims := anims.size()
	if live_anims >= 2000:
		if live_anims >= 2400 and not rc.accent:
			return
		copies = 1
		crossed = false
	var cross_count := 2 if crossed else 1
	var ease_mode: int = rc.ease_mode
	var spin_v: float = rc.spin_v
	var rise_v: float = rc.rise_v
	var has_tilt_anim: bool = rc.has_tilt_anim
	var has_rot_anim: bool = rc.has_rot_anim
	var has_orbit := orbit_r > 0.0
	var size_jitter: bool = rc.size_jitter
	var random_yaw: bool = rc.random_yaw
	var ramp_shift: float = rc.ramp_shift
	var spawned := 0
	for ci in copies:
		var angle := phase0 + TAU * float(ci) / float(copies)
		var off := Vector3.ZERO
		if strip_len > 0.0 and copies > 1:
			var f := (float(ci) / float(copies - 1)) - 0.5
			var lat := rng.randf_range(-0.22, 0.22) * scatter if scatter > 0.0 else (0.16 * (1.0 if ci % 2 == 0 else -1.0) * size)
			off = strip_dir * (f * strip_len) + strip_side * lat
		elif orbit_r > 0.0:
			off = Vector3(cos(angle), 0.0, sin(angle)) * orbit_r
		elif converge_r > 0.0:
			off = Vector3(cos(angle), 0.0, sin(angle)) * converge_r + Vector3(0.0, converge_h, 0.0)
		elif ring_r > 0.0:
			off = Vector3(cos(angle), 0.0, sin(angle)) * ring_r
		elif scatter > 0.0:
			var sa := rng.randf() * TAU
			off = Vector3(cos(sa), 0.0, sin(sa)) * scatter * sqrt(rng.randf())
		var pos := base_pos + off
		if on_ground:
			pos.y = gy + ground_off + size * lift
		var yaw0: float
		if orient_dir:
			var fan_off := 0.0 if copies <= 1 else lerpf(-fan_rad * 0.5, fan_rad * 0.5, float(ci) / float(copies - 1))
			yaw0 = dir_yaw + fan_off
		elif copies > 1 and (tilt != 0.0 or arc_r > 0.0 or ring_r > 0.0 or converge_r > 0.0 or orbit_r > 0.0):
			yaw0 = angle
		else:
			yaw0 = rng.randf() * TAU if random_yaw and not bill else 0.0
		var delay: float = delay0 + delay_step * float(ci)
		var ci_size: float = size * (rng.randf_range(0.84, 1.16) if copies > 1 and size_jitter else 1.0)
		var ci_life: float = life0 * (rng.randf_range(0.88, 1.12) if copies > 1 else 1.0)
		var s0: float = 0.001 if delay > 0.0 else maxf(ci_size * start_sc, 0.001)
		var has_arc := arc_r > 0.0
		var has_move := false
		var move_start := pos
		var move_end := pos
		var move_arc_h := 0.0
		if has_arc:
			var ar := arc_r * rng.randf_range(0.65, 1.0)
			var arc_dir := Vector3(sin(yaw0), 0.0, cos(yaw0)) if orient_dir else Vector3(cos(angle), 0.0, sin(angle))
			move_end = Vector3(pos.x + arc_dir.x * ar, gy + 0.05, pos.z + arc_dir.z * ar)
			move_arc_h = arc_h * rng.randf_range(0.75, 1.15)
			has_move = true
		elif converge_r > 0.0:
			move_start = pos
			move_end = base_pos
			has_move = true
		elif absf(fall_h) > 0.001:
			move_start = pos + Vector3(0.0, fall_h, 0.0) - strip_dir * fall_offset
			move_end = pos
			pos = move_start
			has_move = true
		elif absf(travel_len) > 0.001:
			var tdir := Vector3(sin(yaw0), 0.0, cos(yaw0)) if orient_dir else strip_dir
			move_start = pos - tdir * (travel_len * 0.5)
			move_end = pos + tdir * (travel_len * 0.5)
			pos = move_start
			has_move = true
		var seed_v := rng.randf()
		if use_batch:
			var b_start := base_pos if has_orbit else (move_start if has_move else pos)
			var b_aux0 := Vector3(orbit_r, angle, 0.0) if has_orbit else (move_end if has_move else Vector3.ZERO)
			var b_arc_h := move_arc_h if has_move else 0.0
			var t0_inst := time + delay
			for xi in cross_count:
				var plane_yaw := yaw0 + (PI * 0.5 * float(xi))
				ubatch.emit_instance(time, t0_inst, ci_life, ci_size, b_start, b_aux0, plane_yaw, b_arc_h, fposmod(seed_v + 0.37 * float(xi), 1.0))
				spawned += 1
		else:
			for xi in cross_count:
				var mi := take(pool_key, mat)
				var plane_yaw := yaw0 + (PI * 0.5 * float(xi))
				mi.position = pos
				mi.rotation = Vector3(tilt, plane_yaw, 0.0)
				mi.scale = Vector3(s0, maxf(s0 * height, 0.001), maxf(s0 * scale_z, 0.001))
				mi.set_instance_shader_parameter("progress", 0.0)
				mi.set_instance_shader_parameter("fade", 0.0 if delay > 0.0 else 1.0)
				mi.set_instance_shader_parameter("seed_offset", fposmod(seed_v + 0.37 * float(xi), 1.0))
				mi.set_instance_shader_parameter("ramp_shift", ramp_shift)
				anims.append({
					"node": mi, "age": -delay, "life": ci_life, "kind": "uber_mesh",
					"size": ci_size, "start_sc": start_sc, "end_sc": end_sc, "height": height, "end_height": end_height,
					"scale_z": scale_z, "yaw0": plane_yaw, "tilt": tilt, "end_tilt": end_tilt,
					"spin": spin_v, "rise": rise_v, "ease_mode": ease_mode, "fade_start": fade_start,
					"has_rot_anim": has_rot_anim, "has_tilt_anim": has_tilt_anim,
					"arc_start": move_start, "arc_end": move_end, "arc_h": move_arc_h,
					"has_arc": has_move, "has_orbit": has_orbit,
					"orbit_r": orbit_r, "orbit_speed": orbit_speed, "orbit_angle": angle, "orbit_center": base_pos,
				})
				spawned += 1
	if use_batch and spawned > 0 and not ubatch.active:
		ubatch.active = true
		_active_uber_batches.append(ubatch)
	frame_emitted += spawned
	cards_emitted += spawned
	var reach := size * reach_per_unit + max_offset
	if lmode != "area": extent = maxf(extent, reach)
	extent_all = maxf(extent_all, reach)


## Horizontal extent of the actual yawing mesh, or a camera-independent envelope for billboards.
func _uber_mesh_radius(key: String, mesh: Mesh, height: float, billboard: bool) -> float:
	var bounds := mesh.get_aabb()
	var abs_x := maxf(absf(bounds.position.x), absf(bounds.end.x))
	var abs_y := maxf(absf(bounds.position.y), absf(bounds.end.y))
	var abs_z := maxf(absf(bounds.position.z), absf(bounds.end.z))
	if billboard:
		return Vector3(abs_x, abs_y * absf(height), abs_z).length()
	if not _mesh_radii.has(key):
		var radius := Vector2(abs_x, abs_z).length()
		if mesh is ArrayMesh:
			radius = 0.0
			for surface in mesh.get_surface_count():
				var vertices: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for pt in vertices:
					radius = maxf(radius, Vector2(pt.x, pt.z).length())
		_mesh_radii[key] = radius
	return _mesh_radii[key]


## "uber_embers" layer: stateless GPU MultiMesh stretched embers on the shared Embers batch.
func _uber_embers_layer(L: Dictionary, at: Vector3, el: String, o: Dictionary, lmode: String, unit: float, R: float, lim: float, inten: float) -> void:
	var n := _count(float(L.get("n", 6)), inten)
	if n <= 0:
		return
	var life := maxf(float(L.get("life", 0.36)), 0.001)
	var size: float = float(L.get("size", 0.14)) * (unit if lmode == "target" else 1.0)
	var speed_unit: float = R if lmode == "area" else unit
	var speed: float = float(L.get("speed", 1.3)) * speed_unit
	var up: float = float(L.get("up", 0.45)) * speed_unit
	var grav: float = float(L.get("gravity", -2.2)) * (unit / 0.25 if lmode == "target" else 1.0)
	var drag: float = float(L.get("drag", 2.6))
	var stretch: float = float(L.get("stretch", 1.4))
	var spread: float = float(L.get("spread", 0.9))
	var end_r: float = float(L.get("end", 0.25))
	var c := _color(el, str(L.get("color", "core")), o)
	var hdr: float = float(L.get("hdr", 2.0)) * inten
	var dir: Vector3 = o.get("dir", Vector3.ZERO)
	# Include the birth variation and both corners of the velocity-stretched billboard.
	var life_peak := life * 1.101
	var speed_peak := absf(speed) * (1.0 + 0.4 * dir.length()) + 1.1 * absf(up)
	var drag_time := (1.0 - exp(-drag * life_peak)) / drag if drag > 0.001 else life_peak
	var reach_motion := speed_peak * drag_time + 0.5 * absf(grav) * life_peak * life_peak
	reach_motion += (speed_peak + absf(grav) * life_peak) * 0.02 * maxf(stretch, 0.25)
	var reach_per_size := 1.151 * maxf(1.0, end_r) * 0.5 * maxf(sqrt(2.0), Vector2(1.0 + stretch, 0.55).length())
	var limit := R if lmode == "area" else (lim if lmode == "target" else INF)
	if limit <= 0.0 or size <= 0.0:
		return
	size = minf(size, limit / reach_per_size)
	var reach_size := size * reach_per_size
	var scale_k := minf(1.0, maxf(0.0, limit - reach_size) / reach_motion) if reach_motion > 0.0 else 1.0
	var reach := reach_size + reach_motion * scale_k
	if lmode != "area": extent = maxf(extent, reach)
	extent_all = maxf(extent_all, reach)
	for i in n:
		var v := _rand_dir(spread) * speed * rng.randf_range(0.5, 1.0) + Vector3(0.0, up * rng.randf_range(0.6, 1.1), 0.0)
		if dir != Vector3.ZERO:
			v += dir * speed * 0.4
		var tint := Color(c.r * rng.randf_range(0.9, 1.1), c.g * rng.randf_range(0.9, 1.1), c.b)
		embers.emit_uber(time, at, v * scale_k, grav * scale_k, drag, stretch, end_r,
			life * rng.randf_range(0.75, 1.1), size * rng.randf_range(0.75, 1.15), rng.randf(), tint, hdr)
	frame_emitted += n


## "distort_ring" layer: quality-gated, GL Compatibility-safe screen distortion shockwave ring.
func _distort_ring_layer(L: Dictionary, at: Vector3, el: String, _o: Dictionary, lmode: String, unit: float, R: float, lim: float, _inten: float) -> void:
	if not bool(q.get("distortion", false)) or _live_distort >= MAX_DISTORT:
		return
	if uber_mesh("ground_disc") == null:
		return
	var size: float = float(L.get("size", 1.0)) * (R if lmode == "area" or L.get("radius", false) else (unit if lmode == "target" else 1.0))
	if lmode == "area":
		size = minf(size, R)
	elif lmode == "target":
		size = minf(size, lim)
	if size <= 0.0:
		return
	var mat := distort_mat(el, L)
	var mi := take("mk_ground_disc", mat)
	mi.position = Vector3(at.x, ground_y(at) + 0.06, at.z) if bool(L.get("ground", true)) else at
	mi.scale = Vector3(size, 1.0, size)
	mi.set_instance_shader_parameter("progress", 0.0)
	mi.set_instance_shader_parameter("fade", 1.0)
	_live_distort += 1
	anims.append({"node": mi, "age": 0.0, "life": maxf(float(L.get("life", 0.36)), 0.08), "kind": "distort_ring", "size": size})
	frame_emitted += 1
	cards_emitted += 1
	if lmode != "area": extent = maxf(extent, size)
	extent_all = maxf(extent_all, size)


# ------------------------------------------------------------------ pooled mesh nodes

func take(mesh_name: String, mat: Material) -> MeshInstance3D:
	var pool: Array = _pool.get(mesh_name, [])
	var mi: MeshInstance3D
	if pool.is_empty():
		mi = MeshInstance3D.new()
		mi.mesh = meshes.get(mesh_name, meshes.box)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.set_meta("kit_pool", mesh_name)
		add_child(mi)
	else:
		mi = pool.pop_back()
		if mi.get_parent() != self:
			mi.get_parent().remove_child(mi)
			add_child(mi)
	mi.material_override = mat
	mi.transform = Transform3D.IDENTITY
	mi.visible = true
	if mi is GeometryInstance3D:
		# R8 status loops leave an active atlas window + UV crop on the pooled card (REVIEW_8-1).
		# The reset is unconditional: a card reused under a NON-flip material (halo, glow) would
		# otherwise carry the stale window into its next flip life.
		mi.set_instance_shader_parameter("loop_phase", 0.0)
		mi.set_instance_shader_parameter("loop_first", 0.0)
		mi.set_instance_shader_parameter("loop_last", -1.0)
		mi.set_instance_shader_parameter("uv_crop", Vector4(0.0, 0.0, 1.0, 1.0))
	if mat is ShaderMaterial:
		var sh: Shader = (mat as ShaderMaterial).shader
		if sh == ENERGY or sh == ENERGY_MIX or sh == GLOW or sh == AURA:
			mi.set_instance_shader_parameter("fade", 1.0)
		if sh == ENERGY or sh == ENERGY_MIX:
			mi.set_instance_shader_parameter("progress", 0.0)
		if sh == FLIP or sh == FLIP_MIX:
			mi.set_instance_shader_parameter("progress", 0.0)
			mi.set_instance_shader_parameter("fade", 1.0)
			mi.set_instance_shader_parameter("roll", 0.0)
			mi.set_instance_shader_parameter("mirror", 1.0)
		if sh in UBER_SHADERS or sh == DISTORT:
			mi.set_instance_shader_parameter("progress", 0.0)
			mi.set_instance_shader_parameter("fade", 1.0)
			mat.set_shader_parameter("vfx_time", time)
		if sh in UBER_SHADERS:
			mi.set_instance_shader_parameter("seed_offset", 0.0)
			mi.set_instance_shader_parameter("ramp_shift", 0.0)
	counts["pooled_take"] = int(counts.get("pooled_take", 0)) + 1
	return mi


## Return a pooled node. Nodes parented to an actor (shield bubble, aura, reticle) may already have been freed
## together with that actor: then there is nothing to return.
func release(mi) -> void:
	if mi == null or not is_instance_valid(mi) or not (mi is Node3D) or mi.is_queued_for_deletion():
		return
	for ch in mi.get_children():
		if ch.has_meta("kit_pool"):
			release(ch)
	var key: String = str(mi.get_meta("kit_pool", ""))
	var pool: Array = _pool.get(key, [])
	if key == "" or pool.size() >= 96:
		mi.queue_free()
		return
	mi.visible = false
	if mi.get_parent() != self:
		mi.get_parent().remove_child(mi)
		add_child(mi)
	pool.append(mi)
	_pool[key] = pool


## Everything the kit has drawn so far (particles, decals, flipbook cards, pack scenes, embers) — for tests.
func total_emits() -> int:
	return add.emitted + soft.emitted + ground.emitted + ground_soft.emitted + embers.emitted + cards_emitted


func pooled_count() -> int:
	var n := 0
	for p in _pool.values():
		n += p.size()
	return n


func _mesh_layer(L: Dictionary, at: Vector3, el: String, o: Dictionary, lmode: String, R: float, inten: float) -> void:
	var kind: String = str(L.get("mesh", "dome"))
	var life: float = float(L.get("life", 0.5))
	var gy := ground_y(at)
	cards_emitted += 1          # pooled mesh cards / rock chips count as drawn effects (total_emits)
	var size: float = float(L.get("size", 1.0)) * (R if lmode == "area" or L.get("radius", false) else 1.0)
	var mat_el := el
	if L.has("color") and str(L.color).begins_with("#"):
		mat_el = el     # literal colours use the element palette for the shader; tint via fade
	match kind:
		"stones":
			var copies := mini(12, maxi(1, int(L.get("n", 6))))
			var b: float = TARGET_UNIT if lmode == "target" else 1.0
			var spread: float = float(L.get("spread", 0.45)) * b
			var height: float = float(L.get("height", 0.7)) * b
			var chip_size: float = float(L.get("size", 0.1)) * b
			if lmode == "target":
				var room: float = minf(float(o.get("limit", CONTACT_LIMIT)), CONTACT_LIMIT)
				spread = minf(spread, room * 0.4)
				height = minf(height, room * 0.4)
				chip_size = minf(chip_size, room * 0.12)
			for i in copies:
				var angle := TAU * float(i) / float(copies)
				var end := Vector3(cos(angle), 0, sin(angle)) * spread
				var motion: String = str(L.get("motion", "settle"))
				var start := end + Vector3(0, height * (0.65 + float(i % 3) * 0.15), 0)
				if motion == "collapse":
					start = end + Vector3(0, height * (0.4 + float(i % 3) * 0.25), 0)
					end = Vector3.ZERO
				elif motion == "scatter":
					start = Vector3(0, height, 0)
				elif motion in ["socket", "unsocket"]:
					var socket_y: float = float(o.get("socket_y", height))
					start = Vector3(spread * 2.0, socket_y + 0.55, 0)
					end = Vector3(0, socket_y, 0)
					if motion == "unsocket":
						var swap := start
						start = end
						end = swap
				var chip_color := Styles.color(el, "smoke") if L.get("tone", "") == "smoke" else Styles.duo(str(L.get("el", el)), i % 3 == 0)
				var chip := take("rock", lit_mat(chip_color))
				chip.position = at + start
				chip.scale = Vector3.ONE * chip_size
				anims.append({"node": chip, "age": 0.0, "life": life, "kind": "action_stone",
					"origin": at, "start": start, "end": end, "motion": motion, "size": chip_size})
				extent = maxf(extent, maxf(start.length(), end.length()) + chip_size)
		"dome", "band", "swirl", "crown", "funnel":
			# crown = anime ground splash (Blender kit): ring of flares that jumps up and spreads, drawn like a band
			var mode: int = int(L.get("mode", 2 if kind == "dome" else (10 if kind == "crown" else 3)))
			var mi := take(kind, energy_mat(mat_el, mode, float(L.get("hdr", 2.0)) * minf(inten, 1.2), L.get("blend", "") == "mix"))
			mi.position = Vector3(at.x, gy, at.z)
			var h: float = float(L.get("height", 0.5))
			anims.append({"node": mi, "age": 0.0, "life": life, "kind": kind, "size": size, "h": h, "spin": rng.randf() * TAU})
			extent_all = maxf(extent_all, size * (3.0 if kind == "band" else (CROWN_REACH if kind == "crown" else 1.0)))
		"slash", "impact":
			# Anime impact-frame cards (Blender-CLI meshes, flat in XZ) turned to face the camera with a random roll.
			# Single-target cards use the same readable visual units as pack and flip layers.
			var sz: float = float(L.get("size", 1.0)) * (R if lmode == "area" or L.get("radius", false) else (TARGET_UNIT if lmode == "target" else 1.0))
			if lmode == "target":
				sz = minf(sz, minf(float(o.get("limit", CONTACT_LIMIT)), CONTACT_LIMIT) / (IMPACT_PEAK if kind == "impact" else SLASH_PEAK))
			var copies := maxi(1, int(L.get("n", 1)))
			var roll0 := rng.randf() * TAU
			for ci in copies:
				var mi := take(kind, energy_mat(mat_el, 8 if kind == "slash" else 9, float(L.get("hdr", 2.4)) * minf(inten, 1.3), L.get("blend", "") == "mix"))
				var face := _facing(at, roll0 + float(ci) * PI / float(copies) + rng.randf_range(-0.25, 0.25))
				# Start at the animation's first-frame scale (not 1.0) so a card spawned after this frame's _process never flashes full size.
				var s0 := 0.001 if ci > 0 else sz * (0.3 if kind == "impact" else 0.9)
				mi.transform = Transform3D(face.scaled_local(Vector3.ONE * s0), at + UP * sz * float(L.get("lift", 0.0)))
				anims.append({"node": mi, "age": -0.03 * float(ci), "life": life, "kind": kind, "size": sz, "basis": face})
			if lmode != "area": extent = maxf(extent, sz * (IMPACT_PEAK if kind == "impact" else SLASH_PEAK))
			extent_all = maxf(extent_all, sz * IMPACT_PEAK)
		"spikes":
			var n := _count(float(L.get("n", 7)), inten)
			for i in n:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * R * 0.85
				var mi := take("spike", energy_mat(el, int(L.get("mode", 1)), float(L.get("hdr", 1.8)), L.get("blend", "") == "mix"))
				var p := Vector3(at.x + cos(a) * r, gy - 0.02, at.z + sin(a) * r)
				mi.position = p
				mi.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))
				var s: float = float(L.get("size", 0.16)) * rng.randf_range(0.7, 1.3) * clampf(R, 0.6, 2.2)
				if lmode == "area":
					s = minf(s, R * 0.15)
					r = minf(r, maxf(0.0, R - s * 2.2))
					mi.position = Vector3(at.x + cos(a) * r, gy - 0.02, at.z + sin(a) * r)
				# A delayed spike must not flash at the pool's unit scale before its first step.
				mi.scale = Vector3.ONE * 0.001
				anims.append({"node": mi, "age": -rng.randf() * 0.12, "life": life, "kind": "spike", "size": s})
				extent_all = maxf(extent_all, r + s * 2.2)
		"rocks":
			var n := _count(float(L.get("n", 6)), inten)
			for i in n:
				var dk: String = str(L.get("rock_dark", "dark"))     # "body" for bright chunks (meteor shower, VFX critic r14)
				var mi := take("rock", lit_mat(Styles.color(el, dk).lerp(Styles.color(el, "mid"), rng.randf() * 0.6)))
				var a := rng.randf() * TAU
				mi.position = Vector3(at.x, gy + 0.1, at.z)
				var s: float = float(L.get("size", 0.12)) * rng.randf_range(0.6, 1.3)
				if lmode == "area": s = minf(s, R * 0.12)
				mi.scale = Vector3.ONE * s
				var v := Vector3(cos(a), 0.0, sin(a)) * R * rng.randf_range(0.8, 1.6) + Vector3(0, rng.randf_range(2.0, 3.6), 0)
				if lmode == "area":
					var horizontal: float = minf(Vector2(v.x, v.z).length(), maxf(0.0, R - s * 2.2) / life)
					v.x = cos(a) * horizontal
					v.z = sin(a) * horizontal
				extent_all = maxf(extent_all, Vector2(v.x, v.z).length() * life * 0.6 + s)
				anims.append({"node": mi, "age": 0.0, "life": life, "kind": "rock", "v": v, "gy": gy, "size": s,
					"spin": Vector3(rng.randf_range(-8, 8), rng.randf_range(-8, 8), rng.randf_range(-8, 8))})


## Basis whose plane (local XZ, normal +Y) faces the active camera, rolled about the view axis.
func age_spin(a: Dictionary) -> float:
	return -float(a.age) * 9.0


func _facing(at: Vector3, roll: float) -> Basis:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var to_cam := (cam.global_position - at).normalized() if cam != null else Vector3(1, 1.41421, 1).normalized()
	var side := to_cam.cross(UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var up2 := side.cross(to_cam).normalized()
	# columns: x = side, y = to camera (plane normal), z = up on screen; then roll about the normal
	return Basis(side, to_cam, -up2).rotated(to_cam, roll).orthonormalized()


func _update_anims(dt: float) -> void:
	var synced: Dictionary = {}
	# Compact in emission order. Removing each expired record by value rescans the busy pool.
	var live := 0
	for i in anims.size():
		var a: Dictionary = anims[i]
		a.age += dt
		var kind: String = a.kind
		var n: MeshInstance3D = a.node
		if not is_instance_valid(n):
			if kind == "distort_ring":
				_live_distort = maxi(0, _live_distort - 1)
			continue
		if kind == "uber_mesh" or kind == "distort_ring":
			var mat := n.material_override as ShaderMaterial
			if not synced.has(mat):
				mat.set_shader_parameter("vfx_time", time)
				synced[mat] = true
		var k: float = clampf(a.age / a.life, 0.0, 1.0)
		match kind:
			"flow":
				_update_flow(a, k)
			"area_surface", "area_sculpt":
				n.set_instance_shader_parameter("progress", k)
			"uber_mesh":
				if a.age < 0.0:
					n.scale = Vector3.ONE * 0.001
					n.set_instance_shader_parameter("fade", 0.0)
				else:
					var em: int = a.ease_mode
					if a.has_orbit:
						var oa: float = a.orbit_angle + a.orbit_speed * a.age
						var oc: Vector3 = a.orbit_center
						n.position = Vector3(oc.x + cos(oa) * a.orbit_r, oc.y + a.rise * a.age, oc.z + sin(oa) * a.orbit_r)
					elif a.has_arc:
						var mk: float = (k * k) if em == 2 else k
						var p_arc: Vector3 = (a.arc_start as Vector3).lerp(a.arc_end as Vector3, mk)
						if a.arc_h != 0.0:
							p_arc.y += sin(k * PI) * a.arc_h
						n.position = p_arc
					elif a.rise != 0.0:
						var active_dt2: float = clampf(a.age, 0.0, a.life) - clampf(a.age - dt, 0.0, a.life)
						n.position.y += a.rise * active_dt2
					var ek: float = (1.0 - pow(1.0 - k, 2.5)) if em == 1 else ((k * k) if em == 2 else k)
					var sc: float = maxf(a.size * lerpf(a.start_sc, a.end_sc, ek), 0.001)
					var cur_h: float = lerpf(a.height, a.end_height, ek)
					n.scale = Vector3(sc, maxf(sc * cur_h, 0.001), maxf(sc * a.scale_z, 0.001))
					if a.has_rot_anim:
						var cur_tilt: float = lerpf(a.tilt, a.end_tilt, ek) if a.has_tilt_anim else a.tilt
						n.rotation = Vector3(cur_tilt, a.yaw0 + a.spin * a.age, 0.0)
					n.set_instance_shader_parameter("progress", k)
					n.set_instance_shader_parameter("fade", 1.0 - smoothstep(a.fade_start, 1.0, k))
			"distort_ring":
				n.set_instance_shader_parameter("progress", k)
				n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.65, 1.0, k))
			"dome":
				var s: float = a.size * (0.35 + 0.65 * (1.0 - pow(1.0 - k, 3.0)))
				n.scale = Vector3(s, s * a.h * 2.0, s)
				n.set_instance_shader_parameter("progress", k)
				n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.6, 1.0, k))
			"band":
				var s2: float = a.size * (0.4 + 2.6 * (1.0 - pow(1.0 - k, 2.0)))
				n.scale = Vector3(s2, a.h * (1.0 - 0.6 * k), s2)
				n.rotation.y = a.spin + k
				n.set_instance_shader_parameter("progress", k)
				n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.5, 1.0, k))
			"funnel":
				# tornado: rises fast, spins, widens a little, then thins out
				var rise2: float = smoothstep(0.0, 0.18, k)
				n.scale = Vector3(a.size * (0.7 + 0.35 * k), maxf(a.h * rise2, 0.001), a.size * (0.7 + 0.35 * k))
				n.rotation.y = a.spin + age_spin(a)
				n.set_instance_shader_parameter("progress", k)
				n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.6, 1.0, k))
			"crown":
				var spread: float = a.size * (0.55 + 0.6 * (1.0 - pow(1.0 - k, 3.0)))
				var rise: float = a.h * smoothstep(0.0, 0.16, k) * (1.0 - 0.65 * smoothstep(0.35, 1.0, k))
				n.scale = Vector3(spread, maxf(rise, 0.001), spread)
				n.set_instance_shader_parameter("progress", k)
				n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.45, 1.0, k))
			"swirl":
				n.scale = Vector3.ONE * a.size * (0.6 + 0.4 * k)
				n.rotation.y = a.spin + k * 6.0
				n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.55, 1.0, k))
			"slash":
				if a.age < 0.0:
					n.scale = Vector3.ONE * 0.001
				else:
					n.transform.basis = a.basis.scaled_local(Vector3.ONE * a.size * (0.9 + 0.2 * k))
					n.set_instance_shader_parameter("progress", k)
					n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.7, 1.0, k))
			"impact":
				if a.age < 0.0:
					n.scale = Vector3.ONE * 0.001
				else:
					var pk := minf(k / 0.3, 1.0)
					var pop := 1.0 + 2.70158 * pow(pk - 1.0, 3.0) + 1.70158 * pow(pk - 1.0, 2.0)    # ease-out-back
					var thin := 1.0 - 0.45 * smoothstep(0.35, 1.0, k)
					n.transform.basis = a.basis.scaled_local(Vector3(thin, 1.0, thin) * a.size * (0.3 + 0.8 * pop))
					n.set_instance_shader_parameter("progress", k)
					n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.4, 1.0, k))
			"spike":
				if a.age < 0.0:
					n.scale = Vector3.ONE * 0.001
				else:
					var rise := smoothstep(0.0, 0.14, k)
					var sink := smoothstep(0.65, 1.0, k)
					n.scale = Vector3(a.size * 0.7, a.size * 2.2 * rise * (1.0 - sink * 0.9), a.size * 0.7)
					n.set_instance_shader_parameter("fade", 1.0 - sink)
			"flip":
				# Delayed layers spend only their active part of this step moving.
				var mot: Vector3 = a.motion
				if mot != Vector3.ZERO:
					var active_dt: float = clampf(a.age, 0.0, a.life) - clampf(a.age - dt, 0.0, a.life)
					if active_dt != 0.0:
						n.position += mot * active_dt
				if a.spin != 0.0:
					n.set_instance_shader_parameter("roll", a.roll0 + a.spin * maxf(a.age, 0.0))
				if a.grow > 0.0:
					n.transform.basis = a.basis.scaled(Vector3.ONE * a.size * 2.0 * (1.0 - a.grow * pow(1.0 - k, 3.0)))
				elif a.grow < 0.0:
					n.transform.basis = a.basis.scaled(Vector3.ONE * a.size * 2.0 * maxf(0.03, 1.0 + a.grow * k))
				if a.age >= 0.0:
					n.set_instance_shader_parameter("progress", k)
					n.set_instance_shader_parameter("fade", 1.0 - smoothstep(0.88, 1.0, k))
			"action_stone":
				var ease := smoothstep(0.0, 0.8, k)
				n.position = a.origin + a.start.lerp(a.end, ease)
				if a.motion == "scatter": n.position.y += sin(k * PI) * a.size * 4.0
				n.rotation = Vector3(k, k * 2.0, k * 0.6)
				n.scale = Vector3.ONE * a.size * (1.0 - smoothstep(0.72, 1.0, k))
			"rock":
				a.v.y -= 9.0 * dt
				n.position += a.v * dt
				n.rotation += a.spin * dt
				if n.position.y < a.gy + 0.04:
					n.position.y = a.gy + 0.04
					a.v = Vector3(a.v.x * 0.35, absf(a.v.y) * 0.25, a.v.z * 0.35)
				n.scale = Vector3.ONE * a.size * (1.0 - smoothstep(0.7, 1.0, k))
		if a.age >= a.life:
			if kind == "distort_ring":
				_live_distort = maxi(0, _live_distort - 1)
			release(n)
		else:
			if live != i:
				anims[live] = a
			live += 1
	anims.resize(live)


func clear_all() -> void:
	cleared.emit()
	for a in anims:
		release(a.node)
	anims.clear()
	_live_distort = 0
	frame_emitted = 0
	_areas.clear()
	_last_area_merge = false
	_pending_packs.clear()
	for b in [add, soft, ground, ground_soft, embers]:
		b.clear_all()
	for ub in _uber_batches.values():
		(ub as UberMeshBatch).clear_all()
	_active_uber_batches.clear()
	if packfx != null:
		packfx.clear_all()


func stats() -> Dictionary:
	return {"quality": quality, "cosmetics": cosmetics, "time": snappedf(time, 0.01), "lod": lod,
		"emitted": {"sparks": add.emitted, "smoke": soft.emitted, "ground": ground.emitted, "ground_soft": ground_soft.emitted, "embers": embers.emitted},
		"capacity": {"sparks": add.capacity, "smoke": soft.capacity, "ground": ground.capacity, "ground_soft": ground_soft.capacity, "embers": embers.capacity},
		"anims": anims.size(), "uber_batches": _uber_batches.size(), "uber_batches_active": _active_uber_batches.size(), "uber_live": uber_live_count(),
		"pooled": pooled_count(), "plays": counts.duplicate(), "missing": missing.duplicate(),
		"merged_areas": merged_areas, "dropped_motes": dropped_motes, "pending_packs": _pending_packs.size(),
		"live_distort": _live_distort, "packfx": packfx.stats() if packfx != null else {}}
