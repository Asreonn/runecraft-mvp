extends RefCounted
const Probe := preload("res://tools/vfx_size_probe.gd")
const VFX := preload("res://scripts/vfx.gd")

func run(g, t) -> void:
	t.context = "vfx_sizes"
	var rows: Array = Probe.measure(g)
	var before: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/vfx_size_baseline.json"))
	t.check(rows.size() == before.size() and rows.size() == Probe.CASES.size() * 4, "every effect measured against all four enemy bodies")
	for i in rows.size():
		var r: Dictionary = rows[i]
		if r.scope == "gameplay_area":
			t.check(r.visual_radius > 0.0, "%s/%s: true gameplay area reported separately" % [r.effect, r.enemy])
		elif r.effect == "meteor":
			# D2 (kullanıcı: meteor çok küçük): kaya+gölge ×1,6 büyüdü; prob AABB-köşe ölçümü kayanın
			# yüksekliğini de sayar (0,19). İniş çizgisi gerçek düşman modelinden (0,29+) küçük kalır.
			# BD (08 Kas, kullanıcı: "golem ve meteor hâlâ küçük"): kaya ×4,5 daha → ~0,7 birim; sınır bir karonun yarısı.
			t.check(r.visual_radius > 0.0 and r.visual_radius <= 1.0, "%s/%s: meteor rock under half a tile" % [r.effect, r.enemy], str(r))
		else:
			t.check(r.visual_radius > 0.0 and r.within_limit, "%s/%s: radius <= body + 0.03 world units" % [r.effect, r.enemy], str(r))
		if str(r.effect).ends_with("_trail"):
			t.check(r.trail_length > 0.0 and r.trail_length <= VFX.TRAIL_LENGTH + 0.00001, "trail length scales with enemy body")
		if r.scope == "cosmetic" and r.effect != "meteor":      # the meteor was enlarged on purpose (BD, 08 Kas)
			t.check(float(r.visual_radius) <= float(before[i].visual_radius) + 0.000001, "%s/%s shrinks from measured baseline" % [r.effect, r.enemy])
	var f := FileAccess.open("res://tests/artifacts/vfx-sizes-after.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	# Gameplay areas use their true radius, never the contact scale. Ring animation ends exactly at it.
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false)
	v.area(Vector3.ZERO, 0.7, "ice")
	var rings: Array = v.fx.filter(func(x): return x.kind == "sprite" and x.get("flat", false))
	t.check(rings.size() == 1 and is_equal_approx(rings[0].node.mesh.size.x * 0.5, 0.7 * 2.0), "AoE ring radius is exact tiles-to-world conversion")
	v._update_fx(0.449)
	t.check(rings[0].node.scale.x <= 1.0 and rings[0].node.scale.x > 0.99, "AoE ring has no visual radius overshoot")
	g.remove_child(v); v.free()
	# Cosmetic flight still delivers the callback once at its authored time.
	v = VFX.new(); g.add_child(v); v.setup(g, g.cam); v.set_process(false)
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
