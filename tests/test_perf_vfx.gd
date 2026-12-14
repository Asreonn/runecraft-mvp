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
	var renderer = _g.vfx
	renderer.set_cosmetics(true)
	renderer.beam(Vector3.ZERO,Vector3.RIGHT,"light")
	renderer._draw_links(0.01)
	renderer.kit.flush()
	t.check(renderer.kit.streams.ray.shown==1,"beam submits one solid")
	renderer._draw_links(1.0)
	renderer.kit.flush()
	t.check(renderer.kit.streams.ray.shown==0,"last beam clears without live records")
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
