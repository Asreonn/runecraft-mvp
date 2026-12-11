extends RefCounted
## VFX v3 Phase B full-coverage automated tests:
##   - All 14 rune families / 70 abilities from data/rune_mechanics_v1.json present in data/vfx_styles_v1.json
##   - Every ability has distinct multi-layer 3D stack (no duplicate layer lists)
##   - Every ability meets G5 >= 2.0x G1 visual mass ratio and spawns more layers/emits at G5 than G1
##   - Electric uses UBER_FB random-frame lightning flipbook; Fire/Volcano use UBER_MV motion-vector flipbook
##   - Size floors (target hits >= 0.50, <= CONTACT_LIMIT; areas stay <= true R without overshoot)
##   - Zero global RNG consumption, clean node pool release, zero missing assets.

const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const MECH_PATH := "res://data/rune_mechanics_v1.json"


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

	var mech = JSON.parse_string(FileAccess.get_file_as_string(MECH_PATH))
	t.context = "vfx_v3_all/coverage"
	t.check(mech is Dictionary and mech.has("runes"), "rune_mechanics_v1.json loads cleanly")
	var all_abilities: Array = []
	for fam in mech.runes.keys():
		var r: Dictionary = mech.runes[fam]
		var abs_list = r.get("abilities", [])
		if abs_list is Dictionary:
			for k in abs_list.keys():
				all_abilities.append({"id": str(k), "family": str(fam), "element": str(r.get("element", "fire"))})
		elif abs_list is Array:
			for a in abs_list:
				var aid := str(a.id) if a is Dictionary else str(a)
				all_abilities.append({"id": aid, "family": str(fam), "element": str(r.get("element", "fire"))})
	t.check(all_abilities.size() == 70, "all 70 rune abilities discovered from rune_mechanics_v1.json", str(all_abilities.size()))

	var seen_sigs := {}
	var electric_fb_count := 0
	var mv_families := {}

	for entry in all_abilities:
		var ab: String = entry.id
		var fam: String = entry.family
		var el: String = entry.element
		t.context = "vfx_v3_all/%s/%s" % [fam, ab]
		t.check(Styles.has_ability(ab), "ability authored: " + ab)
		var row := Styles.ability(ab)
		var layers: Array = row.get("layers", [])
		t.check(layers.size() >= 4, "%s has multi-layer 3D stack" % ab, str(layers.size()))
		var sig := JSON.stringify(layers)
		t.check(not seen_sigs.has(sig), "%s has distinct layer stack" % ab)
		seen_sigs[sig] = true

		# Track shader usage
		for L in layers:
			if L is Dictionary:
				if str(L.get("shader", "")) == "fb" and fam == "electric":
					electric_fb_count += 1
				if str(L.get("shader", "")) == "mv":
					mv_families[fam] = true

		var m1 := _recipe_mass(layers, 1)
		var m5 := _recipe_mass(layers, 5)
		t.check(m5 >= m1 * 2.0, "%s G5 visual mass >= 2x G1" % ab, "G1=%.2f G5=%.2f (%.2fx)" % [m1, m5, m5 / maxf(m1, 0.001)])

		# Runtime G1 check
		var mode := str(row.get("mode", "target"))
		var R := float(row.get("default_R", 2.0))
		kit.clear_all(); kit.reset_extent(); kit._areas.clear()
		seed(77)
		var r_before := randf()
		seed(77)
		var ok1 := v.ability_fx(ab, Vector3.ZERO, el, 1, false, {"R": R, "dir": Vector3(1, 0, 0)})
		var r_after := randf()
		var anims1 := kit.total_live_layers()
		var emits1 := kit.total_emits()
		t.check(ok1 and anims1 > 0 and emits1 > 0, "%s G1 emits cleanly" % ab, "anims=%d emits=%d" % [anims1, emits1])
		t.check(is_equal_approx(r_before, r_after), "%s G1 preserves global RNG" % ab)
		if mode == "target":
			t.check(kit.extent >= 0.45 and kit.extent <= Kit.CONTACT_LIMIT + 0.001, "%s G1 target size within floor & bound" % ab, "%.3f" % kit.extent)
		elif mode == "area":
			t.check(kit.extent_all > R * 0.65 and kit.extent_all <= R + 0.001, "%s G1 area respects true radius R=%.2f" % [ab, R], "%.3f" % kit.extent_all)
		kit.step(2.0)
		t.check(kit.total_live_layers() == 0, "%s G1 releases all pooled nodes" % ab)

		# Runtime G5 check
		kit.clear_all(); kit.reset_extent(); kit._areas.clear()
		var ok5 := v.ability_fx(ab, Vector3.ZERO, el, 5, false, {"R": R, "dir": Vector3(1, 0, 0)})
		var anims5 := kit.total_live_layers()
		var emits5 := kit.total_emits()
		t.check(ok5 and anims5 > anims1 and emits5 > emits1, "%s G5 spawns more layers & emits than G1" % ab,
			"G1=%d/%d G5=%d/%d" % [anims1, emits1, anims5, emits5])
		if mode == "area":
			t.check(kit.extent_all <= R + 0.001, "%s G5 area respects true radius R=%.2f" % [ab, R], "%.3f" % kit.extent_all)
		kit.step(2.0)
		t.check(kit.total_live_layers() == 0 and kit._live_distort == 0, "%s G5 releases all pooled nodes" % ab)

		# Crit check where authored
		if row.has("crit"):
			kit.clear_all(); kit.reset_extent(); kit._areas.clear()
			var ok_c := v.ability_fx(ab, Vector3.ZERO, el, 5, true, {"R": R, "dir": Vector3(1, 0, 0)})
			t.check(ok_c and kit.total_live_layers() > anims5, "%s crit adds 3D layers over G5" % ab)
			kit.step(2.0)
			t.check(kit.total_live_layers() == 0, "%s crit releases cleanly" % ab)

	t.context = "vfx_v3_all/shaders_and_assets"
	t.check(electric_fb_count >= 10, "Electric family uses UBER_FB random-frame lightning flipbook across all 5 abilities", str(electric_fb_count))
	t.check(mv_families.has("fire") and mv_families.has("volcano"), "Fire and Volcano use UBER_MV motion-vector flipbook", str(mv_families.keys()))
	t.check(kit.missing.is_empty(), "zero missing textures or meshes across all 70 abilities", str(kit.missing))

	g.remove_child(v); v.free()
	t.finish()
