extends RefCounted
## Inspect actual effect meshes / emitter envelopes / batch particle envelopes, including maximum animation expansion.
## Radii are world units; particle bounds assume full-speed outward travel for their whole life.
## Scopes (VFX overhaul, 2026-11-08):
##   cosmetic       single-target cosmetics on or at an enemy: limit = DRAWN body radius + 0.03
##                  (lane radius × 2 world units × enemy VIEW_SCALE 1.6; AN10's rule, re-based on the drawn body)
##   actor          summon / meteor / field-cell cosmetics: bounded by half a tile (1.0 world unit), never by an enemy
##   gameplay_area  effects drawn at a true gameplay radius (area, mark, field): reported, not limited
## Links (beams, bolts, status arcs) are measured from the real ribbon geometry: the largest sideways distance of any
## ribbon vertex from the segment between its endpoints.
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const CASES := ["flash", "projectile", "projectile_trail", "projectile_impact", "beam", "link_lava", "link_bullet", "link_beam", "link_fragment", "link_status", "link_chain", "burst", "tick", "puff", "freeze", "stun", "mark", "push", "shard", "meteor", "meteor_trail", "meteor_impact", "mini_meteor", "summon", "eruption", "lava_blob", "focus", "area", "area_cosmetic", "field", "field_cosmetic", "freeze_thaw"]
const ACTOR := ["meteor", "meteor_trail", "meteor_impact", "mini_meteor", "summon", "eruption", "field_cosmetic"]
const AREA := ["mark", "area", "field", "area_cosmetic"]
const ACTOR_LIMIT := 1.0

static func limit_for(effect: String, kind: String) -> float:
	if effect in ACTOR: return ACTOR_LIMIT
	return Kit.limit(kind)

static func measure(g, source = VFX) -> Array:
	var rows := []
	var bodies := ["normal", "fast", "brute", "boss"]
	for kind in bodies:
		for effect in CASES:
			var v = source.new()
			g.add_child(v); v.setup(g, g.cam); v.set_process(false)
			if v.has_method("set_cosmetics"): v.set_cosmetics(true)
			var kit = v.get("kit")
			if kit != null: kit.reset_extent(); kit.extent_all = 0.0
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
				if effect.ends_with("_trail") or effect.ends_with("_cosmetic"): continue
				radius = maxf(radius, _mesh_radius(mover.node, Transform3D.IDENTITY))
				if mover.has("shadow"):
					mover.shadow.scale = Vector3.ONE
					radius = maxf(radius, _mesh_radius(mover.shadow, Transform3D.IDENTITY))
			if not v.links.is_empty():
				radius = maxf(radius, _link_radius(v))
			if kit != null and not effect.ends_with("_trail"):
				radius = maxf(radius, kit.extent_all if (effect in ACTOR or effect in AREA) else kit.extent)
			if effect.ends_with("_trail"):
				for frame in 9: v._update_movers(1.0 / 60.0)
				for mover in v.movers:
					for i in range(1, mover.trail.size()): trail_length += mover.trail[i].distance_to(mover.trail[i - 1])
				for mover in v.movers: mover.trail = [Vector3.ZERO, Vector3(2, 0, 0), Vector3(4, 0, 0)]
				v._draw_links(0.0)
				for mesh in _ribbon_meshes(v):
					for si in mesh.get_surface_count():
						for vertex in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
							radius = maxf(radius, Vector2(vertex.y, vertex.z).length())
			var scope := "gameplay_area" if effect in AREA else ("actor" if effect in ACTOR else "cosmetic")
			var lim := limit_for(effect, kind)
			rows.append({"effect": effect, "enemy": kind, "body_radius": Kit.body(kind),
				"visual_radius": radius, "trail_length": trail_length, "limit": lim,
				"scope": scope, "within_limit": scope == "gameplay_area" or radius <= lim + 0.000001})
			g.remove_child(e); e.free()
			g.remove_child(v); v.free()
	return rows

## Largest sideways distance of any drawn ribbon vertex from its link's endpoint segment.
static func _link_radius(v) -> float:
	v._draw_links(0.0)
	var r := 0.0
	var segs := []
	for l in v.links: segs.append([l.a, l.b])
	for mesh in _ribbon_meshes(v):
		for si in mesh.get_surface_count():
			for p in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var best := INF
				for s in segs:
					var q: Vector3 = Geometry3D.get_closest_point_to_segment(p, s[0], s[1])
					best = minf(best, p.distance_to(q))
				if best < INF: r = maxf(r, best)
	return r

static func _ribbon_meshes(v) -> Array:
	var out := [v.link_mesh]
	if v.get("ribbon_mesh") != null: out.append(v.ribbon_mesh)
	return out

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
