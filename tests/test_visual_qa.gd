extends RefCounted
## Reproduce the portrait QA failure through the same world capture assertions, without a renderer.
const World := preload("res://tests/fixtures/visual_world.gd")
const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1440, 1080), Vector2i(2560, 1080), Vector2i(1080, 1920)]

func run(_g, t) -> void:
	var original_size: Vector2i = t.root.size
	for size: Vector2i in SIZES:
		t.root.size = size
		var g = await t.fresh_game(true)
		World.freeze_tree(g)
		t.context = "visual_qa/%dx%d" % [size.x, size.y]
		var viewport: Vector2 = g.get_viewport().get_visible_rect().size
		# Stretch-expand rounds the logical viewport to integer pixels (portrait is 1920x3413).
		t.check(t.root.size == size and absf(viewport.x - viewport.y * float(size.x) / size.y) <= 1.0,
			"camera viewport uses requested aspect", "physical=%s logical=%s" % [t.root.size, viewport])
		t.check(g.now == 0.0 and g.aura_timer == 0.0, "frozen scene has no startup simulation")
		g.paused = false
		for i in 4: await t.process_frame
		t.check(g.now == 0.0 and g.aura_timer == 0.0, "engine frames cannot advance frozen replay")
		g.paused = true
		await World.captures(g, t, Callable())
	t.root.size = original_size
	t.finish()
