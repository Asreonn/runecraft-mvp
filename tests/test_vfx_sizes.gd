extends RefCounted
## Effect size discipline (AN10, re-based by the VFX overhaul on the DRAWN enemy body, ×1.6 since visual v1):
## single-target cosmetics stay within body radius + 0.03; summon / meteor / field-cell cosmetics within half a tile;
## true areas are drawn at exactly their radius. Gameplay callbacks are unchanged by any cosmetic.
## The old "never larger than the pre-AN10 baseline" check measured the ×1.0 bodies and was retired with the
## overhaul (tests/fixtures/vfx_size_baseline.json stays as the historical record).
const Probe := preload("res://tools/vfx_size_probe.gd")
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")

func run(g, t) -> void:
	t.context = "vfx_sizes"
	var rows: Array = Probe.measure(g)
	t.check(rows.size() == Probe.CASES.size() * 4, "every effect measured against all four enemy bodies")
	for i in rows.size():
		var r: Dictionary = rows[i]
		if r.scope == "gameplay_area":
			t.check(r.visual_radius > 0.0, "%s/%s: true gameplay area reported separately" % [r.effect, r.enemy])
		elif r.scope == "actor":
			t.check(r.visual_radius > 0.0 and r.within_limit, "%s/%s: actor cosmetic within half a tile" % [r.effect, r.enemy], str(r))
		else:
			t.check(r.visual_radius > 0.0 and r.within_limit, "%s/%s: radius <= drawn body + 0.03 world units" % [r.effect, r.enemy], str(r))
		if str(r.effect).ends_with("_trail"):
			t.check(r.trail_length > 0.0 and r.trail_length <= VFX.TRAIL_LENGTH + 0.00001, "trail length bounded by the drawn-body tail")
	var f := FileAccess.open("res://tests/artifacts/vfx-sizes-after.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	# Gameplay areas use their true radius, never the contact scale. The shock ring ends exactly at it.
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	v.area(Vector3.ZERO, 0.7, "ice")
	t.check(is_equal_approx(float(v.last_area.R), 0.7 * 2.0) and is_equal_approx(float(v.last_area.decal_diameter), 0.7 * 4.0), "AoE radius is exact tiles-to-world conversion")
	t.check(v.kit.ground.emitted + v.kit.ground_soft.emitted >= 2, "area draws its ground decals through the pooled ground batches", str(v.kit.ground.emitted + v.kit.ground_soft.emitted))
	var biggest := 0.0
	for batch in [v.kit.ground, v.kit.ground_soft]:
		for i in batch.capacity:
			var c: Color = batch.multimesh.get_instance_custom_data(i)
			if c.r > -1e5:
				biggest = maxf(biggest, batch.multimesh.get_instance_transform(i).basis.get_scale().x)
	t.check(biggest > 0.0 and biggest <= 0.7 * 4.0 + 1e-4, "no ground decal of the area exceeds the true diameter (no overshoot)", str(biggest))
	g.remove_child(v); v.free()
	# Cosmetic flight still delivers the callback once at its authored time.
	v = VFX.new(); g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	var e := preload("res://scripts/enemy.gd").new()
	g.add_child(e)
	var calls := [0]
	v.lava_blob(Vector3.ZERO, e, 0.6, func(): calls[0] += 1)
	v._update_movers(0.59)
	t.check(calls[0] == 0 and v.movers.size() == 1 and v.movers[0].to == v.hit_point(e), "resized summon projectile preserves flight and aims at body")
	v._update_movers(0.01); v._update_movers(1.0)
	t.check(calls[0] == 1, "resized projectile delivers gameplay exactly once")
	g.remove_child(e); e.free(); g.remove_child(v); v.free()
	t.finish()
