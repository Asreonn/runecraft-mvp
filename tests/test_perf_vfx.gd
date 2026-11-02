extends RefCounted
## Empty/dormant VFX must sleep without losing the next animation, number timer or ribbon clear.
const VFX = preload("res://scripts/vfx.gd")

class Clock extends RefCounted:
	var speed: float = 1.0
	func time_mult() -> float:
		return speed

func run(_g, t) -> void:
	t.context = "perf_v2/vfx"
	var v = VFX.new()
	var clock: Clock = Clock.new()
	v.game = clock
	v.rng.seed = 7
	var rng_state: int = v.rng.state
	for i in 100:
		v._process(0.1)
	t.check(v.rng.state == rng_state, "empty VFX preserves RNG state")
	v.link_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	v.link_mesh.surface_add_vertex(Vector3.ZERO)
	v.link_mesh.surface_add_vertex(Vector3.RIGHT)
	v.link_mesh.surface_add_vertex(Vector3.UP)
	v.link_mesh.surface_end()
	v._process(0.1)
	t.check(v.link_mesh.get_surface_count() == 0, "last ribbon clears even without live records")
	v.numbers[1] = {"t": 0.0, "amount": 0.0, "e": null}
	clock.speed = 0.0
	v._process(0.1)
	t.check(v.numbers[1].t == 0.0, "paused number timer stays frozen")
	clock.speed = 1.0
	v._process(0.1)
	t.check(is_equal_approx(v.numbers[1].t, 0.1), "pending number wakes dormant VFX")
	v._process(0.2)
	t.check(v.numbers.is_empty(), "pending number expires normally")
	t.check(v.rng.state == rng_state, "idle and pulse lifecycle preserve RNG state")
	v.free()
	t.finish()
