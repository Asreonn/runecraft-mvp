extends RefCounted
const Enemy := preload("res://scripts/enemy.gd")

static func set_view(e, value: float) -> void:
	var ratio := value / float(e.get_meta("visual_scale", Enemy.VIEW_SCALE))
	e.model.scale *= ratio
	for bar in [e.hp_bar, e.hp_back, e.shield_bar]:
		if is_instance_valid(bar):
			bar.scale *= ratio
			bar.position *= ratio
	e.set_meta("visual_scale", value)

static func measure(g, t, lang: String) -> void:
	var rows := []
	for candidate: float in [1.3, 1.5, 1.6, 1.8]:
		var boxes: Array[Rect2] = []
		var min_height := INF
		var max_height := 0.0
		for e in g.enemies:
			set_view(e, candidate)
			var bounds := AABB()
			var first := true
			for mi: MeshInstance3D in e.model.find_children("*", "MeshInstance3D", true, false):
				var box: AABB = mi.global_transform * mi.mesh.get_aabb()
				bounds = box if first else bounds.merge(box)
				first = false
			boxes.append(Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z)))
			var projected_min := INF
			var projected_max := -INF
			for i in 8:
				var point := bounds.position + bounds.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1)
				var y: float = g.cam.unproject_position(point).y
				projected_min = minf(projected_min, y)
				projected_max = maxf(projected_max, y)
			min_height = minf(min_height, projected_max - projected_min)
			max_height = maxf(max_height, projected_max - projected_min)
		var overlaps := 0
		var max_fraction := 0.0
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				var intersection := boxes[i].intersection(boxes[j])
				if intersection.has_area():
					overlaps += 1
					max_fraction = maxf(max_fraction, intersection.get_area() / minf(boxes[i].get_area(), boxes[j].get_area()))
		rows.append({"view_scale": candidate, "actors": boxes.size(), "world_aabb_overlap_pairs": overlaps, "max_aabb_overlap_fraction": max_fraction, "projected_height_px_min": min_height, "projected_height_px_max": max_height, "camera_size": g.cam.size, "viewport": str(g.get_viewport().get_visible_rect().size)})
	for e in g.enemies: set_view(e, Enemy.VIEW_SCALE)
	t.check(rows[2].actors >= 36 and rows[2].projected_height_px_min > rows[0].projected_height_px_min, "scale candidate increases measured real-wave body height")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/artifacts/visual_v1"))
	var file := FileAccess.open("res://tests/artifacts/visual_v1/scale-%s.json" % lang, FileAccess.WRITE)
	file.store_string(JSON.stringify(rows, "\t"))
	file.close()
