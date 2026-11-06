extends RefCounted
## Inspect actual effect meshes/emitter envelopes, including maximum animation expansion.
## Radii are world units; particle bounds assume full-speed outward travel for their whole life.
const VFX := preload("res://scripts/vfx.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const CASES := ["flash", "projectile", "projectile_trail", "projectile_impact", "beam", "link_lava", "link_bullet", "link_beam", "link_fragment", "link_status", "link_chain", "burst", "tick", "puff", "freeze", "stun", "mark", "push", "shard", "meteor", "meteor_trail", "meteor_impact", "mini_meteor", "summon", "eruption", "lava_blob", "focus", "area", "area_cosmetic", "field", "field_cosmetic", "freeze_thaw"]

static func measure(g, source = VFX) -> Array:
	var rows := []
	var bodies := ["normal", "fast", "brute", "boss"]
	for kind in bodies:
		for effect in CASES:
			var v = source.new()
			g.add_child(v); v.setup(g, g.cam); v.set_process(false)
			var e := Enemy.new()
			e.kind = kind; e.frozen_until = g.now + 1.0
			g.add_child(e)
			_emit(v, e, effect)
			var radius := 0.0
			var trail_length := 0.0
			for record in v.fx:
				if effect.ends_with("_trail"): continue
				if effect.ends_with("_cosmetic") and not record.node is CPUParticles3D: continue
				radius = maxf(radius, _record_radius(record, 1.0 if source == VFX else 1.3))
			if effect == "field":
				for entry in v.field_nodes.values():
					entry.node.scale = Vector3.ONE
					radius = maxf(radius, _mesh_radius(entry.node, Transform3D.IDENTITY) * 1.1)
			for mover in v.movers:
				if effect.ends_with("_trail"): continue
				radius = maxf(radius, _mesh_radius(mover.node, Transform3D.IDENTITY))
				if mover.has("shadow"):
					mover.shadow.scale = Vector3.ONE
					radius = maxf(radius, _mesh_radius(mover.shadow, Transform3D.IDENTITY))
			for link in v.links:
				if link.kind == "beam":
					radius = maxf(radius, float(v.get("beam_width")) if v.get("beam_width") != null else 0.26)
				else:
					# Maximum sum of midpoint displacement over all four levels, plus strip half-width.
					var amp: float = float(link.jag) * link.a.distance_to(link.b)
					if v.has_method("arc_amplitude"): amp = v.arc_amplitude(link.a, link.b, link.jag)
					radius = maxf(radius, float(link.w) + sqrt(2.0) * amp * (1.0 + 0.52 + pow(0.52, 2) + pow(0.52, 3)))
			if effect.ends_with("_trail"):
				for frame in 9: v._update_movers(1.0 / 60.0)
				for mover in v.movers:
					for i in range(1, mover.trail.size()): trail_length += mover.trail[i].distance_to(mover.trail[i - 1])
				for mover in v.movers: mover.trail = [Vector3.ZERO, Vector3(2, 0, 0), Vector3(4, 0, 0)]
				v._draw_links(0.0)
				for si in v.link_mesh.get_surface_count():
					for vertex in v.link_mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
						radius = maxf(radius, Vector2(vertex.y, vertex.z).length())
			var area: bool = effect in ["mark", "area", "field"]
			var body: float = Lanes.radius(kind) * 2.0
			rows.append({"effect": effect, "enemy": kind, "body_radius": body,
				"visual_radius": radius, "trail_length": trail_length, "limit": body + 0.03,
				"scope": "gameplay_area" if area else "cosmetic", "within_limit": area or radius <= body + 0.030001})
			g.remove_child(e); e.free()
			g.remove_child(v); v.free()
	return rows

static func _emit(v, e, effect: String) -> void:
	var a := Vector3.ZERO
	var b := Vector3(4, 0, 0)
	match effect:
		"flash": v.flash(a, Color.WHITE)
		"projectile", "projectile_impact", "projectile_trail":
			v.projectile(b, e, "fire", "fire", Callable())
			if effect == "projectile_impact": v._update_movers(100.0)
		"beam": v.beam(a, b, "light")
		"link_lava": v.link(a, b, "lava", "lav")
		"link_bullet": v.link(a, b, "fire", "mermi")
		"link_beam": v.link(a, b, "light", "ışın")
		"link_fragment": v.link(a, b, "ice", "parça")
		"link_status": v.link(a, b, "poison", "durum")
		"link_chain": v.link(a, b, "electric", "seker")
		"burst": v.burst(a, "blood", 1.4)
		"tick": v.tick(e, "fire")
		"puff": v.puff(a, Color.WHITE)
		"freeze": v.freeze(e, 1.0)
		"freeze_thaw":
			v.freeze(e, 1.0); e.frozen_until = -1.0; v._update_fx(0.01)
		"stun": v.stun(e)
		"mark": v.mark(e, 0.7, 1.0)
		"push": v.push(e)
		"shard": v.shard(a, e, 0)
		"meteor", "meteor_impact", "meteor_trail":
			v.meteor(a, 0.5, Callable())
			if effect == "meteor_impact": v._update_movers(100.0)
		"mini_meteor": v.mini_meteor(a)
		"summon":
			var n: Node3D = v.summon("summons/bug.glb", a, 0.8)
			n.scale = Vector3.ONE * 0.8
		"eruption": v.eruption(a)
		"lava_blob": v.lava_blob(a, e, 0.5, Callable())
		"focus": v.focus(e)
		"area", "area_cosmetic": v.area(a, 0.7, "fire")
		"field", "field_cosmetic": v.field_start({"fid": 1, "kind": "fire_field", "pos": Vector2.ZERO, "left": 1.0, "dur": 1.0})

static func _record_radius(f: Dictionary, flat_peak: float) -> float:
	var n: Node3D = f.node
	if n is CPUParticles3D:
		return n.initial_velocity_max * n.lifetime + (n.mesh as BoxMesh).size.length() * 0.5
	var radius := _mesh_radius(n, Transform3D.IDENTITY)
	match str(f.kind):
		"sprite": radius *= flat_peak if f.flat else 1.4
		"pop": radius *= 2.5
		"shell": radius *= 1.25
	return radius

static func _mesh_radius(n: Node3D, parent: Transform3D) -> float:
	# Ignore the effect's world placement; include local transforms of mesh descendants.
	var result := 0.0
	if n is MeshInstance3D and n.mesh != null:
		var box: AABB = n.mesh.get_aabb()
		for i in 8:
			var p: Vector3 = parent * (box.position + box.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1))
			result = maxf(result, p.length())
	for child in n.get_children():
		if child is Node3D:
			result = maxf(result, _mesh_radius(child, parent * child.transform))
	return result * n.scale.length() / sqrt(3.0) if parent == Transform3D.IDENTITY else result
