extends RefCounted
## VFX Engine v2 tests: uber dissolve/ramp shaders, procedural mesh-particle kit,
## procedural texture/ramp kit, stretched-ember MultiMesh batch, crit vs normal hit,
## G1->G5 area layer scaling, death finish (normal vs champion dissolve cloud),
## enemy spawn appear, and quality-gated screen distortion ring.

const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")


func run(g, t) -> void:
	var v := VFX.new()
	g.add_child(v)
	v.setup(g, g.cam)
	v.set_process(false)
	v.set_cosmetics(true)
	var kit: Kit = v.kit

	t.context = "vfx_engine_v2/shaders_and_kits"
	for sh in [Kit.UBER, Kit.UBER_APB, Kit.UBER_DEPTH, Kit.UBER_APB_DEPTH, Kit.DISTORT]:
		t.check(sh is Shader and sh.code.length() > 80, "v2 shader loads: " + str(sh.resource_path))
	# All 7 procedural mesh-kit GLBs load cleanly as real meshes (not BoxMesh fallback)
	for m in Kit.MESH_KIT_FILES:
		var mesh: Mesh = kit.uber_mesh(m)
		t.check(mesh != null and not (mesh is BoxMesh) and mesh.get_surface_count() == 1,
			"procedural mesh_kit GLB loads: " + m)
		if mesh != null:
			var aabb := mesh.get_aabb()
			var max_xz := maxf(maxf(absf(aabb.position.x), absf(aabb.end.x)), maxf(absf(aabb.position.z), absf(aabb.end.z)))
			t.check(max_xz <= 1.01, "procedural mesh %s fits unit horizontal radius" % m, str(max_xz))
	# All procedural textures and element ramps load with zero missing entries
	for tx in Kit.UBER_TEXTURES:
		var tex := kit.uber_tex(tx)
		t.check(tex != null and tex.get_width() >= 128, "procedural texture loads: " + tx)
	for el in Styles.data().elements.keys():
		var rmp := kit.uber_ramp(el)
		t.check(rmp != null and rmp.get_width() == 256, "1D element ramp loads: " + el)
	for alias in ["stone", "meteor", "volcano", "golem", "hive", "mana", "crit", "luminance"]:
		var rmp := kit.uber_ramp(alias)
		t.check(rmp != null and rmp.get_width() == 256, "1D alias/utility ramp loads: " + alias)
	t.check(kit.missing.is_empty(), "zero missing assets after loading v2 kits", str(kit.missing))

	t.context = "vfx_engine_v2/uber_batch_and_clock"
	t.check(kit.embers != null and kit.embers.uber and kit.embers.capacity == int(Styles.quality("high").ember_capacity),
		"shared Embers MultiMesh batch initialised with uber shader")
	var mat_e: ShaderMaterial = kit.embers.mat
	t.check(int(mat_e.get_shader_parameter("particle_mode")) == 1 and bool(mat_e.get_shader_parameter("use_instance_custom")),
		"Embers batch uses INSTANCE_CUSTOM stateless GPU mode")
	var e0: int = kit.embers.emitted
	kit.play([{"layer": "uber_embers", "n": 6, "life": 0.35, "size": 0.14, "stretch": 1.6}], Vector3.ZERO, "fire", {"mode": "world"})
	t.check(kit.embers.emitted > e0 and kit.embers.visible, "uber_embers emits into the shared GPU batch")
	var t0: float = kit.time
	kit.step(0.0)
	t.check(is_equal_approx(kit.time, t0), "pause freezes kit vfx_time")
	kit.step(0.5)
	t.check(not kit.embers.alive(kit.time) and not kit.embers.visible, "Embers batch goes dormant after particles expire")

	# Flipbook + depth fade + apb material cache check
	var fb_mat := kit.uber_mat("electric", {
		"mask": "flipbook_sparks_2x2", "noise": "noise_contrasted",
		"flipbook": [2, 2], "random_frame": true, "depth_fade": 0.35, "power": 2.8,
	})
	t.check(fb_mat.shader == Kit.UBER_DEPTH and is_equal_approx(float(fb_mat.get_shader_parameter("flipbook_cols")), 2.0)
		and bool(fb_mat.get_shader_parameter("flipbook_random_frame"))
		and is_equal_approx(float(fb_mat.get_shader_parameter("depth_fade_distance")), 0.35),
		"uber_mat wires flipbook, random_frame, and depth_fade parameters")
	var apb_mat := kit.uber_mat("fire", {"blend": "apb", "mask": "mask_radial", "noise": "noise_smooth"})
	t.check(apb_mat.shader == Kit.UBER_APB, "apb blend selects uber_particle_apb.gdshader")
	var fb_layer := {"layer": "uber_mesh", "mesh": "quad", "mask": "flipbook_sparks_2x2", "flipbook": [2, 2],
		"depth_fade": 0.35, "flipbook_fps": 24.0, "life": 0.3}
	kit.play([fb_layer], Vector3.ZERO, "electric", {"mode": "world"})
	var active_mat: ShaderMaterial = kit._active_uber_batches.back().mat if not kit._active_uber_batches.is_empty() else kit.anims.back().node.material_override
	var prev_time := float(active_mat.get_shader_parameter("vfx_time"))
	kit.step(0.1)
	t.check(float(active_mat.get_shader_parameter("vfx_time")) > prev_time and float(active_mat.get_shader_parameter("flipbook_fps")) == 24.0,
		"active mesh material advances on the simulation clock and wires flipbook FPS")
	t.check(kit.uber_mat("fire", {"power": 2, "dissolve_amount": 0.5}) != kit.uber_mat("fire", {"power": 2, "dissolve_amount": 0.8}),
		"different dissolve settings do not share a cached material")
	var birth := 2048.03125
	var packed := Kit.Batch.ember_transform(birth, Vector3.ZERO, Vector3.ONE, -2.5, 2.4, 1.5, 0.2, 2.8)
	t.check(is_equal_approx(packed.basis.y.x, birth) and is_equal_approx(packed.basis.y.y, -2.5) and is_equal_approx(packed.basis.y.z, 2.8),
		"long-run birth time and HDR are stored in full-precision transform channels")
	kit.clear_all()
	kit.reset_extent()
	kit.play([{"layer": "uber_embers", "size": 1.0, "stretch": 3.0, "n": 6}], Vector3.ZERO, "fire",
		{"mode": "area", "R": 0.04})
	t.check(kit.extent_all > 0.0 and kit.extent_all <= 0.04001, "small area constrains ember card size as well as travel")
	kit.clear_all()

	t.context = "vfx_engine_v2/hit_normal_vs_crit"
	for el in Styles.data().elements.keys():
		kit.clear_all(); kit.reset_extent()
		var n0 := kit.total_emits()
		var em0 := kit.embers.emitted
		v.hit(Vector3.ZERO, el, false)
		var norm_emits := kit.total_emits() - n0
		var norm_embers := kit.embers.emitted - em0
		var norm_ext := kit.extent
		kit.clear_all(); kit.reset_extent()
		var c0 := kit.total_emits()
		var cem0 := kit.embers.emitted
		v.hit(Vector3.ZERO, el, true)
		var crit_emits := kit.total_emits() - c0
		var crit_embers := kit.embers.emitted - cem0
		var crit_ext := kit.extent
		t.check(norm_embers > 0, "normal hit emits stretched embers: " + el)
		t.check(crit_emits > norm_emits and crit_embers > norm_embers,
			"crit hit emits more layers and embers than normal hit: " + el,
			"norm=%d/%d crit=%d/%d" % [norm_emits, norm_embers, crit_emits, crit_embers])
		t.check(norm_ext <= Kit.CONTACT_LIMIT + 0.001 and crit_ext <= Kit.CONTACT_LIMIT + 0.001,
			"normal & crit hit stay inside zoom-24 contact bound: " + el, "%.3f / %.3f" % [norm_ext, crit_ext])
		var has_white_core := kit.has_active_uber_ramp("crit")
		t.check(has_white_core, "crit hit spawns white-core crit ramp layer: " + el)
	kit.step(2.0)
	t.check(kit.anims.is_empty() and kit.uber_live_count() == 0, "hit anims release cleanly")

	t.context = "vfx_engine_v2/area_grade_scaling"
	kit.set_quality("high")
	for el in Styles.data().elements.keys():
		var grade_emits: Array[int] = []
		var grade_anims: Array[int] = []
		for grade in range(1, 6):
			kit.clear_all(); kit.reset_extent()
			kit._areas.clear()
			var b0 := kit.total_emits()
			v.area(Vector3.ZERO, 1.0, el, grade)
			grade_emits.append(kit.total_emits() - b0)
			grade_anims.append(kit.total_live_layers())
			t.check(kit.extent_all <= 2.0001, "area %s G%d stays strictly inside true radius R=2.0" % [el, grade], str(kit.extent_all))
			if grade == 5:
				t.check(kit._live_distort == 1, "area %s G5 spawns quality-gated screen distortion ring on high" % el)
			kit.step(2.0)
			t.check(kit.anims.is_empty() and kit.uber_live_count() == 0 and kit._live_distort == 0, "area %s G%d releases all nodes and distort count" % [el, grade])
		t.check(grade_emits[4] > grade_emits[0] and grade_anims[4] > grade_anims[0],
			"area %s scales layers and particles G1 -> G5" % el, "emits=%s anims=%s" % [str(grade_emits), str(grade_anims)])

	t.context = "vfx_engine_v2/death_and_spawn"
	g._spawn("normal", g.camps.camps[0].s)
	var normal_e = g.enemies.back()
	normal_e.visible = true
	normal_e.set_meta("vfx_last_element", "fire")
	kit.clear_all()
	var dm0 := kit.embers.emitted
	v.death(normal_e)
	var norm_death_embers := kit.embers.emitted - dm0
	var norm_death_uber := kit.uber_live_count()
	t.check(norm_death_embers > 0 and norm_death_uber == 1,
		"normal enemy death plays cheap 2-layer finish (1 uber mesh + embers)",
		"uber=%d embers=%d" % [norm_death_uber, norm_death_embers])
	kit.step(2.0)

	g._spawn("boss", g.camps.camps[0].s)
	var boss_e = g.enemies.back()
	boss_e.visible = true
	boss_e.set_meta("vfx_last_element", "arcane")
	kit.clear_all()
	var bm0 := kit.embers.emitted
	v.death(boss_e)
	var boss_death_embers := kit.embers.emitted - bm0
	var boss_death_uber := kit.uber_live_count()
	t.check(boss_death_uber >= 4 and boss_death_embers > norm_death_embers and kit._live_distort == 1,
		"champion death plays multi-layer dissolve cloud + distortion ring",
		"uber=%d embers=%d distort=%d" % [boss_death_uber, boss_death_embers, kit._live_distort])
	kit.step(2.0)
	t.check(kit.anims.is_empty() and kit.uber_live_count() == 0 and kit._live_distort == 0, "boss death releases all transient nodes")

	# Spawn appear (normal vs boss)
	kit.clear_all()
	v.spawn_appear(Vector3.ZERO, "fire", false, "normal")
	var sp_uber := kit.uber_live_count()
	t.check(sp_uber >= 2, "normal spawn appear plays ground contrast + ring layers", str(sp_uber))
	kit.step(2.0)
	kit.clear_all()
	v.spawn_appear(Vector3.ZERO, "fire", true, "boss")
	var bsp_uber := kit.uber_live_count()
	t.check(bsp_uber >= 3 and kit._live_distort == 1, "champion spawn appear plays full stack + distortion ring",
		"uber=%d distort=%d" % [bsp_uber, kit._live_distort])
	kit.step(2.0)

	t.context = "vfx_engine_v2/distortion_quality_gate"
	for low_q in ["low", "medium"]:
		v.set_quality(low_q)
		kit.clear_all()
		kit._areas.clear()
		v.area(Vector3.ZERO, 1.4, "fire", 5)
		t.check(kit._live_distort == 0, "distortion ring is disabled on quality=" + low_q)
		t.check(kit.embers.capacity == int(Styles.quality(low_q).ember_capacity),
			"ember batch capacity scales down on quality=" + low_q)
	v.set_quality("high")
	kit.clear_all()
	for i in 8:
		kit._areas.clear()
		v.area(Vector3(float(i) * 4.0, 0.0, 0.0), 1.2, "fire", 5)
	t.check(kit._live_distort == Kit.MAX_DISTORT, "concurrent screen distortion rings respect MAX_DISTORT cap",
		str(kit._live_distort))
	v.set_quality("medium")
	t.check(kit._live_distort == 0 and not kit.anims.any(func(a): return a.kind == "distort_ring"),
		"switching to medium releases active screen readers")
	v.set_quality("high")
	kit.clear_all()
	v.area(Vector3.ZERO, 1.0, "fire", 1)
	v.area(Vector3.ZERO, 1.0, "fire", 5)
	t.check(kit._live_distort == 1, "G1 area does not swallow a colocated G5 upgrade")
	kit.clear_all()
	t.check(kit._live_distort == 0, "clear_all resets live distortion counter")

	g.enemies.erase(normal_e); g.remove_child(normal_e); normal_e.free()
	g.enemies.erase(boss_e); g.remove_child(boss_e); boss_e.free()
	g.remove_child(v); v.free()
	t.finish()
