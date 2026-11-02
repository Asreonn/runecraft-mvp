extends SceneTree
const VFX = preload("res://scripts/vfx.gd")
class Clock extends RefCounted:
	func time_mult() -> float:
		return 1.0
func _initialize() -> void:
	var v = VFX.new()
	v.game = Clock.new()
	v.rng.seed = 7
	for i in 10000:
		v._process(1.0 / 60.0)
	var object_before := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var samples := []
	for batch in 9:
		var start := Time.get_ticks_usec()
		for i in 100000:
			v._process(1.0 / 60.0)
		samples.append(Time.get_ticks_usec() - start)
	samples.sort()
	print(JSON.stringify({"idle_100000_us_median": samples[4], "samples_us": samples, "object_growth": int(Performance.get_monitor(Performance.OBJECT_COUNT)) - object_before, "surfaces": v.link_mesh.get_surface_count(), "rng_state": v.rng.state}))
	# Real combat leaves reusable pulse records behind after their animations end.
	for i in VFX.GRAFT_POOL_SIZE:
		v.graft_pool.append({"age": VFX.GRAFT_LIFE})
	samples.clear()
	for batch in 9:
		var start := Time.get_ticks_usec()
		for i in 100000:
			v._process(1.0 / 60.0)
		samples.append(Time.get_ticks_usec() - start)
	samples.sort()
	print("VFX_DORMANT " + JSON.stringify({"idle_100000_us_median": samples[4], "samples_us": samples, "object_growth": int(Performance.get_monitor(Performance.OBJECT_COUNT)) - object_before}))
	# A prior frame's ribbon still needs one clear, even with no live records.
	v.link_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	v.link_mesh.surface_add_vertex(Vector3.ZERO)
	v.link_mesh.surface_add_vertex(Vector3.RIGHT)
	v.link_mesh.surface_add_vertex(Vector3.UP)
	v.link_mesh.surface_end()
	v._process(0.1)
	assert(v.link_mesh.get_surface_count() == 0)
	# Pending number timers must advance and expire, including while paused.
	v.numbers[1] = {"t": 0.0, "amount": 0.0, "e": null}
	v._process(0.0)
	assert(v.numbers[1].t == 0.0)
	v._process(0.1)
	assert(is_equal_approx(v.numbers[1].t, 0.1))
	v._process(0.2)
	assert(v.numbers.is_empty())
	# Existing inactive pulse records remain untouched.
	v._process(0.1)
	assert(v.graft_pool[0].age == VFX.GRAFT_LIFE)
	assert(v.rng.seed == 7)
	print("VFX_IDLE_INVARIANTS_PASS")
	v.free()
	quit()
