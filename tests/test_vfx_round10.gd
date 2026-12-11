extends RefCounted
## R10 (REVIEW_9): beam tip lands on the target at EVERY ramp/length, socket/unsocket
## beats anchor at the REAL socket height (and the unsocket ring departs upward), ash
## smoke climbs in simulation time, route-field interiors keep acting, pierce contact is
## a cut (no stray beam stick), tick accents are per-element, dead empty family keys are
## gone, and the R10 burst/status/head-card compositions are what the data says.
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Probe := preload("res://tools/vfx_size_probe.gd")


func run(g, t) -> void:
	t.context = "vfx_r10/beam_tip"
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	# REVIEW_9-1: the default beam() call is one ramp point; the contract must hold across
	# every thickness ramp and length — the world tip is the target, always.
	var a := Vector3.ZERO
	for probe in [{"b": Vector3(1.2, 0.3, 0.4), "intensity": 0.55},
			{"b": Vector3(4.0, 0.6, -0.5), "intensity": 0.72},
			{"b": Vector3(7.5, 1.1, 2.0), "intensity": 0.9},
			{"b": Vector3(2.4, 0.2, 1.9), "intensity": 1.0}]:
		var bb: Vector3 = probe.b
		v._beam_body(a, bb, "light", float(probe.intensity))
		var node: Node3D = null
		for L in v.kit.packfx._live:
			if str(L.key).begins_with("bb_base_beam|light") and L.node.global_position.distance_to(a) < 0.01:
				node = L.node
		t.check(node != null, "beam body spawned for intensity " + str(probe.intensity))
		if node != null:
			var end_pivot: Node3D = node.get_node("BeamEndPivot")
			t.check(end_pivot.global_position.distance_to(bb) < 0.02,
				"beam tip lands on the target at intensity " + str(probe.intensity), str(end_pivot.global_position))
			var scalor: Node3D = node.get_node("BeamPivot/BeamScalor")
			t.check(absf(node.scale.y * scalor.scale.z - a.distance_to(bb)) < 0.01,
				"world stretch equals the real distance at intensity " + str(probe.intensity),
				str(node.scale.y * scalor.scale.z))
			# the thickness ramp really changes the lateral size, never the tip
			t.check(absf(node.scale.y - clampf(float(probe.intensity), 0.55, 1.0)) < 0.001,
				"root scale carries only the thickness", str(node.scale.y))
	v.kit.clear_all()

	t.context = "vfx_r10/pierce_contact"
	# REVIEW_9-1: an orientation-less beam SCENE at the pierce target read as a stray
	# yellow stick; the light link_impact is now a cut + short flash, no pack layer.
	var light_impact: Array = Styles.element_flip("link_impact", "light")
	var pack_layers: int = 0
	for L in light_impact:
		if str(L.get("layer", "")) == "pack":
			pack_layers += 1
	t.check(pack_layers == 0, "pierce contact never spawns the beam scene at the target")
	t.check(light_impact.any(func(L): return str(L.get("tex", "")) == "bb_slash"), "pierce contact is a readable cut")

	t.context = "vfx_r10/socket_anchor"
	# REVIEW_9-4: the real current/prism G1 sockets are .864 / 1.9008 world units; the
	# aerial socket beats anchor there — the charge AT the socket, the star just above,
	# the magic circle staying on the ground.
	var socket_y := 1.9008
	v.event("rune_socket", Vector3.ZERO, "fire", {"mode": "world", "socket_y": socket_y})
	var charge: Node3D = null
	for L in v._placement_kit.packfx._live:
		if str(L.key).begins_with("bb_blank_charge|fire"):
			charge = L.node
	t.check(charge != null, "socket charge beat plays")
	if charge != null:
		t.check(absf(charge.global_position.y - socket_y) < 0.01, "charge pack anchors at the REAL socket height", str(charge.global_position.y))
	var ring_at_socket := false
	var star_above_socket := false
	var ground_circle := false
	for rec in v._placement_kit.anims:
		if rec.kind != "flip":
			continue
		var y: float = (rec.node as Node3D).global_position.y
		if absf(y - socket_y) < 0.01:
			ring_at_socket = true
		elif absf(y - (socket_y + 0.1)) < 0.03:
			star_above_socket = true
		elif y < 0.1:
			ground_circle = true
	t.check(ring_at_socket, "rune ring spins at the real socket anchor")
	t.check(star_above_socket, "socket star crowns the anchor")
	t.check(ground_circle, "the ground sigil stays on the ground")
	var socket_flips: int = 0
	for rec in v._placement_kit.anims:
		if rec.kind == "flip" and (rec.node as Node3D).global_position.y > socket_y - 0.5:
			socket_flips += 1
	t.check(socket_flips >= 2, "socket beats really left the tower base", str(socket_flips))
	v._placement_kit.clear_all()
	v._placement_kit.anims.clear()

	# The unsocket DEPARTS from the same anchor: its ring lifts off the socket.
	v.event("rune_unsocket", Vector3.ZERO, "physical", {"mode": "world", "socket_y": socket_y})
	var flips: Array = v._placement_kit.anims.filter(func(rec): return rec.kind == "flip")
	var heights: Array = flips.map(func(rec): return (rec.node as Node3D).global_position.y)
	t.check(heights.any(func(y): return absf(y - socket_y) < 0.01), "unsocket ring starts at the socket anchor")
	v._placement_kit.step(0.2)
	var lifted := 0
	for rec in flips:
		if is_instance_valid(rec.node) and (rec.node as Node3D).global_position.y > float(heights[flips.find(rec)]) + 0.1:
			lifted += 1
	t.check(lifted >= 1, "the unsocket ring departs upward from the socket", str(lifted))
	v._placement_kit.clear_all()
	v._placement_kit.anims.clear()

	t.context = "vfx_r10/ash_rise"
	# REVIEW_9-8: lift only raised the spawn point; the puffs must CLIMB through their life.
	v.kit.play(Styles.death("ash"), Vector3.ZERO, "fire", {"mode": "world"})
	var smoke: Array = v.kit.anims.filter(func(rec): return rec.kind == "flip" and float(rec.get("motion", Vector3.ZERO).y) > 0.0)
	t.check(not smoke.is_empty(), "ash smoke cards carry an upward motion")
	var before: Array = smoke.map(func(rec): return (rec.node as Node3D).global_position.y)
	v.kit.step(0.3)
	v.kit.step(0.3)
	var moved := 0
	for i in smoke.size():
		if is_instance_valid(smoke[i].node) and (smoke[i].node as Node3D).global_position.y > float(before[i]) + 0.08:
			moved += 1
	t.check(moved >= 2, "smoke world position climbs over its life", str(moved) + "/" + str(smoke.size()))
	v.kit.clear_all()
	v.kit.anims.clear()

	t.context = "vfx_r10/route_field_interior"
	# REVIEW_9-9: current/vortex strips act INSIDE the true footprint — flow cards along
	# the real route tangent, converging from both ends for the vortex.
	var end_s: float = g.wb.curve.get_baked_length() * 0.5
	var anchor_s := end_s * 0.5
	for mode in ["stream", "converge"]:
		v.field_end({"fid": 21})
		var f := {"fid": 21, "kind": "route_" + ("vortex" if mode == "converge" else "current"),
			"anchor_s": anchor_s, "route_radius": 0.9, "route_id": "r10",
			"route_flow": {"mode": mode, "dist": 0.5}, "element": "wind", "left": 2.0, "dur": 2.0}
		v._route_field_start(f)
		v._process(0.02)
		var flows: Array = v.kit.anims.filter(func(rec): return rec.kind == "flow")
		t.check(not flows.is_empty(), mode + " field pulses interior flow cards", str(flows.size()))
		if mode == "converge" and not flows.is_empty():
			var anchor: Vector3 = g.path_point(anchor_s) + Vector3(0, 0.09, 0)
			var arrivals := 0
			for rec in flows:
				if (rec.points.back() as Vector3).distance_to(anchor) < 0.05:
					arrivals += 1
			t.check(arrivals >= 2, "vortex flows converge onto the anchor from both ends", str(arrivals))
			# two DISTINCT intake origins around the anchor = a real two-sided gather
			# (each play emits two cards, so count unique origins, not lonely cards)
			var origins: Array = flows.map(func(rec): return rec.points[0])
			var uniques: Array = []
			for o in origins:
				var known := false
				for u in uniques:
					if (u as Vector3).distance_to(o as Vector3) < 0.1:
						known = true
						break
				if not known:
					uniques.append(o)
			t.check(uniques.size() >= 2, "vortex intakes start from BOTH sides of the anchor", str(uniques.size()))
		if mode == "stream" and not flows.is_empty():
			var anchor2: Vector3 = g.path_point(anchor_s) + Vector3(0, 0.09, 0)
			var first: Vector3 = flows[0].points[0]
			var last: Vector3 = flows[0].points.back()
			t.check(first.distance_to(anchor2) > 0.4 and last.distance_to(anchor2) > 0.4 and first.distance_to(last) > 0.8,
				"current cards travel the full band along the route tangent", str(first.distance_to(last)))
		var flow_count := v.kit.anims.filter(func(rec): return rec.kind == "flow").size()
		v._process(0.5)
		t.check(v.kit.anims.filter(func(rec): return rec.kind == "flow").size() >= flow_count,
			mode + " field keeps pulsing while it lives")
		v.field_end({"fid": 21})
	g.remove_child(v); v.free()

	t.context = "vfx_r10/tick_accents"
	# REVIEW_9-9: fire/poison ticks read as strongly as the blood cut.
	var e := preload("res://scripts/enemy.gd").new()
	g.add_child(e)
	e.kind = "normal"
	e.visible = true
	var v2 := VFX.new()
	g.add_child(v2); v2.setup(g, g.cam); v2.set_process(false); v2.set_cosmetics(true)
	var envelopes := {}
	for el in ["fire", "poison", "blood"]:
		g.now += 0.3
		v2.kit.clear_all(); v2.kit.reset_extent()
		v2.tick(e, el)
		envelopes[el] = v2.kit.extent
		t.check(v2.kit.anims.filter(func(rec): return rec.kind == "flip").size() >= 2,
			el + " tick plays its two-beat accent")
	t.check(float(envelopes.fire) >= float(envelopes.blood) - 0.001, "fire tick is at least as readable as blood", str(envelopes))
	t.check(float(envelopes.poison) >= float(envelopes.blood) - 0.001, "poison tick is at least as readable as blood", str(envelopes))
	g.remove_child(e); e.free()
	g.remove_child(v2); v2.free()

	t.context = "vfx_r10/data_contracts"
	# GLM-9-3: no dead empty family keys — a forgotten element row now fails loudly.
	var fam: Dictionary = Styles.data().families
	t.check(not fam.has("hit") and not fam.has("area"), "dead empty hit/area family keys removed")
	for el in fam.element_flip:
		t.check(not fam.element_flip[el].has("hit") and not fam.element_flip[el].has("area"),
			el + ": no dead empty hit/area row")
	# REVIEW_9-7: fire burst is rising flames around an open centre; electric is
	# directional bolt branches, not a filled knot. (fire's residue is ALSO 'flames';
	# the body is the n>=4 RISING entry, the residue the later n=3 scatter.)
	var fire_burst: Array = Styles.element_flip("burst", "fire")
	var fire_body: Dictionary = {}
	var fire_residue: Dictionary = {}
	for L in fire_burst:
		if str(L.get("tex", "")) == "flames" and int(L.get("n", 0)) >= 4:
			fire_body = L
		elif str(L.get("tex", "")) == "bb_fire":
			fire_residue = L
	t.check(not fire_body.is_empty() and float(fire_body.get("scatter", 0.0)) >= 0.5,
		"fire burst body is four scattered rising tongues")
	t.check(not fire_body.is_empty() and float(fire_body.get("rise", 0.0)) > 0.0, "fire burst tongues climb")
	t.check(not fire_residue.is_empty() and float(fire_residue.get("size", 9.0)) <= 0.55, "fire late residue stays a sparse lick")
	var elec_burst: Array = Styles.element_flip("burst", "electric")
	var elec_body: Dictionary = {}
	for L in elec_burst:
		if str(L.get("tex", "")) == "elec_bolt" and int(L.get("n", 0)) >= 3 and float(L.get("scatter", 0.0)) >= 0.8:
			elec_body = L
	t.check(not elec_body.is_empty(), "electric burst body is a few directional branches")
	# REVIEW_9-2: the status silhouettes the reviewer asked for, as authored data.
	# REVIEW_9-2 → R11 (REVIEW_10-1): the burn loop is three NARROW tongues climbing from
	# the shins (no dust plate at the feet — the skin owns the charring); the crown keeps
	# the envelope. Width is the "never cover the body" contract.
	var burn_cards: Array = Styles.status("burn").loop.cards
	t.check(burn_cards.any(func(c): return str(c.tex) == "flames" and float(c.center) <= 0.95 and float(c.width) <= 0.3),
		"burn tongues climb from low and stay narrow, the body reads between them")
	t.check(not burn_cards.any(func(c): return str(c.tex) == "dust"), "burn no longer paints a flat dust blob at the feet")
	var blind_cards: Array = Styles.status("blind").loop.cards
	var blind_cross: int = 0
	for c in blind_cards:
		if str(c.tex) == "bb_slash" and absf(absf(float(c.get("roll", 0.0))) - 0.785) < 0.01:
			blind_cross += 1
	t.check(blind_cross >= 2, "blind reads as an open crossed pair at the head", str(blind_cross))
	var stun_cards: Array = Styles.status("stun").loop.cards
	t.check(stun_cards.any(func(c): return str(c.tex) == "hit_star" and int(c.get("n", 1)) >= 3 and float(c.center) > 1.0),
		"stun is separate rotating stars around the head")
	var imprint_crown: Dictionary = {}
	for c in Styles.status("imprint").loop.cards:
		if str(c.tex) == "rune_ring" and not bool(c.get("ground", false)):
			imprint_crown = c
	t.check(not imprint_crown.is_empty() and float(imprint_crown.width) >= 0.6, "imprint crown is a readable sigil")
	var poison_cards: Array = Styles.status("poison").loop.cards
	t.check(poison_cards.any(func(c): return float(c.center) >= 1.5 and float(c.width) <= 0.5), "poison crown sits tight on the wrap")
	# REVIEW_9-6: the looping head card is an accent, not an occluding panel.
	for el in ["fire", "physical", "lava", "water"]:
		var head_rows: Array = Styles.element_flip("head", el)
		var card_layer: Dictionary = {}
		for L in head_rows:
			if str(L.get("layer", "")) == "flip":
				card_layer = L
		t.check(not card_layer.is_empty() and float(card_layer.get("size", 9.0)) <= 0.9,
			el + ": looping head card no longer occludes the native head")
		t.check(not card_layer.is_empty() and float(card_layer.get("alpha", 1.0)) <= 0.9,
			el + ": looping head card is translucent")
	# REVIEW_9-5: the portal lies on the ground; no camera-facing ovals over the model.
	var summon_layers: Array = Styles.event("summon")
	var portal_pack: Dictionary = {}
	for L in summon_layers:
		if str(L.get("layer", "")) == "pack":
			portal_pack = L
	t.check(not portal_pack.is_empty(), "summon keeps its native portal scene")
	for L in summon_layers:
		if str(L.get("layer", "")) == "flip" and str(L.get("tex", "")) == "bb_portal":
			t.check(bool(L.get("ground", false)), "the portal swirl lies on the ground as a summoning circle")
		if str(L.get("layer", "")) == "flip" and str(L.get("tex", "")) == "bb_cast":
			t.check(float(L.get("size", 9.0)) <= 0.45 and int(L.get("n", 1)) >= 2, "cast cuts open beside the model, small and scattered")
	# REVIEW_9-9: the healed ally carries the event.
	var heal: Array = Styles.event("support_heal")
	t.check(heal.size() == 1 and str(heal[0].get("tex", "")) == "spark_impact"
		and str(heal[0].get("blend", "")) == "add" and is_equal_approx(float(heal[0].get("size", 0)), 0.26 * 0.6)
		and is_equal_approx(float(heal[0].get("alpha", 0)), 0.4),
		"heal is a small 40% additive spark without a solid core")
	t.check(heal.any(func(L): return float(L.get("rise", 0.0)) > 0.0), "heal sparks rise on the body")
	# REVIEW_9-9 / GLM-9-1: the shipped runtime matrix covers every element's impact/burst.
	for el in Probe.MATRIX_ELEMENTS:
		t.check(Styles.layers(el, "impact").size() >= 4, el + ": impact recipe present for the matrix probe")
		t.check(Styles.element_flip("burst", el).size() >= 4, el + ": burst recipe present for the matrix probe")
	t.finish()
