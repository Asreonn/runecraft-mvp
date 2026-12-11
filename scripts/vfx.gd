extends Node3D
const PerfS := preload("res://scripts/perf_sections.gd")
## Combat VFX facade (docs/VFX_ARCHITECTURE.md). Every combat/tower/summon call site keeps this exact API;
## the look is produced by the VFX kit (scripts/vfx/vfx_kit.gd: pooled GPU particle/decal batches, element
## materials, mesh effects, quality + budget) and data/vfx_styles_v1.json (per-element layer recipes).
## Ongoing states (statuses, shields, auras, support pulses, spawns, castle hits, tower charge, traps, field
## ambience) are observed read-only by scripts/vfx/vfx_monitor.gd, so combat code needs no VFX hooks.
## Gameplay contract: since refactor L4 (30 Nov) towers, bodies and Legion deliver bolts, blobs and meteors from
## `combat.schedule` and pass an empty callback here; a mover callback, when a caller still passes one, is delivered
## exactly once at its authored flight time and cosmetic admission limits never drop, delay or duplicate it.
## Colours come from the element palette. Chain/hop visuals follow the HOST carrier verb.
## R9 (REVIEW_8-5): _make_head flies the element's native Binbun head scene + looping toon card; _beam_body /
## _chain_body stretch bb_base_beam (beam_length) and bb_zap_lightning_01 over the link while the ribbon keeps its
## core line; _lava_blob_node wraps the small molten GLB in an unscaled root with a >= 0.25 native head; mark() is a
## turning rune sigil at the true radius; stun() is one pack star accent (no procedural cube, no palette literal).

const RuneModes := preload("res://scripts/rune_modes.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Monitor := preload("res://scripts/vfx/vfx_monitor.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const EnemyFX := preload("res://scripts/vfx/enemy_fx.gd")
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
# Legacy fallback only; kit recipes use the zoom-24 visual envelope.
const BURST_SCALE := 0.06
const beam_width := 0.5 * CONTACT_SCALE     # VFX critic r11: >= ~40% of an enemy body
const trail_width := 0.34 * CONTACT_SCALE
## Zoom-24 projectile ribbon tail: 1.0 world unit, with the measured minimum of 0.8.
const TRAIL_LENGTH := 1.0
# Cosmetic admission only. Movers and their gameplay callbacks are never dropped.
const MAX_EMITTERS := 32
const MAX_PARTICLES := 24
const MAX_COSMETICS := 192
const MAX_POOL := 64
const MAX_LINKS := 96
const MAX_FLOATERS := 64
## Lightning/arc lateral jag bound (world units) for the first subdivision; later levels halve (×0.52).
const ARC_JAG_MAX := 0.18     # 22 Nov VFX critic: angular zigzags within the AN10 body bound (vfx_sizes link_chain); was 0.05

static func hit_height(e) -> float:
	var b := EnemyScript.bounds_of(e)
	return lerpf(b.x, b.y, 0.52)


static func hit_point(e) -> Vector3:
	return e.global_position + Vector3(0, hit_height(e), 0)

const GLB := preload("res://scripts/glb.gd")
const CrowdBatch := preload("res://scripts/vfx/crowd_batch.gd")
const EnemyBatch := preload("res://scripts/vfx/enemy_batch.gd")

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
var _placement_kit
var fx: Array = []              # timed nodes {node, age, life, kind}
var numbers: Dictionary = {}    # enemy id -> {amount, el, t}
var floaters: Array = []
var field_nodes: Dictionary = {}
var rng := RandomNumberGenerator.new()
var kit: Kit
var monitor: Monitor
var enemy_fx: EnemyFX
var _crowd: CrowdBatch
var _enemy_batch: EnemyBatch
var enemy_batch_enabled := true
var _mesh_pool: Dictionary = {"sprite": [], "pop": []}
var _particle_pool: Array[CPUParticles3D] = []
var _emitter_count := 0
var _accents: Dictionary = {}   # "eid|element" -> sim time of the last hit accent (merge window)
var _quality_seen := ""
## Last area impact drawn (tests, showcase): true radius in world units and the decal diameter used.
var last_area: Dictionary = {}
var last_family: Dictionary = {}
var last_link: Dictionary = {}
var last_arrival: Dictionary = {}
var last_death: Dictionary = {}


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
	get_tree().process_frame.connect(_advance_placement_effects)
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
	enemy_fx = EnemyFX.new()
	enemy_fx.setup(self, kit, g)
	monitor = Monitor.new(self, kit, g)
	_sync_quality()


## Quality preset (low / medium / high / ultra; "off" disables cosmetics). Mechanics never depend on it.
func set_quality(name: String) -> void:
	_quality_seen = name
	if kit != null:
		if name == "off":
			_cosmetics_off()
			kit.cosmetics = false
		else:
			kit.set_quality(name)
			if _placement_kit != null:
				_placement_kit.set_quality(name)


## Cosmetic master switch (tests switch it on under the headless renderer; "off" keeps every mover/callback).
## R12 (REVIEW_11-6): closing the front also strips the status skin/glyph/halo from every carrier
## and releases the status loops, so nothing painted can outlive a status that ends while closed.
func set_cosmetics(on: bool) -> void:
	if kit != null:
		if not on:
			_cosmetics_off()
		kit.cosmetics = on


func _cosmetics_off() -> void:
	if enemy_fx != null:
		enemy_fx.clear()
	if monitor != null:
		monitor.cosmetics_off()
	if _placement_kit != null:
		_placement_kit.clear_all()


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
		if _placement_kit != null:
			_placement_kit.set_quality(want)


func stats() -> Dictionary:
	var out := {"movers": movers.size(), "links": links.size(), "fx": fx.size(), "fields": field_nodes.size()}
	if kit != null:
		out.merge(kit.stats())
	if monitor != null:
		out["status_emits"] = monitor.status_emits
	if enemy_fx != null:
		out["enemy_fx"] = enemy_fx.stats()
	return out


## Enemy V3 display-only cues. These wrappers keep mechanics independent from VFXKit internals.
func enemy_aura(e: Node3D, status: String, radius_tiles: float = -1.0) -> bool:
	return enemy_fx.enemy_aura(e, status, radius_tiles)


func enemy_aura_stop(e: Node3D) -> void:
	enemy_fx.enemy_aura_stop(e)


func aura_mark(e: Node3D, status: String, on: bool) -> bool:
	return enemy_fx.aura_mark(e, status, on)


func zone(at: Vector3, zone_type: String, radius_tiles: float, dur: float) -> bool:
	return enemy_fx.zone(at, zone_type, radius_tiles, dur)


func portal_pair(a: Vector3, b: Vector3, dur: float) -> int:
	return enemy_fx.portal_pair(a, b, dur)


func portal_jump(e: Node3D, a: Vector3, b: Vector3) -> void:
	enemy_fx.portal_jump(e, a, b)


func tower_stop(tower: Node3D, dur: float) -> bool:
	return enemy_fx.tower_stop(tower, dur)


func tower_slow(tower: Node3D, on: bool) -> bool:
	return enemy_fx.tower_slow(tower, on)


func cast_pose(e: Node3D, dur: float) -> bool:
	return enemy_fx.cast_pose(e, dur)


func raise(at: Vector3) -> void:
	enemy_fx.raise_at(at)


func split_burst(at: Vector3, size: float) -> void:
	enemy_fx.split_burst(at, size)


func first_hit_curl(e: Node3D) -> void:
	enemy_fx.first_hit_curl(e)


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
func particles(at: Vector3, c1: Color, c2: Color, amount := 16, vel := 2.2, size := 0.08, life := 0.5, gravity := -5.0, spread := 180.0, dir := Vector3.UP, real_time := false) -> void:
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
	e.process_mode = Node.PROCESS_MODE_ALWAYS if real_time else Node.PROCESS_MODE_INHERIT
	e.speed_scale = 1.0 / maxf(Engine.time_scale, 0.0001) if real_time else maxf(game.time_mult(), 0.0001)
	e.restart()
	e.emitting = true
	_emitter_count += 1
	fx.append({"node": e, "age": 0.0, "life": life + 0.2, "kind": "free", "real_time": real_time})


## Local enemy-contact cosmetics through the legacy emitter, bounded by the smallest drawn body + margin.
func enemy_particles(at: Vector3, c1: Color, c2: Color, amount := 16, vel := 2.2, size := 0.08, life := 0.5, gravity := -5.0, spread := 180.0, dir := Vector3.UP) -> void:
	var grain := maxf(0.012, size * CONTACT_SCALE)
	var speed := vel * (CONTACT_SCALE if vel <= 0.2 else BURST_SCALE)
	var envelope := Kit.limit("fast")
	speed = minf(speed, maxf(0.0, envelope - grain * sqrt(3.0) * 0.5) / life)
	particles(at, c1, c2, amount, speed, grain, life, gravity * BURST_SCALE, spread, dir)

static func arc_amplitude(a: Vector3, b: Vector3, jag: float) -> float:
	return minf(jag * a.distance_to(b), ARC_JAG_MAX)

## Data-driven one-shot event (data/vfx_styles_v1.json events.<name>, world units): tower build, rune socket /
## combine / unsocket… Returns false when the kit is off so the caller can draw its legacy fallback.
func event(name: String, at: Vector3, el := "arcane", o := {}) -> bool:
	if name == "castle_leak" and monitor != null:
		monitor.observe_castle()
	var cue: String = {"tower_build": "tower.build", "tower_sell": "tower.sell", "rune_socket": "tower.rune_socket", "rune_unsocket": "tower.rune_unsocket", "camp_collapse": "world.camp_collapse", "camp_cleared": "world.camp_cleared"}.get(name, "")
	if cue != "":
		game.audio.play(cue, at)
	if kit == null or not kit.cosmetics:
		return false
	if name in ["route_gather", "route_stream"] and monitor != null:
		monitor.route_event(name, at, el)
		return true
	var oo := {"mode": "world"}
	oo.merge(o, true)
	if name in ["rune_socket", "rune_unsocket"] and not oo.has("socket_y"):
		# Presentation context only. Existing gameplay calls identify the tower by
		# its local origin; tools may supply the tower or an explicit socket height.
		var tower = oo.get("tower")
		if tower == null and game != null:
			for candidate in game.towers:
				if is_instance_valid(candidate) and candidate.position.is_equal_approx(at):
					tower = candidate
					break
		oo["socket_y"] = tower.orbit.position.y if is_instance_valid(tower) and is_instance_valid(tower.orbit) else Monitor.TowerScript.RUNE_Y
	var clock = kit
	if name in ["tower_build", "tower_sell", "rune_socket", "rune_unsocket", "rune_combine"]:
		if _placement_kit == null:
			_placement_kit = Kit.new()
			_placement_kit.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(_placement_kit)
			_placement_kit.setup(self, game, kit)
			_placement_kit.name = "PlacementFx"
			_placement_kit.set_quality(kit.quality)
		_placement_kit.cosmetics = true
		clock = _placement_kit
	clock.play(Styles.event(name), at, el, oo)
	return true


## Expanding ground ring: Penpot sprite (rcui / vfx_ring) lying flat on the ground (build / socket / scout UI cues).
func ring(at: Vector3, c: Color, radius: float, life := 0.45, real_time := false) -> void:
	sprite(Vector3(at.x, at.y + 0.08, at.z), "vfx_ring", c, radius * 2.0, life, 0.0, true, real_time)


## Compatibility flash: a neutral physical pack impact. Elemental runtime contacts use their own impact recipe.
## Preserve the global RNG draw because seeded replay tools include this API.
func flash(at: Vector3, c: Color, size := 0.5, life := 0.14) -> void:
	# Preserve the facade's seeded RNG consumption; the rendered flash is a pack
	# impact now, with the carried palette rather than a white cube/glow stack.
	randf()
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers("physical", "impact"), at, "physical", _point_opts())



static var _sprite_tex: Dictionary = {}


func _vfx_tex(name: String) -> Texture2D:
	if not _sprite_tex.has(name):
		_sprite_tex[name] = load("res://ui/skin.gd").tex(name)
	return _sprite_tex[name]


## Additive billboard sprite that pops and fades (also used for impact rings on the ground when flat = true).
func sprite(at: Vector3, tex_name: String, c: Color, size: float, life: float, rot := 0.0, flat := false, real_time := false) -> void:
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
	fx.append({"node": mi, "age": 0.0, "life": life, "kind": "sprite", "mat": m, "flat": flat, "real_time": real_time})


# ------------------------------------------------------------------ helpers for the new layers

func _target_opts(e, extra := {}) -> Dictionary:
	var kind: String = str(e.kind) if e != null and is_instance_valid(e) else "fast"
	var o := {"mode": "target", "b": Kit.body(kind), "limit": Kit.limit(kind)}
	o.merge(extra, true)
	return o


## Option set for a point contact: the shared zoom-24 contact envelope.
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
## Grade adds orbiting motes (G3+) and brightness. The native Binbun head family (families.element_flip[el].head,
## R9: one distinct mprojectile/javelin/wave scene per element) flies as the readable silhouette (>= 0.25 world),
## with a looping toon head card around it; hide_core hands the silhouette to the pack scene.
func _make_head(el: String, grade: int) -> Node3D:
	var st: Dictionary = Styles.element(el)
	var hd: Dictionary = st.get("head", {"mesh": "sphere", "mode": 0, "size": 0.08})
	var root: MeshInstance3D = kit.take("head_root", null)
	root.mesh = null
	var size: float = 0.30 * (1.0 + 0.04 * float(clampi(grade, 1, 5) - 1))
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
	# pooled roots may still carry a previous pack head: return it to the PackFX pool before attaching a new one
	for ch in root.get_children():
		if ch.has_meta("packfx_head"):
			if kit.packfx != null and ch.has_meta("attach_key"):
				kit.packfx.release_attached(ch)
			else:
				ch.queue_free()
	var hide_core := false
	for H in Styles.element_flip("head", el):
		if not (H is Dictionary):
			continue
		# the user's BinbunVFX projectile scene (PackFX) flying with the head, coloured by the element
		if str(H.get("layer", "")) == "pack" and kit.packfx != null and kit.packfx.has_fx(str(H.get("fx", ""))):
			var pn: Node3D = kit.packfx.attach(str(H.fx), root, el, size * float(H.get("size", 2.0)),
				{"hide": H.get("hide", []), "params": H.get("params", {}), "colors": H.get("colors", {})})
			if pn != null:
				pn.set_meta("packfx_head", true)
				if H.get("hide_core", false):
					hide_core = true
		# toon flipbook head card: a looping card around the core, e.g. a fireball swirl
		elif str(H.get("layer", "")) == "flip" and not Styles.flipbook(str(H.get("tex", ""))).is_empty():
			var card: MeshInstance3D = kit.take("quad", kit.flip_mat(str(H.tex), el, H.get("blend", "") == "mix", float(H.get("hdr", 1.4)), false, str(H.get("tone", "")), float(H.get("alpha", 1.0)), float(H.get("fps", 24.0)), float(H.get("align", 999.0))))
			kit.remove_child(card)
			root.add_child(card)
			card.scale = Vector3.ONE * size * float(H.get("size", 2.4))
			card.set_instance_shader_parameter("fade", 1.0)
			card.set_instance_shader_parameter("roll", 0.0 if H.has("align") else kit.rng.randf_range(-0.3, 0.3))
			card.set_instance_shader_parameter("mirror", 1.0)
			if H.get("hide_core", false):
				hide_core = true
	core.visible = not hide_core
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
	# the native head scene returns to its PackFX pool together with the flight's end
	if kit != null and kit.packfx != null:
		for ch in n.get_children():
			if ch.has_meta("packfx_head") and ch.has_meta("attach_key"):
				kit.packfx.release_attached(ch)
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
	var grade: int = int(RuneModes.effective_root(tower.rune).grade) if tower != null and tower.get("rune") != null else 1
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
	var grade: int = int(RuneModes.effective_root(tower.rune).grade) if tower != null and tower.get("rune") != null else 1
	var ramp := 1.0
	if tower != null and tower.has_method("class_def") and str(tower.class_def().get("shape", "")) == "beam_ramp":
		var d: Dictionary = tower.class_def()
		ramp = lerpf(0.55, 1.35, clampf(float(tower.lock_time) / float(d.get("ramp_s", 3.0)), 0.0, 1.0))
	if links.size() < MAX_LINKS:
		links.append({"kind": "beam", "a": a, "b": b, "age": 0.0, "life": 0.18, "c": col(el), "hot": col(el, "hot"), "el": e2, "w": beam_width * ramp})
	# R9: the beam BODY is the user's Binbun beam scene (bb_base_beam) stretched source→target at its
	# natural thickness; the ribbon keeps only its pale core line and hit direction (REVIEW_8-5).
	if kit != null and kit.cosmetics:
		_beam_body(a, b, e2, 0.9 * ramp)
		kit.play(Styles.layers(e2, "impact"), b, e2, _point_opts({"intensity": 0.9 * ramp, "dir": (b - a).normalized()}))
		kit.mote(a, Vector3.ZERO, Vector3.ZERO, 0.12, 0.22 * ramp, "star", _pal(e2, "core"), 2.0)


## Spawns the native beam scene along a→b: local -Z follows the segment and the controller's
## beam_length property stretches its cylinders exactly to the target.
## REVIEW_9-1: spawn() scales the WHOLE root by the thickness factor, and beam_length is a
## LOCAL span, so the native tip used to land at a + scale*dist (short of the target; at the
## focus ramp's 0.55 almost half). The local span is divided by the exact root scale spawn
## will apply, so BeamEndPivot.global_position == b at every ramp and length; only the
## lateral axes carry the thickness.
func _beam_body(a: Vector3, b: Vector3, el: String, intensity := 1.0) -> void:
	var rec: Dictionary = Styles.element(el).get("beam", {})
	if rec.is_empty() or kit.packfx == null or not kit.packfx.has_fx(str(rec.get("fx", ""))):
		return
	var dir := b - a
	var dist := dir.length()
	if dist < 0.05:
		return
	var dirn := dir / dist
	if absf(dirn.dot(Vector3.UP)) > 0.999:
		return        # the scene's up reference degenerates on vertical shots; the ribbon still draws
	var fxid := str(rec.fx)
	var radius: float = float(rec.get("radius", kit.packfx.radius_of(fxid)))
	var width: float = float(rec.get("width", 1.0))
	var thickness: float = clampf(intensity, 0.55, 1.0)
	# The same scale formula spawn() applies to the root (radius / registry radius).
	var root_scale: float = maxf(radius * width * thickness, 0.01) / maxf(kit.packfx.radius_of(fxid), 0.01)
	var o := {"basis": Basis.looking_at(dirn, Vector3.UP), "life": float(rec.get("life", 0.22)),
		"props": {"beam_length": dist / root_scale}, "params": rec.get("params", {}), "hide": rec.get("hide", []),
		"squash": 1.0, "up": Vector3.ZERO}
	if rec.has("colors"):
		o["colors"] = rec.colors
	kit.packfx.spawn(fxid, a, el, radius * width * thickness, o)


## Spawns the native chain-bolt scene along a→b (local +Y spans 0..span, so the node scale maps the
## segment onto the zap cylinder) plus the atlas bolt card flowing a→b: pack spine over the ribbon bolt.
func _chain_body(a: Vector3, b: Vector3, el: String, ch: Dictionary) -> void:
	var rec: Dictionary = ch.get("body", {})
	var dist := (b - a).length()
	if kit.packfx != null and not rec.is_empty() and kit.packfx.has_fx(str(rec.get("fx", ""))) and dist > 0.05:
		var span: float = maxf(0.5, float(rec.get("span", 6.0)))
		var dirn := (b - a) / dist
		var x := Vector3.UP.cross(dirn)
		if x.length_squared() > 1e-6:
			x = x.normalized()
			var basis := Basis(x, dirn, x.cross(dirn))
			var native: float = kit.packfx.radius_of(str(rec.fx)) * dist / span
			kit.packfx.spawn(str(rec.fx), a, el, native, {"basis": basis, "life": float(rec.get("life", 0.3)),
				"hide": rec.get("hide", []), "params": rec.get("params", {})})
	if not ch.get("flow", {}).is_empty() and str(ch.flow.get("tex", "")) != "":
		# the authored flow layer (bolt atlas card) travels a->b, facing its direction
		var fl: Dictionary = ch.flow.duplicate()
		fl["layer"] = "flow"
		kit.play([fl], a, el, {"mode": "world", "points": [a, b]})


## G4 / H11: thick short piercing bolt in the element's colour, traveling straight from tower muzzle through target
## to end of range (display-only; pass hits are delivered by Bodies.step_bolts). Readable at zoom 24.
func pierce_bolt(from: Vector3, to: Vector3, dur: float, el: String, grade := 1) -> void:
	var e2 := _el(el)
	var c := col(el)
	var hot := col(el, "hot")
	var head: Node3D
	if kit != null:
		var root: MeshInstance3D = kit.take("head_root", null)
		root.mesh = null
		var outer: MeshInstance3D = kit.take("crystal", kit.energy_mat(e2, 0, 1.9))
		kit.remove_child(outer)
		root.add_child(outer)
		outer.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		outer.scale = Vector3(0.46, 0.82, 0.46)    # thick short bolt, NOT a thin needle
		var core: MeshInstance3D = kit.take("sphere", kit.energy_mat(e2, 1, 2.5))
		kit.remove_child(core)
		root.add_child(core)
		core.scale = Vector3(0.28, 0.28, 0.52)
		head = root
		if kit.cosmetics:
			kit.play(Styles.layers(e2, "muzzle"), from, e2, {"mode": "world", "grade": clampi(grade, 1, 5)})
	else:
		head = cube(0.32, add_mat(hot, 1.4))
		head.scale = Vector3(1.1, 1.1, 1.8)
	if head.get_parent() == null:
		add_child(head)
	head.position = from
	_orient(head, to - from)
	movers.append({
		"node": head, "from": from, "to": to, "target": null, "t": 0.0, "dur": maxf(0.12, dur), "lob": 0.0,
		"cb": Callable(), "trail": [from], "c": c, "hot": hot, "el": el, "spin": false, "style": e2,
		"trail_style": e2, "wake_acc": 0.0, "kind": "pierce_bolt", "grade": clampi(grade, 1, 5),
		"trail_width": 0.24, "trail_length": 1.6,
	})


func link(a: Vector3, b: Vector3, el: String, verb: String) -> void:
	if links.size() >= MAX_LINKS: return
	var c := col(el)
	var e2 := _el(el)
	last_link = {"el": e2, "verb": verb}
	a.y += 0.45 * CONTACT_SCALE * BODY_VIEW; b.y += 0.45 * CONTACT_SCALE * BODY_VIEW
	if "lav" in verb:
		var blob := _lava_blob_node(e2)
		add_child(blob)
		movers.append({"node": blob, "from": a, "to": b, "target": null, "t": 0.0, "dur": 0.32, "lob": 1.0,
			"cb": Callable(), "trail": [], "c": c, "hot": col(el, "hot"), "el": e2, "spin": true, "style": e2, "wake_acc": 0.0, "kind": "blob"})
	elif "mermi" in verb or "vuruş" in verb or "ısırık" in verb:
		var core: Node3D = _make_head(e2, 1) if kit != null else cube(0.13 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
		if core.get_parent() == null: add_child(core)
		core.scale = Vector3.ONE * 0.9
		movers.append({"node": core, "from": a, "to": b, "target": null, "t": 0.0, "dur": 0.16, "lob": 0.25,
			"cb": Callable(), "trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": false, "style": e2, "wake_acc": 0.0, "kind": "bullet", "soft_hit": true})
	elif "ışın" in verb:
		links.append({"kind": "beam", "a": a, "b": b, "age": 0.0, "life": 0.16, "c": c, "hot": col(el, "hot"), "el": e2, "w": beam_width * 0.8})
		if kit != null:
			if kit.cosmetics:
				_beam_body(a, b, e2)
			kit.play(Styles.layers(e2, "impact"), b, e2, _point_opts({"intensity": 0.6}))
			_family("link_impact", b, e2, _point_opts({"intensity": 0.6}))
	elif "parça" in verb:
		shard(a, null, 0, el, b)
	elif "durum" in verb or "alev" in verb or "atla" in verb or "bulaşma" in verb or "aktarım" in verb or "yankı" in verb:
		# Status hop / contagion: an organic wavy arc (not lightning) in the carried element's colour.
		links.append({"kind": "arc", "a": a, "b": b, "age": 0.0, "life": 0.42, "c": c, "hot": col(el, "hot"), "el": e2,
			"jag": 0.22 * CONTACT_SCALE, "w": 0.34 * CONTACT_SCALE, "seed": rng.randi(), "pts": []})     # critic r12/r13 wide packets; r20 tapered teardrops
		if kit != null:
			kit.play(Styles.layers(e2, "onset"), b, e2, _point_opts({"intensity": 0.8}))
			_family("link_impact", b, e2, _point_opts({"intensity": 0.6}))
	else:
		# Chain / fork / crack / echo links: the SHAPE is the chain bolt (strands + forks), the COLOUR is the carried
		# element, so a chain grafted onto fire draws a fire chain (user 2026-11-22: VFX follow the mechanic by itself).
		var ch: Dictionary = Styles.element(e2).get("chain", Styles.element("electric").get("chain", {}))
		links.append({"kind": "bolt", "a": a, "b": b, "age": 0.0, "life": float(ch.get("life", 0.3)), "c": _pal(e2, "mid"), "hot": _pal(e2, "hot"), "el": e2,
			"jag": 0.62 * CONTACT_SCALE, "w": 0.28 * CONTACT_SCALE, "seed": rng.randi(), "pts": [], "strands": int(ch.get("strands", 1)), "forks": int(ch.get("forks", 2))})
		if kit != null:
			if kit.cosmetics:
				_chain_body(a, b, e2, ch)
			kit.play(ch.get("contact", []), b, e2, _point_opts())
			_family("link_impact", b, e2, _point_opts({"intensity": 0.6}))
			if e2 != "electric":
				kit.play(Styles.layers(e2, "onset"), b, e2, _point_opts({"intensity": 0.6}))


## Kit arcs (electric areas): a short-lived bolt between two points.
func add_bolt(a: Vector3, b: Vector3, el: String, life: float, jag: float, w: float) -> void:
	if links.size() >= MAX_LINKS: return
	links.append({"kind": "bolt", "a": a, "b": b, "age": 0.0, "life": life, "c": _pal(el, "body"), "hot": _pal(el, "core"), "el": _el(el),
		"jag": jag, "w": w, "seed": rng.randi(), "pts": [], "strands": 1, "forks": 1})


## Area impacts: the element's area recipe at the TRUE radius (r tiles → r × 2 world units): no square cells,
## no ring overshoot past the true radius (the shock decal's ring ends exactly at it).
## Family overlay (user 2026-11-22: a broader "impact" anime look that follows every mechanic automatically): the
## SHAPE comes from the event family (hit / area / burst), the COLOUR from the carried element's palette, so grafts and
## craft modes that change a mechanic's shape or element are drawn right with no per-combination effect.
func _family(kind: String, at: Vector3, el: String, o: Dictionary) -> void:
	if kit != null and kit.cosmetics:
		last_family = {"kind": kind, "el": el, "at": at, "opts": o.duplicate()}
		kit.play(Styles.family(kind), at, el, o)
		kit.play(Styles.element_flip(kind, el), at, el, o)     # the element's own toon flipbook (fire flames, electric bloom…)


func area(at: Vector3, r: float, el: String, grade := 1, ability := "") -> void:
	if r >= 1.5 and game.get("cam_rig") != null:
		game.cam_rig.impact(0.25)
	var R := r * 2.0
	var e2 := _el(el)
	var g := clampi(grade, 1, 5)
	last_area = {"R": R, "el": e2, "decal_diameter": R * 2.0, "grade": g, "ability": ability}
	if kit != null and kit.cosmetics:
		var pos := Vector3(at.x, kit.ground_y(at), at.z)
		var layers: Array = Styles.ability_layers(ability) if Styles.has_ability(ability) else Styles.layers(e2, "area")
		kit.play(layers, pos, e2, {"mode": "area", "R": R, "grade": g})
	elif kit == null:
		ring(at, col(el), R, 0.45)


## Direct hit impact helper (normal vs crit: crit adds contrast backing, white core, shock ring and embers).
func hit(at: Vector3, el: String, is_crit := false, o := {}) -> void:
	if kit == null or not kit.cosmetics:
		return
	var e2 := _el(el)
	var opts := _point_opts(o)
	var ab := str(opts.get("ability", ""))
	var layers: Array = Styles.ability_layers(ab) if Styles.has_ability(ab) else Styles.layers(e2, "impact")
	kit.play(layers, at, e2, opts)
	if is_crit:
		kit.play(Styles.crit_layers(e2, ab), at, e2, opts)


## Per-ability display trigger (VFX v3): looks up `abilities.<ability_id>` in data/vfx_styles_v1.json,
## falling back to the element template when missing. Strictly display-only; never changes gameplay or RNG.
func ability_fx(ability_id: String, at: Vector3, el: String, grade := 1, is_crit := false, o := {}) -> bool:
	if kit == null or not kit.cosmetics:
		return false
	var e2 := _el(el)
	var g := clampi(grade, 1, 5)
	var row := Styles.ability(ability_id)
	if row.is_empty():
		return false
	var layers: Array = row.get("layers", [])
	if layers.is_empty():
		return false
	var mode := str(row.get("mode", "target"))
	var opts := {"mode": mode, "grade": g}
	if mode == "target":
		opts = _point_opts(opts)
	elif mode == "area":
		opts["R"] = float(o.get("R", float(row.get("default_R", 2.0))))
	opts.merge(o, true)
	opts["grade"] = g
	var pos := Vector3(at.x, kit.ground_y(at), at.z) if mode == "area" else at
	kit.play(layers, pos, e2, opts)
	if is_crit:
		var crit_opts := opts.duplicate()
		if mode == "area":
			crit_opts["overlay"] = true
		kit.play(Styles.crit_layers(e2, ability_id), pos, e2, crit_opts)
	return true


## Enemy spawn appear presentation helper (normal vs champion/boss).
func spawn_appear(at: Vector3, el := "arcane", is_boss := false, kind := "normal") -> void:
	if kit == null or not kit.cosmetics:
		return
	var e2 := _el(el)
	var ev := "boss_spawn" if is_boss else "spawn"
	kit.play(Styles.event(ev), at + Vector3(0.0, 0.1, 0.0), e2,
		{"mode": "target", "b": Kit.body(kind), "limit": Kit.limit(kind) if not is_boss else 99.0})


## Threshold releases (overload discharge, rupture, shield break): the element's impact, louder.
func burst(at: Vector3, el: String, scale := 1.0, height := -1.0) -> void:
	var y: float = height if height >= 0.0 else 0.45 * CONTACT_SCALE * BODY_VIEW
	var p := at + Vector3(0, y, 0)
	if kit != null and kit.cosmetics:
		var e2 := _el(el)
		_family("burst", p, e2, {"mode": "world", "intensity": clampf(scale, 0.4, 1.6)})
	elif kit == null:
		enemy_particles(p, col(el, "hot"), col(el), int(14 * scale), 2.6 * scale, 0.08, 0.45)


## Damage-over-time tick (burn / poison / bleed): the STATUS acts on the body — the shared
## skin flares hot for a beat (shaders/vfx/status_skin.gdshader st_pulse) and that status's overhead
## badge bounces, so the tick reads as THAT status ticking at the opening zoom (TASK Ek-17:10,
## REVIEW_10-4). The two-beat pack accent (signature cut + small spark) completes it.
func tick(e, el: String, ability := "", grade := 1) -> void:
	if not e.visible or kit == null or not kit.cosmetics: return
	var pulse_key := "status_pulse_" + _el(el)
	if float(e.get_meta(pulse_key, -1.0)) > game.now: return
	e.set_meta(pulse_key, game.now + 0.22)
	if monitor != null and kit != null:
		# R12 (REVIEW_11-4): the tick's own element rides into the shared skin — a poison tick
		# on a burning enemy flares green while the burn overlay stays; identity without repainting.
		monitor.skin.pulse(e, kit.time, _el(el))
	if kit != null and kit.cosmetics:
		var e2 := _el(el)
		if not ability.is_empty() and Styles.has_ability(ability):
			kit.play(Styles.ability_layers(ability), hit_point(e), e2, _target_opts(e, {"grade": clampi(grade, 1, 5)}))
			return
		var acc: Array
		match e2:
			"fire":
				acc = [{"layer": "flip", "tex": "flames", "size": .8, "life": .34},
					{"layer": "flip", "tex": "hit_star", "size": .36, "life": .13, "delay": .02}]
			"poison":
				acc = [{"layer": "flip", "tex": "splash_up", "size": .8, "life": .34},
					{"layer": "flip", "tex": "drops", "size": .34, "life": .2, "n": 2, "scatter": .4, "delay": .02}]
			"blood":
				acc = [{"layer": "flip", "tex": "bb_claw", "size": .72, "life": .3},
					{"layer": "flip", "tex": "drops", "size": .3, "life": .2, "n": 2, "scatter": .4, "delay": .02}]
			_:
				acc = [{"layer": "flip", "tex": "flames", "size": .8, "life": .32}]
		for L in acc:
			L["tone"] = "duo"
			L["blend"] = "mix"
			L["hdr"] = 1.0
			L["ink"] = 0.0
			L["erosion"] = .65
			L["roll"] = false
		kit.play(acc, hit_point(e), e2, _target_opts(e))



## Enemy death: the cause decides the look (frozen shatters, burning turns to ash, poisoned melts, bleeding
## sprays, charged sparks out, otherwise a soft poof); the champion adds a ground shockwave.
func death(e) -> void:
	if not e.visible: return
	var cause := "poof"
	var el := str(e.get_meta("vfx_last_element", "physical"))
	if game.now < e.frozen_until:
		cause = "shatter"
		el = str(e.frozen_by.params.get("element", "ice")) if e.frozen_by is Dictionary else "ice"
	elif e.has("burn"): cause = "ash"; el = Monitor.status_element(e, "burn")
	elif e.has("poison"): cause = "melt"; el = Monitor.status_element(e, "poison")
	elif e.has("bleed"): cause = "blood"; el = Monitor.status_element(e, "bleed")
	elif e.has("charge"): cause = "spark"; el = Monitor.status_element(e, "charge")
	last_death = {"kind": cause, "el": el}
	var at := hit_point(e)
	if e.kind == "boss":
		game.audio.play("boss.death", at)
	else:
		game.audio.death(at)
	if kit != null and kit.cosmetics:
		kit.play(Styles.death(cause), at, el, _target_opts(e))
		if e.kind != "boss":
			var fin: Array = Styles.event("death_finish")
			if not fin.is_empty():
				kit.play(fin, at, el, _target_opts(e))
		for v in e.get_all("mana_mark"):
			if v is Dictionary and float(v.get("op", {}).get("params", {}).get("crystal", 0)) > 0:
				kit.play(Styles.death("crystal"), at, str(v.get("element", "arcane")), _target_opts(e))     # crystallize: the mark pays a stone
				break
		if e.kind == "boss":
			kit.play(Styles.death("boss"), at, el, {"mode": "world"})
			if game.get("cam_rig") != null: game.cam_rig.impact(0.5)
	elif kit == null:
		enemy_particles(at, col(el, "hot"), col(el), 10, 1.6, 0.06, 0.28)


## Steam when water douses a burn.
func puff(at: Vector3, c: Color, height := -1.0) -> void:
	var y: float = height if height >= 0.0 else 0.45 * CONTACT_SCALE * BODY_VIEW
	if kit != null and kit.cosmetics:
		# wet douses burn: a hiss of steam (packs' smoke flipbook) where the flames went out
		kit.play(Styles.event("steam"), at + Vector3(0, y, 0), "water", _point_opts())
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
	var sz := EnemyScript.size_of(e)
	var half_diag := maxf(0.05, 0.5 * sz.length())
	var fit: float = minf(1.06, (Kit.aura_limit(e.kind) - 0.004) / (1.25 * half_diag))
	var shell := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz * fit
	shell.mesh = bm
	shell.material_override = mat
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := EnemyScript.bounds_of(e)
	shell.position = Vector3(0, (b.x + b.y) * 0.5, 0)
	e.add_child(shell)
	rec = {"node": shell, "age": 0.0, "life": INF, "kind": "shell", "e": e, "born_ms": Time.get_ticks_msec()}
	e.set_meta("ice_shell", rec)
	fx.append(rec)
	if kit != null and kit.cosmetics:
		kit.play([{"layer": "flash", "shape": "snow", "size": 1.6, "life": 0.2, "color": "hot", "hdr": 1.8},
			{"layer": "decal", "shape": "frost", "size": 2.0, "life": 0.5, "color": "mid", "hdr": 1.1}], hit_point(e), "ice", _target_opts(e, {"limit": Kit.aura_limit(e.kind)}))
	elif kit == null:
		enemy_particles(e.global_position + Vector3(0, 0.20 * CONTACT_SCALE, 0), Color(0.9, 0.97, 1.0), col("ice"), 6, 0.14, 0.025, 0.2, 0.3, 12.0)


func stun(e) -> void:
	if fx.size() >= MAX_COSMETICS: return
	# The stun loop (bb_hit_a gold stars around the head, vfx_monitor) is the readable state;
	# the onset is one small pack star pop at the crown — no procedural cube, no palette literal (GLM r8-8).
	if kit != null and kit.cosmetics:
		kit.play([{"layer": "flip", "tex": "bb_hit_a", "size": .5, "life": .14, "lift": .9,
				"tone": "duo", "blend": "mix", "ink": 0.0, "erosion": .65, "hdr": 1.0, "roll": false}],
			hit_point(e), "light", _target_opts(e, {"limit": Kit.aura_limit(e.kind)}))
	elif kit == null:
		var star := cube(0.06 * CONTACT_SCALE, add_mat(Color(1.0, 0.9, 0.5), 1.0))
		star.position = Vector3(0, 0.38 * CONTACT_SCALE * BODY_VIEW, 0)
		e.add_child(star)
		fx.append({"node": star, "age": 0.0, "life": 0.5, "kind": "spin"})


func mark(e, r: float, dur: float, el := "arcane") -> void:
	if fx.size() + 2 > MAX_COSMETICS: return
	# The mana-mark sigil: the pack rune card turns on the ground under the enemy at the TRUE mark
	# radius while the mark lives (GLM r8-2: the procedural ~0.02-thick torus ring is gone); the
	# rising gem stays as the accent. Sizes use the gameplay radius, never the body bound.
	if kit != null:
		var sigil: MeshInstance3D = kit.take("quad", kit.flip_mat("rune_ring", el, true, 1.0, true, "duo", 1.0, 10.0))
		kit.remove_child(sigil)
		e.add_child(sigil)
		# flat on the ground, half-width = the true mark radius (r tiles -> 2r world units)
		sigil.basis = Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3.ONE * r * 4.0)
		sigil.position = Vector3(0, 0.04, 0)
		sigil.set_instance_shader_parameter("fade", 1.0)
		var roll0: float = kit.rng.randf() * TAU
		sigil.set_instance_shader_parameter("roll", roll0)
		sigil.set_instance_shader_parameter("mirror", 1.0)
		fx.append({"node": sigil, "age": 0.0, "life": dur, "kind": "loop_flip", "roll0": roll0, "spin": -1.4})
	var gem := cube(0.07 * CONTACT_SCALE, kit.energy_mat(el, 1, 2.0) if kit != null else add_mat(col(el, "hot"), 1.0))
	gem.position = Vector3(0, EnemyScript.bounds_of(e).y + 0.08, 0)
	gem.rotation_degrees = Vector3(45, 0, 45)
	e.add_child(gem)
	fx.append({"node": gem, "age": 0.0, "life": dur, "kind": "spin"})
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers(el, "onset"), hit_point(e), el, _target_opts(e))


func push(e) -> void:
	if kit != null and kit.cosmetics:
		monitor.watch_push(e)
	elif kit == null:
		enemy_particles(e.global_position + Vector3(0, 0.3 * CONTACT_SCALE, 0), Color(0.85, 0.97, 1.0), col("water"), 12, 2.2, 0.08, 0.45, -5.0, 60.0)


## Shards / fragments: a crystal (ice and elemental) or rock (physical) piece flying to its target.
func shard(from: Vector3, target, i: int, el := "ice", to := Vector3.ZERO) -> void:
	var c := col(el)
	var e2 := _el(el)
	var n: Node3D
	if kit != null:
		var mesh_name := "rock" if e2 in ["physical", "impact"] else "crystal"
		var core: MeshInstance3D = kit.take(mesh_name, kit.lit_mat(_pal(e2, "core")) if mesh_name == "rock" else kit.energy_mat(e2, 1, 1.8))     # core: stays stone-beige under scene light (critic r14)
		core.scale = Vector3.ONE * (0.3 if mesh_name == "rock" else 0.28)     # VFX critic r12: bold readable pieces
		n = core
	else:
		n = cube(0.12 * CONTACT_SCALE, add_mat(col(el, "hot"), 1.0))
		add_child(n)
	var dest: Vector3 = hit_point(target) if target != null else (to if to != Vector3.ZERO else from + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.0)
	movers.append({"node": n, "from": from + Vector3(0, 0.4 * CONTACT_SCALE, 0), "to": dest, "target": null, "t": 0.0, "dur": 0.3,
		"lob": 0.6, "cb": Callable(), "trail": [], "c": c, "hot": col(el, "hot"), "el": el, "spin": true, "style": e2, "wake_acc": 0.0, "kind": "shard", "soft_hit": true})


func meteor(at: Vector3, delay: float, cb: Callable, el := "impact", radius := 0.45) -> void:
	var trail: Dictionary = Styles.data().get("movers", {}).get("meteor", {})
	var rock := GLB.instance(summon_variant("summons/meteor_rock_v2.glb", el))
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
		"t": 0.0, "dur": delay, "lob": 0.0, "cb": cb, "trail": [], "c": col(el), "hot": col(el, "hot"),
		"el": _el(el), "spin": true, "shadow": shadow, "big": true, "style": _el(el), "wake_acc": 0.0, "kind": "meteor",
		"trail_style": str(trail.get("trail_style", "fire")) if el == "impact" else _el(el), "trail_length": float(trail.get("trail_length", TRAIL_LENGTH)),
		"trail_width": float(trail.get("trail_width", 0.25 * CONTACT_SCALE))})
	if kit != null and kit.cosmetics:
		# Landing telegraph: match the landing footprint in world units.
		var tg: Dictionary = Styles.element(_el(el)).get("telegraph", {})
		var c := Styles.color(_el(el), str(tg.get("color", "core")))
		var gp := Vector3(at.x, kit.ground_y(at), at.z)
		if tg.has("body"):
			# VFX critic r12: opaque deep-magenta disc under the additive leading ring (white only as the thin ring)
			var cdisc := Styles.color(_el(el), str(tg.body))
			kit.ground_soft.decal(kit.time, gp, 0.0, radius * 4.0, maxf(delay, 0.05), 10 + Kit.GROUND_ADD.telegraph, kit.rng.randf(), Color(cdisc.r, cdisc.g, cdisc.b, float(tg.get("alpha", 0.85))))
		kit.ground.decal(kit.time, gp, 0.0, radius * 4.0, maxf(delay, 0.05), Kit.GROUND_ADD.telegraph, kit.rng.randf(), Color(c.r, c.g, c.b, float(tg.get("hdr", 1.2))))


func mini_meteor(at: Vector3, el := "impact", radius := 0.45) -> void:
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers(_el(el), "area"), Vector3(at.x, kit.ground_y(at), at.z), _el(el), {"mode": "area", "R": radius, "intensity": 0.7})
	elif kit == null:
		enemy_particles(at + Vector3(0, 0.3 * CONTACT_SCALE, 0), col(el, "hot"), col(el), 10, 2.4, 0.09, 0.45)
		flash(at, col(el), radius, 0.35)


func _summon_el(rel: String, element := "") -> String:
	if element != "": return _el(element)
	if rel.contains("volcano"): return "lava"
	if rel.contains("golem"): return "physical"
	if rel.contains("hive") or rel.contains("bug"): return "physical"
	return "arcane"


func _summon_glow(rel: String) -> Color:
	var rid := "golem" if rel.contains("golem") else ("volcano" if rel.contains("volcano") else ("hive" if rel.contains("hive") or rel.contains("bug") else "mana"))
	if game != null and game.has_method("rune_colors"):
		return Color(str(game.rune_colors(rid).glow))
	return Color.WHITE


## Summon models v2 (user 2026-12-03: "a fire golem, an electric volcano"): a summon created by an element's event
## shows that element's variant model (summons/<kind>_<element>.glb, production/units/pipeline/summons_v2.py) when one
## exists; anything else keeps the base model. Display only.
const SUMMON_VARIANT_ELEMENTS := {"fire": "fire", "lava": "fire", "ice": "ice", "electric": "electric",
	"poison": "poison", "water": "water"}

static func summon_variant(rel: String, element: String) -> String:
	const Assets := preload("res://scripts/runtime_assets.gd")
	var v := str(SUMMON_VARIANT_ELEMENTS.get(element, ""))
	if v == "" or (rel.contains("volcano") and element == "lava"):
		return rel
	var alt := rel.trim_suffix(".glb") + "_" + v + ".glb"
	return alt if Assets.exists("res://assets/" + alt) else rel


static func _summon_scale(rel: String, sc: float) -> Vector3:
	return Vector3.ONE * sc * CONTACT_SCALE * SUMMON_VIEW_SCALE * (GOLEM_VIEW_SCALE if rel.contains("golem") else 1.0)


func enemy_batch() -> EnemyBatch:
	if not enemy_batch_enabled:
		return null
	if _enemy_batch == null:
		_enemy_batch = EnemyBatch.new()
		_enemy_batch.name = "EnemyBatch"
		add_child(_enemy_batch)
	return _enemy_batch


func crowd_add(rel: String, pos: Vector3, scale: float, yaw: float, element: String) -> int:
	if _crowd == null:
		_crowd = CrowdBatch.new()
		_crowd.name = "SummonCrowd"
		add_child(_crowd)
	var model := summon_variant(rel, element)
	return _crowd.add(model, pos, _summon_scale(model, scale).x, yaw)


func crowd_move(id: int, pos: Vector3, yaw: float) -> void:
	if _crowd != null:
		_crowd.move(id, pos, yaw)


func crowd_remove(id: int) -> void:
	if _crowd != null:
		_crowd.remove(id)


func crowd_count() -> int:
	return _crowd.count() if _crowd != null else 0


func summon(rel: String, pos: Vector3, sc: float, owner := -1, element := "") -> Node3D:
	rel = summon_variant(rel, element)
	var n := GLB.instance(rel)
	n.add_to_group("summons")
	n.set_meta("summon_owner", owner)
	var base := _summon_scale(rel, sc)
	n.set_meta("base_scale", base)          # punch() bu tabana döner; ara ölçek asla taban olmaz
	n.set_meta("vfx_rel", rel)
	n.set_meta("vfx_element", _summon_el(rel, element))
	n.position = pos
	n.scale = Vector3.ONE * 0.01
	add_child(n)
	var tw := create_tween()
	n.set_meta("grow_tween", tw)
	tw.tween_property(n, "scale", base, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if kit != null and kit.cosmetics:
		# Every summon (bug included) opens through the authored portal birth event.
		kit.play(Styles.event("summon"), pos, _summon_el(rel, element), {"mode": "world", "glow": _summon_glow(rel) if element == "" else col(element, "hot")})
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
			preload("res://scripts/material_keep.gd").keep(mat)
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
			kit.play(Styles.event("unsummon"), n.global_position + Vector3(0, 0.2, 0), str(n.get_meta("vfx_element", _summon_el(rel))), {"mode": "world", "glow": col(str(n.get_meta("vfx_element", _summon_el(rel))), "hot")})
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(n.queue_free)


func eruption(at: Vector3, el := "lava") -> void:
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers(_el(el), "eruption"), at + Vector3(0, 0.75, 0), _el(el), {"mode": "world"})
	elif kit == null:
		enemy_particles(at + Vector3(0, 1.0, 0), col("lava", "hot"), Color(0.3, 0.25, 0.25), 12, 2.4, 0.12, 0.7, -3.0, 25.0)


## The lava blob mover: an unscaled root holding the small molten GLB core plus the element's
## native lava head scene at the readable projectile floor (>= 0.25 world; REVIEW_8-5 / GLM r8-7).
## A scaled parent would shrink the pack head, so the core rides INSIDE the root.
func _lava_blob_node(el := "lava") -> Node3D:
	var root := Node3D.new()
	var blob := GLB.instance("summons/lava_blob.glb")
	blob.scale = Vector3.ONE * 0.6 * CONTACT_SCALE
	root.add_child(blob)
	if kit != null and kit.cosmetics:
		for H in Styles.element_flip("head", _el(el)):
			if H is Dictionary and str(H.get("layer", "")) == "pack" and kit.packfx.has_fx(str(H.get("fx", ""))):
				var pn: Node3D = kit.packfx.attach(str(H.fx), root, _el(el), 0.30,
					{"hide": H.get("hide", []), "params": H.get("params", {}), "colors": H.get("colors", {})})
				if pn != null:
					pn.set_meta("packfx_head", true)
	return root


func lava_blob(from: Vector3, target, flight: float, cb: Callable, el := "lava") -> void:
	var root := _lava_blob_node(el)
	add_child(root)
	movers.append({"node": root, "from": from, "target": target, "to": hit_point(target),
		"t": 0.0, "dur": flight, "lob": 1.6, "cb": cb, "trail": [], "c": col(el), "hot": col(el, "hot"),
		"el": _el(el), "spin": true, "style": _el(el), "wake_acc": 0.0, "kind": "blob"})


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
		punch_at(n.global_position, n.rotation.y)


func punch_at(at: Vector3, yaw: float) -> void:
	if kit != null and kit.cosmetics:
		var fwd := Vector3(cos(yaw), 0, -sin(yaw))
		kit.play(Styles.event("punch"), at + fwd * 0.35 + Vector3(0, 0.3, 0), "physical", {"mode": "world"})


func focus(e) -> void:
	var m := cube(0.14 * CONTACT_SCALE, kit.energy_mat("blood", 1, 2.0) if kit != null else add_mat(Color(1.0, 0.35, 0.3), 1.0))
	m.position = Vector3(0, EnemyScript.bounds_of(e).y + 0.14, 0)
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
func _field_volume_material(el: String, mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/vfx/vfx_field_volume.gdshader")
	m.set_shader_parameter("body_color", Styles.duo(el))
	m.set_shader_parameter("hot_color", Styles.duo(el, true))
	m.set_shader_parameter("volume_mode", mode)
	if mode == 2 and kit != null:
		var book: Dictionary = Styles.flipbook("flames")
		m.set_shader_parameter("flip", kit._fliptex.get("flames", kit._load_texture("res://assets/vfx/flipbooks/flames.png")))
		m.set_shader_parameter("grid", Vector2(book.grid[0], book.grid[1]))
		m.set_shader_parameter("frames", float(book.frames))
	return m


## Field tick cue (5 Dec, user: "the new VFX — fire ground etc. — do not show in the game"): ground fields ran only
## the legacy R13 field look; the VFX v3 ability styles authored for them (`abilities.fire_trail`, `lava_pool`, …) were
## never played. Each field tick now plays its ability style on the field's cell. Display only.
func field_tick_fx(f: Dictionary) -> void:
	if kit == null or not kit.cosmetics or f.has("route_flow"):
		return
	var kind := str(f.get("kind", ""))
	if not Styles.has_ability(kind):
		return
	var el := str(f.get("element", _el_of(kind)))
	var grade := clampi(int(f.get("grade", 1)), 1, 5)
	if bool(f.get("strip", false)):
		var pts: Array = f.get("points", [])
		if pts.is_empty():
			return
		var samples := mini(3, pts.size())
		for si in samples:
			var idx := clampi(roundi(float(si) * float(pts.size() - 1) / maxf(1.0, float(samples - 1))), 0, pts.size() - 1)
			var tp: Vector2 = pts[idx].pos
			var cell := Vector2i(roundi(tp.x), roundi(-tp.y))
			var pos := Vector3(tp.x * 2.0, game.cell_height(cell) + 0.06, tp.y * 2.0)
			kit.play(Styles.ability_layers(kind), pos, _el(el), {"mode": "world", "grade": grade, "R": float(f.get("r", 0.6)) * 2.0})
		return
	var cell := Vector2i(roundi(f.pos.x), roundi(-f.pos.y))
	var pos := Vector3(cell.x * 2.0, game.cell_height(cell) + 0.05, -cell.y * 2.0)
	kit.play(Styles.ability_layers(kind), pos, _el(el), {"mode": "world", "grade": grade, "R": float(f.get("r", 0.5)) * 2.0})


func field_start(f: Dictionary) -> void:
	if f.has("route_flow"):
		_route_field_start(f)
		return
	if bool(f.get("strip", false)):
		_strip_field_start(f)
		return
	var element := str(f.get("element", _el_of(f.kind)))
	var c := col(element)
	var cell := Vector2i(roundi(f.pos.x), roundi(-f.pos.y))
	var y: float = game.cell_height(cell) + 0.05
	var root := Node3D.new()
	root.position = Vector3(cell.x * 2.0, y, -cell.y * 2.0)
	var m := ShaderMaterial.new()
	m.shader = FIELD_SHADER
	m.set_shader_parameter("body_color", Styles.duo(element))
	m.set_shader_parameter("hot_color", Styles.duo(element, true))
	var fmode := 0
	if f.kind == "lava_pool":
		fmode = 1
	elif f.kind == "poison_trail":
		fmode = 5
	elif f.kind in ["v3_wet_ground", "conductive_trail"]:
		fmode = 7
	m.set_shader_parameter("field_mode", fmode)
	m.set_shader_parameter("seed", float(int(f.fid) % 97) * 0.731)
	var blob := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.9)
	blob.mesh = pm
	blob.material_override = m
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.rotation.y = float(int(f.fid) % 4) * PI * 0.5
	root.add_child(blob)
	var base_r := maxf(0.1, float(f.get("vis_base_r", f.get("base_r", f.get("r", 0.5)))))
	var initial_scale := clampf(float(f.get("r", base_r)) / base_r, 0.25, 4.0)
	root.scale = Vector3(0.3 * initial_scale, 1, 0.3 * initial_scale)
	add_child(root)
	var pop_tw := create_tween()
	pop_tw.tween_property(root, "scale", Vector3(initial_scale, 1, initial_scale), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# R13: a single pooled mesh of separated tapered flames persists for the whole
	# fire/ash-crown lifetime. No late atlas frame can turn it back into flat paint.
	var extra_mats: Array = []
	if kit != null and kit.cosmetics and f.kind in ["fire_trail", "fire_field", "ash_crown"]:
		var fire_mat := _field_volume_material(element, 2)
		extra_mats.append(fire_mat)
		var tongues: MeshInstance3D = kit.take("area_flames", fire_mat)
		kit.remove_child(tongues); root.add_child(tongues)
		tongues.name = "FieldFlames"
		tongues.scale = Vector3(0.92, 1.05 if f.kind == "ash_crown" else 0.92, 0.92)
		tongues.set_meta("field_card", true)
	if kit != null and kit.cosmetics and f.kind in ["lava_pool", "poison_trail"]:
		var molten := _field_volume_material(element, 1)
		extra_mats.append(molten)
		# Three staggered domes rise and collapse, with different phases and sizes.
		for i in 3:
			var bubble: MeshInstance3D = kit.take("sphere", molten)
			kit.remove_child(bubble); root.add_child(bubble)
			bubble.name = ("LavaBubble%d" if f.kind == "lava_pool" else "PoisonBubble%d") % i
			var angle: float = float(i) * TAU / 3.0 + 0.3
			bubble.position = Vector3(cos(angle) * 0.40, 0.06, sin(angle) * 0.40)
			var size: float = (0.58 if i == 0 else (0.46 if i == 1 else 0.50)) * (0.72 if f.kind == "poison_trail" else 1.0)
			bubble.scale = Vector3(size, size * 0.95, size)
			bubble.set_meta("bubble_base", bubble.scale)
			bubble.set_meta("bubble_phase", float(i) / 3.0)
			bubble.set_meta("field_card", true)
	# vis_base_r = the field's radius before radius modifiers (combat_fields.make_field): the blob then shows the
	# area/field radius bonus too (effect audit 11 Dec 2026, AXIS_AREA_E1 / XUT20: hitbox grew, disc stayed 1 tile).
	field_nodes[int(f.fid)] = {"node": root, "mat": m, "f": f, "extra_mats": extra_mats, "base_r": base_r, "last_grow": initial_scale, "pop_tween": pop_tw}
	if kit != null and kit.cosmetics:
		kit.play(Styles.event("field_" + str(f.kind)), root.position, element, {"mode": "world"})     # toon flipbook opener per field kind
		field_tick_fx(f)                                                                             # v3 ability look at once
	if f.kind in ["fire_trail", "fire_field", "lava_pool", "poison_trail"]:
		if kit != null and kit.cosmetics:
			var e2 := element
			var shape := "bubble" if f.kind == "poison_trail" else "ember"
			kit.play([{"layer": "burst", "shape": shape, "n": 6, "speed": 0.45, "life": 0.55, "size": 0.085, "up": 0.65, "color": "core", "world": true},
				{"layer": "decal", "shape": "flash", "size": 1.6, "life": 0.3, "color": "mid", "hdr": 0.9, "world": true}], root.position + Vector3(0, 0.05, 0), e2, {"mode": "world"})
		elif kit == null:
			enemy_particles(root.position + Vector3(0, 0.1, 0), col(element, "hot"), c, 6, 0.8, 0.07, 0.6, 1.5, 25.0)


## G2 / H14: continuous ground strip ribbon (poison trail, fire trail, trailing) following f.points with smooth tail fade.
func _strip_field_start(f: Dictionary) -> void:
	var element := str(f.get("element", _el_of(str(f.kind))))
	var root := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = FIELD_SHADER
	mat.set_shader_parameter("body_color", Styles.duo(element))
	mat.set_shader_parameter("hot_color", Styles.duo(element, true))
	var fmode := 5 if (str(f.kind) == "poison_trail" or element in ["poison", "water"]) else 6
	mat.set_shader_parameter("field_mode", fmode)
	mat.set_shader_parameter("seed", float(int(f.fid) % 97) * 0.731)
	var mesh := ArrayMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	add_child(root)
	var fn := {"node": root, "mat": mat, "f": f, "strip": true, "strip_mesh": mesh, "extra_mats": []}
	field_nodes[int(f.fid)] = fn
	_rebuild_strip_mesh(fn)
	if kit != null and kit.cosmetics:
		var pts: Array = f.get("points", [])
		var p0: Vector2 = pts[-1].pos if not pts.is_empty() else f.get("pos", Vector2.ZERO)
		var cell := Vector2i(roundi(p0.x), roundi(-p0.y))
		var wpos := Vector3(p0.x * 2.0, game.cell_height(cell) + 0.06, p0.y * 2.0)
		kit.play(Styles.event("field_" + str(f.kind)), wpos, element, {"mode": "world"})
		field_tick_fx(f)


func _rebuild_strip_mesh(fn: Dictionary) -> void:
	var mesh: ArrayMesh = fn.strip_mesh
	mesh.clear_surfaces()
	var f: Dictionary = fn.f
	var pts: Array = f.get("points", [])
	if pts.is_empty():
		return
	var half_w: float = maxf(0.22, float(f.get("r", 0.6)) * 2.0 * 0.85)
	var now: float = game.now
	var dur: float = maxf(0.2, float(f.get("dur", 2.0)))
	var fade_win: float = minf(0.85, dur * 0.45)
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	if pts.size() == 1:
		var tp: Vector2 = pts[0].pos
		var cell := Vector2i(roundi(tp.x), roundi(-tp.y))
		var y: float = game.cell_height(cell) + 0.06
		var c := Vector3(tp.x * 2.0, y, tp.y * 2.0)
		var a := clampf((float(pts[0].exp) - now) / maxf(0.05, fade_win), 0.0, 1.0)
		var col_v := Color(1, 1, 1, a)
		var segs := 12
		vertices.append(c)
		colors.append(col_v)
		uvs.append(Vector2(0.5, 0.5))
		for s in segs:
			var ang := float(s) * TAU / float(segs)
			vertices.append(c + Vector3(cos(ang), 0.0, sin(ang)) * half_w)
			colors.append(col_v)
			uvs.append(Vector2(float(s) / float(segs) * 2.0, 1.0))
		for s in segs:
			var nxt := 1 + ((s + 1) % segs)
			indices.append_array(PackedInt32Array([0, 1 + s, nxt]))
	else:
		var world_pts: Array[Vector3] = []
		var alphas: Array[float] = []
		for pt in pts:
			var tp: Vector2 = pt.pos
			var cell := Vector2i(roundi(tp.x), roundi(-tp.y))
			world_pts.append(Vector3(tp.x * 2.0, game.cell_height(cell) + 0.06, tp.y * 2.0))
			alphas.append(clampf((float(pt.exp) - now) / maxf(0.05, fade_win), 0.0, 1.0))
		var dist_acc := 0.0
		var n := world_pts.size()
		var first_fwd := Vector3.RIGHT
		var last_fwd := Vector3.RIGHT
		for i in n:
			var p: Vector3 = world_pts[i]
			if i > 0:
				dist_acc += p.distance_to(world_pts[i - 1]) * 0.5
			var fwd: Vector3 = world_pts[mini(i + 1, n - 1)] - world_pts[maxi(i - 1, 0)]
			fwd.y = 0.0
			if fwd.length_squared() < 1e-6:
				fwd = Vector3.RIGHT
			else:
				fwd = fwd.normalized()
			if i == 0:
				first_fwd = fwd
			if i == n - 1:
				last_fwd = fwd
			var side := Vector3(-fwd.z, 0.0, fwd.x) * half_w
			var col_v := Color(1, 1, 1, alphas[i])
			vertices.append(p - side)
			vertices.append(p + side)
			colors.append(col_v)
			colors.append(col_v)
			uvs.append(Vector2(dist_acc, 0.0))
			uvs.append(Vector2(dist_acc, 1.0))
			if i > 0:
				var k := i * 2
				indices.append_array(PackedInt32Array([k - 2, k, k - 1, k - 1, k, k + 1]))
		# Rounded organic semicircle caps at tail (i=0) and head (i=n-1) so ends never show flat rectangle cuts.
		var cap_segs := 5
		var tail_side := Vector3(-first_fwd.z, 0.0, first_fwd.x) * half_w
		var tail_center_idx := vertices.size()
		var tail_col := Color(1, 1, 1, alphas[0])
		vertices.append(world_pts[0])
		colors.append(tail_col)
		uvs.append(Vector2(0.0, 0.5))
		for s in range(cap_segs + 1):
			var ang := PI * float(s) / float(cap_segs)
			var off := -tail_side * cos(ang) - first_fwd * (half_w * sin(ang))
			vertices.append(world_pts[0] + off)
			colors.append(tail_col)
			uvs.append(Vector2(-0.35 * sin(ang), 1.0))
			if s > 0:
				indices.append_array(PackedInt32Array([tail_center_idx, tail_center_idx + s, tail_center_idx + s + 1]))
		var head_side := Vector3(-last_fwd.z, 0.0, last_fwd.x) * half_w
		var head_center_idx := vertices.size()
		var head_col := Color(1, 1, 1, alphas[n - 1])
		vertices.append(world_pts[n - 1])
		colors.append(head_col)
		uvs.append(Vector2(dist_acc, 0.5))
		for s in range(cap_segs + 1):
			var ang := PI * float(s) / float(cap_segs)
			var off := head_side * cos(ang) + last_fwd * (half_w * sin(ang))
			vertices.append(world_pts[n - 1] + off)
			colors.append(head_col)
			uvs.append(Vector2(dist_acc + 0.35 * sin(ang), 1.0))
			if s > 0:
				indices.append_array(PackedInt32Array([head_center_idx, head_center_idx + s, head_center_idx + s + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## A route field follows the same path interval as its membership, including bends.
## Reuses the existing organic field shader; this is a gameplay footprint, not UI artwork.
func _route_field_start(f: Dictionary) -> void:
	var el := str(f.get("element", "wind"))
	var curve: Curve3D = f.get("route_curve")
	if curve == null: curve = game.wb.curve
	var root := Node3D.new()
	root.position = game.path_point(float(f.anchor_s), curve) + Vector3(0, 0.05, 0)
	var mat := ShaderMaterial.new()
	mat.shader = FIELD_SHADER
	mat.set_shader_parameter("body_color", col(el))
	mat.set_shader_parameter("hot_color", Styles.duo(el, true))
	mat.set_shader_parameter("field_mode", 3 if str(f.route_flow.mode) == "converge" else 2)
	mat.set_shader_parameter("flow_direction", -1.0)
	mat.set_shader_parameter("seed", float(int(f.fid) % 97) * 0.731)
	var strip := MeshInstance3D.new()
	strip.mesh = _route_field_mesh(f, curve, root.position, mat)
	strip.material_override = mat
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(strip)
	add_child(root)
	# R10 (REVIEW_9-9): the band's interior keeps acting while the field lives — pooled cards
	# pulse along the true route tangent (current) or converge onto the anchor from BOTH ends
	# (vortex), so the footprint is a working volume, not two similar open strips.
	var extra_mats: Array = []
	if str(f.route_flow.mode) == "converge" and kit != null and kit.cosmetics:
		var eye_mat := ShaderMaterial.new()
		eye_mat.shader = FIELD_SHADER
		eye_mat.set_shader_parameter("body_color", col(el))
		eye_mat.set_shader_parameter("hot_color", Styles.duo(el, true))
		eye_mat.set_shader_parameter("field_mode", 4)
		extra_mats.append(eye_mat)
		var eye: MeshInstance3D = kit.take("plane", eye_mat)
		kit.remove_child(eye); root.add_child(eye)
		eye.name = "VortexEye"
		eye.position.y = 0.025; eye.scale = Vector3(1.35, 1.0, 1.35)
		eye.set_meta("field_card", true)
		var funnel_mat := _field_volume_material(el, 0)
		extra_mats.append(funnel_mat)
		var funnel: MeshInstance3D = kit.take("field_vortex", funnel_mat)
		kit.remove_child(funnel); root.add_child(funnel)
		funnel.name = "VortexFunnel"
		funnel.scale = Vector3(1.0, 1.3, 1.0)
		funnel.set_meta("field_card", true)
	field_nodes[int(f.fid)] = {"node": root, "mat": mat, "f": f, "flow": {"acc": 0.45}, "extra_mats": extra_mats, "route_mesh": strip, "route_mesh_radius": float(f.route_radius)}
	if str(f.route_flow.mode) == "converge":
		event("tornado", root.position, el)
	else:
		event("field_route_current", root.position, el)


func _route_field_mesh(f: Dictionary, curve: Curve3D, origin: Vector3, mat: ShaderMaterial) -> ArrayMesh:
	var end: float = curve.get_baked_length() * 0.5
	var lo := maxf(0.0, float(f.anchor_s) - float(f.route_radius))
	var hi := minf(end, float(f.anchor_s) + float(f.route_radius))
	mat.set_shader_parameter("flow_anchor", (float(f.anchor_s) - lo) / maxf(hi - lo, 0.001))
	var count := maxi(1, ceili((hi - lo) / 0.15))
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(count + 1):
		var s := lerpf(lo, hi, float(i) / float(count))
		var at: Vector3 = game.path_point(s, curve) + Vector3(0, 0.05, 0)
		var tangent: Vector3 = game.path_point(minf(end, s + 0.04), curve) - game.path_point(maxf(0.0, s - 0.04), curve)
		var side := Vector3(-tangent.z, 0, tangent.x).normalized() * 0.7
		vertices.append(at - side - origin)
		vertices.append(at + side - origin)
		uvs.append(Vector2(float(i) / float(count), 0))
		uvs.append(Vector2(float(i) / float(count), 1))
		if i > 0:
			var k := i * 2
			indices.append_array(PackedInt32Array([k - 2, k, k - 1, k - 1, k, k + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## One interior pulse of a route field: flow cards on the kit clock, inside the true band.
## R11 (REVIEW_10-3): both legs SAMPLE the curve — a bend no longer strands the travelling
## card between three corner points; every point is a real path sample inside the band.
func _route_flow_pulse(f: Dictionary) -> void:
	if kit == null or not kit.cosmetics:
		return
	var el := str(f.get("element", "wind"))
	var curve: Curve3D = f.get("route_curve")
	if curve == null: curve = game.wb.curve
	var end: float = curve.get_baked_length() * 0.5
	var anchor: float = clampf(float(f.anchor_s), 0.0, end)
	var seg: float = clampf(float(f.route_radius), 0.3, 1.4)
	var steps := 6
	if str(f.route_flow.mode) == "converge":
		# the vortex gathers from both ends onto its centre (a distinct volume, REVIEW_9-9)
		for from_s in [anchor - seg, anchor + seg]:
			var leg: Array = []
			for j in range(steps + 1):
				var s: float = clampf(lerpf(from_s, anchor, float(j) / float(steps)), 0.0, end)
				leg.append(game.path_point(s, curve) + Vector3(0, 0.09, 0))
			kit.play([{"layer": "flow", "tex": "bb_swing", "size": .2, "life": .42, "n": 2, "ground": true}],
				leg[0], el, {"mode": "world", "points": leg})
	else:
		# the current travels along the real tangent, matching the shader's backward lane
		var leg: Array = []
		for j in range(2 * steps + 1):
			var s: float = clampf(anchor + seg - (2.0 * seg) * float(j) / float(2 * steps), 0.0, end)
			leg.append(game.path_point(s, curve) + Vector3(0, 0.09, 0))
		kit.play([{"layer": "flow", "tex": "hit_arrow", "size": .18, "life": .42, "n": 2, "ground": true}],
			leg[0], el, {"mode": "world", "points": leg})


func _el_of(kind: String) -> String:
	return {"fire_trail": "fire", "fire_field": "fire", "ash": "fire", "ash_crown": "fire", "lava_pool": "lava",
		"crater": "impact", "poison_trail": "poison", "v3_wet_ground": "water", "conductive_trail": "water"}.get(kind, "arcane")


func field_end(f: Dictionary) -> void:
	var id := int(f.get("fid", -1))
	if field_nodes.has(id):
		var n: Node3D = field_nodes[id].node
		var fk := str(field_nodes[id].f.get("kind", ""))
		field_nodes.erase(id)
		if is_instance_valid(n):
			if kit != null and kit.cosmetics and fk in ["fire_trail", "fire_field", "ash_crown", "lava_pool"]:
				kit.mote(n.position + Vector3(0, 0.12, 0), Vector3(0, 0.3, 0), Vector3.ZERO, 0.9, 0.5, "smoke", _pal(str(f.get("element", _el_of(fk))), "smoke"), 0.35, true, 0.0, 0.02, 1.6)
			for child in n.get_children():
				if child.has_meta("field_card") and kit != null: kit.release(child)
			n.queue_free()


## Damage numbers, plus the composition accent: every real damage instance (hits, grafted payloads, chained hops,
## area members, ticks) gets one small element accent on the struck body, merged per enemy + element inside a short
## window; its intensity follows the damage share of the enemy's HP, so deep/weak grafts stay quiet by themselves.
var _next_ability := ""
var _next_grade := 1


## Optional read-only display context for the immediately following damage_number() call
## (keeps combat.deal() and mock FixtureVFX.damage_number() signatures unchanged).
func set_next_ability(ab: String, grade := 1) -> void:
	_next_ability = ab
	_next_grade = grade


func damage_number(e, amount: float, el: String, is_crit := false, ability := "", grade := 1) -> void:
	if ability.is_empty() and not _next_ability.is_empty():
		ability = _next_ability
		grade = _next_grade
	_next_ability = ""
	_next_grade = 1
	if el == "shield" and is_instance_valid(e) and e.visible:
		game.audio.play("enemy.shield_hit", hit_point(e))
	if kit != null and kit.cosmetics and is_instance_valid(e) and e.visible:
		_accent(e, amount, el, is_crit, ability, grade)
	if not game.settings.get("numbers", true):
		return
	var k: int = e.eid
	if not numbers.has(k):
		numbers[k] = {"amount": 0.0, "el": el, "t": 0.0, "e": e}
	numbers[k].amount += amount
	numbers[k].el = el


func enemy_arrived(e) -> void:
	if e.kind == "boss":
		game.audio.play("boss.arrive")
	elif e.visible:
		game.audio.play("enemy.spawn", e.global_position)


func shield_break(e) -> void:
	if not is_instance_valid(e) or not e.visible:
		return
	if kit != null and kit.cosmetics:
		kit.play(Styles.layers("shield", "break"), hit_point(e), "shield", {"mode": "target", "b": Kit.body(e.kind), "limit": Kit.aura_limit(e.kind)})
	game.audio.play("enemy.shield_break", hit_point(e))
	if game.settings.get("numbers", true):
		var tr := preload("res://ui/i18n.gd")
		float_text(e.global_position, tr.t("enemy_shield_broken"), Color.WHITE, 30)


func _accent(e, amount: float, el: String, is_crit := false, ability := "", grade := 1) -> void:
	var e2 := _el(el)
	var key := "%d|%s" % [e.eid, e2]
	var window: float = float(Styles.budget().get("merge_window_s", 0.09))
	if kit.time - float(_accents.get(key, -INF)) >= window:
		_accents[key] = kit.time
		if _accents.size() > 4096:
			for k2 in _accents.keys():
				if kit.time - float(_accents[k2]) > 1.0: _accents.erase(k2)
		if el == "shield":
			monitor.shield_hit(e)
		else:
			var share := clampf(amount / maxf(float(e.max_hp), 1.0) * 5.0, 0.2, 1.0)
			var ab := ability if Styles.has_ability(ability) else ""
			var layers: Array = Styles.ability_layers(ab) if not ab.is_empty() else Styles.hit_accent(e2)
			kit.play(layers, hit_point(e), e2, _target_opts(e, {"intensity": 0.45 + 0.5 * share, "grade": clampi(grade, 1, 5)}))
	if is_crit:
		var crit_key := "%d|crit" % e.eid
		if kit.time - float(_accents.get(crit_key, -INF)) >= window:
			_accents[crit_key] = kit.time
			kit.play(Styles.crit_layers(e2, ability), hit_point(e), e2, _target_opts(e, {"intensity": 1.15, "grade": clampi(grade, 1, 5)}))



var _floater_pool: Array[Label3D] = []

func float_text(at: Vector3, text: String, c: Color, size := 34) -> void:
	if floaters.size() >= MAX_FLOATERS: return
	var l: Label3D
	if not _floater_pool.is_empty():
		l = _floater_pool.pop_back()
		l.visible = true
	else:
		l = Label3D.new()
		l.outline_modulate = Color(0.10, 0.07, 0.06, 0.92)
		l.outline_size = 8
		l.pixel_size = 0.012
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 3
		l.font = game.font_bold
		add_child(l)
	l.text = text
	l.modulate = c
	l.font_size = size
	l.position = at + Vector3(rng.randf_range(-0.24, 0.24), 1.12, 0)
	l.scale = Vector3.ONE * 1.24
	floaters.append({"node": l, "age": 0.0, "life": 0.92})


# ------------------------------------------------------------------ update

func _advance_placement_effects() -> void:
	var real_dt := preload("res://ui/ui_motion.gd").real_delta(self)
	if _placement_kit != null and _placement_kit.busy():
		_placement_kit.step(real_dt)
	if not fx.is_empty():
		_update_fx(real_dt, true)


func _process(dt: float) -> void:
	PerfS.begin("vfx")
	_process_inner(dt)
	PerfS.end("vfx")


func _process_inner(dt: float) -> void:
	if _crowd != null:
		_crowd.step(dt)  # Match the full summon tweens, including while gameplay is paused.
	var wave_busy: bool = monitor != null and monitor.waves.busy()
	var enemy_fx_busy: bool = enemy_fx != null and enemy_fx.busy()
	var kit_busy: bool = kit != null and (wave_busy or kit.busy() or (monitor != null and monitor.active() and not game.enemies.is_empty()) or not field_nodes.is_empty() or enemy_fx_busy)
	# No timers or callbacks exist without records; retain the last ribbon clear.
	if not kit_busy and movers.is_empty() and links.is_empty() and fx.is_empty() and numbers.is_empty() and floaters.is_empty() and field_nodes.is_empty() and link_mesh.get_surface_count() == 0 and ribbon_mesh.get_surface_count() == 0:
		if kit != null: _sync_quality()
		return
	var sdt: float = dt * game.time_mult()   # world VFX follow the simulation speed (paused -> frozen)
	if kit != null:
		_sync_quality()
		PerfS.begin("vfx_kit_step")
		kit.step(sdt)
		if enemy_fx != null:
			enemy_fx.step(sdt)
		PerfS.end("vfx_kit_step")
		PerfS.begin("vfx_monitor")
		if monitor != null and sdt > 0.0:
			monitor.step(sdt)
		elif monitor != null:
			monitor.waves.step()  # paused fronts retain position; removed/disabled fronts still release
		PerfS.end("vfx_monitor")
	# (no early return at sdt == 0: field visuals still sync to the gameplay state — field age, route flow cards —
	# while paused; quality pass 2026-11-27, vfx_round10/11/13)
	PerfS.begin("vfx_movers")
	_update_movers(sdt)
	PerfS.end("vfx_movers")
	PerfS.begin("vfx_fx")
	_update_fx(sdt)
	PerfS.end("vfx_fx")
	PerfS.begin("vfx_links")
	_draw_links(sdt)
	PerfS.end("vfx_links")
	PerfS.begin("vfx_fields_nums")
	# flush accumulated damage numbers ~4x per second per enemy
	if not numbers.is_empty():
		for k in numbers.keys():
			var n: Dictionary = numbers[k]
			n.t += sdt
			if n.t >= 0.25:
				if n.amount >= 0.5 and is_instance_valid(n.e):
					var fsz := 38 if n.amount >= 250.0 else (34 if n.amount >= 80.0 else 30)
					float_text(n.e.global_position, str(roundi(n.amount)), col(n.el, "hot").lerp(Color.WHITE, 0.25), fsz)
				numbers.erase(k)
	for i in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[i]
		f.age += sdt
		var l: Label3D = f.node
		var u: float = clampf(f.age / f.life, 0.0, 1.0)
		l.position.y += sdt * (1.35 * (1.0 - 0.62 * u))
		var sc := lerpf(1.24, 1.0, clampf(f.age / 0.14, 0.0, 1.0))
		l.scale = Vector3.ONE * sc
		l.modulate.a = 1.0 - smoothstep(0.55, 1.0, u)
		if f.age >= f.life:
			floaters.remove_at(i)
			if is_instance_valid(l):
				if _floater_pool.size() < MAX_FLOATERS:
					l.visible = false
					_floater_pool.append(l)
				else:
					l.queue_free()
	for id in field_nodes:
		var fn: Dictionary = field_nodes[id]
		var f: Dictionary = fn.f
		var a := clampf(float(f.left) / maxf(float(f.dur), 0.01), 0.0, 1.0)
		(fn.mat as ShaderMaterial).set_shader_parameter("strength", minf(1.0, a * 3.0))
		(fn.mat as ShaderMaterial).set_shader_parameter("sim_time", game.now if bool(fn.get("strip", false)) else (float(f.dur) - float(f.left)))
		if bool(fn.get("strip", false)):
			_rebuild_strip_mesh(fn)
		elif f.has("route_flow"):
			var radius := float(f.route_radius)
			if not is_equal_approx(radius, float(fn.route_mesh_radius)):
				var curve: Curve3D = f.get("route_curve")
				if curve == null: curve = game.wb.curve
				var band: MeshInstance3D = fn.route_mesh
				band.mesh = _route_field_mesh(f, curve, (fn.node as Node3D).position, fn.mat)
				fn.route_mesh_radius = radius
		elif f.has("r"):
			var br := maxf(0.1, float(f.get("vis_base_r", f.get("base_r", fn.get("base_r", float(f.r))))))
			var gr := clampf(float(f.r) / br, 0.25, 4.0)
			if absf(gr - float(fn.get("last_grow", 1.0))) > 0.005:
				fn["last_grow"] = gr
				var tw = fn.get("pop_tween")
				if tw != null and tw.is_valid(): tw.kill()
				(fn.node as Node3D).scale = Vector3(gr, 1.0, gr)
		for extra in fn.get("extra_mats", []):
			(extra as ShaderMaterial).set_shader_parameter("strength", minf(1.0, a * 3.0))
			(extra as ShaderMaterial).set_shader_parameter("sim_time", float(f.dur) - float(f.left))
		for card in (fn.node as Node3D).get_children():
			if card.has_meta("bubble_base"):
				var age: float = float(f.dur) - float(f.left)
				var phase: float = fposmod(age * 0.85 + float(card.get_meta("bubble_phase")), 1.0)
				var swell: float = sin(phase * PI)
				var base: Vector3 = card.get_meta("bubble_base")
				card.scale = base * Vector3(0.50 + swell * 0.55, 0.18 + swell * 1.15, 0.50 + swell * 0.55)
				card.position.y = 0.04 + swell * 0.14
			if card.has_meta("field_card") and card.name not in ["VortexEye", "VortexFunnel"]:
				(card as MeshInstance3D).set_instance_shader_parameter("fade", minf(1.0, a * 3.0))
		if fn.has("flow"):
			# route bands keep pulsing their interior while they live (REVIEW_9-9)
			fn.flow.acc += sdt
			while float(fn.flow.acc) >= 0.45:
				fn.flow.acc -= 0.45
				_route_flow_pulse(f)
	PerfS.end("vfx_fields_nums")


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


## Drop every in-flight mover WITHOUT delivering its callback (tools that rewind the simulation between isolated
## sims, VN3-8: a bolt/meteor from the previous sim must not land in the next one). Live play never calls this.
func drop_movers() -> void:
	for m in movers:
		if is_instance_valid(m.node):
			_release_head(m.node)
		if m.has("shadow") and is_instance_valid(m.shadow):
			m.shadow.queue_free()
	movers.clear()


func _update_movers(dt: float) -> void:
	if movers.is_empty():
		return
	var arrived: Array = []
	var keep_idx := 0
	for i in movers.size():
		var m: Dictionary = movers[i]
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
		var max_tail: float = float(m.get("trail_length", TRAIL_LENGTH))
		var tail_length := 0.0
		for ti in range(m.trail.size() - 1, 0, -1):
			var segment: float = m.trail[ti].distance_to(m.trail[ti - 1])
			if tail_length + segment > max_tail:
				var edge: Vector3 = m.trail[ti].lerp(m.trail[ti - 1], (max_tail - tail_length) / segment)
				m.trail = m.trail.slice(ti)
				m.trail.push_front(edge)
				break
			tail_length += segment
		if m.has("shadow"):
			var sh: Node3D = m.shadow
			sh.scale = Vector3.ONE * lerpf(0.2, 1.0, u)
		_wake(m, p, prev, dt)
		if u >= 1.0:
			arrived.append(m)
		else:
			if keep_idx != i:
				movers[keep_idx] = m
			keep_idx += 1
	if keep_idx != movers.size():
		movers.resize(keep_idx)
	for m in arrived:
		var n: Node3D = m.node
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
	var ws := _wake_style(str(m.get("trail_style", m.style)), big)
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
	last_arrival = {"kind": str(m.get("kind", "projectile")), "el": e2}
	var dir: Vector3 = (m.to - m.from).normalized()
	match str(m.get("kind", "projectile")):
		"meteor":
			var pos := Vector3(m.to.x, kit.ground_y(m.to), m.to.z)
			kit.play(Styles.layers(e2, "area"), pos, e2, {"mode": "area", "R": 0.9})
		"blob":
			var blob_o: Dictionary = _target_opts(m.target if m.target != null and is_instance_valid(m.target) else null, {"dir": dir})
			kit.play(Styles.layers(e2, "impact"), m.to, e2, blob_o)
		"pierce_bolt":
			kit.play([{"layer": "burst", "shape": "spark", "n": 4, "speed": 0.9, "life": 0.22, "size": 0.08, "color": "core", "world": true}], m.to, e2, {"mode": "world"})
		_:
			var tgt = m.target if m.target != null and is_instance_valid(m.target) else null
			var inten := 0.65 if m.get("soft_hit", false) else (0.9 + 0.08 * float(int(m.get("grade", 1)) - 1))
			var hit_o: Dictionary = _target_opts(tgt, {"dir": dir * 0.6, "intensity": inten}) if tgt != null else _point_opts({"dir": dir * 0.6, "intensity": inten})
			kit.play(Styles.layers(e2, "impact"), m.to, e2, hit_o)
			if m.get("soft_hit", false):
				_family("link_impact", m.to, e2, hit_o)
			if tgt != null:
				_accents["%d|%s" % [tgt.eid, e2]] = kit.time     # the impact already shows this hit


func _update_fx(dt: float, real_time := false) -> void:
	for f in fx.duplicate():
		if bool(f.get("real_time", false)) != real_time:
			continue
		f.age += dt
		var n = f.node
		if not is_instance_valid(n):
			fx.erase(f)
			continue
		if n is CPUParticles3D:
			(n as CPUParticles3D).speed_scale = 1.0 / maxf(Engine.time_scale, 0.0001) if real_time else maxf(game.time_mult(), 0.0001)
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
			"orbit":
				# R11 (REVIEW_10-1): a held status-loop root turning around the enemy's axis —
				# stun stars genuinely CIRCLE the head instead of spinning in place.
				n.rotation.y += dt * float(f.get("speed", 1.0))
			"shell":
				var e = f.e
				if not is_instance_valid(e) or not e.alive or game.now >= float(e.frozen_until):
					if is_instance_valid(e):
						e.remove_meta("ice_shell")
						if e.alive:                     # thaw: a few shards fall away, the enemy is no longer frozen
							if kit != null and kit.cosmetics:
								kit.play([{"layer": "pack", "fx": "bb_status_shatter", "size": .45, "life": .3, "world": true,
										"colors": {"primary_color": "mid", "secondary_color": "core", "tertiary_color": "body"},
										"params": {"edge_hardness": 1.0, "emission": 1.0}, "hide": ["Glow"],
										"hdr": 1.0, "tone": "duo", "blend": "mix", "ink": 0.0, "erosion": .65},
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
			"loop_flip":
				# held pack/flip card (mana-mark sigil, haste ground rune): turns on its own roll and thins out at the end.
				if n is GeometryInstance3D:
					(n as GeometryInstance3D).set_instance_shader_parameter("roll", float(f.get("roll0", 0.0)) + float(f.get("spin", 0.0)) * f.age)
					(n as GeometryInstance3D).set_instance_shader_parameter("fade", (1.0 - smoothstep(0.85, 1.0, t)) * float(f.get("fade_k", 1.0)))
		if f.age >= f.life:
			fx.erase(f)
			_release_fx(f)


func _draw_links(dt: float) -> void:
	if movers.is_empty() and links.is_empty():
		if link_mesh.get_surface_count() > 0:
			link_mesh.clear_surfaces()
		if ribbon_mesh.get_surface_count() > 0:
			ribbon_mesh.clear_surfaces()
		return
	if link_mesh.get_surface_count() > 0:
		link_mesh.clear_surfaces()
	_rb.clear()
	var crowded_trails := movers.size() > 40
	for m in movers:
		if m.trail.size() > 1:
			var st: Dictionary = Styles.element(str(m.get("trail_style", m.get("style", _el(str(m.el))))))
			var mode: int = int(st.get("trail_mode", 0))
			var big: bool = m.get("big", false)
			var wd: float = float(m.get("trail_width", trail_width if not big else 0.25 * CONTACT_SCALE))
			if kit != null:
				var e2 := str(m.get("trail_style", m.get("style", _el(str(m.el)))))
				_strip(m.trail, wd, Styles.color(e2, "body"), 0.85, mode, true, 1.0, true)
				if crowded_trails:          # controlled degrade: > 40 trails keep only their body strip
					continue
				_strip(m.trail, wd * 0.18, Styles.duo(e2, true), 0.9, mode, true, 1.0, true)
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
				# bold toon beam (Binbun-style twisted outer + hard edge): outer body 2.2x, element core band, thin hot line
				_strip(pts, w * 1.4, Styles.color(str(l.el), "body"), 0.9 * env, 9, false, 1.0, true)
				_strip(pts, w * 0.22, Styles.duo(str(l.el), true), 0.95 * env, 9, false, 1.1)       # r23/r25: narrower pale core
				_strip(pts, w * 0.035, Styles.duo(str(l.el), true), 0.35 * env, 0, false, 1.0)       # hairline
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
					l.pts = _zigzag(l.a, l.b, l.jag, r)     # sawtooth: sharp ~35° kinks inside the same sideways bound (VFX critic r9)
					l.extra = []
					for s in maxi(0, int(l.get("strands", 1)) - 1):
						l.extra.append(_zigzag(l.a, l.b, l.jag * 0.8, r))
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
				var am := 10     # contagion travels as separated packets (ribbon mode 10), coloured by the carried element (VFX critic r2)
				_strip(l.pts, l.w * 1.25, Styles.color(str(l.el), "dark"), env, am, false, 1.0, true)     # dark edge, clearly visible (critic r13/r14)
				_strip(l.pts, l.w, Styles.color(str(l.el), "mid"), env, am, false, 1.0, true)
				_strip(l.pts, l.w * 0.35, Styles.duo(str(l.el), true), 0.9 * env, am, false, 1.5)
			else:
				env *= 0.75 + 0.25 * sin(l.age * 90.0)
				var bc := Styles.color(str(l.el), "body")
				_strip(l.pts, l.w, bc, 0.9 * env, 3, false, 1.0, true)
				# two-tone bolt (VFX critic r11): dark body edge + element-core band; white only as the thin centre line
				_strip(l.pts, l.w * 0.20, Styles.duo(str(l.el), true), 0.95 * env, 3, false, 1.3)
				_strip(l.pts, l.w * 0.035, Styles.duo(str(l.el), true), 0.35 * env, 3, false, 1.2)      # r24/r25: pale core subordinate to violet
				for ex in l.get("extra", []):
					_strip(ex, l.w * 0.5, bc, 0.7 * env, 3, false, 1.0, true)
					_strip(ex, l.w * 0.10, Styles.duo(str(l.el), true), 0.8 * env, 3, false, 1.8)
		if t >= 1.0:
			links.erase(l)
	_flush_ribbons()


func _flush_ribbons() -> void:
	if _rb.is_empty():
		if ribbon_mesh.get_surface_count() > 0:
			ribbon_mesh.clear_surfaces()
		return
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


## Anime lightning: an alternating sawtooth (segments ~0.45 units, 4-10 of them) whose kinks swing to ±amp
## (± random 40 %) across the view, so the bolt reads angular while its sideways reach stays inside arc_amplitude.
func _zigzag(a: Vector3, b: Vector3, jag: float, r: RandomNumberGenerator) -> Array:
	var L := a.distance_to(b)
	var n := clampi(int(L / 0.45), 4, 10)
	var dir := (b - a).normalized()
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	var amp := arc_amplitude(a, b, jag)
	var pts := [a]
	var sgn := 1.0 if r.randf() < 0.5 else -1.0
	for i in range(1, n):
		var k := float(i) / float(n)
		pts.append(a.lerp(b, k) + side * sgn * amp * r.randf_range(0.6, 1.0) + Vector3.UP * r.randf_range(-0.3, 0.3) * amp)
		sgn = -sgn
	pts.append(b)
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


func ability_sound(op: Dictionary, target, pos: Vector2, ctx: Dictionary, slot := "") -> void:
	if game.audio == null or op.get("abilities", []).is_empty():
		return
	if is_instance_valid(target) and not target.visible:
		return
	var at: Vector3
	var target_id := -1
	if is_instance_valid(target):
		at = hit_point(target)
		target_id = target.eid
	else:
		var cell := Vector2i(pos.round())
		at = Vector3(pos.x * 2.0, game.cell_height(cell), pos.y * 2.0)
	game.audio.ability(op, at, int(ctx.get("tower", -1)), target_id,
		str(ctx.get("valid_hit_uid", ctx.get("delivery", ""))), slot)
