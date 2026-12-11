extends RefCounted

const Crowd := preload("res://scripts/vfx/crowd_batch.gd")
const Minis := preload("res://scripts/minis.gd")
const GLB := preload("res://scripts/glb.gd")
const Vox := preload("res://scripts/voxel_snap.gd")
const FIRE_GOLEM := "summons/golem_fire.glb"
const STONE_GOLEM := "summons/golem.glb"
const BUG := "summons/bug.glb"


func _op(g, recipe: String, family: String) -> Dictionary:
	var ops: Array = g.rl.walk(g.rl.compile_recipe(recipe).get("ops", []))
	for op in ops:
		if op.family == family:
			return op
	return {}


func _expected_pose(entry, pos: Vector3, yaw: float) -> Transform3D:
	pos.y = Vox.snap_scalar(pos.y)
	return Vox.xform(entry.batch.bounds,
		Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * entry.scale), pos))


func _slots_match(crowd, expected: Dictionary) -> bool:
	if crowd.count() != expected.size():
		return false
	var count := 0
	for batch in crowd._batches.values():
		if batch.multimesh.visible_instance_count != batch.ids.size():
			return false
		count += batch.ids.size()
		for slot in batch.ids.size():
			var id: int = batch.ids[slot]
			var entry = crowd._instances.get(id)
			if not expected.has(id) or entry == null or entry.batch != batch or entry.slot != slot:
				return false
			if not entry.drawn.is_equal_approx(expected[id]):
				return false
	return count == expected.size()


func _check_mesh(t, crowd, rel: String) -> void:
	var model := GLB.instance(rel)
	var source := Vox.world_bounds(model)
	var batch = crowd._batches[rel]
	var mesh: ArrayMesh = batch.multimesh.mesh
	var merged := mesh.get_aabb()
	t.check((merged.position - source.position).abs().length() <= Vox.VOX
		and (merged.end - source.end).abs().length() <= Vox.VOX, "merged GLB AABB within a voxel: " + rel)
	t.check(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "batch shadows are off: " + rel)
	var source_parts := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		source_parts.push_front(model)
	var surface := 0
	var faithful := true
	for part: MeshInstance3D in source_parts:
		for i in part.mesh.get_surface_count():
			faithful = faithful and (mesh.surface_get_material(surface) == part.get_active_material(i)
				and mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR] == part.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR])
			surface += 1
	t.check(faithful and mesh.get_surface_count() == surface, "GLB materials and vertex colours preserved: " + rel)
	model.free()


func _multipart_mesh(t) -> void:
	var source := GLB.instance(BUG)
	var idle := GLB.instance(BUG)
	var pivot := Node3D.new()
	pivot.transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(1.2, 0.8, 1.0)),
		Vector3(0.48, 0.24, -0.52))
	source.add_child(pivot)
	pivot.add_child(idle)
	idle.position = Vector3(0.08, 0.12, 0.16)
	var merged := Crowd._bake_mesh(source)
	var source_bounds := Vox.world_bounds(source)
	t.check(merged.get_surface_count() == 2 and merged.get_aabb().is_equal_approx(source_bounds),
		"multipart bake includes a nested idle part at rest with baked transforms")
	source.free()


func _army(g, t) -> void:
	var cb = g.combat
	var vfx = g.vfx
	var minis = cb.minis
	var stone := _op(g, "electric5{chain:[golem5]}", "SummonGolem")
	var hive := _op(g, "light5{pierce:[hive1]}", "SummonHive")
	var volcano := _op(g, "electric5{chain:[volcano4]}", "SummonVolcano")
	if not t.check([stone, hive, volcano].all(func(op): return not op.is_empty()), "grafted summon fixtures compile"):
		return
	var castle: Vector2i = g.map.castle
	var at := Vector2(castle.x, -castle.y)
	var stone_ctx: Dictionary = cb.ctx_new(11, 0, null, 1.0, "physical")
	var fire_ctx: Dictionary = cb.ctx_new(12, 0, null, 1.0, "fire")
	for i in 600:
		minis.spawn(stone, null, at, stone_ctx if i % 2 == 0 else fire_ctx)
	for i in 200:
		minis.spawn(hive, null, at, stone_ctx)
	var crowd = vfx._crowd
	var full_nodes: Array = t.get_nodes_in_group("summons")
	var group: Array = minis.list
	var expected := {}
	for unit in group:
		if unit.get("crowd", -1) >= 0:
			var id: int = unit.crowd
			expected[id] = _expected_pose(crowd._instances[id], unit.pos, 0.0)
		if unit.get("bug_crowd", -1) >= 0:
			var id: int = unit.bug_crowd
			expected[id] = _expected_pose(crowd._instances[id], unit.bpos, 0.0)
		for child in unit.children:
			var id: int = child.bug_crowd
			expected[id] = _expected_pose(crowd._instances[id], child.bpos, 0.0)

	t.check(group.size() == 800 and minis.spawned.golem == 600 and minis.spawned.hive == 200,
		"600 grafted golems and 200 grafted hives in the real minis runtime")
	t.check(full_nodes.size() == Minis.UNIT_VISUAL_BUDGET and minis._full_visuals == 160
		and full_nodes.all(func(n): return n.has_node("SummonHealth")), "160 full tier golem nodes retain health bars")
	t.check(vfx.crowd_count() == 1040 and minis.visual_lod == 0 and expected.size() == 1040,
		"1040 crowd bodies (440 golems, 200 hives, 400 beetles), zero visual LOD")
	var crowd_golem: Dictionary = group[160]
	var crowd_hive: Dictionary = group.back()
	var golem_health: WeakRef = weakref(crowd_golem.health_node)
	var hive_health: WeakRef = weakref(crowd_hive.health_node)
	t.check(crowd_golem.health_node.has_node("SummonHealth") and crowd_hive.health_node.has_node("SummonHealth"),
		"crowd Golem and Hive retain the same health display without full model nodes")
	cb.golem_defense.decay(crowd_golem, 0.1)
	t.check(crowd_golem.health_node.get_node("SummonHealth").visible
		and not crowd_golem.health_node.has_meta("damage_flash_until"), "crowd passive wear updates HP without hit flash")
	t.check(crowd._batches.has(FIRE_GOLEM) and crowd._batches.has(STONE_GOLEM), "fire and stone golems get separate batches")
	for rel in crowd._batches:
		_check_mesh(t, crowd, rel)
	_multipart_mesh(t)
	t.check(crowd._instances[group[160].crowd].drawn.basis.x.is_zero_approx(), "new crowd instances start at scale zero")
	vfx._process(Crowd.FADE_S * 0.5)
	var first = crowd._instances[group[160].crowd]
	t.check(is_equal_approx(first.drawn.basis.x.length() / first.scale, 0.5), "spawn reaches half scale at 0.09 seconds")
	vfx._process(Crowd.FADE_S * 0.5)
	t.check(_slots_match(crowd, expected), "full-scale army transforms and ID-to-slot mapping")
	var full_scale: Vector3 = full_nodes[0].get_meta("base_scale")
	t.check(is_equal_approx(first.scale, full_scale.x), "crowd uses the full-tier model size")

	var home: Dictionary = group.back()
	var first_full: Dictionary = group[0]
	var unchanged_id: int = group[160].crowd
	first_full.hp = 0.0
	minis.step(0.0)
	t.check(minis._full_visuals == 159 and vfx.crowd_count() == 1040 and group[159].crowd == unchanged_id
		and group[159].node == null, "full-tier death releases a node slot without promotion")
	minis.spawn(stone, null, at, stone_ctx)
	t.check(minis._full_visuals == 160 and group.back().node != null, "a new summon uses the released full tier slot")

	minis._add_beetle(home, home.bpos, true)
	var offspring: Dictionary = home.children.back()
	minis.spawn_helper(hive, at, stone_ctx)
	var helper: Dictionary = group.back()
	t.check(offspring.bug == null and offspring.bug_crowd >= 0 and helper.bug == null and helper.bug_crowd >= 0,
		"hatched and helper beetles independently receive crowd IDs")

	minis.spawn(volcano, null, at, stone_ctx)
	var vent: Dictionary = group.back()
	t.check(vent.node == null and vent.crowd >= 0, "volcano enters the crowd tier")
	_check_mesh(t, crowd, "summons/volcano.glb")
	g._spawn("normal")
	var enemy = g.enemies.back()
	enemy.global_position = vent.pos
	t.check(g.cell_visible(enemy.cell()), "volcano fixture target is inside explored ground")
	enemy.hp = 1e9
	enemy.max_hp = enemy.hp
	var walker: Dictionary = group[159]
	walker.t = enemy
	walker.pos = vent.pos + Vector3(0.9, 0, 0.44)
	var previous_pos: Vector3 = walker.pos
	offspring.t = enemy
	offspring.bpos = vent.pos + Vector3(1.1, 0.6, 0.44)
	var previous_bpos: Vector3 = offspring.bpos
	var shots: int = vfx.movers.size()
	var blobs: float = cb.stats.get("unit.volcano.blob", 0.0)
	var scheduled: int = cb.scheduled.size()
	minis.step(0.41)
	crowd.step(Crowd.FADE_S)
	var walking = crowd._instances[walker.crowd]
	var flying = crowd._instances[offspring.bug_crowd]
	var bob := Vector3(0, sin(g.now * 14.0) * 0.05, 0)
	t.check(walker.pos != previous_pos and walking.drawn.is_equal_approx(_expected_pose(walking, walker.pos, walker.crowd_yaw)),
		"a moving golem drives its crowd transform from the real step")
	t.check(offspring.bpos != previous_bpos and flying.drawn.is_equal_approx(_expected_pose(flying, offspring.bpos + bob, 0.0)),
		"a moving child beetle drives its independent crowd transform")
	var blob_origin: Vector3 = vent.pos + Vector3(0, 0.6, 0)
	var lava_shot: bool = vfx.movers.slice(shots).any(func(mover):
		return mover.kind == "blob" and mover.from == blob_origin and mover.target == enemy)
	t.check(lava_shot and cb.scheduled.size() > scheduled and cb.stats.get("unit.volcano.blob", 0.0) > blobs,
		"crowd volcano launches the normal lava mover while combat schedules the attack")
	enemy.alive = false

	for i in Crowd.CROWD_MAX - vfx.crowd_count():
		minis.spawn(stone, null, at, stone_ctx)
	t.check(vfx.crowd_count() == Crowd.CROWD_MAX and minis.visual_lod == 0, "all 1200 crowd slots are usable")
	minis.spawn(stone, null, at, stone_ctx)
	t.check(group.back().node == null and group.back().crowd < 0 and minis.visual_lod == 1
		and cb.stats.get("unit.visual_lod", 0) == 1, "overflow increments visual LOD without dropping the combat unit")

	vfx._crowd.step(Crowd.FADE_S)
	minis.step(100.0)
	t.check(group.is_empty() and minis._full_visuals == 0 and t.get_nodes_in_group("summons").is_empty(),
		"all golems, hive bodies, children and helpers leave through the real removal path")
	t.check(golem_health.get_ref() == null and hive_health.get_ref() == null,
		"crowd health anchors are freed together with their owners")
	t.check(vfx.crowd_count() == Crowd.CROWD_MAX, "retiring bodies keep slots during the shrink")
	crowd.step(Crowd.FADE_S * 0.5)
	t.check(is_equal_approx(first.weight, 0.5), "despawn reaches half scale at 0.09 seconds")
	crowd.step(Crowd.FADE_S * 0.5)
	t.check(_slots_match(crowd, {}) and crowd._dirty.is_empty() and crowd._animating.is_empty(), "all crowd slots released at 0.18 seconds")


func _random_operations(g, t) -> void:
	var vfx = g.vfx
	var crowd = vfx._crowd
	var rng := RandomNumberGenerator.new()
	rng.seed = 1741
	seed(8729)
	var next_global_draw := randi()
	seed(8729)
	var active: Array[int] = []
	var expected := {}
	var work := Vector3(0.17, 0.23, -0.19)
	var add_count := 0
	var move_count := 0
	var remove_count := 0
	var valid := true
	for op in 2000:
		var action := rng.randi_range(0, 9)
		var pos := work + Vector3(rng.randf_range(-70.0, 70.0), rng.randf(), rng.randf_range(-70.0, 70.0))
		var yaw := rng.randf_range(-TAU, TAU)
		if active.is_empty() or action < 4:
			var element := "fire" if rng.randi_range(0, 1) == 1 else "physical"
			var id: int = vfx.crowd_add(STONE_GOLEM, pos, 0.55, yaw, element)
			valid = valid and id >= 0 and not expected.has(id)
			active.append(id)
			expected[id] = _expected_pose(crowd._instances[id], pos, yaw)
			add_count += 1
		else:
			var index := rng.randi_range(0, active.size() - 1)
			var id := active[index]
			if action < 7:
				vfx.crowd_remove(id)
				active.remove_at(index)
				expected.erase(id)
				remove_count += 1
			else:
				vfx.crowd_move(id, pos, yaw)
				expected[id] = _expected_pose(crowd._instances[id], pos, yaw)
				move_count += 1
		crowd.step(Crowd.FADE_S)
		valid = valid and _slots_match(crowd, expected)
	var totals := "%d adds, %d moves, %d removals" % [add_count, move_count, remove_count]
	print("CROWD_RANDOM ", totals)
	t.check(valid, "2000 seeded ops preserve ID/slot/transform mappings", totals)
	t.check(randi() == next_global_draw, "crowd operations consume no global RNG draws")
	for id in active:
		vfx.crowd_remove(id)
	crowd.step(Crowd.FADE_S)
	t.check(_slots_match(crowd, {}), "randomized drain leaves no instances")


func _bench(g, t) -> void:
	var vfx = g.vfx
	var crowd = vfx._crowd
	var ids: Array[int] = []
	for i in 1000:
		ids.append(vfx.crowd_add(BUG, Vector3(i % 40, 0.6, i / 40.0), 0.44, 0.0, ""))
	crowd.step(Crowd.FADE_S)
	var batch = crowd._batches[BUG]
	var capacity: int = batch.multimesh.instance_count
	t.check(capacity == 1024 and batch.multimesh.visible_instance_count == 1000, "capacity grows in 64-slot chunks")
	var move_us := 0
	var frame_samples: Array[int] = []
	const WARMUP := 20
	const FRAMES := 180
	for frame in WARMUP + FRAMES:
		var offset := frame * Vox.VOX * 2.0
		var yaw := frame % 4 * PI * 0.5
		var start := Time.get_ticks_usec()
		for i in ids.size():
			vfx.crowd_move(ids[i], Vector3(i % 40 + offset, 0.6, i / 40.0), yaw)
		var moved := Time.get_ticks_usec()
		crowd.step(1.0 / 60.0)
		if frame >= WARMUP:
			move_us += moved - start
			frame_samples.append(Time.get_ticks_usec() - start)
	frame_samples.sort()
	var mean := float(frame_samples.reduce(func(total, us): return total + us, 0)) / FRAMES / 1000.0
	print("CROWD_BENCH 1000 instances, %d frames: move %.3f ms/frame, move+flush %.3f ms/frame (p95 %.3f ms)" %
		[FRAMES, float(move_us) / FRAMES / 1000.0, mean, frame_samples[ceili(FRAMES * 0.95) - 1] / 1000.0])
	var steady = crowd._instances[ids[0]]
	vfx.crowd_move(ids[0], steady.pose.origin + Vector3(0.001, 0, 0), 3 * PI * 0.5)
	t.check(crowd._dirty.is_empty(), "sub-voxel motion in the same snapped position requires no rewrite")
	for id in ids:
		vfx.crowd_remove(id)
	crowd.step(Crowd.FADE_S)
	t.check(_slots_match(crowd, {}) and batch.multimesh.instance_count == capacity, "empty batches keep their reserved capacity")


func run(g, t) -> void:
	_army(g, t)
	if g.vfx._crowd != null:
		_random_operations(g, t)
		_bench(g, t)
	t.finish()
