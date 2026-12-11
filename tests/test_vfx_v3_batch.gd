extends RefCounted
## VFX v3 Phase C automated tests:
##   - Pooled MultiMesh batching for `_uber_mesh_layer` (zero `uber_mesh` records in `kit.anims`)
##   - Full 32-bit Transform3D packing (no INSTANCE_CUSTOM / COLOR) for GL Compatibility Intel/Mesa safety
##   - All 3 motion modes (0=stationary/rise, 1=arc/fall/converge/travel, 2=orbit) + shader uniforms
##   - Dynamic ring-buffer growth preserving 100% of live instances (zero visual reduction / dropping)
##   - Dormant batch retirement (`_active_uber_batches` empty & `visible == false` after expiry)
##   - Phase B review fixes: family-tinted crit spikes/flash (keeping white core), ice_hit/electric_hit zoom-8 floors

const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const UberMeshBatch := preload("res://scripts/vfx/uber_mesh_batch.gd")


func run(g, t) -> void:
	var v := VFX.new()
	g.add_child(v)
	v.setup(g, g.cam)
	v.set_process(false)
	v.set_cosmetics(true)
	var kit: Kit = v.kit

	t.context = "vfx_v3_batch/multimesh_invariants"
	t.check(kit.uber_mesh_batched, "uber_mesh MultiMesh batching is enabled by default")
	kit.clear_all()
	kit.time = 2048.125  # long-run clock to prove 32-bit float birth-time precision

	# 1. Stationary + rise (mode 0)
	var L0 := {"layer": "uber_mesh", "mesh": "gk:VFXSphereICO_02", "mask": "gk:Dots/Dot01Clamp",
		"noise": "gk:Noises/NoiseICO2_01", "size": 0.75, "start_scale": 0.4, "end_scale": 1.1,
		"height": 1.0, "end_height": 1.4, "rise": 0.5, "spin": 2.0, "fade_start": 0.55, "life": 0.4}
	kit.play([L0], Vector3(1.5, 0.25, -2.5), "fire", {"mode": "world"})
	t.check(kit.anims.filter(func(a): return a.kind == "uber_mesh").is_empty(),
		"batched uber_mesh puts zero records into kit.anims")
	t.check(kit._active_uber_batches.size() == 1 and kit.uber_live_count() == 1,
		"stationary uber_mesh emits into one active MultiMesh batch")
	var b0: UberMeshBatch = kit._active_uber_batches[0]
	t.check(b0.multimesh.transform_format == MultiMesh.TRANSFORM_3D
		and not b0.multimesh.use_colors and not b0.multimesh.use_custom_data,
		"UberMeshBatch uses TRANSFORM_3D only (zero INSTANCE_CUSTOM / COLOR)")
	t.check(int(b0.mat.get_shader_parameter("particle_mode")) == 2
		and int(b0.mat.get_shader_parameter("bm_motion_mode")) == 0,
		"stationary batch sets particle_mode=2 and bm_motion_mode=0")
	var xf0: Transform3D = b0._transforms[0]
	t.check(is_equal_approx(xf0.basis.y.x, 2048.125) and is_equal_approx(xf0.basis.y.y, 0.4)
		and is_equal_approx(xf0.basis.y.z, 0.75) and xf0.origin.is_equal_approx(Vector3(1.5, 0.25, -2.5)),
		"32-bit Transform3D preserves long-run birth time, life, size, and origin exactly",
		"cached_xf=%s" % str(xf0))

	# 2. Parabolic arc (mode 1)
	var L1 := {"layer": "uber_mesh", "mesh": "crystal", "mask": "gk:Dots/Dot01Clamp",
		"noise": "gk:Noises/NoiseCell02", "n": 4, "arc_r": 0.8, "arc_h": 0.5, "size": 0.5, "life": 0.35}
	kit.play([L1], Vector3.ZERO, "ice", {"mode": "world"})
	var b1: UberMeshBatch = kit._active_uber_batches.back()
	t.check(int(b1.mat.get_shader_parameter("bm_motion_mode")) == 1 and b1.live_count(kit.time) == 4,
		"parabolic arc layer batches all 4 copies in bm_motion_mode=1")

	# 3. Orbit (mode 2)
	var L2 := {"layer": "uber_mesh", "mesh": "gk:VFXCurveCenter02", "mask": "gk:Masks/VertMask_05Clamp",
		"noise": "gk:Noises/NoiseCell02", "n": 5, "orbit_r": 0.7, "orbit_speed": 6.5, "size": 0.3, "life": 0.5}
	kit.play([L2], Vector3(2.0, 0.0, 3.0), "wind", {"mode": "world"})
	var b2: UberMeshBatch = kit._active_uber_batches.back()
	t.check(int(b2.mat.get_shader_parameter("bm_motion_mode")) == 2 and b2.live_count(kit.time) == 5,
		"orbit layer batches all 5 copies in bm_motion_mode=2")

	# 4. Dynamic ring-buffer growth preserves every live instance (no drops)
	var L_many := {"layer": "uber_mesh", "mesh": "gk:VFXMesh_06", "mask": "gk:Masks/VertMask_13Clamp",
		"noise": "gk:Noises/NoiseCell01_inverted_nomip", "size": 0.5, "life": 0.5}
	for i in 50:
		kit.play([L_many], Vector3(float(i) * 0.1, 0.0, 0.0), "fire", {"mode": "world"})
	var bm: UberMeshBatch = kit._active_uber_batches.back()
	t.check(bm.capacity >= 64 and bm.live_count(kit.time) == 50,
		"ring buffer grows dynamically without overwriting any live instance",
		"cap=%d live=%d" % [bm.capacity, bm.live_count(kit.time)])

	# 5. Dormancy after expiry
	t.check(kit.busy(), "kit reports busy while batched uber_mesh instances are live")
	kit.step(1.0)
	t.check(kit._active_uber_batches.is_empty() and kit.uber_live_count() == 0 and not kit.busy(),
		"all batches retire to dormant and kit.busy() clears after expiry")
	t.check(not b0.visible and not b1.visible and not b2.visible and not bm.visible,
		"retired MultiMeshInstance3D batches become invisible")

	t.context = "vfx_v3_batch/phase_b_review_fixes"
	# 6. Family-tinted crit bursts (keep white core on ramp="crit", spikes & ring use family ramp)
	var crit_checked := 0
	for ab_id in Styles.abilities().keys():
		var row := Styles.ability(ab_id)
		if not row.has("crit"):
			continue
		var crits: Array = row.crit
		var has_white_core := false
		var tinted_spikes := 0
		var gold_spikes := 0
		for L in crits:
			if not (L is Dictionary) or L.get("layer") != "uber_mesh":
				continue
			var m := str(L.get("mesh", ""))
			var r := str(L.get("ramp", ""))
			if m in ["gk:VFXSphereICO_02", "gk:VFXCurveSpecial_01"] and r == "crit":
				has_white_core = true
			if m in ["gk:VFXCurveCenter02", "gk:VFXRing_01", "gk:Echo_Pulse_Mesh"]:
				if r == "crit":
					gold_spikes += 1
				elif not r.is_empty():
					tinted_spikes += 1
		t.check(has_white_core and gold_spikes == 0 and tinted_spikes >= 1,
			"%s crit keeps white core and tints spikes/ring with family ramp" % ab_id,
			"core=%s tinted=%d gold=%d" % [str(has_white_core), tinted_spikes, gold_spikes])
		crit_checked += 1
	t.check(crit_checked >= 30, "verified family crit tint across all authored crit abilities", str(crit_checked))

	# 7. Zoom-8 readability floors on ice_hit and electric_hit
	for ab_id in ["ice_hit", "electric_hit"]:
		var row := Styles.ability(ab_id)
		kit.clear_all(); kit.reset_extent()
		v.ability_fx(ab_id, Vector3.ZERO, str(row.element), 1, false, {"dir": Vector3(1, 0, 0)})
		t.check(kit.extent >= 0.60 and kit.extent <= Kit.CONTACT_LIMIT + 0.001,
			"%s G1 meets >= 0.60 world radius floor (0.6 tile across) within contact bound" % ab_id,
			"extent=%.3f" % kit.extent)
		t.check(kit.anims.filter(func(a): return a.kind == "uber_mesh").is_empty(),
			"%s G1 runs 100%% batched with zero uber_mesh anim nodes" % ab_id)
		kit.step(2.0)

	g.remove_child(v); v.free()
	t.finish()
