extends RefCounted
## R9: pooled-card hygiene after status loops (REVIEW_8-1), native per-element projectile
## heads, pack beam/chain bodies, pack sigil mark / haste aura, camp ceremony end state.
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Probe := preload("res://tools/vfx_size_probe.gd")
const MONITOR := preload("res://scripts/vfx/vfx_monitor.gd")
const ELEMENTS := ["fire", "ice", "electric", "poison", "water", "physical", "light", "blood", "arcane", "impact", "lava", "wind", "shield"]
const NATIVE_HEADS := ["bb_mprojectile_basic_01", "bb_mprojectile_basic_02", "bb_mprojectile_basic_03", "bb_mprojectile_basic_04",
	"bb_mprojectile_javelin_01", "bb_mprojectile_javelin_02", "bb_mprojectile_javelin_03", "bb_mprojectile_javelin_04",
	"bb_mprojectile_wave_01", "bb_mprojectile_wave_02", "bb_mprojectile_wave_03", "bb_mprojectile_wave_04",
	"bb_evil_projectile_01", "bb_fire_projectile_01"]
const NEW_FLIPS := ["bb_cast", "bb_charge", "bb_loot_ground", "bolt", "bb_proj_basic_1", "bb_proj_basic_4",
	"bb_proj_javelin_3", "bb_proj_javelin_4", "bb_proj_wave_1", "bb_proj_wave_3", "bb_proj_wave_4"]


func run(g, t) -> void:
	t.context = "vfx_r9/pool_hygiene"
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	g._spawn("normal", g.camps.camps[0].s)
	var e = g.enemies.back()
	e.scale = Vector3.ONE
	e.visible = true
	# A status loop writes an active atlas window + UV crop onto its pooled cards…
	e.st["burn|r9"] = {"left": 1.4, "stacks": 1, "op": {"params": {}}}
	v.monitor._statuses(e, g.now, .12)
	var key := "%d|burn" % e.eid
	var root = v.monitor._loops.get(key)
	t.check(root != null, "burn loop owns the pooled cards")
	if root != null:
		for card in root.get_children():
			if card is MeshInstance3D:
				t.check(float(card.get_instance_shader_parameter("loop_last")) >= 2.0, "burn card actually uses an atlas window")
				t.check((card.get_instance_shader_parameter("uv_crop") as Vector4).z < 1.0, "burn card actually uses a UV crop")
	# …the status ends and its cards go back to the kit pool still carrying that window.
	e.st.clear()
	v.monitor._statuses(e, g.now, .12)
	t.check(not v.monitor._loops.has(key), "burn expiry releases the loop")
	var quad_pool: Array = v.kit._pool.get("quad", [])
	t.check(quad_pool.size() >= 2, "released loop cards are pooled for reuse", str(quad_pool.size()))
	var predicted: MeshInstance3D = quad_pool.back() if not quad_pool.is_empty() else null
	# REVIEW_8-1 regression: a single shot on the SAME pooled card must not inherit the window.
	v.kit.play([{"layer": "flip", "tex": "hit_star", "size": 1.0, "life": 0.3}], Vector3.ZERO, "fire",
		{"mode": "target", "b": Kit.body("normal"), "limit": Kit.limit("normal")})
	var flip_anims := v.kit.anims.filter(func(a): return a.kind == "flip")
	t.check(not flip_anims.is_empty(), "single shot after a status loop emits its card")
	if not flip_anims.is_empty() and predicted != null:
		t.check(flip_anims.back().node == predicted, "the single shot reuses the exact card the status left behind")
	_check_defaults(t, flip_anims.back().node, "single shot after a status loop")
	# A LOOPING projectile head card on the same pool must also start from the full atlas.
	var pool_now: Array = v.kit._pool.get("quad", [])
	var pool_set := {}
	for q in pool_now:
		pool_set[q] = true
	var head := v._make_head("fire", 1)
	# the pooled head root already lives under the Kit (take() parents it)
	var head_cards: Array = []
	for ch in head.get_children():
		if ch is MeshInstance3D and ch.get_instance_shader_parameter("loop_first") != null:
			head_cards.append(ch)
	t.check(head_cards.size() >= 1, "head carries a looping toon card")
	for card in head_cards:
		_check_defaults(t, card, "looping head card after a status loop")
	t.check(head_cards.any(func(c): return pool_set.has(c)), "the looping head reuses a pooled status card")

	t.context = "vfx_r9/native_heads"
	var seen := {}
	var first_fire_head: Node3D = null
	for el in ELEMENTS:
		var hf: Array = Styles.element_flip("head", el)
		var pack_layer: Dictionary = {}
		for H in hf:
			if H is Dictionary and str(H.get("layer", "")) == "pack":
				pack_layer = H
		t.check(NATIVE_HEADS.has(str(pack_layer.get("fx", ""))), el + ": authored head is a native projectile scene", str(pack_layer.get("fx", "")))
		var h: Node3D = v._make_head(el, 1)
		# head root parented to the Kit by take()
		var pack_child: Node3D = null
		for ch in h.get_children():
			if ch.has_meta("packfx_head"):
				pack_child = ch
		t.check(pack_child != null, el + ": head flies the native Binbun scene")
		if pack_child == null:
			v._release_head(h)
			continue
		var radius: float = float(pack_child.get_meta("packfx_radius", 0.0))
		t.check(radius >= 0.25, el + ": native head radius meets the 0.25 floor", str(radius))
		t.check(str(pack_child.get_meta("attach_key", "")).contains(str(pack_layer.get("fx", ""))), el + ": head scene is the authored per-element scene")
		var measured: float = Probe._mesh_radius(h, Transform3D.IDENTITY)
		t.check(measured >= 0.25 - 0.0001, el + ": measured head envelope >= 0.25 world units", str(measured))
		seen[str(pack_layer.get("fx", ""))] = true
		if el == "fire":
			first_fire_head = pack_child
		v._release_head(h)
	t.check(seen.size() == ELEMENTS.size(), "thirteen distinct native head scenes, one shape per element", str(seen.size()))
	for id in NATIVE_HEADS:
		t.check(seen.has(id) or id == "bb_mprojectile_wave_02", "native projectile scene flies: " + id)
	# the attach pool really reuses the instance (no per-shot scene instantiation)
	var h2: Node3D = v._make_head("fire", 1)
	# head root parented to the Kit by take()
	var second_fire_head: Node3D = null
	for ch in h2.get_children():
		if ch.has_meta("packfx_head"):
			second_fire_head = ch
	t.check(first_fire_head != null and second_fire_head == first_fire_head, "native head instance is pooled and reused")
	v._release_head(h2)

	t.context = "vfx_r9/blob_bullet_heads"
	v.lava_blob(Vector3.ZERO, e, 0.6, Callable())
	t.check(not v.movers.is_empty() and str(v.movers[0].kind) == "blob", "lava blob is in flight")
	var blob = v.movers[0].node
	var blob_head: Node3D = null
	for ch in blob.get_children():
		if ch.has_meta("packfx_head"):
			blob_head = ch
	t.check(blob_head != null and float(blob_head.get_meta("packfx_radius", 0.0)) >= 0.25, "lava blob flies a native head at the projectile floor")
	t.check(Probe._mesh_radius(blob, Transform3D.IDENTITY) >= 0.25 - 0.0001, "measured lava blob head >= 0.25 world units", str(Probe._mesh_radius(blob, Transform3D.IDENTITY)))
	var attach_before := 0
	for arr in v.kit.packfx._attach_idle.values():
		attach_before += arr.size()
	v._update_movers(0.61)
	t.check(v.movers.is_empty(), "blob flight ends at its authored time")
	var attach_after := 0
	for arr in v.kit.packfx._attach_idle.values():
		attach_after += arr.size()
	t.check(attach_after > attach_before, "the blob's native head returns to the attach pool")
	v.link(Vector3.ZERO, Vector3(1.2, 0.3, 0), "fire", "mermi")
	t.check(not v.movers.is_empty() and str(v.movers.back().kind) == "bullet", "hop link is a bullet mover")
	var bullet_radius: float = Probe._mesh_radius(v.movers.back().node, Transform3D.IDENTITY)
	t.check(bullet_radius >= 0.25 - 0.0001, "hop bullet head >= 0.25 world units", str(bullet_radius))
	v._update_movers(10.0)

	t.context = "vfx_r9/beam_body"
	var a := Vector3.ZERO
	var b := Vector3(4, 0.6, 0)
	v.beam(a, b, "light")
	var beam_node: Node3D = null
	for L in v.kit.packfx._live:
		if str(L.key).begins_with("bb_base_beam|light"):
			beam_node = L.node
	t.check(beam_node != null, "beam body is the native bb_base_beam scene (not a thin line)")
	if beam_node != null:
		var dist := a.distance_to(b)
		var scalor: Node3D = beam_node.get_node("BeamPivot/BeamScalor")
		# R10 (REVIEW_9-1): the contract is the WORLD stretch, not the raw controller value —
		# the local span now compensates the root's thickness scale, so the cylinders end at
		# the target instead of shrinking with the focus ramp.
		var world_stretch: float = beam_node.scale.y * scalor.scale.z
		t.check(absf(world_stretch - dist) < 0.01, "beam cylinders stretch exactly to the target in world space", str(world_stretch))
		var end_pivot: Node3D = beam_node.get_node("BeamEndPivot")
		t.check(end_pivot.global_position.distance_to(b) < 0.02, "native beam tip lands exactly on the target", str(end_pivot.global_position))
		t.check(float(beam_node.get_meta("packfx_radius")) >= 0.3, "beam body has a readable natural thickness")
	v.kit.step(0.25)
	var beam_live := false
	for L in v.kit.packfx._live:
		if str(L.key).begins_with("bb_base_beam|light"):
			beam_live = true
	t.check(not beam_live, "beam body parks with its authored life")

	t.context = "vfx_r9/chain_body"
	var ca := Vector3(0, 0.4, 0)
	var cb := Vector3(3, 0.9, 0)
	v.link(ca, cb, "electric", "seker")
	var bolt_rec: Dictionary = {}
	for l in v.links:
		if str(l.kind) == "bolt":
			bolt_rec = l
	t.check(not bolt_rec.is_empty(), "chain hop draws its ribbon bolt")
	var hop: float = (bolt_rec.a as Vector3).distance_to(bolt_rec.b as Vector3)
	var zap_node: Node3D = null
	var zaps := 0
	for L in v.kit.packfx._live:
		if str(L.key).begins_with("bb_zap_lightning_01|electric"):
			zaps += 1
			# the BODY instance is the one stretched over the hop; the link_impact contact
			# zap (target-capped ~0.2 scale) is a different, smaller entry.
			if absf(L.node.scale.y - hop / 6.0) < 0.01:
				zap_node = L.node
	t.check(zaps >= 2, "chain body and contact zaps both play", str(zaps))
	t.check(zap_node != null, "chain body is the native zap scene stretched over the ribbon bolt")
	var flows := v.kit.anims.filter(func(x): return x.kind == "flow")
	t.check(flows.size() >= 2, "atlas bolt cards flow along the hop", str(flows.size()))
	if zap_node != null:
		t.check(zap_node.find_child("ZapImpact", true, false) != null and (zap_node.find_child("ZapImpact", true, false) as GeometryInstance3D).layers == 0, "zap base splash hidden for mid-air hops")
	v._draw_links(1.0)
	v.kit.step(0.4)

	t.context = "vfx_r9/pack_usage"
	var data := Styles.data()
	var packs := {}
	var flips := {}
	_collect(data, packs, flips)
	for id in NATIVE_HEADS:
		t.check(packs.has(id), "native projectile scene referenced by styles: " + id)
	for id in NEW_FLIPS:
		t.check(flips.has(id), "new flipbook wired into styles: " + id)
	t.check(packs.size() >= 40, "native scene family stays well above the 30-scene floor", str(packs.size()))
	t.check(flips.size() >= 55, "flipbook family stays well above the 45-texture floor", str(flips.size()))

	t.context = "vfx_r9/camp_end"
	v.kit.clear_all()
	v.kit.play(Styles.event("camp_cleared"), Vector3.ZERO, "poison", {"mode": "world"})
	# Frame-sized steps: staged spawns must keep their real kit-time ages (a single 1.55 s
	# step would spawn every delayed pop at the END of the step and push its expiry out).
	for i in 31:
		v.kit.step(0.05)
	t.check(not v.kit.packfx._live.is_empty(), "reward ladder is still alive at 1.55 s (last pop ends ~1.70 s)", str(v.kit.packfx._live.size()))
	v.kit.step(0.2)
	t.check(v.kit.packfx._live.is_empty() and v.kit._pending_packs.is_empty(), "whole ceremony is extinguished by the 1.75 s capture frame")

	t.context = "vfx_r9/mark"
	v.kit.clear_all()
	v.fx.clear()
	v.mark(e, 0.7, 1.0)
	var sigil_rec := {}
	for f in v.fx:
		if f.kind == "loop_flip":
			sigil_rec = f
	t.check(not sigil_rec.is_empty(), "mana mark draws the pack rune sigil")
	if not sigil_rec.is_empty():
		t.check(absf(float(sigil_rec.node.scale.x) - 2.8) < 0.01, "sigil half-width equals the TRUE mark radius (0.7 tiles -> 1.4 units)", str(sigil_rec.node.scale.x))
		t.check(sigil_rec.node.get_parent() == e, "sigil follows the marked enemy")
	v._update_fx(1.05)
	var sigil_left := 0
	for f in v.fx:
		if f.kind == "loop_flip":
			sigil_left += 1
	t.check(sigil_left == 0, "sigil expires with the mark duration")

	t.context = "vfx_r9/stun"
	var spins := 0
	for f in v.fx:
		if f.kind == "spin":
			spins += 1
	var emits0 := v.kit.total_emits()
	v.stun(e)
	var spins_after := 0
	for f in v.fx:
		if f.kind == "spin":
			spins_after += 1
	t.check(spins_after == spins, "stun onset leaves no procedural spinning cube (the loop is the state)")
	t.check(v.kit.total_emits() > emits0, "stun onset plays the pack star accent")

	t.context = "vfx_r9/haste_aura"
	e.aura = {"type": "haste", "radius": 1.5}
	v.monitor._aura(e)
	t.check(v.monitor._auras.has(e.eid), "haste aura drawn at its true radius")
	var rec: Dictionary = v.monitor._auras.get(e.eid, {})
	t.check(rec.has("sigil") and is_instance_valid(rec.sigil) and rec.sigil.get_parent() == e, "aura owns a turning ground sigil inside the ring")
	if rec.has("node"):
		var c: Color = rec.node.material_override.get_shader_parameter("color")
		t.check(c.is_equal_approx(Styles.color("arcane", "core")), "haste aura uses the arcane palette, not a purple literal", str(c))
	v.monitor._drop_aura(e.eid)
	t.check(not v.monitor._auras.has(e.eid), "aura drops with its mage")
	if rec.has("sigil"):
		t.check(v.fx.filter(func(f): return f.node == rec.sigil).is_empty(), "aura sigil record dropped with the mage")

	t.context = "vfx_r9/model_bounds"
	# The authored status envelopes stay within the model-height contract after the R9 redesigns.
	var bounds: Vector2 = v.monitor.status_model_bounds(e)
	var h: float = bounds.y - bounds.x
	for status in ["burn", "blind", "poison", "imprint", "stun"]:
		e.st.clear()
		if status == "stun":
			e.stun_until = g.now + 1.4
		else:
			e.st[status + "|r9"] = {"left": 1.4, "stacks": 1, "op": {"params": {}}}
		v.monitor._statuses(e, g.now, .12)
		var skey := "%d|%s" % [e.eid, status]
		var sroot = v.monitor._loops.get(skey)
		t.check(sroot != null, status + ": loop attached for the envelope check")
		if sroot != null:
			var drawn: float = Probe.status_height(sroot)
			var ratio: float = drawn / h
			t.check(ratio >= 1.5 and ratio <= 2.5, status + ": R9 silhouette keeps the 1.5..2.5 model-height envelope", str(ratio))
		if status == "stun":
			e.stun_until = -1.0
		e.st.clear()
		v.monitor._statuses(e, g.now, .12)
	g.remove_child(e); e.free()
	g.remove_child(v); v.free()
	t.finish()


func _check_defaults(t, card: MeshInstance3D, what: String) -> void:
	t.check(float(card.get_instance_shader_parameter("loop_first")) == 0.0, what + ": loop_first reset")
	t.check(float(card.get_instance_shader_parameter("loop_last")) == -1.0, what + ": loop_last reset")
	t.check(float(card.get_instance_shader_parameter("loop_phase")) == 0.0, what + ": loop_phase reset")
	var crop: Vector4 = card.get_instance_shader_parameter("uv_crop")
	t.check(crop == Vector4(0.0, 0.0, 1.0, 1.0), what + ": uv_crop reset to the full atlas")


func _collect(value: Variant, packs: Dictionary, flips: Dictionary) -> void:
	if value is Dictionary:
		var lname := str(value.get("layer", ""))
		if lname == "pack":
			packs[str(value.get("fx", ""))] = true
		elif lname in ["flip", "flow", "area_surface"]:
			flips[str(value.get("tex", ""))] = true
		for child in value.values():
			_collect(child, packs, flips)
	elif value is Array:
		for child in value:
			_collect(child, packs, flips)
