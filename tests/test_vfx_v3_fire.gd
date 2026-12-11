extends RefCounted
## VFX v3 Phase A tests: Gatekeeper asset import + GLB meshes + receipts,
## motion-vector flipbook (UBER_MV) & random-frame flipbook (UBER_FB) & vertex-offset shaders,
## and the five 3D Fire abilities (fire_hit, burn, fire_trail, ember_splash, heat_wave)
## at G1 and G5, normal and crit, size floors, G5 >= 2x G1 visual mass, and display-only invariants.

const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const FIRE_ABILITIES := ["fire_hit", "burn", "fire_trail", "ember_splash", "heat_wave"]


static func _recipe_mass(layers: Array, grade: int) -> float:
	var total := 0.0
	for L in layers:
		if not (L is Dictionary):
			continue
		if int(L.get("min_grade", 1)) > grade or grade > int(L.get("max_grade", 5)):
			continue
		var n := float(maxi(1, int(L.get("n", 1))))
		var sz := float(L.get("size", 0.5))
		if L.has("scale_grade") and L.scale_grade is Array and (L.scale_grade as Array).size() >= 2:
			sz *= lerpf(float(L.scale_grade[0]), float(L.scale_grade[1]), float(grade - 1) / 4.0)
		var w := 0.25 if str(L.get("layer", "")) == "uber_embers" else 1.0
		total += n * sz * w
	return total


func run(g, t) -> void:
	var v := VFX.new()
	g.add_child(v)
	v.setup(g, g.cam)
	v.set_process(false)
	v.set_cosmetics(true)
	var kit: Kit = v.kit

	t.context = "vfx_v3/gatekeeper_assets"
	var receipt_path := "res://assets/vfx/gatekeeper/RECEIPTS.json"
	t.check(FileAccess.file_exists(receipt_path), "Gatekeeper provenance receipts file exists")
	var receipts = JSON.parse_string(FileAccess.get_file_as_string(receipt_path))
	t.check(receipts is Dictionary and int(receipts.get("meshes", 0)) == Kit.GATEKEEPER_MESHES.size()
		and int(receipts.get("textures", 0)) >= 60,
		"Gatekeeper receipts account for all 20 meshes and copied textures",
		str(receipts.get("meshes", -1)) + "/" + str(receipts.get("textures", -1)))
	var bad_asset_store := false
	for rec in receipts.get("assets", []):
		if "_AssetStore" in str(rec.get("source", "")) or "Gatekeeper" not in str(rec.get("licence", "")):
			bad_asset_store = true
	t.check(not bad_asset_store, "zero Asset Store sources and every receipt carries Gatekeeper permission note")
	for gm in Kit.GATEKEEPER_MESHES:
		var mesh: Mesh = kit.uber_mesh("gk:" + gm)
		t.check(mesh != null and not (mesh is BoxMesh) and mesh.get_surface_count() >= 1,
			"Gatekeeper GLB loads cleanly: " + gm)
		if mesh != null:
			var aabb := mesh.get_aabb()
			var max_xz := maxf(maxf(absf(aabb.position.x), absf(aabb.end.x)), maxf(absf(aabb.position.z), absf(aabb.end.z)))
			t.check(max_xz <= 1.02, "Gatekeeper GLB %s normalized to unit horizontal radius" % gm, "%.3f" % max_xz)
	for gtex in ["gk:FlamesMV/Flame12_Mask", "gk:FlamesMV/Flame12_Vel", "gk:Embers/BetterEmbers07",
			"gk:Noises/NoiseICO2_01", "gk:Noises/NoiseICO2_02", "gk:Noises/NoiseCell01_inverted_nomip",
			"gk:Masks/VertMask_13Clamp", "gk:Ramps/Ramp14", "gk:RampsVFX/Ramp05"]:
		var tx := kit.uber_tex(gtex)
		t.check(tx != null and tx.get_width() >= 64, "Gatekeeper texture loads: " + gtex)
	t.check(kit.missing.is_empty(), "zero missing assets after loading Gatekeeper kit", str(kit.missing))

	t.context = "vfx_v3/shader_variants"
	for sh in [Kit.UBER_MV, Kit.UBER_MV_APB, Kit.UBER_MV_DEPTH, Kit.UBER_MV_APB_DEPTH, Kit.UBER_FB, Kit.UBER_FB_APB]:
		t.check(sh is Shader and sh.code.length() > 80, "v3 shader variant loads: " + str(sh.resource_path))
	var mv_mat := kit.uber_mat("fire", {
		"shader": "mv", "billboard": "upright", "mask": "gk:FlamesMV/Flame12_Mask",
		"mv_vel": "gk:FlamesMV/Flame12_Vel", "mv_distort": 0.26, "flipbook": [8, 8],
		"flipbook_fps": 26.0, "depth_fade": 0.18, "ramp": "gk:Ramps/Ramp14",
	})
	t.check(mv_mat.shader == Kit.UBER_MV_DEPTH and int(mv_mat.get_shader_parameter("billboard_mode")) == 3
		and is_equal_approx(float(mv_mat.get_shader_parameter("mv_distortion")), 0.26)
		and is_equal_approx(float(mv_mat.get_shader_parameter("flipbook_cols")), 8.0)
		and is_equal_approx(float(mv_mat.get_shader_parameter("flipbook_rows")), 8.0),
		"uber_mat wires UBER_MV_DEPTH with upright billboard and 8x8 motion-vector uniforms")
	var fb_mat := kit.uber_mat("electric", {
		"shader": "fb", "mask": "flipbook_sparks_2x2", "flipbook": [2, 2],
		"flipbook_fps": 28.0, "secondary_mask": "gk:Ramps/RampMask04", "uv_distort": 0.08,
	})
	t.check(fb_mat.shader == Kit.UBER_FB and bool(fb_mat.get_shader_parameter("flipbook_random_frame"))
		and bool(fb_mat.get_shader_parameter("use_secondary_mask"))
		and is_equal_approx(float(fb_mat.get_shader_parameter("uv_distort_strength")), 0.08),
		"uber_mat wires UBER_FB random-frame flipbook + secondary mask + UV distortion")
	var off_mat := kit.uber_mat("fire", {
		"mask": "gk:Dots/Dot01Clamp", "noise": "gk:Noises/NoiseICO2_01",
		"offset_noise": "gk:Noises/NoiseICO2_02", "offset_power": 0.24, "rim_exp": 1.6, "rim_power": 0.4,
	})
	t.check(is_equal_approx(float(off_mat.get_shader_parameter("vertex_offset_power")), 0.24)
		and is_equal_approx(float(off_mat.get_shader_parameter("rim_mask_strength")), 0.4),
		"uber_mat wires vertex offset noise and fresnel rim mask on 3D shells")

	t.context = "vfx_v3/fire_abilities"
	var seen_sigs := {}
	for ab in FIRE_ABILITIES:
		t.check(Styles.has_ability(ab), "Fire ability authored in styles: " + ab)
		var layers := Styles.ability_layers(ab)
		t.check(layers.size() >= 5, "%s has multi-layer 3D stack" % ab, str(layers.size()))
		var sig := JSON.stringify(layers)
		t.check(not seen_sigs.has(sig), "%s has distinct layer stack (not a duplicate)" % ab)
		seen_sigs[sig] = true
		var m1 := _recipe_mass(layers, 1)
		var m5 := _recipe_mass(layers, 5)
		t.check(m5 >= m1 * 2.0, "%s G5 visual mass >= 2x G1" % ab, "G1=%.2f G5=%.2f ratio=%.2fx" % [m1, m5, m5 / maxf(m1, 0.001)])

		# Runtime G1 vs G5 emission and cleanliness check
		kit.clear_all(); kit.reset_extent()
		var rng0 := randi()
		seed(42)
		var r_before := randf()
		seed(42)
		var ok1 := v.ability_fx(ab, Vector3.ZERO, "fire", 1, false)
		var r_after := randf()
		var anims1 := kit.total_live_layers()
		var emits1 := kit.total_emits()
		var ext1 := kit.extent
		t.check(ok1 and anims1 > 0 and emits1 > 0, "%s G1 emits cleanly" % ab, "anims=%d emits=%d" % [anims1, emits1])
		t.check(is_equal_approx(r_before, r_after), "%s G1 never touches global RNG" % ab)
		if ab == "fire_hit":
			t.check(ext1 >= 0.55 and ext1 <= Kit.CONTACT_LIMIT + 0.001, "fire_hit G1 meets zoom-24 floor and bound", "%.3f" % ext1)
		elif ab == "heat_wave":
			t.check(kit.extent_all > 1.5 and kit.extent_all <= 2.0001, "heat_wave G1 fills true radius without overshoot", "%.3f" % kit.extent_all)
		kit.step(2.0)
		t.check(kit.total_live_layers() == 0, "%s G1 releases all pooled nodes" % ab)

		kit.clear_all(); kit.reset_extent(); kit._areas.clear()
		var ok5 := v.ability_fx(ab, Vector3.ZERO, "fire", 5, false)
		var anims5 := kit.total_live_layers()
		var emits5 := kit.total_emits()
		t.check(ok5 and anims5 > anims1 and emits5 > emits1, "%s G5 spawns more layers & emits than G1" % ab,
			"G1=%d/%d G5=%d/%d" % [anims1, emits1, anims5, emits5])
		if ab == "heat_wave":
			t.check(kit.extent_all <= 2.0001 and kit._live_distort == 1, "heat_wave G5 respects true radius and spawns distortion on high")
		kit.step(2.0)
		t.check(kit.total_live_layers() == 0 and kit._live_distort == 0, "%s G5 releases all pooled nodes and distortion" % ab)

		# Crit check where applicable
		if Styles.ability(ab).has("crit"):
			kit.clear_all(); kit.reset_extent(); kit._areas.clear()
			var ok_c := v.ability_fx(ab, Vector3.ZERO, "fire", 5, true)
			t.check(ok_c and kit.total_live_layers() > anims5, "%s crit adds extra 3D layers over normal" % ab,
				"norm=%d crit=%d" % [anims5, kit.total_live_layers()])
			var has_crit_core := kit.has_active_uber_ramp("crit")
			t.check(has_crit_core, "%s crit includes 3D white-gold crit core" % ab)
			kit.step(2.0)
			t.check(kit.total_live_layers() == 0, "%s crit releases cleanly" % ab)

	# Missing ability fallback check
	t.check(not v.ability_fx("missing_ability_xyz", Vector3.ZERO, "fire", 1, false),
		"missing ability id returns false cleanly for template fallback")
	t.check(kit.missing.is_empty(), "zero missing textures or meshes during Fire v3 suite", str(kit.missing))

	g.remove_child(v); v.free()
	t.finish()
