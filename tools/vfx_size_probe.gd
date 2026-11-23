extends RefCounted
## Inspect actual effect meshes / emitter envelopes / batch particle envelopes, including maximum animation expansion.
## Radii are world units; particle bounds assume full-speed outward travel for their whole life.
## R9: lava_blob / link_lava / link_bullet carry the TESTED 0.25 projectile floor (lower bound is enforced,
## not advisory); haste_aura reports the true-radius pack sigil under the gameplay-area scope.
## Scopes (zoom-24 contract, 2026-11-23):
##   contact        actual flash / projectile impact: radius 0.55..0.9
##   burst          threshold release: radius 1.0..1.8
##   death          cause-specific release: radius >= 0.8
##   attached       frozen shells/shields retain their drawn-body + 0.03 upper bound
##   status_height  real-model burn/poison/blind loops: 1.5..2.5 times model height
##   status_accent  DoT accent: attached small accent, no independent floor (ceiling 0.9)
##   support        ally heal cue: attached small cue, no independent floor
##   actor          legacy summon / meteor / field-cell cosmetics: bounded by half a tile (1.0 world unit)
##   gameplay_area  effects drawn at a true gameplay radius (area, mark, field): reported, not limited
## Push measures the transverse pack-card envelope along a known route displacement.
## Links (beams, bolts, status arcs) are measured from the real ribbon geometry: the largest sideways distance of any
## ribbon vertex from the segment between its endpoints.
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Lanes := preload("res://scripts/enemy_lanes.gd")
const CASES := ["flash", "projectile", "projectile_trail", "projectile_impact", "beam", "link_lava", "link_bullet", "link_beam", "link_fragment", "link_status", "link_chain", "burst", "tick", "puff", "freeze", "stun", "mark", "push", "shard", "meteor", "meteor_trail", "meteor_impact", "mini_meteor", "summon", "eruption", "lava_blob", "focus", "haste_aura", "area", "area_cosmetic", "field", "field_cosmetic", "freeze_thaw", "shield_break", "death_poof", "death_ash", "death_shatter", "death_melt", "death_spark", "death_blood", "death_crystal", "event_rune_socket", "event_rune_unsocket", "event_tower_build", "event_tower_sell", "event_castle_hit", "event_camp_cleared", "event_cast_ring", "event_summon"]
# R10 (REVIEW_9-9 / GLM-9-1): the full shipped runtime matrix — every element's real
# impact AND burst entry is measured, not only physical/fire contact and the blood burst.
# tick_* covers the three damage-over-time accents, support_heal the ally-side heal beat.
const MATRIX_ELEMENTS := ["fire", "ice", "electric", "poison", "water", "physical", "light", "blood", "arcane", "impact", "lava", "wind", "shield"]
const MATRIX_CASES := ["impact_", "burst_"]
const TICK_ELEMENTS := ["fire", "poison", "blood"]
const BODIES := ["normal", "fast", "brute", "boss", "shielded"]
const CONTACT := ["flash", "projectile_impact"]
const ATTACHED := ["freeze", "stun", "focus", "shield_break"]
const ACTOR := ["meteor", "meteor_trail", "meteor_impact", "mini_meteor", "summon", "eruption", "field_cosmetic"]
const AREA := ["mark", "area", "field", "area_cosmetic", "haste_aura"]
# One-shot world events keep their zoom-24 readability floors (GLM r7-8), no upper bound.
const EVENT := ["event_rune_socket", "event_rune_unsocket", "event_tower_build", "event_tower_sell", "event_castle_hit", "event_camp_cleared", "event_cast_ring", "event_summon"]
const ACTOR_LIMIT := 1.0


## Base cases plus the per-element matrix rows; test_vfx_sizes asserts against this.
static func all_cases() -> Array:
	var out: Array = CASES.duplicate()
	for prefix in MATRIX_CASES:
		for el in MATRIX_ELEMENTS:
			out.append(prefix + el)
	for el in TICK_ELEMENTS:
		out.append("tick_" + el)
	out.append("support_heal")
	return out


## True when the case is one of the R10 per-element matrix rows.
static func is_matrix_case(effect: String) -> bool:
	for prefix in MATRIX_CASES:
		if effect.begins_with(prefix):
			return true
	return effect.begins_with("tick_") or effect == "support_heal"


static func matrix_element(effect: String) -> String:
	if effect.begins_with("impact_"):
		return effect.trim_prefix("impact_")
	if effect.begins_with("burst_"):
		return effect.trim_prefix("burst_")
	if effect.begins_with("tick_"):
		return effect.trim_prefix("tick_")
	return "arcane"


static func limit_for(effect: String, kind: String) -> float:
	if effect == "burst" or effect.begins_with("burst_"): return 1.8
	if effect in ACTOR: return ACTOR_LIMIT
	if effect in ATTACHED: return Kit.aura_limit(kind)
	# Death's contract specifies no maximum; report it without inventing a new design requirement.
	if effect.begins_with("death_"): return INF
	if effect in EVENT: return INF
	return Kit.limit(kind)


static func minimum_for(effect: String) -> float:
	if effect in CONTACT or effect.begins_with("impact_"): return 0.55
	if effect == "burst" or effect.begins_with("burst_"): return 1.0
	if effect.begins_with("death_"): return 0.8
	# Tick and support are small attached accents; no independent hit-radius floor.
	# R9 projectile floor: every real in-flight head — tower shots, hop bullets, lava blobs —
	# stays readable at zoom 24 (REVIEW_8-5 / GLM r8-7); the lower bound is tested, not advisory.
	if effect in ["projectile", "lava_blob", "link_lava", "link_bullet"]: return 0.25
	if effect in ["event_rune_socket", "event_rune_unsocket", "event_tower_build", "event_tower_sell", "event_castle_hit", "event_cast_ring"]: return 0.45
	if effect == "event_camp_cleared": return 0.55
	if effect == "event_summon": return 0.8
	return 0.0

static func measure(g, source = VFX) -> Array:
	var rows := []
	for kind in BODIES:
		for effect in all_cases():
			var v = source.new()
			g.add_child(v); v.setup(g, g.cam); v.set_process(false)
			if v.has_method("set_cosmetics"): v.set_cosmetics(true)
			var kit = v.get("kit")
			if kit != null: kit.reset_extent(); kit.extent_all = 0.0
			var e := Enemy.new()
			e.kind = kind; e.frozen_until = g.now + 1.0
			g.add_child(e)
			var evidence: Dictionary = _emit(v, e, effect)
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
			if kit != null and not effect.ends_with("_trail") and effect != "projectile":
				# Include world=true layers even for contacts: they may bypass the target cap.
				radius = maxf(radius, maxf(kit.extent, kit.extent_all))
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
			var scope := "cosmetic"
			if effect in AREA: scope = "gameplay_area"
			elif effect in ACTOR: scope = "actor"
			elif effect == "support_heal": scope = "support"
			elif effect.begins_with("tick_"): scope = "status_accent"
			elif effect in ATTACHED: scope = "attached"
			elif effect == "burst" or effect.begins_with("burst_"): scope = "burst"
			elif effect in CONTACT or effect.begins_with("impact_"): scope = "contact"
			elif effect.begins_with("death_"): scope = "death"
			elif effect in EVENT: scope = "event"
			var lim := limit_for(effect, kind)
			var minimum := minimum_for(effect)
			rows.append({"effect": effect, "enemy": kind, "body_radius": Kit.body(kind),
				"visual_radius": radius, "trail_length": trail_length, "limit": lim if is_finite(lim) else null,
				"minimum": minimum, "evidence": evidence,
				"scope": scope, "within_limit": scope == "gameplay_area" or radius <= lim + 0.000001,
				"meets_minimum": radius + 0.000001 >= minimum})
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

static func _emit(v, e, effect: String) -> Dictionary:
	var a := Vector3.ZERO
	var b := Vector3(4, 0, 0)
	var evidence := {}
	# R10 per-element runtime matrix (REVIEW_9-9 / GLM-9-1): the element's REAL impact /
	# burst / tick / heal entry is emitted, so every shipped combination is measured.
	if effect.begins_with("impact_"):
		var iel := matrix_element(effect)
		v.projectile(b, e, iel, iel, Callable())
		# Launch/muzzle visuals must not satisfy the impact's minimum.
		v.kit.reset_extent()
		v._update_movers(100.0)
		return evidence
	if effect.begins_with("burst_"):
		v.burst(a, matrix_element(effect), 1.0)
		return evidence
	if effect.begins_with("tick_"):
		v.tick(e, matrix_element(effect))
		return evidence
	if effect == "support_heal":
		v.kit.play(Styles.event("support_heal"), v.hit_point(e), "arcane",
			{"mode": "target", "b": Kit.body(e.kind), "limit": Kit.limit(e.kind)})
		return evidence
	match effect:
		"flash": v.flash(a, Color.WHITE)
		"projectile", "projectile_impact", "projectile_trail":
			v.projectile(b, e, "fire", "fire", Callable())
			if effect == "projectile_impact":
				# Launch/muzzle visuals must not satisfy the impact's minimum.
				v.kit.reset_extent()
				v._update_movers(100.0)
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
		"push":
			# The facade now waits for real motion; a stationary pathless actor
			# correctly emits nothing. Probe a known pre/post route displacement.
			e.path = Curve3D.new()
			e.path.add_point(a)
			e.path.add_point(b)
			e.s = 1.0
			e.sync_position()
			v.push(e)
			e.s -= 0.4
			e.sync_position()
			v.monitor._resolve_pushes()
		"shard": v.shard(a, e, 0)
		"meteor", "meteor_impact", "meteor_trail":
			v.meteor(a, 0.5, Callable())
			if effect == "meteor_impact": v._update_movers(100.0)
		"mini_meteor": v.mini_meteor(a)
		"summon":
			var n: Node3D = v.summon("summons/bug.glb", a, 0.8)
			n.scale = Vector3.ONE * 0.8
			# The portal birth beat is a transient event with its own readability floor;
			# the actor bound must measure the summoned model alone.
			evidence["birth_event_extent"] = v.kit.extent_all
			v.kit.reset_extent()
			v.fx.append({"node": n, "kind": "sprite", "flat": true, "age": 0.0, "life": 1.0})
		"eruption": v.eruption(a)
		"lava_blob": v.lava_blob(a, e, 0.5, Callable())
		"focus": v.focus(e)
		"haste_aura":
			# The mage haste ring + its pack ground sigil at the TRUE aura radius (GLM r8-4).
			e.aura = {"type": "haste", "radius": 1.5}
			v.monitor._aura(e)
			evidence["observed_aura"] = v.monitor._auras.has(e.eid)
		"area", "area_cosmetic": v.area(a, 0.7, "fire")
		"field", "field_cosmetic": v.field_start({"fid": 1, "kind": "fire_field", "pos": Vector2.ZERO, "left": 1.0, "dur": 1.0})
		"shield_break":
			e.shield = 1.0
			v.monitor._shield(e)
			evidence["observed_intact"] = v.monitor._shields.has(e.eid)
			v.kit.reset_extent()
			e.shield = 0.0
			v.monitor._shield(e)
			evidence["observed_break"] = not v.monitor._shields.has(e.eid)
		"event_rune_socket": v.kit.play(Styles.event("rune_socket"), a, "fire", {"mode": "world"})
		"event_rune_unsocket": v.kit.play(Styles.event("rune_unsocket"), a, "physical", {"mode": "world"})
		"event_tower_build": v.kit.play(Styles.event("tower_build"), a, "light", {"mode": "world"})
		"event_tower_sell": v.kit.play(Styles.event("tower_sell"), a, "physical", {"mode": "world"})
		"event_castle_hit": v.kit.play(Styles.event("castle_hit"), a, "physical", {"mode": "world"})
		"event_camp_cleared": v.kit.play(Styles.event("camp_cleared"), a, "poison", {"mode": "world"})
		"event_cast_ring": v.kit.play(Styles.event("cast_ring"), a, "fire", {"mode": "world", "R": 2.0})
		"event_summon": v.kit.play(Styles.event("summon"), a, "arcane", {"mode": "world"})
		_:
			if effect.begins_with("death_"):
				var cause := effect.trim_prefix("death_")
				e.frozen_until = -1.0
				match cause:
					"shatter": e.frozen_until = v.game.now + 1.0
					"ash": e.st["burn|probe"] = {"left": 1.0, "element": "fire"}
					"melt": e.st["poison|probe"] = {"left": 1.0, "element": "poison"}
					"blood": e.st["bleed|probe"] = {"left": 1.0, "element": "blood"}
					"spark": e.st["charge|probe"] = {"left": 1.0, "element": "electric"}
					"crystal": e.st["mana_mark|probe"] = {"left": 1.0, "element": "arcane", "op": {"params": {"crystal": 1.0}}}
				v.death(e)
				evidence["death_cause"] = v.last_death.get("kind", "")
	return evidence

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

static func _mesh_radius(n: Node3D, parent: Transform3D, root := true) -> float:
	# Ignore the effect's world placement; include local transforms of mesh descendants.
	if not n.visible: return 0.0
	var transform := Transform3D(n.basis, Vector3.ZERO) if root else parent
	var result := 0.0
	if n is MeshInstance3D and n.mesh != null:
		var box: AABB = n.mesh.get_aabb()
		for i in 8:
			var p: Vector3 = transform * (box.position + box.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1))
			result = maxf(result, p.length())
	for child in n.get_children():
		if child is Node3D and child.visible and child.has_meta("packfx_radius"):
			# PackFX scene: its visible radius was measured from renders; particle culling boxes are not its size
			var parent_scale: Vector3 = transform.basis.get_scale().abs()
			result = maxf(result, (transform * child.transform).origin.length() + float(child.get_meta("packfx_radius")) * maxf(parent_scale.x, maxf(parent_scale.y, parent_scale.z)))
		elif child is Node3D:
			result = maxf(result, _mesh_radius(child, transform * child.transform, false))
	return result


## Measure authored status cards against actual spawned model bounds, not Kit.body.
## Billboard height uses the card's Y basis; UV cropping fills that declared envelope.
## Mesh corners and conservative particle lifetime envelopes, not attach_loop's request
## radius. Shader-displaced GPU pixels still require host captures.
static func _largest_axis(s: Vector3) -> float:
	return maxf(absf(s.x), maxf(absf(s.y), absf(s.z)))


static func particle_draw_keeps_scale(part: GPUParticles3D) -> bool:
	var mat: Material = part.material_override
	if mat is ShaderMaterial and mat.shader != null:
		var code: String = mat.shader.code
		if "MODELVIEW_MATRIX" in code and "CAM_INV_VIEW_MATRIX" in code:
			return "length(MODEL_MATRIX[0].xyz)" in code and "length(MODEL_MATRIX[1].xyz)" in code and "length(MODEL_MATRIX[2].xyz)" in code
	return true


static func status_bounds(root: Node3D) -> AABB:
	var result := AABB()
	var have := false
	for part in root.find_children("*", "GeometryInstance3D", true, false):
		if not part.is_visible_in_tree() or part.layers == 0: continue
		var box := AABB()
		var draw_in_root := 0.0
		if part is MeshInstance3D and part.mesh != null:
			box = part.mesh.get_aabb()
		elif part is GPUParticles3D and part.process_material is ParticleProcessMaterial:
			var pm := part.process_material as ParticleProcessMaterial
			var extent: float = pm.emission_sphere_radius + pm.initial_velocity_max * part.lifetime + 0.5 * pm.gravity.length() * part.lifetime * part.lifetime
			var draw_extent := 0.0
			for pass_id in part.draw_passes:
				var draw: Mesh = part.get_draw_pass_mesh(pass_id)
				if draw != null: draw_extent = maxf(draw_extent, draw.get_aabb().size.length() * 0.5)
			var draw_world: float = draw_extent
			if particle_draw_keeps_scale(part):
				draw_world *= pm.scale_max * _largest_axis(part.global_basis.get_scale())
			draw_in_root = draw_world * _largest_axis(root.global_basis.inverse().get_scale())
			box = AABB(-Vector3.ONE * extent, Vector3.ONE * extent * 2.0)
		else: continue
		var xf: Transform3D = root.global_transform.affine_inverse() * part.global_transform
		for i in 8:
			var point: Vector3 = xf * box.get_endpoint(i)
			for side in [-1.0, 1.0]:
				var inflated: Vector3 = point + Vector3.ONE * draw_in_root * side
				if not have:
					result = AABB(inflated, Vector3.ZERO); have = true
				else: result = result.expand(inflated)
	return result


static func status_height(root: Node3D) -> float:
	return status_bounds(root).size.y


static func measure_statuses(g) -> Array:
	var rows := []
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	for kind in BODIES + ["support"]:
		g._spawn(kind, g.camps.camps[0].s)
		var e = g.enemies.back()
		e.scale = Vector3.ONE; e.visible = true
		var bounds: Vector2 = v.monitor.status_model_bounds(e)
		var height: float = bounds.y - bounds.x
		for status in ["burn", "poison", "blind"]:
			e.st = {status + "|size": {"left":1.4, "stacks":1, "op":{"params":{}}}}
			v.monitor._statuses(e, g.now, .12)
			var key := "%d|%s" % [e.eid, status]
			var root = v.monitor._loops.get(key)
			var drawn: float = status_height(root) if root != null else 0.
			rows.append({"effect":"status_" + status, "enemy":kind, "model_height":height,
				"visual_height":drawn, "minimum":height * 1.5, "maximum":height * 2.5,
				"scope":"status_height", "meets_minimum":drawn >= height * 1.5 - .000001,
				"within_limit":drawn <= height * 2.5 + .000001, "real_model":e.model != null})
			e.st.clear(); v.monitor._statuses(e, g.now, .12)
		g.enemies.erase(e); g.remove_child(e); e.free()
	g.remove_child(v); v.free()
	return rows
