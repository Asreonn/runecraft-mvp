extends RefCounted
## D2: golem punch ölçek sürüklenmesi yok + çağrı/meteor görünüş ölçeği ×1,6 (yalnız görüntü).
const VFX := preload("res://scripts/vfx.gd")

func run(g, t) -> void:
	t.context = "vfx_punch_scale"
	var v = VFX.new()
	g.add_child(v)
	v.setup(g, g.cam)
	# 1) Büyüme sırasında punch + 200 hızlı punch → ölçek tam taban (1e-4).
	var n: Node3D = v.summon("summons/golem.glb", Vector3.ZERO, 1.0, 7)
	var tracked: WeakRef = weakref(n)
	var base: Vector3 = n.get_meta("base_scale")
	t.check(base.is_equal_approx(Vector3.ONE * 1.0 * VFX.CONTACT_SCALE * VFX.SUMMON_VIEW_SCALE * VFX.GOLEM_VIEW_SCALE), "golem base is sc*CONTACT_SCALE*SUMMON_VIEW_SCALE*GOLEM_VIEW_SCALE", str(base))
	t.check(is_equal_approx(VFX.SUMMON_VIEW_SCALE, 1.6), "SUMMON_VIEW_SCALE is the documented enemy VIEW_SCALE 1.6", str(VFX.SUMMON_VIEW_SCALE))
	v.punch(n)  # büyüme (0,35 sn) bitmeden punch
	for i in 200:
		v.punch(n)
	await t.wait_until(func():
		var live = tracked.get_ref()
		return live == null or not live.get_meta("punch_tween").is_running(), 1000)
	t.check(is_instance_valid(n), "golem still alive after rapid punches")
	var err: float = (n.scale - base).length() if is_instance_valid(n) else INF
	t.check(err <= 0.0001, "200 rapid punches + punch during growth return to exact base scale", "scale=%s base=%s err=%.6f" % [str(n.scale if is_instance_valid(n) else null), str(base), err])
	# 2) unsummon küçülmesi punch'la geri alınmaz.
	var before_shrink: Array[Tween] = t.get_processed_tweens()
	v.unsummon(n)
	v.punch(n)
	for tween: Tween in t.get_processed_tweens():
		if tween not in before_shrink and tween.is_valid(): tween.custom_step(0.1)
	t.check(is_instance_valid(n) and n.scale.x < base.x * 0.9, "unsummon shrink is not restored by punch", str(n.scale if is_instance_valid(n) else null))
	await t.wait_until(func(): return tracked.get_ref() == null, 1000)
	t.check(not is_instance_valid(n), "unsummon node freed after shrink")
	# 3) Meteor kaya + gölge diski aynı oranda büyüdü.
	v.meteor(Vector3.ZERO, 5.0, Callable())
	var rock: Node3D = v.movers.back().node
	var expected_rock := 0.8 * VFX.CONTACT_SCALE * 0.5 * VFX.SUMMON_VIEW_SCALE * VFX.METEOR_VIEW_SCALE
	t.check(is_equal_approx(rock.scale.x, expected_rock), "meteor rock scale includes SUMMON_VIEW_SCALE", "scale=%.5f expected=%.5f" % [rock.scale.x, expected_rock])
	var shadow: Node3D = v.movers.back().shadow
	var cm: CylinderMesh = shadow.mesh
	t.check(is_equal_approx(cm.top_radius, 0.3 * VFX.CONTACT_SCALE * VFX.SUMMON_VIEW_SCALE * VFX.METEOR_VIEW_SCALE), "meteor shadow disc includes SUMMON_VIEW_SCALE", str(cm.top_radius))
	# 4) Mini çağrı da aynı oranda: summon(sc) tabanı sc ile orantılı (minis SCALE korunur).
	var mini: Node3D = v.summon("summons/golem.glb", Vector3.ZERO, 0.55, 7)
	var mini_base: Vector3 = mini.get_meta("base_scale")
	t.check(is_equal_approx(mini_base.x, base.x * 0.55), "mini summon base keeps 0.55 ratio at the new view scale", "mini=%.5f base=%.5f" % [mini_base.x, base.x])
	var tracked_mini: WeakRef = weakref(mini)
	v.unsummon(mini)
	await t.wait_until(func(): return tracked_mini.get_ref() == null, 1000)
	t.check(not is_instance_valid(mini), "mini unsummon frees the node")
	v.movers.clear()
	g.remove_child(v)
	v.free()
	t.finish()
