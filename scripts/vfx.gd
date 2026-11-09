extends Node3D
## Combat VFX facade (docs/VFX_ARCHITECTURE.md). Every combat/tower/summon call site keeps this exact API;
## the look is produced by the VFX kit (scripts/vfx/vfx_kit.gd: pooled GPU particle/decal batches, element
## materials, mesh effects, quality + budget) and data/vfx_styles_v1.json (per-element layer recipes).
## Ongoing states (statuses, shields, auras, support pulses, spawns, castle hits, tower charge, traps, field
## ambience) are observed read-only by scripts/vfx/vfx_monitor.gd, so combat code needs no VFX hooks.
## Gameplay contract (unchanged): movers carry the projectile/blob/meteor callbacks and deliver them exactly once at
## their authored flight time; cosmetic admission limits never drop, delay or duplicate a callback.
## Colours come from the element palette. Chain/hop visuals follow the HOST carrier verb.

const Lanes := preload("res://scripts/enemy_lanes.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Monitor := preload("res://scripts/vfx/vfx_monitor.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const CONTACT_SCALE := Lanes.MODEL_SCALE
## Drawn enemy size (scripts/enemy.gd VIEW_SCALE): hit points and per-target cosmetics follow the drawn body.
const BODY_VIEW := 1.6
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
const beam_width := 0.32 * CONTACT_SCALE
const trail_width := 0.34 * CONTACT_SCALE
## Ribbon tail length: ~1.4 drawn normal bodies (0.55 world units, a quarter tile) so the flight path reads.
const TRAIL_LENGTH := 0.55
# Cosmetic admission only. Movers and their gameplay callbacks are never dropped.
const MAX_EMITTERS := 32
const MAX_PARTICLES := 24
const MAX_COSMETICS := 192
const MAX_POOL := 64
const MAX_LINKS := 96
const MAX_FLOATERS := 64
## Lightning/arc lateral jag bound (world units) for the first subdivision; later levels halve (×0.52).
const ARC_JAG_MAX := 0.05

static func hit_point(e) -> Vector3:
	return e.global_position + Vector3(0, (0.78 if e.kind == "boss" else 0.45) * CONTACT_SCALE * BODY_VIEW, 0)

const GLB := preload("res://scripts/glb.gd")

var game
var cam: Camera3D
var mats: Dictionary = {}
var movers: Array = []          # projectiles / blobs / shards / meteors
var links: Array = []           # bolts & beams drawn into link_mesh
var link_mesh := ImmediateMesh.new()
## Kit ribbons (trails, beams, bolts, arcs) are built in bulk: one ArrayMesh surface per material per frame instead of
## three engine calls per vertex (the 100-attack stress case spent most of its CPU in ImmediateMesh calls).
var ribbon_mesh := ArrayMesh.new()
var _rb: Dictionary = {}        # material -> [verts, colors, uvs, indices]
var fx: Array = []              # timed nodes {node, age, life, kind}
var numbers: Dictionary = {}    # enemy id -> {amount, el, t}
var floaters: Array = []
var field_nodes: Dictionary = {}
var rng := RandomNumberGenerator.new()
var kit: Kit
var monitor: Monitor
var _mesh_pool: Dictionary = {"sprite": [], "pop": []}
var _particle_pool: Array[CPUParticles3D] = []
var _emitter_count := 0
var _accents: Dictionary = {}   # "eid|element" -> sim time of the last hit accent (merge window)
var _quality_seen := ""
## Last area impact drawn (tests, showcase): true radius in world units and the decal diameter used.
var last_area: Dictionary = {}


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
	elif kit != null and n is Node3D and n.has_meta("kit_pool"):
		kit.release(n)
	else:
		n.queue_free()


func setup(g, camera: Camera3D) -> void:
	game = g
	cam = camera
	var mi := MeshInstance3D.new()
	mi.name = "Ribbons"
	mi.mesh = link_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var rmi := MeshInstance3D.new()
	rmi.name = "RibbonsKit"
	rmi.mesh = ribbon_mesh
	rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rmi.custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))
	add_child(rmi)
	rng.seed = 7
	kit = Kit.new()
	add_child(kit)
	kit.setup(self, g)
	monitor = Monitor.new(self, kit, g)
	_sync_quality()


## Quality preset (low / medium / high / ultra; "off" disables cosmetics). Mechanics never depend on it.
func set_quality(name: String) -> void:
	_quality_seen = name
	if kit != null:
		if name == "off":
			kit.cosmetics = false
		else:
			kit.set_quality(name)


## Cosmetic master switch (tests switch it on under the headless renderer; "off" keeps every mover/callback).
func set_cosmetics(on: bool) -> void:
	if kit != null:
		kit.cosmetics = on


func _sync_quality() -> void:
	if kit == null or game == null:
		return
	var s = game.get("settings")
	var a = game.get("args")
	var want := "high"
	if a is Dictionary and a.has("gfx"): want = str(a.gfx)
	elif s is Dictionary: want = str(s.get("graphics", "high"))
	if want != _quality_seen:
		_quality_seen = want
		kit.set_quality(want)


func stats() -> Dictionary:
	var out := {"movers": movers.size(), "links": links.size(), "fx": fx.size(), "fields": field_nodes.size()}
	if kit != null:
		out.merge(kit.stats())
	if monitor != null:
		out["status_emits"] = monitor.status_emits
	return out


func col(el: String, which := "mid") -> Color:
	return game.element_color(el, which)


func _el(el: String) -> String:
	return el if Styles.has_element(el) else "arcane"


func _pal(el: String, key: String) -> Color:
	return Styles.color(_el(el), key)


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


## Legacy pooled CPU emitter (world dust: tower build, castle leak, camp collapse). Bounded and pooled.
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


## Local enemy-contact cosmetics through the legacy emitter, bounded by the smallest drawn body + margin.
func enemy_particles(at: Vector3, c1: Color, c2: Color, amount := 16, vel := 2.2, size := 0.08, life := 0.5, gravity := -5.0, spread := 180.0, dir := Vector3.UP) -> void:
	var grain := maxf(0.012, size * CONTACT_SCALE)
	var speed := vel * (CONTACT_SCALE if vel <= 0.2 else BURST_SCALE)
	var envelope := Kit.limit("fast")
	speed = minf(speed, maxf(0.0, envelope - grain * sqrt(3.0) * 0.5) / life)
	particles(at, c1, c2, amount, speed, grain, life, gravity * BURST_SCALE, spread, dir)

static func arc_amplitude(a: Vector3, b: Vector3, jag: float) -> float:
	return minf(jag * a.distance_to(b), ARC_JAG_MAX)

## Expanding ground ring: Penpot sprite (rcui / vfx_ring) lying flat on the ground (build / socket / scout UI cues).
func ring(at: Vector3, c: Color, radius: float, life := 0.45) -> void:
	sprite(Vector3(at.x, at.y + 0.08, at.z), "vfx_ring", c, radius * 2.0, life, 0.0, true)


## Legacy hit flash (voxel cube core + Penpot glow/spark sprites). The global randf() call is kept on purpose:
## replay tools compare seeded runs that include it.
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


# ------------------------------------------------------------------ helpers for the new layers

func _target_opts(e, extra := {}) -> Dictionary:
	var kind: String = str(e.kind) if e != null and is_instance_valid(e) else "fast"
	var o := {"mode": "target", "b": Kit.body(kind), "limit": Kit.limit(kind)}
	o.merge(extra, true)
	return o


## Option set for an effect at a point with no known body: bounded by the smallest drawn body.
func _point_opts(extra := {}) -> Dictionary:
	var o := {"mode": "target", "b": Kit.min_body(), "limit": Kit.limit("fast")}
	o.merge(extra, true)
	return o


## The tower (if any) that fires from `from` (its muzzle); used for grade / class / ramp presentation only.
func _tower_at(from: Vector3):
	var ts = game.get("towers") if game != null else null
	if not (ts is Array):
		return null
	for t in ts:
		if is_instance_valid(t) and Vector2(t.global_position.x - from.x, t.global_position.z - from.z).length() < 0.05:
			return t
	return null


## Projectile head: a pooled root with an element core (energy shader, crystal or lit rock) and a soft halo.
## Grade adds orbiting motes (G3+) and brightness, never size beyond the smallest body bound.
func _make_head(el: String, grade: int) -> Node3D:
	var st: Dictionary = Styles.element(el)
	var hd: Dictionary = st.get("head", {"mesh": "sphere", "mode": 0, "size": 0.08})
	var root: MeshInstance3D = kit.take("head_root", null)
	root.mesh = null
	var size: float = float(hd.get("size", 0.08)) * 1.6 * (1.0 + 0.04 * float(clampi(grade, 1, 5) - 1))
	var stretch: float = float(hd.get("stretch", 1.0))
	var core: MeshInstance3D
	var mode := int(hd.get("mode", 0))
	if str(hd.get("mesh", "sphere")) == "rock":
		core = kit.take("rock", kit.lit_mat(_pal(el, "mid")))
	elif str(hd.get("mesh", "sphere")) == "crystal":
		core = kit.take("crystal", kit.energy_mat(el, mode, float(hd.get("hdr", 1.8))))
		core.rotation = Vector3(-PI * 0.5, 0, 0)        # mesh +Y → node -Z (forward)
	else:
		core = kit.take("sphere", kit.energy_mat(el, mode, float(hd.get("hdr", 2.0)) * (1.0 + 0.1 * float(grade - 1))))
	kit.remove_child(core)
	root.add_child(core)
	if core.mesh == kit.meshes.get("crystal"):
		core.scale = Vector3(size * 0.55, size * 1.25, size * 0.55)
	else:
		core.scale = Vector3(size, size, size * stretch)
	if not (str(hd.get("mesh", "sphere")) == "rock"):
		var halo: MeshInstance3D = kit.take("quad", kit.glow_mat(_pal(el, "mid"), 1.1))
		kit.remove_child(halo)
		root.add_child(halo)
		halo.scale = Vector3.ONE * size * 1.9
	var motes := 0
	if grade >= 3: motes = 2
	if grade >= 5: motes = 3
	motes = maxi(motes, int(hd.get("orbit", 0)))
	for i in motes:
		var m: MeshInstance3D = kit.take("quad", kit.glow_mat(_pal(el, "core"), 1.8))
		kit.remove_child(m)
		root.add_child(m)
		m.scale = Vector3.ONE * size * 0.45
		m.set_meta("orbit", float(i) / float(motes) * TAU)
		m.set_meta("orbit_r", size * 0.75)
	return root


func _release_head(n) -> void:
	if not is_instance_valid(n):
		return
	if n.has_meta("kit_pool") and kit != null:
		kit.release(n)
	else:
		n.queue_free()


# ------------------------------------------------------------------ public API used by combat/tower

## `timing_from`: where the flight time is measured from (the simulation's muzzle). The bolt is drawn from `from`
## (the view-scaled rune), so shrinking the tower model never changes when a hit lands.
func projectile(from: Vector3, target, el: String, rune_id: String, cb: Callable, timing_from := Vector3.INF) -> void:
	var c := col(el)
	var e2 := _el(el)
	var st: Dictionary = Styles.element(e2)
	var tower = _tower_at(from)
	var grade: int = int(tower.rune.grade) if tower != null and tower.get("rune") != null else 1
	var core: Node3D = _make_head(e2, grade) if kit != null else cube(0.24 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
	core.position = from
	if core.get_parent() == null:
		add_child(core)
	var lob := 0.0
	if rune_id in ["stone", "poison", "blood"]:
		lob = 1.2
	movers.append({"node": core, "from": from, "target": target, "to": hit_point(target),
		"t": 0.0, "dur": maxf(0.18, (from if timing_from == Vector3.INF else timing_from).distance_to(target.global_position) / 15.0), "lob": lob, "cb": cb,
		"trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": rune_id == "stone", "style": e2, "grade": grade,
		"wake_acc": 0.0, "spiral": float(st.get("spiral", 0.0)), "kind": "projectile"})
	if kit != null:
		kit.play(Styles.layers(e2, "muzzle"), from, e2, _point_opts({"intensity": 0.8 + 0.1 * float(grade - 1)}))


func beam(a: Vector3, b: Vector3, el: String) -> void:
	var e2 := _el(el)
	var tower = _tower_at(a)
	var ramp := 1.0
	if tower != null and tower.has_method("class_def") and str(tower.class_def().get("shape", "")) == "beam_ramp":
		var d: Dictionary = tower.class_def()
		ramp = lerpf(0.55, 1.35, clampf(float(tower.lock_time) / float(d.get("ramp_s", 3.0)), 0.0, 1.0))
	if links.size() < MAX_LINKS:
		links.append({"kind": "beam", "a": a, "b": b, "age": 0.0, "life": 0.18, "c": col(el), "hot": col(el, "hot"), "el": e2, "w": beam_width * ramp})
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers(e2, "impact"), b, e2, _point_opts({"intensity": 0.9 * ramp, "dir": (b - a).normalized()}))
		kit.mote(a, Vector3.ZERO, Vector3.ZERO, 0.12, 0.22 * ramp, "star", _pal(e2, "core"), 2.0)


func link(a: Vector3, b: Vector3, el: String, verb: String) -> void:
	if links.size() >= MAX_LINKS: return
	var c := col(el)
	var e2 := _el(el)
	a.y += 0.45 * CONTACT_SCALE * BODY_VIEW; b.y += 0.45 * CONTACT_SCALE * BODY_VIEW
	if "lav" in verb:
		var blob := GLB.instance("summons/lava_blob.glb")
		blob.scale = Vector3.ONE * 0.5 * CONTACT_SCALE
		add_child(blob)
		movers.append({"node": blob, "from": a, "to": b, "target": null, "t": 0.0, "dur": 0.32, "lob": 1.0,
			"cb": Callable(), "trail": [], "c": col("lava"), "hot": col("lava", "hot"), "el": "lava", "spin": true, "style": "lava", "wake_acc": 0.0, "kind": "blob"})
	elif "mermi" in verb or "vuruş" in verb or "ısırık" in verb:
		var core: Node3D = _make_head(e2, 1) if kit != null else cube(0.13 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
		if core.get_parent() == null: add_child(core)
		core.scale = Vector3.ONE * 0.7
		movers.append({"node": core, "from": a, "to": b, "target": null, "t": 0.0, "dur": 0.16, "lob": 0.25,
			"cb": Callable(), "trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": false, "style": e2, "wake_acc": 0.0, "kind": "bullet", "soft_hit": true})
	elif "ışın" in verb:
		links.append({"kind": "beam", "a": a, "b": b, "age": 0.0, "life": 0.16, "c": c, "hot": col(el, "hot"), "el": e2, "w": beam_width * 0.8})
		if kit != null: kit.play(Styles.layers(e2, "impact"), b, e2, _point_opts({"intensity": 0.6}))
	elif "parça" in verb:
		shard(a, null, 0, el, b)
	elif "durum" in verb or "alev" in verb or "atla" in verb or "bulaşma" in verb:
		# Status hop / contagion: an organic wavy arc (not lightning) in the carried element's colour.
		links.append({"kind": "arc", "a": a, "b": b, "age": 0.0, "life": 0.42, "c": c, "hot": col(el, "hot"), "el": e2,
			"jag": 0.22 * CONTACT_SCALE, "w": 0.2 * CONTACT_SCALE, "seed": rng.randi(), "pts": []})
		if kit != null: kit.play(Styles.layers(e2, "onset"), b, e2, _point_opts({"intensity": 0.8}))
	else:
		# Chain lightning in the element's own colour family (electric violet by default): strands + forks.
		var ch: Dictionary = Styles.element("electric").get("chain", {})
		links.append({"kind": "bolt", "a": a, "b": b, "age": 0.0, "life": float(ch.get("life", 0.3)), "c": col("electric"), "hot": Color(0.95, 0.92, 1.0), "el": "electric",
			"jag": 0.11 * CONTACT_SCALE, "w": 0.19 * CONTACT_SCALE, "seed": rng.randi(), "pts": [], "strands": int(ch.get("strands", 2)), "forks": int(ch.get("forks", 2))})
		if kit != null:
			kit.play(ch.get("contact", []), b, "electric", _point_opts())
			if e2 != "electric":
				kit.play(Styles.layers(e2, "onset"), b, e2, _point_opts({"intensity": 0.6}))


## Kit arcs (electric areas): a short-lived bolt between two points.
func add_bolt(a: Vector3, b: Vector3, el: String, life: float, jag: float, w: float) -> void:
	if links.size() >= MAX_LINKS: return
	links.append({"kind": "bolt", "a": a, "b": b, "age": 0.0, "life": life, "c": _pal(el, "mid"), "hot": _pal(el, "hot"), "el": _el(el),
		"jag": jag, "w": w, "seed": rng.randi(), "pts": [], "strands": 1, "forks": 1})


## Area impacts: the element's area recipe at the TRUE radius (r tiles → r × 2 world units): no square cells,
## no ring overshoot past the true radius (the shock decal's ring ends exactly at it).
func area(at: Vector3, r: float, el: String) -> void:
	if r >= 1.5 and game.get("cam_rig") != null:
		game.cam_rig.impact(0.25)
	var R := r * 2.0
	var e2 := _el(el)
	last_area = {"R": R, "el": e2, "decal_diameter": R * 2.0}
	if kit != null and kit.cosmetics:
		var pos := Vector3(at.x, kit.ground_y(at), at.z)
		kit.play(Styles.layers(e2, "area"), pos, e2, {"mode": "area", "R": R})
	elif kit == null:
		ring(at, col(el), R, 0.45)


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


## Threshold releases (overload discharge, rupture, shield break): the element's impact, louder.
func burst(at: Vector3, el: String, scale := 1.0) -> void:
	var p := at + Vector3(0, 0.45 * CONTACT_SCALE * BODY_VIEW, 0)
	if kit != null and kit.cosmetics:
		var e2 := _el(el)
		kit.play(Styles.layers(e2, "impact"), p, e2, _point_opts({"intensity": clampf(scale, 0.4, 1.6)}))
		kit.play([{"layer": "decal", "shape": "shock", "size": 2.0, "life": 0.3, "color": "core", "hdr": 1.4}], p, e2, _point_opts({"intensity": scale}))
	elif kit == null:
		enemy_particles(p, col(el, "hot"), col(el), int(14 * scale), 2.6 * scale, 0.08, 0.45)


## Damage-over-time tick (burn / poison / bleed): a small accent on the struck body, shared with the status aura.
func tick(e, el: String) -> void:
	if kit != null and kit.cosmetics and e.visible:
		var e2 := _el(el)
		var st: Dictionary = Styles.element(e2).get("status", {})
		var b := Kit.body(e.kind)
		kit.play([{"layer": "burst", "shape": st.get("shape", "glow"), "n": 2, "speed": 0.3, "life": float(st.get("life", 0.4)) * 0.8,
			"size": float(st.get("size", 0.3)), "up": float(st.get("up", 0.3)), "gravity": float(st.get("gravity", 0.0)), "color": st.get("color", "core"), "hdr": 1.5}],
			hit_point(e), e2, _target_opts(e, {"intensity": 0.7}))
	# One low-opacity, compact pulse per target, shared across status ticks; no per-enemy lights.
	if float(e.get_meta("status_pulse_until", -1.0)) <= game.now:
		e.set_meta("status_pulse_until", game.now + 0.22)
		if kit != null and kit.cosmetics:
			kit.play([{"layer": "flash", "shape": "glow", "size": 1.4, "life": 0.16, "color": "mid", "hdr": 0.9}], hit_point(e), _el(el), _target_opts(e))
		elif kit == null:
			sprite(hit_point(e), "vfx_glow", col(el), 0.045, 0.16)


## Enemy death: the cause decides the look (frozen shatters, burning turns to ash, poisoned melts, bleeding
## sprays, charged sparks out, otherwise a soft poof); the champion adds a ground shockwave.
func death(e) -> void:
	if not e.visible: return
	var cause := "poof"
	var el := "physical"
	if game.now < e.frozen_until: cause = "shatter"; el = "ice"
	elif e.has("burn"): cause = "ash"; el = "fire"
	elif e.has("poison"): cause = "melt"; el = "poison"
	elif e.has("bleed"): cause = "blood"; el = "blood"
	elif e.has("charge"): cause = "spark"; el = "electric"
	var at := hit_point(e)
	if kit != null and kit.cosmetics:
		kit.play(Styles.death(cause), at, el, _target_opts(e))
		for v in e.get_all("mana_mark"):
			if v is Dictionary and float(v.get("op", {}).get("params", {}).get("crystal", 0)) > 0:
				kit.play(Styles.death("crystal"), at, "arcane", _target_opts(e))     # crystallize: the mark pays a stone
				break
		if e.kind == "boss":
			kit.play(Styles.death("boss"), at, el, {"mode": "world"})
			if game.get("cam_rig") != null: game.cam_rig.impact(0.5)
	elif kit == null:
		enemy_particles(at, col(el, "hot"), col(el), 10, 1.6, 0.06, 0.28)


## Steam when water douses a burn.
func puff(at: Vector3, c: Color) -> void:
	if kit != null and kit.cosmetics:
		kit.play([{"layer": "soft", "shape": "mist", "n": 3, "speed": 0.3, "life": 0.6, "size": 0.9, "up": 0.6, "color": "smoke", "alpha": 0.6},
			{"layer": "burst", "shape": "drop", "n": 2, "speed": 0.4, "life": 0.3, "size": 0.25, "up": 0.4, "gravity": -3.0, "color": "core"}],
			at + Vector3(0, 0.45 * CONTACT_SCALE * BODY_VIEW, 0), "water", _point_opts())
	elif kit == null:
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
	var mat: Material = kit.energy_mat("ice", 5, 1.5) if kit != null else add_mat(Color(0.7, 0.9, 1.0), 0.35, false)
	var shell := cube(minf(0.23, Lanes.radius(e.kind) * 2.0), mat)
	shell.position = hit_point(e) - e.global_position
	e.add_child(shell)
	rec = {"node": shell, "age": 0.0, "life": INF, "kind": "shell", "e": e, "born_ms": Time.get_ticks_msec()}
	e.set_meta("ice_shell", rec)
	fx.append(rec)
	if kit != null and kit.cosmetics:
		kit.play([{"layer": "flash", "shape": "snow", "size": 1.6, "life": 0.2, "color": "hot", "hdr": 1.8},
			{"layer": "decal", "shape": "frost", "size": 2.0, "life": 0.5, "color": "mid", "hdr": 1.1}], hit_point(e), "ice", _target_opts(e))
	elif kit == null:
		enemy_particles(e.global_position + Vector3(0, 0.20 * CONTACT_SCALE, 0), Color(0.9, 0.97, 1.0), col("ice"), 6, 0.14, 0.025, 0.2, 0.3, 12.0)


func stun(e) -> void:
	if fx.size() >= MAX_COSMETICS: return
	var star := cube(0.06 * CONTACT_SCALE, add_mat(Color(1.0, 0.9, 0.5), 1.0))
	star.position = Vector3(0, 0.38 * CONTACT_SCALE * BODY_VIEW, 0)
	e.add_child(star)
	fx.append({"node": star, "age": 0.0, "life": 0.5, "kind": "spin"})
	if kit != null and kit.cosmetics:
		kit.play([{"layer": "flash", "shape": "star", "size": 1.5, "life": 0.12, "color": "#FFE08A", "hdr": 2.0}], hit_point(e), "physical", _target_opts(e))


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
	mi.material_override = kit.energy_mat("arcane", 0, 1.4) if kit != null else add_mat(col("arcane"), 0.75)
	mi.position = Vector3(0, 0.08, 0)
	mi.scale = Vector3(1, 0.05, 1)
	e.add_child(mi)
	var gem := cube(0.07 * CONTACT_SCALE, kit.energy_mat("arcane", 1, 2.0) if kit != null else add_mat(col("arcane", "hot"), 1.0))
	gem.position = Vector3(0, 0.44 * CONTACT_SCALE * BODY_VIEW, 0)
	gem.rotation_degrees = Vector3(45, 0, 45)
	e.add_child(gem)
	fx.append({"node": mi, "age": 0.0, "life": dur, "kind": "free_after"})
	fx.append({"node": gem, "age": 0.0, "life": dur, "kind": "spin"})
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers("arcane", "onset"), hit_point(e), "arcane", _target_opts(e))


func push(e) -> void:
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers("water", "push"), hit_point(e), "water", _target_opts(e))
	elif kit == null:
		enemy_particles(e.global_position + Vector3(0, 0.3 * CONTACT_SCALE, 0), Color(0.85, 0.97, 1.0), col("water"), 12, 2.2, 0.08, 0.45, -5.0, 60.0)


## Shards / fragments: a crystal (ice and elemental) or rock (physical) piece flying to its target.
func shard(from: Vector3, target, i: int, el := "ice", to := Vector3.ZERO) -> void:
	var c := col(el)
	var e2 := _el(el)
	var n: Node3D
	if kit != null:
		var mesh_name := "rock" if e2 in ["physical", "impact"] else "crystal"
		var core: MeshInstance3D = kit.take(mesh_name, kit.lit_mat(_pal(e2, "mid")) if mesh_name == "rock" else kit.energy_mat(e2, 1, 1.8))
		core.scale = Vector3.ONE * (0.09 if mesh_name == "rock" else 0.11)
		n = core
	else:
		n = cube(0.12 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
		add_child(n)
	var dest: Vector3 = hit_point(target) if target != null else (to if to != Vector3.ZERO else from + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.0)
	movers.append({"node": n, "from": from + Vector3(0, 0.4 * CONTACT_SCALE, 0), "to": dest, "target": null, "t": 0.0, "dur": 0.3,
		"lob": 0.6, "cb": Callable(), "trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": true, "style": e2, "wake_acc": 0.0, "kind": "shard", "soft_hit": true})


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
		"el": "impact", "spin": true, "shadow": shadow, "big": true, "style": "impact", "wake_acc": 0.0, "kind": "meteor"})
	if kit != null and kit.cosmetics:
		# Landing telegraph: the meteor strikes the enemy nearest its cell centre within 0.45 tiles (0.9 world units).
		var tg: Dictionary = Styles.element("impact").get("telegraph", {})
		var c := Styles.color("impact", str(tg.get("color", "core")))
		kit.ground.decal(kit.time, Vector3(at.x, kit.ground_y(at), at.z), 0.0, 1.8, maxf(delay, 0.05), Kit.GROUND_ADD.telegraph, kit.rng.randf(), Color(c.r, c.g, c.b, float(tg.get("hdr", 1.2))))


func mini_meteor(at: Vector3) -> void:
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers("impact", "area"), Vector3(at.x, kit.ground_y(at), at.z), "impact", {"mode": "area", "R": 0.45, "intensity": 0.7})
	elif kit == null:
		enemy_particles(at + Vector3(0, 0.3 * CONTACT_SCALE, 0), col("lava", "hot"), col("impact"), 10, 2.4, 0.09, 0.45)
		flash(at, col("impact"), 0.45, 0.35)


func _summon_el(rel: String) -> String:
	if rel.contains("volcano"): return "lava"
	if rel.contains("golem"): return "physical"
	if rel.contains("hive") or rel.contains("bug"): return "physical"
	return "arcane"


func _summon_glow(rel: String) -> Color:
	var rid := "golem" if rel.contains("golem") else ("volcano" if rel.contains("volcano") else ("hive" if rel.contains("hive") or rel.contains("bug") else "mana"))
	if game != null and game.has_method("rune_colors"):
		return Color(str(game.rune_colors(rid).glow))
	return Color.WHITE


func summon(rel: String, pos: Vector3, sc: float, owner := -1) -> Node3D:
	var n := GLB.instance(rel)
	n.add_to_group("summons")
	n.set_meta("summon_owner", owner)
	var base := Vector3.ONE * sc * CONTACT_SCALE * SUMMON_VIEW_SCALE * (GOLEM_VIEW_SCALE if rel.contains("golem") else 1.0)
	n.set_meta("base_scale", base)          # punch() bu tabana döner; ara ölçek asla taban olmaz
	n.set_meta("vfx_rel", rel)
	n.position = pos
	n.scale = Vector3.ONE * 0.01
	add_child(n)
	var tw := create_tween()
	n.set_meta("grow_tween", tw)
	tw.tween_property(n, "scale", base, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if kit != null and kit.cosmetics:
		if rel.contains("bug"):
			kit.play([{"layer": "burst", "shape": "glow", "n": 3, "speed": 0.4, "life": 0.35, "size": 0.05, "up": 0.3, "color": "glow", "hdr": 1.3, "world": true}], pos, "physical", {"mode": "world", "glow": _summon_glow(rel)})
		else:
			kit.play(Styles.event("summon"), pos, _summon_el(rel), {"mode": "world", "glow": _summon_glow(rel)})
	elif kit == null:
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
		if kit != null and kit.cosmetics:
			kit.play(Styles.event("golem_hurt"), n.global_position + Vector3(0, 0.45, 0), "physical", {"mode": "world"})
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
	if kit != null and kit.cosmetics and n.is_inside_tree():
		var rel := str(n.get_meta("vfx_rel", ""))
		if not rel.contains("bug"):
			kit.play(Styles.event("unsummon"), n.global_position + Vector3(0, 0.2, 0), _summon_el(rel), {"mode": "world", "glow": _summon_glow(rel)})
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(n.queue_free)


func eruption(at: Vector3) -> void:
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers("lava", "eruption"), at + Vector3(0, 0.75, 0), "lava", {"mode": "world"})
	elif kit == null:
		enemy_particles(at + Vector3(0, 1.0, 0), col("lava", "hot"), Color(0.3, 0.25, 0.25), 12, 2.4, 0.12, 0.7, -3.0, 25.0)


func lava_blob(from: Vector3, target, flight: float, cb: Callable) -> void:
	var blob := GLB.instance("summons/lava_blob.glb")
	blob.scale = Vector3.ONE * 0.6 * CONTACT_SCALE
	add_child(blob)
	movers.append({"node": blob, "from": from, "target": target, "to": hit_point(target),
		"t": 0.0, "dur": flight, "lob": 1.6, "cb": cb, "trail": [], "c": col("lava"), "hot": col("lava", "hot"),
		"el": "lava", "spin": true, "style": "lava", "wake_acc": 0.0, "kind": "blob"})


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
	if kit != null and kit.cosmetics and n.is_inside_tree():
		var fwd := Vector3(cos(n.rotation.y), 0, -sin(n.rotation.y))
		kit.play(Styles.event("punch"), n.global_position + fwd * 0.35 + Vector3(0, 0.3, 0), "physical", {"mode": "world"})


func focus(e) -> void:
	var m := cube(0.14 * CONTACT_SCALE, kit.energy_mat("blood", 1, 2.0) if kit != null else add_mat(Color(1.0, 0.35, 0.3), 1.0))
	m.position = Vector3(0, 1.15 * CONTACT_SCALE * BODY_VIEW, 0)
	m.rotation_degrees = Vector3(45, 0, 45)
	e.add_child(m)
	fx.append({"node": m, "age": 0.0, "life": 2.5, "kind": "spin"})
	if kit != null:
		# Target reticle under the focused enemy: a turning dashed ring inside the drawn body.
		var ret: MeshInstance3D = kit.take("plane", kit.aura_mat(Color(1.0, 0.4, 0.32), 1.2, 8.0, 0.0))
		kit.remove_child(ret)
		e.add_child(ret)
		ret.position = Vector3(0, 0.04, 0)
		# Plane corners must stay inside the body bound too (the drawn ring is round, its quad is not).
		var d := (Kit.aura_limit(e.kind) - 0.005) / 0.7072
		ret.scale = Vector3(d, d, d)
		fx.append({"node": ret, "age": 0.0, "life": 2.5, "kind": "free_after"})


## Ground fields fill exactly one grid cell (mechanics); the picture is an organic glowing blob inside it
## (shaders/field_blob.gdshader), plus element ambience from the VFX monitor (embers, lava bubbles, smoke).
## Kept dim enough that enemies standing on it stay readable (user, 2026-11-02).
func field_start(f: Dictionary) -> void:
	var c: Color = {"fire_trail": col("fire"), "fire_field": col("fire"), "lava_pool": col("lava"), "crater": Color(0.45, 0.32, 0.22)}.get(f.kind, col("arcane"))
	var cell := Vector2i(roundi(f.pos.x), roundi(-f.pos.y))
	var y: float = game.cell_height(cell) + 0.05
	var root := Node3D.new()
	root.position = Vector3(cell.x * 2.0, y, -cell.y * 2.0)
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
		if kit != null and kit.cosmetics:
			var e2 := _el_of(f.kind)
			kit.play([{"layer": "burst", "shape": "ember", "n": 5, "speed": 0.4, "life": 0.5, "size": 0.08, "up": 0.6, "color": "core", "world": true},
				{"layer": "decal", "shape": "flash", "size": 1.6, "life": 0.3, "color": "mid", "hdr": 0.9, "world": true}], root.position + Vector3(0, 0.05, 0), "fire" if e2 == "fire" else "lava", {"mode": "world"})
		elif kit == null:
			enemy_particles(root.position + Vector3(0, 0.1, 0), col(_el_of(f.kind), "hot"), c, 6, 0.8, 0.07, 0.6, 1.5, 25.0)


func _el_of(kind: String) -> String:
	return {"fire_trail": "fire", "fire_field": "fire", "lava_pool": "lava", "crater": "impact"}.get(kind, "arcane")


func field_end(f: Dictionary) -> void:
	var id := int(f.get("fid", -1))
	if field_nodes.has(id):
		var n: Node3D = field_nodes[id].node
		var fk := str(field_nodes[id].f.get("kind", ""))
		field_nodes.erase(id)
		if is_instance_valid(n):
			if kit != null and kit.cosmetics and fk in ["fire_trail", "fire_field", "lava_pool"]:
				kit.mote(n.position + Vector3(0, 0.12, 0), Vector3(0, 0.3, 0), Vector3.ZERO, 0.9, 0.5, "smoke", _pal(_el_of(fk), "smoke"), 0.35, true, 0.0, 0.02, 1.6)
			n.queue_free()


## Damage numbers, plus the composition accent: every real damage instance (hits, grafted payloads, chained hops,
## area members, ticks) gets one small element accent on the struck body, merged per enemy + element inside a short
## window; its intensity follows the damage share of the enemy's HP, so deep/weak grafts stay quiet by themselves.
func damage_number(e, amount: float, el: String) -> void:
	if kit != null and kit.cosmetics and is_instance_valid(e) and e.visible:
		_accent(e, amount, el)
	if not game.settings.get("numbers", true):
		return
	var k: int = e.eid
	if not numbers.has(k):
		numbers[k] = {"amount": 0.0, "el": el, "t": 0.0, "e": e}
	numbers[k].amount += amount
	numbers[k].el = el


func _accent(e, amount: float, el: String) -> void:
	var key := "%d|%s" % [e.eid, el]
	var window: float = float(Styles.budget().get("merge_window_s", 0.09))
	if kit.time - float(_accents.get(key, -INF)) < window:
		return
	_accents[key] = kit.time
	if _accents.size() > 4096:
		for k2 in _accents.keys():
			if kit.time - float(_accents[k2]) > 1.0: _accents.erase(k2)
	if el == "shield":
		monitor.shield_hit(e)
		return
	var e2 := _el(el)
	var share := clampf(amount / maxf(float(e.max_hp), 1.0) * 5.0, 0.2, 1.0)
	var L: Array = Styles.layers(e2, "impact")
	if L.is_empty():
		return
	kit.play([L[0]] + ([L[2]] if L.size() > 2 else []), hit_point(e), e2, _target_opts(e, {"intensity": 0.45 + 0.5 * share}))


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
	var kit_busy: bool = kit != null and (kit.busy() or (monitor != null and monitor.active() and not game.enemies.is_empty()) or not field_nodes.is_empty())
	# No timers or callbacks exist without records; retain the last ribbon clear.
	if not kit_busy and movers.is_empty() and links.is_empty() and fx.is_empty() and numbers.is_empty() and floaters.is_empty() and field_nodes.is_empty() and link_mesh.get_surface_count() == 0 and ribbon_mesh.get_surface_count() == 0:
		if kit != null: _sync_quality()
		return
	var sdt: float = dt * game.time_mult()   # world VFX follow the simulation speed (paused -> frozen)
	if kit != null:
		_sync_quality()
		kit.step(sdt)
		if monitor != null and sdt > 0.0:
			monitor.step(sdt)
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


func _orient(n: Node3D, dir: Vector3) -> void:
	if dir.length_squared() < 1e-8:
		return
	var z := -dir.normalized()
	var x := Vector3.UP.cross(z)
	if x.length_squared() < 1e-6:
		x = Vector3.RIGHT
	x = x.normalized()
	var y := z.cross(x).normalized()
	n.basis = Basis(x, y, z).scaled(n.basis.get_scale())


func _update_movers(dt: float) -> void:
	for m in movers.duplicate():
		m.t += dt
		if m.target != null and is_instance_valid(m.target) and m.target.alive:
			m.to = hit_point(m.target)
		var u := clampf(m.t / m.dur, 0.0, 1.0)
		var p: Vector3 = m.from.lerp(m.to, u)
		p.y += sin(u * PI) * m.lob
		# Arcane bolts corkscrew around their true path (view only; the end point and time are unchanged).
		var spiral: float = float(m.get("spiral", 0.0))
		if spiral > 0.0:
			var fwd: Vector3 = (m.to - m.from).normalized()
			var side := fwd.cross(Vector3.UP).normalized()
			if side.length_squared() > 0.0:
				p += (side * cos(u * 18.0) + Vector3.UP * sin(u * 18.0)) * spiral * sin(u * PI)
		var n: Node3D = m.node
		var prev: Vector3 = m.trail.back() if not m.trail.is_empty() else m.from
		if is_instance_valid(n):
			n.position = p
			if m.has("style") and n.has_meta("kit_pool"):
				_orient(n, p - prev)
				if m.spin:
					n.rotate_object_local(Vector3.FORWARD, dt * 9.0)
				if not m.has("orbits"):
					m["orbits"] = n.get_children().filter(func(ch): return ch.has_meta("orbit"))
				for ch in m.orbits:
					var a: float = float(ch.get_meta("orbit")) + m.t * 11.0
					var r: float = float(ch.get_meta("orbit_r"))
					ch.position = Vector3(cos(a) * r, sin(a) * r, 0.0)
			elif m.spin:
				n.rotation += Vector3(7, 9, 5) * dt
		m.trail.append(p)
		if m.trail.size() > 14:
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
		_wake(m, p, prev, dt)
		if u >= 1.0:
			movers.erase(m)
			if is_instance_valid(n):
				_release_head(n)
			if m.has("shadow"):
				m.shadow.queue_free()
			_arrive(m)
			if m.cb.is_valid():
				m.cb.call()


## Particle wake left behind a flying piece (embers, snow, bubbles, droplets, glyphs, dust, crackle).
## Everything that depends only on the style (colour, envelope bound, scale) is computed once per style.
var _wake_cache: Dictionary = {}

func _wake_style(style: String, big: bool) -> Dictionary:
	var key := style + ("|big" if big else "")
	if _wake_cache.has(key):
		return _wake_cache[key]
	var w: Dictionary = Styles.element(style).get("wake", {})
	var ws := {"ok": not w.is_empty()}
	if not w.is_empty():
		var size: float = float(w.get("size", 0.06)) * (2.2 if big else 1.0)
		var life0: float = float(w.get("life", 0.4))
		var drag: float = float(w.get("drag", 0.0))
		var grav: float = float(w.get("gravity", 0.0))
		var spd: float = float(w.get("spread", 0.2)) * float(w.get("speed", 1.0)) * sqrt(3.0)
		var k := 1.0
		var ext := 0.0
		if not big:
			# Every wake mote is a local cosmetic: its whole flight + half its size stays inside the smallest drawn body.
			var env := Kit.envelope(spd, float(w.get("up", 0.0)), grav, drag, life0 * 1.1) + float(w.get("wobble", 0.0))
			var room := maxf(0.0, Kit.limit("fast") - size * 1.2 * 0.5)
			if env > room and env > 0.0: k = room / env
			ext = env * k + size * 1.2 * 0.5
		var soft_w: bool = bool(w.get("soft", false))
		ws.merge({"rate": float(w.get("per_s", 10.0)), "c": Styles.color(style, str(w.get("color", "core"))), "size": size, "life": life0,
			"drag": drag, "grav": grav * k, "k": k, "ext": ext, "spread": float(w.get("spread", 0.2)) * float(w.get("speed", 1.0)) * k,
			"up": float(w.get("up", 0.0)) * k, "wob": float(w.get("wobble", 0.0)) * k, "shape": str(w.get("shape", "glow")),
			"hdr": float(w.get("hdr", 1.5)) if not soft_w else float(w.get("alpha", 0.5)), "soft": soft_w, "end": 0.3 if not soft_w else 1.0})
	_wake_cache[key] = ws
	return ws


func _wake(m: Dictionary, p: Vector3, prev: Vector3, dt: float) -> void:
	if kit == null or not kit.cosmetics or dt <= 0.0 or not m.has("style"):
		return
	var big: bool = m.get("big", false)
	var ws := _wake_style(str(m.style), big)
	if not ws.ok:
		return
	var rate: float = float(ws.rate) * float(kit.q.get("wake", 1.0)) * kit.lod * (1.0 + 0.15 * float(int(m.get("grade", 1)) - 1))
	if big: rate *= 2.5
	m.wake_acc = minf(float(m.wake_acc) + rate * dt, 12.0)      # a long step never floods the batch
	if m.wake_acc < 1.0:
		return
	if not big:
		kit.extent = maxf(kit.extent, float(ws.ext))
	var sp: float = ws.spread
	while m.wake_acc >= 1.0:
		m.wake_acc -= 1.0
		var r := kit.rng
		var v := Vector3(r.randf_range(-sp, sp), r.randf_range(-sp, sp) + float(ws.up), r.randf_range(-sp, sp))
		kit.mote(prev.lerp(p, r.randf()), v, Vector3(0, ws.grav, 0), float(ws.life) * r.randf_range(0.7, 1.1), float(ws.size) * r.randf_range(0.7, 1.2),
			ws.shape, ws.c, ws.hdr, ws.soft, ws.drag, ws.wob, ws.end)


## Arrival: the element's impact recipe on the struck body (or the landing point for meteors / blobs).
func _arrive(m: Dictionary) -> void:
	if kit == null:
		var big: bool = m.get("big", false)
		enemy_particles(m.to, m.hot, m.c, 22 if big else 9, 3.6 if big else 2.0, 0.1 if big else 0.07, 0.55 if big else 0.35)
		flash(m.to, m.hot, 0.9 if big else 0.32, 0.16)
		return
	if not kit.cosmetics:
		return
	var e2 := str(m.get("style", _el(str(m.el))))
	var dir: Vector3 = (m.to - m.from).normalized()
	match str(m.get("kind", "projectile")):
		"meteor":
			var pos := Vector3(m.to.x, kit.ground_y(m.to), m.to.z)
			kit.play(Styles.layers("impact", "area"), pos, "impact", {"mode": "area", "R": 0.9})
		"blob":
			kit.play(Styles.layers("lava", "impact"), m.to, "lava", _target_opts(m.target if m.target != null and is_instance_valid(m.target) else null, {"dir": dir}))
		_:
			var tgt = m.target if m.target != null and is_instance_valid(m.target) else null
			var inten := 0.65 if m.get("soft_hit", false) else (0.9 + 0.08 * float(int(m.get("grade", 1)) - 1))
			kit.play(Styles.layers(e2, "impact"), m.to, e2, _target_opts(tgt, {"dir": dir * 0.6, "intensity": inten}) if tgt != null else _point_opts({"dir": dir * 0.6, "intensity": inten}))
			if tgt != null:
				_accents["%d|%s" % [tgt.eid, str(m.el)]] = kit.time     # the impact already shows this hit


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
							if kit != null and kit.cosmetics:
								kit.play([{"layer": "burst", "shape": "shard", "n": 4, "speed": 0.6, "life": 0.35, "size": 0.3, "up": 0.3, "gravity": -4.0, "color": "core"},
									{"layer": "burst", "shape": "snow", "n": 2, "speed": 0.3, "life": 0.4, "size": 0.25, "color": "hot"}], hit_point(e), "ice", _target_opts(e))
							elif kit == null:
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
			"free_after":
				if n is GeometryInstance3D and n.has_meta("kit_pool"):
					(n as GeometryInstance3D).set_instance_shader_parameter("fade", 1.0 - smoothstep(0.75, 1.0, t))
		if f.age >= f.life:
			fx.erase(f)
			_release_fx(f)


func _draw_links(dt: float) -> void:
	link_mesh.clear_surfaces()
	_rb.clear()
	var crowded_trails := movers.size() > 40
	for m in movers:
		if m.trail.size() > 1:
			var st: Dictionary = Styles.element(str(m.get("style", _el(str(m.el)))))
			var mode: int = int(st.get("trail_mode", 0))
			var big: bool = m.get("big", false)
			var wd: float = trail_width if not big else 0.25 * CONTACT_SCALE
			if kit != null:
				var e2 := str(m.get("style", _el(str(m.el))))
				_strip(m.trail, wd, Styles.color(e2, "body"), 0.85, mode, true, 1.0, true)
				if crowded_trails:          # controlled degrade: > 40 trails keep only their body strip
					continue
				_strip(m.trail, wd * 0.45, Styles.color(e2, "core"), 0.9, mode, true, 1.6)
			else:
				_strip(m.trail, wd, m.c, 0.6, -1, true)
				_strip(m.trail, (0.08 if not big else 0.16) * CONTACT_SCALE, m.hot, 0.95, -2, true)
	for l in links.duplicate():
		l.age += dt
		var t: float = l.age / l.life
		var env: float = (1.0 - smoothstep(0.5, 1.0, t)) * smoothstep(0.0, 0.08, t + 0.02)
		var mode := 0
		if kit != null:
			mode = int(Styles.element(str(l.get("el", "arcane"))).get("trail_mode", 0))
		if l.kind == "beam":
			var pts := [l.a, l.b]
			var w: float = float(l.get("w", beam_width))
			if kit != null:
				_strip(pts, w, Styles.color(str(l.el), "body"), 0.8 * env, 9, false, 1.0, true)
				_strip(pts, w * 0.4, l.hot, env, 9, false, 2.0)
			else:
				_strip(pts, w, l.c, 0.55 * env, -1, false, 1.5)
				_strip(pts, w * 0.32, l.hot, env, -2, false, 2.2)
		else:
			if l.pts.is_empty() or int(l.age * 18.0) != l.get("frame", -1):
				l.frame = int(l.age * 18.0)
				var r := RandomNumberGenerator.new()
				r.seed = l.seed + l.frame
				if l.kind == "arc":
					l.pts = _wave(l.a, l.b, l.age)
				else:
					l.pts = _displace(l.a, l.b, 4, l.jag, r)
					l.extra = []
					for s in maxi(0, int(l.get("strands", 1)) - 1):
						l.extra.append(_displace(l.a, l.b, 4, l.jag * 0.8, r))
					for k in int(l.get("forks", 0)):
						if l.pts.size() > 6:
							var i0 := r.randi_range(2, l.pts.size() - 4)
							var base: Vector3 = l.pts[i0]
							var tip: Vector3 = l.pts[mini(i0 + 3, l.pts.size() - 1)]
							l.extra.append(_displace(base, base.lerp(tip, 0.9) + _jag_side(l.a, l.b, r) * arc_amplitude(l.a, l.b, l.jag) * 0.6, 2, l.jag * 0.5, r))
			if kit == null:
				_strip(l.pts, l.w, l.c, 0.5 * env, -1, false, 1.6)
				_strip(l.pts, l.w * 0.25, l.hot, env, -2, false, 2.4)
			elif l.kind == "arc":
				var am := 4 if str(l.el) == "poison" else mode
				_strip(l.pts, l.w, Styles.color(str(l.el), "body"), 0.85 * env, am, false, 1.0, true)
				_strip(l.pts, l.w * 0.35, Styles.color(str(l.el), "core"), 0.9 * env, am, false, 1.5)
			else:
				env *= 0.75 + 0.25 * sin(l.age * 90.0)
				var bc := Styles.color(str(l.el), "body")
				_strip(l.pts, l.w, bc, 0.9 * env, 3, false, 1.0, true)
				_strip(l.pts, l.w * 0.3, l.hot, env, 3, false, 2.4)
				for ex in l.get("extra", []):
					_strip(ex, l.w * 0.5, bc, 0.7 * env, 3, false, 1.0, true)
					_strip(ex, l.w * 0.15, l.hot, 0.8 * env, 3, false, 1.8)
		if t >= 1.0:
			links.erase(l)
	_flush_ribbons()


func _flush_ribbons() -> void:
	ribbon_mesh.clear_surfaces()
	for mat in _rb:
		var b: Array = _rb[mat]
		if (b[3] as PackedInt32Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = b[0]
		arr[Mesh.ARRAY_COLOR] = b[1]
		arr[Mesh.ARRAY_TEX_UV] = b[2]
		arr[Mesh.ARRAY_INDEX] = b[3]
		ribbon_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		ribbon_mesh.surface_set_material(ribbon_mesh.get_surface_count() - 1, mat)
	_rb.clear()


func _jag_side(a: Vector3, b: Vector3, r: RandomNumberGenerator) -> Vector3:
	var dir := (b - a).normalized()
	var s1 := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	return s1 * (1.0 if r.randf() < 0.5 else -1.0)


## Organic status arc (contagion / status hop): a lifted sine curve, bounded sideways like the bolts.
func _wave(a: Vector3, b: Vector3, age: float) -> Array:
	var pts := []
	var dir := (b - a)
	var side := dir.normalized().cross(Vector3.UP).normalized()
	var amp := minf(ARC_JAG_MAX, dir.length() * 0.05)
	for i in 13:
		var f := float(i) / 12.0
		var p := a.lerp(b, f)
		p += side * sin(f * TAU * 1.5 + age * 9.0) * amp * sin(f * PI)
		p.y += sin(f * PI) * minf(0.09, dir.length() * 0.05)
		pts.append(p)
	return pts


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


## Camera-facing strip with UVs (x along tail→head, y across). mode >= 0: shaders/vfx/vfx_ribbon.gdshader mode;
## -1 / -2: the legacy vertex-colour material (soft / additive core) when no kit exists.
func _strip(pts: Array, width: float, c: Color, alpha: float, mode, taper: bool, hdr := 1.6, mix_body := false) -> void:
	var n := pts.size()
	if n < 2 or alpha <= 0.01:
		return
	var view := -cam.global_transform.basis.z
	var mat: Material
	if typeof(mode) == TYPE_BOOL:
		mat = ribbon_mat(mode, 1.6 if mode else 1.0)
	elif int(mode) < 0 or kit == null:
		mat = ribbon_mat(int(mode) == -2, 1.6 if int(mode) == -2 else 1.0)
	else:
		mat = kit.ribbon_mat(int(mode), hdr, mix_body)
		if not _rb.has(mat):
			_rb[mat] = [PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
		var b: Array = _rb[mat]
		var vv: PackedVector3Array = b[0]
		var cv: PackedColorArray = b[1]
		var uv: PackedVector2Array = b[2]
		var ix: PackedInt32Array = b[3]
		var base := vv.size()
		for i in n:
			var f := float(i) / float(n - 1)
			var d: Vector3 = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
			if d.length_squared() < 1e-8:
				d = Vector3.RIGHT
			var w := width * (f if taper else minf(1.0, minf(f, 1.0 - f) * 8.0 + 0.3))
			var side := d.cross(view).normalized() * w
			var cc := c
			cc.a = alpha * (f if taper else 1.0)
			vv.append(pts[i] - side); vv.append(pts[i] + side)
			cv.append(cc); cv.append(cc)
			uv.append(Vector2(f, 0.0)); uv.append(Vector2(f, 1.0))
			if i > 0:
				var k := base + (i - 1) * 2
				ix.append(k); ix.append(k + 1); ix.append(k + 2)
				ix.append(k + 1); ix.append(k + 3); ix.append(k + 2)
		b[0] = vv; b[1] = cv; b[2] = uv; b[3] = ix
		return
	link_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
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
		link_mesh.surface_set_uv(Vector2(f, 0.0))
		link_mesh.surface_add_vertex(pts[i] - side)
		link_mesh.surface_set_color(cc)
		link_mesh.surface_set_uv(Vector2(f, 1.0))
		link_mesh.surface_add_vertex(pts[i] + side)
	link_mesh.surface_end()
