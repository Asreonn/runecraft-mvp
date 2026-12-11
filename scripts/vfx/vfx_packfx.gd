extends Node3D
## PackFX: plays the user-supplied BinbunVFX effect scenes (vfx_packs/, unchanged except their res:// paths; user
## 2026-11-22: "build the VFX from scratch directly with the assets I gave you") as pooled, element-coloured instances.
## data/vfx_packfx_v1.json lists every effect: scene, natural radius (world units, measured from a render), lifetime,
## which element palette keys feed the controller's primary / secondary / tertiary colours, and a pool cap.
## Instances are pooled per (effect, element): materials are duplicated once per instance and coloured once, so two
## elements never repaint each other. Particles run in local space so node scale shrinks the whole effect (velocities
## included). Lights and audio of the source scenes are disabled (performance, the game has its own sound).
## R9: attach()/release_attached() are the pooled projectile-head path (per effect+element+overrides); spawn() and
## attach() apply scene script properties (o.props, e.g. bb_base_beam's beam_length) after the node enters the tree.
## View only: nothing here is read by gameplay; headless runs never spawn anything (kit.cosmetics is false).

const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const FIRE_PARTICLE_SCALED := preload("res://vfx_packs/custom/fire_particle_scaled.gdshader")
const PATH := "res://data/vfx_packfx_v1.json"

var kit
var reg: Dictionary = {}
var _scenes: Dictionary = {}       # fx id -> PackedScene
var _idle: Dictionary = {}         # "fx|el" -> Array[Node3D]
var _live: Array = []              # [{node, key, until}]
var _count: Dictionary = {}        # "fx|el" -> instances created
var spawned := 0
var skipped := 0
# All native instances (including actor-attached loops) share the kit's simulation clock.
var _clocks: Dictionary = {}
var _clock_shaders: Dictionary = {}


func setup(k) -> void:
	kit = k
	name = "PackFX"
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	reg = parsed.get("fx", {}) if parsed is Dictionary else {}


func has_fx(id: String) -> bool:
	return reg.has(id)


## Natural radius (world units) of an effect at scale 1.
func radius_of(id: String) -> float:
	return float(reg.get(id, {}).get("radius", 1.0))


## Plays effect `id` at `at` with a visual radius of `radius` world units in the colours of element `el`.
## o: yaw (radians; random when absent), up (Vector3 offset), life (seconds override), basis (full orientation),
## colors (palette keys per controller colour), squash (< 1 flattens), hide (child node names drawn on no render layer:
## e.g. the scenes' soft "Glow" planes that washed areas out, critic r20), params (shader uniform overrides on every
## material that declares them, e.g. {"edge_hardness": 1.0, "emission": 1.2}: hard toon edges, no yellow/white wash).
func spawn(id: String, at: Vector3, el: String, radius: float, o: Dictionary = {}) -> Node3D:
	var r: Dictionary = reg.get(id, {})
	if r.is_empty():
		return null
	var cols: Dictionary = o.get("colors", {})        # per-use palette keys (e.g. fire ring in body / dark tones)
	var hide: Array = o.get("hide", [])
	var prm: Dictionary = o.get("params", {})
	var key := id + "|" + el + ("|" + JSON.stringify(cols) if not cols.is_empty() else "") + ("|-" + ",".join(PackedStringArray(hide)) if not hide.is_empty() else "") \
		+ ("|p" + JSON.stringify(prm) if not prm.is_empty() else "")
	var n: Node3D = _take(id, key, r, el, cols, hide, prm)
	if n == null:
		skipped += 1
		return null
	var s: float = maxf(radius, 0.01) / maxf(float(r.get("radius", 1.0)), 0.01)
	var b: Basis = o.get("basis", Basis(Vector3.UP, float(o.get("yaw", kit.rng.randf() * TAU))))
	var sq: float = float(o.get("squash", 1.0))      # < 1 flattens tall walls (fire ring) toward the ground
	n.global_transform = Transform3D(b.scaled(Vector3(s, s * sq, s)), at + o.get("up", Vector3.ZERO))
	n.set_meta("packfx_radius", radius)        # measured visible radius (size probes use it, not particle culling boxes)
	n.visible = true
	_restart(n)
	_apply_props(n, o.get("props", {}))        # scene script variables (e.g. bb_base_beam beam_length) after tree entry
	_live.append({"node": n, "key": key, "until": kit.time + float(o.get("life", r.get("life", 1.0)))})
	spawned += 1
	return n


## Applies scene script properties after the node is in the tree. Vendor setters (beam_length -> _reset_pivot)
## need their cached node references, which only exist once _enter_tree has run.
func _apply_props(n: Node3D, props: Dictionary) -> void:
	for k in props:
		if k in n:
			n.set(k, props[k])


## Attaches an effect (projectile head, blob mantle, aura) to `parent`; the caller frees / releases the parent.
## Pooled per (effect, element, overrides) like spawn(); release_attached() parks it. o: colors / hide / params.
func attach(id: String, parent: Node3D, el: String, radius: float, o: Dictionary = {}) -> Node3D:
	var r: Dictionary = reg.get(id, {})
	if r.is_empty() or parent == null:
		return null
	var cols: Dictionary = o.get("colors", {})
	var hide: Array = o.get("hide", [])
	var prm: Dictionary = o.get("params", {})
	var key := "att|" + id + "|" + el + ("|" + JSON.stringify(cols) if not cols.is_empty() else "") \
		+ ("|-" + ",".join(PackedStringArray(hide)) if not hide.is_empty() else "") \
		+ ("|p" + JSON.stringify(prm) if not prm.is_empty() else "")
	var pool: Array = _attach_idle.get(key, [])
	var n: Node3D = pool.pop_back() if not pool.is_empty() else _make(id, r, el, cols, hide, prm)
	if n == null:
		return null
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	parent.add_child(n)
	n.scale = Vector3.ONE * (maxf(radius, 0.01) / maxf(float(r.get("radius", 1.0)), 0.01))
	n.set_meta("packfx_radius", radius)
	n.set_meta("attach_key", key)
	n.visible = true
	_restart(n)
	_apply_props(n, o.get("props", {}))
	return n


## Parks an attached instance (projectile head landed, blob dissolved) back on its pool key.
func release_attached(n: Node3D) -> void:
	if n == null or not is_instance_valid(n):
		return
	_park(n)
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	add_child(n)
	var key: String = str(n.get_meta("attach_key", ""))
	if key == "":
		n.queue_free()
		return
	var pool: Array = _attach_idle.get(key, [])
	if pool.size() >= 24:
		n.queue_free()
		return
	pool.append(n)
	_attach_idle[key] = pool


## Status state loops (user 22 Nov: "VFX must show the function"): a looping effect that stays on the enemy for as long as
## the status lasts (burning = real fire on the body). Pooled per (effect, element, overrides); `release_loop` parks it.
var _loop_idle: Dictionary = {}       # key -> Array[Node3D]
var _attach_idle: Dictionary = {}     # "att|id|el|overrides" -> Array[Node3D] (projectile heads, blob mantles)
var loops_live := 0

func attach_loop(id: String, parent: Node3D, el: String, radius: float, local: Vector3, o: Dictionary = {}) -> Node3D:
	var r: Dictionary = reg.get(id, {})
	if r.is_empty() or parent == null:
		return null
	var cols: Dictionary = o.get("colors", {})
	var hide: Array = o.get("hide", [])
	var prm: Dictionary = o.get("params", {})
	var key := "loop|" + id + "|" + el + "|" + JSON.stringify(cols) + JSON.stringify(hide) + JSON.stringify(prm)
	var pool: Array = _loop_idle.get(key, [])
	var n: Node3D = pool.pop_back() if not pool.is_empty() else _make(id, r, el, cols, hide, prm, true)
	if n == null:
		return null
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	parent.add_child(n)
	n.position = local
	n.scale = Vector3.ONE * (maxf(radius, 0.01) / maxf(float(r.get("radius", 1.0)), 0.01))
	n.set_meta("packfx_radius", radius)
	# Body loops keep sparse native particles, with explicit finite trajectories. Duplicate
	# the process resource once per pooled scene; other uses of the vendor pack are untouched.
	if id in ["bb_basic_fire_01", "bb_ball_evil_01"] and not n.has_meta("compact_particles"):
		for particle in n.find_children("*", "GPUParticles3D", true, false):
			particle.amount = 12
			particle.lifetime = 0.6
			var process := (particle.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
			process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			process.emission_sphere_radius = 0.45
			process.initial_velocity_min = 0.0; process.initial_velocity_max = 0.0
			process.radial_accel_min = 0.0; process.radial_accel_max = 0.0
			process.gravity = Vector3(0, 0.8, 0)
			process.scale_min = 0.25; process.scale_max = 0.25
			process.scale_curve = null
			particle.process_material = process
		n.set_meta("compact_particles", true)
	n.set_meta("loop_key", key)
	n.visible = true
	_restart(n)
	loops_live += 1
	return n


func release_loop(n: Node3D) -> void:
	if n == null or not is_instance_valid(n):
		return
	_park(n)
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	add_child(n)
	var key: String = str(n.get_meta("loop_key", ""))
	var pool: Array = _loop_idle.get(key, [])
	pool.append(n)
	_loop_idle[key] = pool
	loops_live = maxi(0, loops_live - 1)


var _active_clocks: Dictionary = {}

func step(dt: float) -> void:
	var rate: float = maxf(float(kit.game.time_mult()), 0.) if kit.game != null else 1.
	if not _active_clocks.is_empty():
		for id in _active_clocks.keys():
			var clock: Dictionary = _active_clocks[id]
			if not is_instance_valid(clock.node):
				_active_clocks.erase(id)
				_clocks.erase(id)
				continue
			if not clock.active:
				_active_clocks.erase(id)
				continue
			clock.time += maxf(dt, 0.)
			for particle in clock.particles:
				particle.speed_scale = rate * float(particle.get_meta("pack_base_speed", 1.))
			for player in clock.players:
				if dt > 0.: player.advance(dt)
				if clock.node.has_meta("loop_key") and not player.is_playing():
					var clip := "main" if player.has_animation("main") else "open"
					if player.has_animation(clip):
						player.play(clip)
						player.advance(0.)
			for material in clock.materials:
				material.set_shader_parameter("pack_time", clock.time)
	for i in range(_live.size() - 1, -1, -1):
		var L: Dictionary = _live[i]
		if kit.time >= float(L.until) or not is_instance_valid(L.node):
			_live.remove_at(i)
			if is_instance_valid(L.node):
				_park(L.node)
				var pool: Array = _idle.get(L.key, [])
				pool.append(L.node)
				_idle[L.key] = pool


func clear_all() -> void:
	for L in _live:
		if is_instance_valid(L.node):
			_park(L.node)
			var pool: Array = _idle.get(L.key, [])
			pool.append(L.node)
			_idle[L.key] = pool
	_live.clear()


func stats() -> Dictionary:
	return {"live": _live.size(), "spawned": spawned, "skipped": skipped, "loops": loops_live}


# ------------------------------------------------------------------ pooling

func _take(id: String, key: String, r: Dictionary, el: String, cols: Dictionary = {}, hide: Array = [], prm: Dictionary = {}) -> Node3D:
	var pool: Array = _idle.get(key, [])
	if not pool.is_empty():
		return pool.pop_back()
	if int(_count.get(key, 0)) >= int(r.get("pool", 6)):
		return null
	var n := _make(id, r, el, cols, hide, prm)
	if n == null:
		return null
	add_child(n)
	_count[key] = int(_count.get(key, 0)) + 1
	return n


func _make(id: String, r: Dictionary, el: String, over: Dictionary = {}, hide: Array = [], prm: Dictionary = {}, body_loop := false) -> Node3D:
	if not _scenes.has(id):
		var ps = load(str(r.get("scene", "")))
		_scenes[id] = ps if ps is PackedScene else null
	var ps: PackedScene = _scenes[id]
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	_prepare(n, body_loop)
	# hidden parts keep their node (the scene's AnimationPlayer tracks still resolve) but render on no layer
	for nm in hide:
		var c := n.find_child(str(nm), true, false)
		if c is VisualInstance3D:
			(c as VisualInstance3D).layers = 0
	# colours from the element palette (keys per effect; defaults: core / body / dark)
	var cols: Dictionary = r.get("colors", {}).duplicate()
	cols.merge(over, true)
	for prop in ["primary_color", "secondary_color", "tertiary_color"]:
		var pk: String = str(cols.get(prop, {"primary_color": "body", "secondary_color": "mid", "tertiary_color": "body"}[prop]))
		if prop in n:
			n.set(prop, Styles.color(el, "hot") if over.get(prop, "") == "hot" else Styles.duo(el, pk in ["core", "mid", "hot"]))
		_set_params(n, prop, Styles.color(el, "hot") if over.get(prop, "") == "hot" else Styles.duo(el, pk in ["core", "mid", "hot"]))
	for k in prm:
		_set_params(n, str(k), prm[k])
	if "light_enable" in n:
		n.set("light_enable", false)
	return n


## Per-instance materials, local-space particles, no lights / audio. Runs before the node enters the tree, so the
## controllers' cached material lists see the duplicates.
func _prepare(root: Node, body_loop := false) -> void:
	if "autoplay" in root: root.set("autoplay", false)
	var clock := {"node":root, "active":false, "time":0., "particles":[], "players":[], "materials":[]}
	_clocks[root.get_instance_id()] = clock
	var stack: Array = [root]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if c is GeometryInstance3D and (c as GeometryInstance3D).material_override != null:
			(c as GeometryInstance3D).material_override = (c as GeometryInstance3D).material_override.duplicate()
			var material = (c as GeometryInstance3D).material_override
			# The vendor fire billboard discards MODEL_MATRIX scale. Adapt only the local
			# material copy; the source scene/shader and all its controller tracks stay intact.
			if body_loop and material is ShaderMaterial and material.shader != null and material.shader.resource_path == "res://vfx_packs/BinbunVFX_Vol2/FlameFX/shader/fire_particle.gdshader":
				material.shader = FIRE_PARTICLE_SCALED
			if material is ShaderMaterial and material.shader != null and "TIME" in material.shader.code:
				var source: Shader = material.shader
				if not _clock_shaders.has(source):
					var timed := Shader.new()
					var regex := RegEx.create_from_string("\\bTIME\\b")
					timed.code = regex.sub(_expanded_shader(source.code, source.resource_path), "pack_time", true).replace("shader_type spatial;", "shader_type spatial;\nuniform float pack_time = 0.0;")
					_clock_shaders[source] = timed
				material.shader = _clock_shaders[source]
				clock.materials.append(material)
		if c is GPUParticles3D:
			clock.particles.append(c)
			c.set_meta("pack_base_speed", c.speed_scale)
			(c as GPUParticles3D).local_coords = true
			(c as GPUParticles3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if c is AnimationPlayer:
			(c as AnimationPlayer).callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			clock.players.append(c)
		if c is Light3D:
			(c as Light3D).visible = false
			(c as Light3D).light_energy = 0.0
		if c is AudioStreamPlayer3D:
			(c as AudioStreamPlayer3D).stream = null
			(c as AudioStreamPlayer3D).autoplay = false
		for ch in c.get_children():
			stack.push_back(ch)


func _set_params(root: Node, param: String, v: Variant) -> void:
	var stack: Array = [root]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if c is GeometryInstance3D:
			var m = (c as GeometryInstance3D).material_override
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
				for u in (m as ShaderMaterial).shader.get_shader_uniform_list():
					if str(u.name) == param:
						if v is Color and int(u.type) == TYPE_VECTOR3:
							(m as ShaderMaterial).set_shader_parameter(param, Vector3(v.r, v.g, v.b))
						else:
							(m as ShaderMaterial).set_shader_parameter(param, v)
		for ch in c.get_children():
			stack.push_back(ch)


func _restart(n: Node3D) -> void:
	var id := n.get_instance_id()
	var clock: Dictionary = _clocks.get(id, {})
	if not clock.is_empty():
		clock.active = true
		clock.time = 0.
		_active_clocks[id] = clock
		var rate: float = maxf(float(kit.game.time_mult()), 0.) if kit.game != null else 1.
		for material in clock.materials: material.set_shader_parameter("pack_time", 0.)
		for particle in clock.particles:
			particle.speed_scale = rate * float(particle.get_meta("pack_base_speed", 1.))
			(particle as GPUParticles3D).restart()
		for player in clock.players:
			var clip := "main" if player.has_animation("main") else "open"
			if player.has_animation(clip):
				player.play(clip)
				player.seek(0., true)
				player.advance(0.)
		return
	for p in n.find_children("*", "GPUParticles3D", true, false):
		(p as GPUParticles3D).restart()
	for player in n.find_children("*", "AnimationPlayer", true, false):
		var clip := "main" if player.has_animation("main") else "open"
		if player.has_animation(clip):
			player.play(clip)
			player.seek(0., true)
			player.advance(0.)


func _park(n: Node3D) -> void:
	var id := n.get_instance_id()
	_active_clocks.erase(id)
	n.visible = false
	var clock: Dictionary = _clocks.get(id, {})
	if not clock.is_empty():
		clock.active = false
		for p in clock.particles:
			(p as GPUParticles3D).emitting = false
		for ap in clock.players:
			(ap as AnimationPlayer).stop()
		return
	for p in n.find_children("*", "GPUParticles3D", true, false):
		(p as GPUParticles3D).emitting = false
	for ap in n.find_children("*", "AnimationPlayer", true, false):
		(ap as AnimationPlayer).stop()


## Shader.code does not resolve relative includes on anonymous runtime resources.
## Expand the vendor source without changing its files or include search directory.
func _expanded_shader(code: String, path: String) -> String:
	var include := RegEx.create_from_string("(?m)^\\s*#include [\"]([^\"]+)[\"]")
	for found in include.search_all(code):
		var target: String = found.get_string(1)
		if not target.begins_with("res://"): target = path.get_base_dir().path_join(target)
		var nested := _expanded_shader(FileAccess.get_file_as_string(target), target)
		code = code.replace(found.get_string(), nested)
	return code
