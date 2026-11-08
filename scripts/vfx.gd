extends Node3D
## Combat VFX for the MVP. Godot-native: unshaded/additive cubes, ImmediateMesh ribbons and
## lightning (midpoint displacement), CPUParticles3D bursts, Label3D numbers. Colours come from
## the rune palette of the damage element. Chain/hop visuals follow the HOST carrier verb.

const Lanes := preload("res://scripts/enemy_lanes.gd")
const CONTACT_SCALE := Lanes.MODEL_SCALE
# Görünüş ölçeği (yalnız görüntü; simülasyon sayılarına dokunmaz): düşmanlar enemy.gd'deki
# VIEW_SCALE ile ×1,6 büyütüldü; çağrılar (golem/volkan/kovan/böcek, ana + mini) ve meteor
# kayası aynı oranda büyütülür. Ana golem tabanı = 1,0*0,28*1,6 = 0,448 → model 0,39×0,50
# dünya birimi (GLB yerli 0,88×1,12); karo 2,0 birim, taşma yok.
const SUMMON_VIEW_SCALE := 1.6
# Golem and meteor read as heavy pieces (user, 2026-11-08: "golem and meteor are still small"): the golem stands about
# twice an enemy (~0.9 world units tall), the meteor rock is ~0.7 units across. View only; reach/radius unchanged.
const GOLEM_VIEW_SCALE := 1.8
const METEOR_VIEW_SCALE := 4.5
const FIELD_SHADER := preload("res://shaders/field_blob.gdshader")
const DISC_SHADER := preload("res://shaders/impact_disc.gdshader")
# Full particle travel and expanding glows must fit even the smallest runner, not just their initial mesh.
const BURST_SCALE := 0.06
const beam_width := 0.26 * CONTACT_SCALE
const trail_width := 0.24 * CONTACT_SCALE
const TRAIL_LENGTH := 0.8 * CONTACT_SCALE
# Cosmetic admission only. Movers and their gameplay callbacks are never dropped.
const MAX_EMITTERS := 32
const MAX_PARTICLES := 24
const MAX_COSMETICS := 192
const MAX_POOL := 64
const MAX_LINKS := 96
const MAX_FLOATERS := 64

static func hit_point(e) -> Vector3:
	return e.global_position + Vector3(0, (0.78 if e.kind == "boss" else 0.45) * CONTACT_SCALE, 0)

const GLB := preload("res://scripts/glb.gd")

var game
var cam: Camera3D
var mats: Dictionary = {}
var movers: Array = []          # projectiles / blobs / shards / meteors
var links: Array = []           # bolts & beams drawn into link_mesh
var link_mesh := ImmediateMesh.new()
var fx: Array = []              # timed nodes {node, age, life, kind}
var numbers: Dictionary = {}    # enemy id -> {amount, el, t}
var floaters: Array = []
var field_nodes: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _mesh_pool: Dictionary = {"sprite": [], "pop": []}
var _particle_pool: Array[CPUParticles3D] = []
var _emitter_count := 0


func _take_mesh(kind: String) -> MeshInstance3D:
	if fx.size() >= MAX_COSMETICS: return null
	var pool: Array = _mesh_pool[kind]
	var mi: MeshInstance3D
	if pool.is_empty():
		mi = MeshInstance3D.new()
		mi.mesh = QuadMesh.new() if kind == "sprite" else BoxMesh.new()
		mi.material_override = add_mat(Color.WHITE).duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	else:
		mi = pool.pop_back()
	mi.transform = Transform3D.IDENTITY
	mi.visible = true
	return mi


func _release_fx(record: Dictionary) -> void:
	var n = record.node
	if n is CPUParticles3D:
		_emitter_count -= 1
		n.emitting = false
		n.visible = false
		if _particle_pool.size() < MAX_EMITTERS: _particle_pool.append(n)
		else: n.queue_free()
	elif record.kind in ["sprite", "pop"] and n.get_parent() == self:
		n.visible = false
		if _mesh_pool.sprite.size() + _mesh_pool.pop.size() < MAX_POOL: _mesh_pool[record.kind].append(n)
		else: n.queue_free()
	else:
		n.queue_free()


func setup(g, camera: Camera3D) -> void:
	game = g
	cam = camera
	var mi := MeshInstance3D.new()
	mi.mesh = link_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	rng.seed = 7


func col(el: String, which := "mid") -> Color:
	return game.element_color(el, which)


# ------------------------------------------------------------------ materials

func add_mat(c: Color, alpha := 1.0, additive := true) -> StandardMaterial3D:
	var key := "%s|%.2f|%s" % [c.to_html(), alpha, additive]
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
		m.albedo_color = Color(c.r, c.g, c.b, alpha)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats[key] = m
	return mats[key]


func ribbon_mat(additive: bool, hdr := 1.0) -> StandardMaterial3D:
	var key := "rib|%s|%.2f" % [additive, hdr]
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(hdr, hdr, hdr, 1.0)
		mats[key] = m
	return mats[key]


func cube(size: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * size
	mi.mesh = bm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func particles(at: Vector3, c1: Color, c2: Color, amount := 16, vel := 2.2, size := 0.08, life := 0.5, gravity := -5.0, spread := 180.0, dir := Vector3.UP) -> void:
	if _emitter_count >= MAX_EMITTERS or fx.size() >= MAX_COSMETICS: return
	var e: CPUParticles3D
	if _particle_pool.is_empty():
		e = CPUParticles3D.new()
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1.15, 1.15, 1.15)
		e.mesh = BoxMesh.new()
		e.mesh.material = m
		var sc := Curve.new()
		sc.add_point(Vector2(0, 1)); sc.add_point(Vector2(1, 0.1))
		e.scale_amount_curve = sc
		e.color_ramp = Gradient.new()
		add_child(e)
	else:
		e = _particle_pool.pop_back()
	var bm := e.mesh as BoxMesh
	bm.size = Vector3.ONE * size
	e.amount = clampi(amount, 1, MAX_PARTICLES)
	e.lifetime = life
	e.one_shot = true
	e.explosiveness = 0.95
	e.local_coords = false
	e.direction = dir
	e.spread = spread
	e.initial_velocity_min = vel * 0.4
	e.initial_velocity_max = vel
	e.gravity = Vector3(0, gravity, 0)
	e.angular_velocity_min = -200
	e.angular_velocity_max = 200
	var g: Gradient = e.color_ramp
	var c3 := c2; c3.a = 0.0
	g.colors = PackedColorArray([c1, c2, c3])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	e.color_ramp = g
	e.position = at
	e.visible = true
	e.speed_scale = maxf(game.time_mult(), 0.0001)
	e.restart()
	e.emitting = true
	_emitter_count += 1
	fx.append({"node": e, "age": 0.0, "life": life + 0.2, "kind": "free"})


## Local enemy-contact cosmetics. World construction/camp dust uses particles() without this reduction.
func enemy_particles(at: Vector3, c1: Color, c2: Color, amount := 16, vel := 2.2, size := 0.08, life := 0.5, gravity := -5.0, spread := 180.0, dir := Vector3.UP) -> void:
	var grain := maxf(0.012, size * CONTACT_SCALE)
	var speed := vel * (CONTACT_SCALE if vel <= 0.2 else BURST_SCALE)
	# Keep a visible grain while bounding its whole travel by the smallest enemy + margin.
	var envelope := Lanes.radius("fast") * 2.0 + 0.026
	speed = minf(speed, maxf(0.0, envelope - grain * sqrt(3.0) * 0.5) / life)
	particles(at, c1, c2, amount, speed, grain, life, gravity * BURST_SCALE, spread, dir)

static func arc_amplitude(a: Vector3, b: Vector3, jag: float) -> float:
	return minf(jag * a.distance_to(b), 0.02)

## Expanding ground ring: Penpot sprite (rcui / vfx_ring) lying flat on the ground.
func ring(at: Vector3, c: Color, radius: float, life := 0.45) -> void:
	sprite(Vector3(at.x, at.y + 0.08, at.z), "vfx_ring", c, radius * 2.0, life, 0.0, true)


## Hit flash: a voxel cube core plus a billboard glow + spark sprite (Penpot exports rcui / vfx_glow, vfx_spark).
func flash(at: Vector3, c: Color, size := 0.5, life := 0.14) -> void:
	size *= BURST_SCALE
	var mi := _take_mesh("pop")
	if mi != null:
		(mi.mesh as BoxMesh).size = Vector3.ONE * size * 0.6
		mi.material_override.albedo_color = Color(c, 0.9)
		mi.position = at
		fx.append({"node": mi, "age": 0.0, "life": life, "kind": "pop", "mat": mi.material_override})
	sprite(at, "vfx_glow", c, size * 2.4, life * 1.6)
	sprite(at, "vfx_spark", c.lerp(Color.WHITE, 0.4), size * 1.6, life * 1.3, randf() * TAU)


static var _sprite_tex: Dictionary = {}


func _vfx_tex(name: String) -> Texture2D:
	if not _sprite_tex.has(name):
		_sprite_tex[name] = load("res://ui/skin.gd").tex(name)
	return _sprite_tex[name]


## Additive billboard sprite that pops and fades (also used for impact rings on the ground when flat = true).
func sprite(at: Vector3, tex_name: String, c: Color, size: float, life: float, rot := 0.0, flat := false) -> void:
	var mi := _take_mesh("sprite")
	if mi == null: return
	var q := mi.mesh as QuadMesh
	q.size = Vector2(size, size)
	var m := mi.material_override as StandardMaterial3D
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _vfx_tex(tex_name)
	m.albedo_color = Color(c.r, c.g, c.b, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = not flat
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if flat else BaseMaterial3D.BILLBOARD_ENABLED
	mi.position = at
	if flat:
		mi.rotation = Vector3(-PI * 0.5, rot, 0)
	else:
		mi.rotation.z = rot
	fx.append({"node": mi, "age": 0.0, "life": life, "kind": "sprite", "mat": m, "flat": flat})


# ------------------------------------------------------------------ public API used by combat/tower

## `timing_from`: where the flight time is measured from (the simulation's muzzle). The bolt is drawn from `from`
## (the view-scaled rune), so shrinking the tower model never changes when a hit lands.
func projectile(from: Vector3, target, el: String, rune_id: String, cb: Callable, timing_from := Vector3.INF) -> void:
	var c := col(el)
	var core := cube(0.24 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
	var halo := cube(0.46 * CONTACT_SCALE, add_mat(c, 0.32))
	core.add_child(halo)
	core.position = from
	add_child(core)
	var lob := 0.0
	if rune_id in ["stone", "poison", "blood"]:
		lob = 1.2
	movers.append({"node": core, "from": from, "target": target, "to": hit_point(target),
		"t": 0.0, "dur": maxf(0.18, (from if timing_from == Vector3.INF else timing_from).distance_to(target.global_position) / 15.0), "lob": lob, "cb": cb,
		"trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": rune_id == "stone"})
	enemy_particles(from, col(el, "hot"), c, 6, 1.2, 0.06, 0.25, 0.0)


func beam(a: Vector3, b: Vector3, el: String) -> void:
	if links.size() < MAX_LINKS:
		links.append({"kind": "beam", "a": a, "b": b, "age": 0.0, "life": 0.18, "c": col(el), "hot": col(el, "hot")})
	flash(b, col(el, "hot"), 0.35, 0.12)
	enemy_particles(b, col(el, "hot"), col(el), 8, 2.0, 0.06, 0.35)


func link(a: Vector3, b: Vector3, el: String, verb: String) -> void:
	if links.size() >= MAX_LINKS: return
	var c := col(el)
	a.y += 0.45 * CONTACT_SCALE; b.y += 0.45 * CONTACT_SCALE
	if "lav" in verb:
		var blob := GLB.instance("summons/lava_blob.glb")
		blob.scale = Vector3.ONE * 0.5 * CONTACT_SCALE
		add_child(blob)
		movers.append({"node": blob, "from": a, "to": b, "target": null, "t": 0.0, "dur": 0.32, "lob": 1.0,
			"cb": Callable(), "trail": [], "c": col("lava"), "hot": col("lava", "hot"), "el": "lava", "spin": true})
	elif "mermi" in verb or "vuruş" in verb or "ısırık" in verb:
		var core := cube(0.13 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
		add_child(core)
		movers.append({"node": core, "from": a, "to": b, "target": null, "t": 0.0, "dur": 0.16, "lob": 0.25,
			"cb": Callable(), "trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": false})
	elif "ışın" in verb:
		links.append({"kind": "beam", "a": a, "b": b, "age": 0.0, "life": 0.16, "c": c, "hot": col(el, "hot")})
	elif "parça" in verb:
		shard(a, null, 0, el, b)
	elif "durum" in verb or "alev" in verb or "atla" in verb or "bulaşma" in verb:
		links.append({"kind": "bolt", "a": a, "b": b, "age": 0.0, "life": 0.35, "c": c, "hot": col(el, "hot"),
			"jag": 0.22 * CONTACT_SCALE, "w": 0.16 * CONTACT_SCALE, "seed": rng.randi(), "pts": []})
		enemy_particles(b, col(el, "hot"), c, 8, 1.6, 0.07, 0.4, 1.0)
	else:
		links.append({"kind": "bolt", "a": a, "b": b, "age": 0.0, "life": 0.3, "c": col("electric"), "hot": Color(0.95, 0.92, 1.0),
			"jag": 0.11 * CONTACT_SCALE, "w": 0.13 * CONTACT_SCALE, "seed": rng.randi(), "pts": []})
		flash(b, col("electric", "hot"), 0.3, 0.1)


## Area impacts: one round shock disc at the true radius (no lit square per grid cell; user, 2026-11-08).
func area(at: Vector3, r: float, el: String) -> void:
	if r >= 1.5 and game.get("cam_rig") != null:
		game.cam_rig.impact(0.25)
	ring(at, col(el), r * 2.0, 0.45)
	if fx.size() < MAX_COSMETICS:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * maxf(0.6, r) * 4.0          # r tiles → r * 2 world units radius
		mi.mesh = pm
		var m := ShaderMaterial.new()
		m.shader = DISC_SHADER
		m.set_shader_parameter("tint", col(el))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var c := Vector2i(roundi(at.x * 0.5), roundi(-at.z * 0.5))
		mi.position = Vector3(at.x, game.cell_height(c) + 0.07, at.z)
		add_child(mi)
		fx.append({"node": mi, "age": 0.0, "life": 0.5, "kind": "disc", "mat": m})
	enemy_particles(at + Vector3(0, 0.2, 0), col(el, "hot"), col(el), 18, 3.0, 0.09, 0.5, -6.0, 70.0)


func cell_flash(c: Vector2i, colr: Color, life := 0.45, delay := 0.0) -> void:
	if fx.size() >= MAX_COSMETICS: return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.04, 1.8)
	mi.mesh = bm
	var m := add_mat(colr, 0.0, true).duplicate() as StandardMaterial3D
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(c.x * 2.0, game.cell_height(c) + 0.06, -c.y * 2.0)
	add_child(mi)
	fx.append({"node": mi, "age": -delay, "life": life, "kind": "cell", "mat": m})


func burst(at: Vector3, el: String, scale := 1.0) -> void:
	enemy_particles(at + Vector3(0, 0.45 * CONTACT_SCALE, 0), col(el, "hot"), col(el), int(14 * scale), 2.6 * scale, 0.08, 0.45)
	flash(at + Vector3(0, 0.45 * CONTACT_SCALE, 0), col(el, "hot"), 0.45 * scale, 0.14)


func tick(e, el: String) -> void:
	enemy_particles(e.global_position + Vector3(0, 0.30 * CONTACT_SCALE, 0), col(el, "hot"), col(el), 4, 0.14, 0.025, 0.22, 0.3, 12.0)
	# One low-opacity, compact pulse per target, shared across status ticks; no per-enemy lights.
	if float(e.get_meta("status_pulse_until", -1.0)) <= game.now:
		e.set_meta("status_pulse_until", game.now + 0.22)
		sprite(hit_point(e), "vfx_glow", col(el), 0.045, 0.16)


func death(e) -> void:
	if not e.visible: return
	var el := "ice" if game.now < e.frozen_until else ("fire" if e.has("burn") else ("poison" if e.has("poison") else "impact"))
	var at := hit_point(e)
	enemy_particles(at, col(el, "hot"), col(el), 10, 1.6, 0.06, 0.28)
	sprite(at, "vfx_spark", col(el), 0.06, 0.18, rng.randf() * TAU)


func puff(at: Vector3, c: Color) -> void:
	enemy_particles(at + Vector3(0, 0.6 * CONTACT_SCALE, 0), c, Color(c, 0.5), 10, 1.0, 0.12, 0.7, 1.2, 60.0)


## One ice shell per enemy, alive exactly while the enemy is frozen (e.frozen_until): a re-freeze extends it instead
## of stacking a second translucent shell (stacked shells read as solid white). The onset "snap" runs in REAL time so
## it stays visible at 3x; the thaw shatters into a few shards so the end is visible too (user, 2026-11-02, T01:
## make the freeze noticeable at 3x without changing any number, and never look frozen after it ends).
const SHELL_SNAP_MS := 80.0          # short: at 3x a freeze lasts ~0.21 s real, most of it must show the settled shell

func freeze(e, _dur: float) -> void:
	var rec = e.get_meta("ice_shell") if e.has_meta("ice_shell") else null
	if rec != null and is_instance_valid(rec.node):
		rec.born_ms = Time.get_ticks_msec()          # a re-freeze snaps again; the shell itself just stays
		return
	if fx.size() >= MAX_COSMETICS: return
	var shell := cube(minf(0.23, Lanes.radius(e.kind) * 2.0), add_mat(Color(0.7, 0.9, 1.0), 0.35, false))
	shell.position = hit_point(e) - e.global_position
	e.add_child(shell)
	rec = {"node": shell, "age": 0.0, "life": INF, "kind": "shell", "e": e, "born_ms": Time.get_ticks_msec()}
	e.set_meta("ice_shell", rec)
	fx.append(rec)
	enemy_particles(e.global_position + Vector3(0, 0.20 * CONTACT_SCALE, 0), Color(0.9, 0.97, 1.0), col("ice"), 6, 0.14, 0.025, 0.2, 0.3, 12.0)


func stun(e) -> void:
	if fx.size() >= MAX_COSMETICS: return
	var star := cube(0.06 * CONTACT_SCALE, add_mat(Color(1.0, 0.9, 0.5), 1.0))
	star.position = Vector3(0, 0.38 * CONTACT_SCALE, 0)
	e.add_child(star)
	fx.append({"node": star, "age": 0.0, "life": 0.5, "kind": "spin"})


func mark(e, r: float, dur: float) -> void:
	if fx.size() + 2 > MAX_COSMETICS: return
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r * 2.0 - 0.07 * CONTACT_SCALE
	tm.outer_radius = r * 2.0
	tm.rings = 48
	tm.ring_segments = 3
	mi.mesh = tm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = add_mat(col("arcane"), 0.75)
	mi.position = Vector3(0, 0.08, 0)
	mi.scale = Vector3(1, 0.05, 1)
	e.add_child(mi)
	var gem := cube(0.07 * CONTACT_SCALE, add_mat(col("arcane", "hot"), 1.0))
	gem.position = Vector3(0, 0.44 * CONTACT_SCALE, 0)
	gem.rotation_degrees = Vector3(45, 0, 45)
	e.add_child(gem)
	fx.append({"node": mi, "age": 0.0, "life": dur, "kind": "free_after"})
	fx.append({"node": gem, "age": 0.0, "life": dur, "kind": "spin"})


func push(e) -> void:
	enemy_particles(e.global_position + Vector3(0, 0.3 * CONTACT_SCALE, 0), Color(0.85, 0.97, 1.0), col("water"), 12, 2.2, 0.08, 0.45, -5.0, 60.0)


func shard(from: Vector3, target, i: int, el := "ice", to := Vector3.ZERO) -> void:
	var c := col(el)
	var n := cube(0.12 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
	add_child(n)
	var dest: Vector3 = hit_point(target) if target != null else (to if to != Vector3.ZERO else from + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.0)
	movers.append({"node": n, "from": from + Vector3(0, 0.4 * CONTACT_SCALE, 0), "to": dest, "target": null, "t": 0.0, "dur": 0.3,
		"lob": 0.6, "cb": Callable(), "trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": true})


func meteor(at: Vector3, delay: float, cb: Callable) -> void:
	var rock := GLB.instance("summons/meteor_rock.glb")
	rock.scale = Vector3.ONE * 0.8 * CONTACT_SCALE * 0.5 * SUMMON_VIEW_SCALE * METEOR_VIEW_SCALE
	add_child(rock)
	var shadow := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3 * CONTACT_SCALE * SUMMON_VIEW_SCALE * METEOR_VIEW_SCALE; cm.bottom_radius = cm.top_radius; cm.height = 0.02
	shadow.mesh = cm
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.material_override = add_mat(Color(0.15, 0.05, 0.0), 0.35, false)
	shadow.position = Vector3(at.x, 0.05, at.z)
	shadow.scale = Vector3(0.2, 1, 0.2)
	add_child(shadow)
	movers.append({"node": rock, "from": at + Vector3(-3.0, 9.0, 2.0), "to": at + Vector3(0, 0.2, 0), "target": null,
		"t": 0.0, "dur": delay, "lob": 0.0, "cb": cb, "trail": [], "c": col("impact"), "hot": col("lava", "hot"),
		"el": "impact", "spin": true, "shadow": shadow, "big": true})


func mini_meteor(at: Vector3) -> void:
	enemy_particles(at + Vector3(0, 0.3 * CONTACT_SCALE, 0), col("lava", "hot"), col("impact"), 10, 2.4, 0.09, 0.45)
	flash(at, col("impact"), 0.45, 0.35)


func summon(rel: String, pos: Vector3, sc: float, owner := -1) -> Node3D:
	var n := GLB.instance(rel)
	n.add_to_group("summons")
	n.set_meta("summon_owner", owner)
	var base := Vector3.ONE * sc * CONTACT_SCALE * SUMMON_VIEW_SCALE * (GOLEM_VIEW_SCALE if rel.contains("golem") else 1.0)
	n.set_meta("base_scale", base)          # punch() bu tabana döner; ara ölçek asla taban olmaz
	n.position = pos
	n.scale = Vector3.ONE * 0.01
	add_child(n)
	var tw := create_tween()
	n.set_meta("grow_tween", tw)
	tw.tween_property(n, "scale", base, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	enemy_particles(pos + Vector3(0, 0.3 * CONTACT_SCALE, 0), Color(1, 0.95, 0.8), Color(0.7, 0.6, 0.45), 16, 2.0, 0.1, 0.5, -4.0, 70.0)
	return n


## Same small billboard bars as enemy.gd; presentation only, no new UI artwork.
func summon_health(n: Node3D, fraction: float, hit: bool) -> void:
	if not is_instance_valid(n): return
	var bar: Node3D = n.get_node_or_null("SummonHealth")
	if bar == null:
		bar = Node3D.new()
		bar.name = "SummonHealth"
		bar.position.y = 1.28
		n.add_child(bar)
		for back in [true, false]:
			var mi := MeshInstance3D.new()
			mi.name = "Back" if back else "Fill"
			var q := QuadMesh.new()
			q.size = Vector2(0.42, 0.065) if back else Vector2(0.36, 0.04)
			mi.mesh = q
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.1, 0.07, 0.06, 0.85) if back else Color(0.92, 0.36, 0.33)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.no_depth_test = true
			mat.render_priority = 1 if back else 2
			if back: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mi.material_override = mat
			bar.add_child(mi)
	bar.visible = fraction < 0.999 and fraction > 0.0
	var mesh: QuadMesh = bar.get_node("Fill").mesh
	mesh.size.x = maxf(0.001, 0.36 * clampf(fraction, 0.0, 1.0))
	mesh.center_offset.x = -(0.36 - mesh.size.x) * 0.5
	if hit and game.now >= float(n.get_meta("damage_flash_until", -1.0)):
		n.set_meta("damage_flash_until", game.now + 0.12)
		# Per-instance material copies preserve approved GLB materials and do not stack tweens.
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			if mi.get_parent() == bar: continue
			for i in mi.mesh.get_surface_count():
				var mat = mi.get_surface_override_material(i)
				if mat == null:
					mat = mi.mesh.surface_get_material(i)
					if mat is BaseMaterial3D:
						mat = mat.duplicate()
						mi.set_surface_override_material(i, mat)
				if mat is BaseMaterial3D:
					mat.emission_enabled = true
					mat.emission = Color.WHITE
					mat.emission_energy_multiplier = 0.8
					var tw := create_tween()
					tw.tween_property(mat, "emission_energy_multiplier", 0.0, 0.12)

func unsummon(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	n.remove_from_group("summons")       # gone for gameplay at once; the shrink tween is only visual
	n.set_meta("unsummoning", true)      # punch() bu küçülmeyi geri almamalı
	var bar := n.get_node_or_null("SummonHealth")
	if bar != null: bar.visible = false
	_kill_tween(n, "grow_tween")
	_kill_tween(n, "punch_tween")
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(n.queue_free)


func eruption(at: Vector3) -> void:
	enemy_particles(at + Vector3(0, 1.0, 0), col("lava", "hot"), Color(0.3, 0.25, 0.25), 12, 2.4, 0.12, 0.7, -3.0, 25.0)


func lava_blob(from: Vector3, target, flight: float, cb: Callable) -> void:
	var blob := GLB.instance("summons/lava_blob.glb")
	blob.scale = Vector3.ONE * 0.6 * CONTACT_SCALE
	add_child(blob)
	movers.append({"node": blob, "from": from, "target": target, "to": hit_point(target),
		"t": 0.0, "dur": flight, "lob": 1.6, "cb": cb, "trail": [], "c": col("lava"), "hot": col("lava", "hot"),
		"el": "lava", "spin": true})


func _kill_tween(n: Node3D, key: String) -> void:
	if not n.has_meta(key):
		return
	var tw: Variant = n.get_meta(key, null)
	if is_instance_valid(tw) and (tw as Tween).is_valid():
		(tw as Tween).kill()


func punch(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	if n.has_meta("unsummoning") and bool(n.get_meta("unsummoning", false)):
		return
	# Taban hep summon()'un yazdığı base_scale'dir; ara ölçek (büyüme/punch ortası) taban olmaz.
	var base: Vector3 = n.get_meta("base_scale", n.scale) if n.has_meta("base_scale") else n.scale
	_kill_tween(n, "punch_tween")
	_kill_tween(n, "grow_tween")         # büyüme bitmeden punch gelirse: tabana otur, sonra punch
	n.scale = base
	var tw := create_tween()
	n.set_meta("punch_tween", tw)
	tw.tween_property(n, "scale", base * Vector3(1.15, 0.85, 1.15), 0.08)
	tw.tween_property(n, "scale", base, 0.12)


func focus(e) -> void:
	var m := cube(0.14 * CONTACT_SCALE, add_mat(Color(1.0, 0.35, 0.3), 1.0))
	m.position = Vector3(0, 1.15 * CONTACT_SCALE, 0)
	m.rotation_degrees = Vector3(45, 0, 45)
	e.add_child(m)
	fx.append({"node": m, "age": 0.0, "life": 2.5, "kind": "spin"})


## Ground fields fill exactly one grid cell: a glowing square slab with a brighter rim, on the cell's level.
## Kept dim enough that enemies standing on it stay readable (user, 2026-11-02: cell highlights must not hide enemies;
## the old emission 1.2 + additive rim 0.85 bloomed to near-white).
func field_start(f: Dictionary) -> void:
	var c: Color = {"fire_trail": col("fire"), "fire_field": col("fire"), "lava_pool": col("lava"), "crater": Color(0.45, 0.32, 0.22)}.get(f.kind, col("arcane"))
	var cell := Vector2i(roundi(f.pos.x), roundi(-f.pos.y))
	var y: float = game.cell_height(cell) + 0.05
	var root := Node3D.new()
	root.position = Vector3(cell.x * 2.0, y, -cell.y * 2.0)
	# Organic blob (shaders/field_blob.gdshader) inside the one cell the field owns; no square slab or rim boxes.
	var m := ShaderMaterial.new()
	m.shader = FIELD_SHADER
	m.set_shader_parameter("body_color", c)
	m.set_shader_parameter("hot_color", col(_el_of(f.kind), "hot"))
	m.set_shader_parameter("seed", float(int(f.fid) % 97) * 0.731)
	var blob := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.9)
	blob.mesh = pm
	blob.material_override = m
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.rotation.y = float(int(f.fid) % 4) * PI * 0.5
	root.add_child(blob)
	root.scale = Vector3(0.3, 1, 0.3)
	add_child(root)
	create_tween().tween_property(root, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	field_nodes[int(f.fid)] = {"node": root, "mat": m, "f": f}
	if f.kind in ["fire_trail", "fire_field", "lava_pool"]:
		enemy_particles(root.position + Vector3(0, 0.1, 0), col(_el_of(f.kind), "hot"), c, 6, 0.8, 0.07, 0.6, 1.5, 25.0)


func _el_of(kind: String) -> String:
	return {"fire_trail": "fire", "fire_field": "fire", "lava_pool": "lava", "crater": "impact"}.get(kind, "arcane")


func field_end(f: Dictionary) -> void:
	var id := int(f.get("fid", -1))
	if field_nodes.has(id):
		var n: Node3D = field_nodes[id].node
		field_nodes.erase(id)
		if is_instance_valid(n):
			n.queue_free()


func damage_number(e, amount: float, el: String) -> void:
	if not game.settings.get("numbers", true):
		return
	var k: int = e.eid
	if not numbers.has(k):
		numbers[k] = {"amount": 0.0, "el": el, "t": 0.0, "e": e}
	numbers[k].amount += amount
	numbers[k].el = el


func float_text(at: Vector3, text: String, c: Color, size := 34) -> void:
	if floaters.size() >= MAX_FLOATERS: return
	var l := Label3D.new()
	l.text = text
	l.modulate = c
	l.outline_modulate = Color(0.12, 0.08, 0.05, 0.9)
	l.outline_size = 8
	l.font_size = size
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 3
	l.position = at + Vector3(rng.randf_range(-0.25, 0.25), 1.1, 0)
	l.font = game.font_bold
	add_child(l)
	floaters.append({"node": l, "age": 0.0, "life": 0.9})


# ------------------------------------------------------------------ update

func _process(dt: float) -> void:
	# No timers or callbacks exist without records; retain the last ribbon clear.
	if movers.is_empty() and links.is_empty() and fx.is_empty() and numbers.is_empty() and floaters.is_empty() and field_nodes.is_empty() and link_mesh.get_surface_count() == 0:
		return
	var sdt: float = dt * game.time_mult()   # world VFX follow the simulation speed (paused -> frozen)
	_update_movers(sdt)
	_update_fx(sdt)
	_draw_links(sdt)
	# flush accumulated damage numbers ~4x per second per enemy
	for k in numbers.keys():
		var n: Dictionary = numbers[k]
		n.t += sdt
		if n.t >= 0.25:
			if n.amount >= 0.5 and is_instance_valid(n.e):
				float_text(n.e.global_position, str(roundi(n.amount)), col(n.el, "hot").lerp(Color.WHITE, 0.25), 30)
			numbers.erase(k)
	for f in floaters.duplicate():
		f.age += sdt
		var l: Label3D = f.node
		l.position.y += sdt * 0.9
		l.modulate.a = 1.0 - smoothstep(0.55, 1.0, f.age / f.life)
		if f.age >= f.life:
			l.queue_free()
			floaters.erase(f)
	for id in field_nodes:
		var fn: Dictionary = field_nodes[id]
		var f: Dictionary = fn.f
		var a := clampf(float(f.left) / maxf(float(f.dur), 0.01), 0.0, 1.0)
		(fn.mat as ShaderMaterial).set_shader_parameter("strength", minf(1.0, a * 3.0))


func _update_movers(dt: float) -> void:
	for m in movers.duplicate():
		m.t += dt
		if m.target != null and is_instance_valid(m.target) and m.target.alive:
			m.to = hit_point(m.target)
		var u := clampf(m.t / m.dur, 0.0, 1.0)
		var p: Vector3 = m.from.lerp(m.to, u)
		p.y += sin(u * PI) * m.lob
		var n: Node3D = m.node
		if is_instance_valid(n):
			n.position = p
			if m.spin:
				n.rotation += Vector3(7, 9, 5) * dt
		m.trail.append(p)
		if m.trail.size() > 9:
			m.trail.pop_front()
		var tail_length := 0.0
		for i in range(m.trail.size() - 1, 0, -1):
			var segment: float = m.trail[i].distance_to(m.trail[i - 1])
			if tail_length + segment > TRAIL_LENGTH:
				var edge: Vector3 = m.trail[i].lerp(m.trail[i - 1], (TRAIL_LENGTH - tail_length) / segment)
				m.trail = m.trail.slice(i)
				m.trail.push_front(edge)
				break
			tail_length += segment
		if m.has("shadow"):
			var sh: Node3D = m.shadow
			sh.scale = Vector3.ONE * lerpf(0.2, 1.0, u)
		if u >= 1.0:
			movers.erase(m)
			if is_instance_valid(n):
				n.queue_free()
			if m.has("shadow"):
				m.shadow.queue_free()
			var big: bool = m.get("big", false)
			enemy_particles(m.to, m.hot, m.c, 22 if big else 9, 3.6 if big else 2.0, 0.1 if big else 0.07, 0.55 if big else 0.35)
			# Çarpma flaşı en sıkı kozmetik sınırda (hızlı gövde +0,03) zaten dolu; makul ölçüde korunur.
			flash(m.to, m.hot, 0.9 if big else 0.32, 0.16)
			if m.cb.is_valid():
				m.cb.call()


func _update_fx(dt: float) -> void:
	for f in fx.duplicate():
		f.age += dt
		var n = f.node
		if not is_instance_valid(n):
			fx.erase(f)
			continue
		if n is CPUParticles3D:
			(n as CPUParticles3D).speed_scale = maxf(game.time_mult(), 0.0001)   # particles follow game speed / pause
		var t: float = f.age / f.life
		match f.kind:
			"sprite":
				var k := minf(t, 1.0)
				n.scale = Vector3.ONE * ((0.6 + 0.8 * k) if not f.flat else (0.3 + 0.7 * (1.0 - pow(1.0 - k, 3.0))))
				f.mat.albedo_color.a = 1.0 - k
			"pop":
				n.scale = Vector3.ONE * (1.0 + t * 1.5)
				f.mat.albedo_color.a = 0.9 * (1.0 - t)
			"spin":
				n.rotation.y += dt * 5.0
			"shell":
				var e = f.e
				if not is_instance_valid(e) or not e.alive or game.now >= float(e.frozen_until):
					if is_instance_valid(e):
						e.remove_meta("ice_shell")
						if e.alive:                     # thaw: a few shards fall away, the enemy is no longer frozen
							enemy_particles(e.global_position + Vector3(0, 0.20 * CONTACT_SCALE, 0), Color(0.9, 0.97, 1.0), col("ice"), 6, 0.14, 0.025, 0.2, 0.3, 12.0)
					f.age = f.life                      # removed below, this frame
					f.life = 0.0
				else:
					var k := clampf(float(Time.get_ticks_msec() - int(f.born_ms)) / SHELL_SNAP_MS, 0.0, 1.0)
					n.scale = Vector3.ONE * (1.0 + 0.25 * (1.0 - k) * (1.0 - k))   # real-time snap, also at 3x
			"disc":
				f.mat.set_shader_parameter("t", clampf(t, 0.0, 1.0))
			"cell":
				# additive cell tint stays under enemies (user, 2026-11-02: area cells must not hide them; was 0.75)
				f.mat.albedo_color.a = 0.0 if t < 0.0 else 0.35 * (1.0 - t) * minf(1.0, t * 8.0 + 0.3)
		if f.age >= f.life:
			fx.erase(f)
			_release_fx(f)


func _draw_links(dt: float) -> void:
	link_mesh.clear_surfaces()
	for m in movers:
		if m.trail.size() > 1:
			_strip(m.trail, trail_width if not m.get("big", false) else 0.25 * CONTACT_SCALE, m.c, 0.6, false, true)
			_strip(m.trail, (0.08 if not m.get("big", false) else 0.16) * CONTACT_SCALE, m.hot, 0.95, true, true)
	for l in links.duplicate():
		l.age += dt
		var t: float = l.age / l.life
		var env: float = (1.0 - smoothstep(0.5, 1.0, t))
		if l.kind == "beam":
			var pts := [l.a, l.b]
			_strip(pts, beam_width, l.c, 0.5 * env, false, false)
			_strip(pts, 0.08 * CONTACT_SCALE, l.hot, env, true, false)
		else:
			if l.pts.is_empty() or int(l.age * 18.0) != l.get("frame", -1):
				l.frame = int(l.age * 18.0)
				var r := RandomNumberGenerator.new()
				r.seed = l.seed + l.frame
				l.pts = _displace(l.a, l.b, 4, l.jag, r)
			env *= 0.75 + 0.25 * sin(l.age * 90.0)
			_strip(l.pts, l.w, l.c, 0.5 * env, false, false)
			_strip(l.pts, l.w * 0.25, l.hot, env, true, false)
		if t >= 1.0:
			links.erase(l)


func _displace(a: Vector3, b: Vector3, levels: int, jag: float, r: RandomNumberGenerator) -> Array:
	var pts := [a, b]
	var dir := (b - a).normalized()
	var s1 := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	var s2 := dir.cross(s1).normalized()
	var amp := arc_amplitude(a, b, jag)
	for _l in levels:
		var out := []
		for i in pts.size() - 1:
			out.append(pts[i])
			out.append((pts[i] + pts[i + 1]) * 0.5 + s1 * r.randf_range(-amp, amp) + s2 * r.randf_range(-amp, amp))
		out.append(pts[-1])
		pts = out
		amp *= 0.52
	return pts


func _strip(pts: Array, width: float, c: Color, alpha: float, additive: bool, taper: bool) -> void:
	var n := pts.size()
	if n < 2 or alpha <= 0.01:
		return
	var view := -cam.global_transform.basis.z
	link_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, ribbon_mat(additive, 1.6 if additive else 1.0))
	for i in n:
		var f := float(i) / float(n - 1)
		var d: Vector3 = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
		if d.length() < 0.0001:
			d = Vector3.RIGHT
		var w := width * (f if taper else minf(1.0, minf(f, 1.0 - f) * 8.0 + 0.3))
		var side := d.normalized().cross(view).normalized() * w
		var cc := c
		cc.a = alpha * (f if taper else 1.0)
		link_mesh.surface_set_color(cc)
		link_mesh.surface_add_vertex(pts[i] - side)
		link_mesh.surface_set_color(cc)
		link_mesh.surface_add_vertex(pts[i] + side)
	link_mesh.surface_end()
