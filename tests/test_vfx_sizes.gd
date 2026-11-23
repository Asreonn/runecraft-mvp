extends RefCounted
## Zoom-24 visual size contract: measured contact radius 0.55..0.9, burst 1..1.8,
## cause-specific death >=0.8, projectile head >=0.25 and visible trail length >=0.8.
## Real-model status height 1.5..2.5 H; frozen/shield / legacy actor upper bounds and exact true-area radii remain independent.
const Probe := preload("res://tools/vfx_size_probe.gd")
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")

func run(g, t) -> void:
	t.context = "vfx_sizes"
	var rows: Array = Probe.measure(g)
	t.check(rows.size() == Probe.all_cases().size() * Probe.BODIES.size(), "every effect (incl. the R10 per-element matrix) measured against all five bodies including shielded")
	for i in rows.size():
		var r: Dictionary = rows[i]
		if r.scope == "gameplay_area":
			t.check(r.visual_radius > 0.0, "%s/%s: true gameplay area reported separately" % [r.effect, r.enemy])
		elif r.limit != null:
			t.check(r.visual_radius > 0.0 and r.within_limit, "%s/%s: %s respects its upper radius bound" % [r.effect, r.enemy, r.scope], str(r))
		if float(r.minimum) > 0.0:
			t.check(r.meets_minimum, "%s/%s: radius reaches %.2f world units" % [r.effect, r.enemy, r.minimum], str(r))
		if r.effect == "shield_break":
			t.check(r.evidence.get("observed_intact", false) and r.evidence.get("observed_break", false), "%s: actual observed shield breaks and releases its shell" % r.enemy, str(r.evidence))
		if str(r.effect).begins_with("death_"):
			var expected: String = str(r.effect).trim_prefix("death_")
			if expected == "crystal": expected = "poof" # crystal is the mana-mark overlay on the real poof entrypoint
			t.check(r.evidence.get("death_cause", "") == expected, "%s/%s: actual death selected the requested cause" % [r.effect, r.enemy], str(r.evidence))
		if str(r.effect).ends_with("_trail"):
			t.check(r.trail_length > 0.0 and r.trail_length <= VFX.TRAIL_LENGTH + 0.00001, "%s/%s: measured tail respects its authored length" % [r.effect, r.enemy], str(r))
			if r.effect == "projectile_trail":
				t.check(float(r.trail_length) >= 0.8 - 0.00001, "%s: visible projectile tail is at least 0.8 world units long" % r.enemy, str(r))
	var status_rows := Probe.measure_statuses(g)
	t.check(status_rows.size() == (Probe.BODIES.size() + 1) * 3, "burn/poison/blind measured on all six actual models")
	for status in status_rows:
		t.check(status.real_model and status.model_height > .1, "%s/%s: source model has real bounds" % [status.effect, status.enemy], str(status))
		t.check(status.meets_minimum, "%s/%s: loop reaches 1.5 model heights" % [status.effect, status.enemy], str(status))
		t.check(status.within_limit, "%s/%s: loop stays below 2.5 model heights" % [status.effect, status.enemy], str(status))
	rows.append_array(status_rows)
	var f := FileAccess.open("res://tests/artifacts/vfx-sizes-after.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	# Gameplay areas use their true radius, never the contact scale. The shock ring ends exactly at it.
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	# Exercise the actual quad transform too: an unbounded square diagonal or
	# scatter offset must not pass merely because an extent counter was clamped.
	for kind in Probe.BODIES:
		v.kit.clear_all(); v.kit.reset_extent()
		v.kit.play([{"layer": "flip", "tex": "hit_star", "size": 1.0, "life": 0.3}], Vector3.ZERO, "fire", {"mode": "target", "b": Kit.body(kind), "limit": Kit.limit(kind)})
		t.check(is_equal_approx(v.kit.extent, Kit.TARGET_UNIT), "%s: one contact visual unit is independent of body size" % kind, str(v.kit.extent))
		var corners := 0.0
		for animation in v.kit.anims:
			var card: MeshInstance3D = animation.node
			var box: AABB = card.mesh.get_aabb()
			for ci in 8:
				var corner := box.position + box.size * Vector3(ci & 1, (ci >> 1) & 1, (ci >> 2) & 1)
				corners = maxf(corners, (card.transform * corner).length())
		t.check(corners >= 0.55 and corners <= Kit.CONTACT_LIMIT + 0.00001, "%s: actual flip card diagonal fits readable contact bounds" % kind, str(corners))
	v.kit.clear_all(); v.kit.reset_extent()
	v.kit.play([{"layer": "flip", "tex": "hit_star", "size": 99.0, "life": 0.3,
		"scatter": 0.4, "lift": 0.25, "n": 3}], Vector3.ZERO, "fire", {"mode": "target"})
	var scattered := 0.0
	for animation in v.kit.anims:
		var card: MeshInstance3D = animation.node
		var box: AABB = card.mesh.get_aabb()
		for ci in 8:
			var corner := box.position + box.size * Vector3(ci & 1, (ci >> 1) & 1, (ci >> 2) & 1)
			scattered = maxf(scattered, (card.transform * corner).length())
	t.check(scattered <= Kit.CONTACT_LIMIT + 0.00001 and is_equal_approx(v.kit.extent, Kit.CONTACT_LIMIT), "oversized contact reserves room for the full card, lift and scatter", str(scattered))
	v.kit.clear_all(); v.kit.reset_extent()
	v.area(Vector3.ZERO, 0.7, "ice")
	t.check(is_equal_approx(float(v.last_area.R), 0.7 * 2.0) and is_equal_approx(float(v.last_area.decal_diameter), 0.7 * 4.0), "AoE radius is exact tiles-to-world conversion")
	t.check(v.kit.total_emits() >= 2, "area draws its pooled effects (pack scenes / flipbooks / ground batches)", str(v.kit.total_emits()))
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
