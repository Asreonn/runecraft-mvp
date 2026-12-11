extends SceneTree
## Persistent project-local JSON-lines worker. Run through exporters/godot_worker.py.

const Assets = preload("res://scripts/runtime_assets.gd")
const Tokens = preload("res://ui/tokens.gd")
const MAX_SIDE: int = 8192
const MAX_PIXELS: int = 33554432
const SETTLE_FRAMES: int = 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Expected a jobs file and a replies file")
		quit(2)
		return
	var replies: FileAccess = FileAccess.open(args[1], FileAccess.WRITE)
	if replies == null:
		push_error("Cannot open worker replies file")
		quit(2)
		return
	var offset: int = 0
	while true:
		var queue: FileAccess = FileAccess.open(args[0], FileAccess.READ)
		if queue == null:
			push_error("Cannot open worker jobs file")
			quit(2)
			return
		queue.seek(offset)
		while queue.get_position() < queue.get_length():
			var line: String = queue.get_line()
			var end: int = queue.get_position()
			queue.seek(end - 1)
			if queue.get_8() != 10:
				break # The writer has not finished this line yet.
			offset = end
			var job: Variant = JSON.parse_string(line)
			if job is Dictionary and job.get("stop") == true:
				quit()
				return
			var reply: Dictionary = await render_job(self, job, args.has("--dry-run"))
			replies.store_line(JSON.stringify(reply))
			replies.flush()
		queue = null
		await create_timer(0.02).timeout


static func render_job(tree: SceneTree, job: Variant, dry_run: bool) -> Dictionary:
	var started: int = Time.get_ticks_usec()
	var reply: Dictionary = await _render(tree, job, dry_run)
	if job is Dictionary and job.has("id"):
		reply["id"] = job["id"]
	reply["elapsed_ms"] = (Time.get_ticks_usec() - started) / 1000.0
	return reply


static func _render(tree: SceneTree, job: Variant, dry_run: bool) -> Dictionary:
	if not job is Dictionary or job.has("scene") == job.has("control_spec"):
		return _error("Expected exactly one of scene or control_spec")
	var dimensions: Variant = job.get("size")
	var factor: Variant = job.get("scale", 1.0)
	if not dimensions is Array or dimensions.size() != 2 or not _positive(factor):
		return _error("Expected size [width, height] and positive scale")
	if not _positive(dimensions[0]) or not _positive(dimensions[1]):
		return _error("Expected positive width and height")
	var logical: Vector2 = Vector2(float(dimensions[0]), float(dimensions[1])).round()
	var raster: Vector2 = (Vector2(float(dimensions[0]), float(dimensions[1])) * float(factor)).round()
	if logical.x < 1 or logical.y < 1 or logical.x > MAX_SIDE or logical.y > MAX_SIDE \
			or raster.x < 2 or raster.y < 2 or raster.x > MAX_SIDE or raster.y > MAX_SIDE \
			or raster.x * raster.y > MAX_PIXELS:
		return _error("Output dimensions must be 2–8192 pixels per side, at most 33554432 total pixels")
	var out: String = _resource_path(job.get("out"))
	if out.get_extension().to_lower() != "png":
		return _error("Expected a project-relative PNG output path")
	var scene: Node = _scene(job["scene"]) if job.has("scene") else _control(job["control_spec"])
	if scene == null:
		return _error("Cannot instantiate scene or control_spec")

	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(raster)
	viewport.size_2d_override = Vector2i(logical)
	viewport.size_2d_override_stretch = true
	viewport.transparent_bg = true
	viewport.world_2d = World2D.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if dry_run else SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	viewport.add_child(scene)
	if scene is Control:
		scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for frame in range(SETTLE_FRAMES):
		await tree.process_frame

	var save: Error = OK
	if not dry_run:
		await RenderingServer.frame_post_draw
		var snapshot: Image = viewport.get_texture().get_image()
		save = _save_png(snapshot, out)
	viewport.queue_free()
	if save != OK:
		return _error("Cannot save PNG (%s): %s" % [error_string(save), out])
	return {"ok": true, "dry_run": dry_run, "size": [int(raster.x), int(raster.y)], "out": out}


static func _positive(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and float(value) > 0.0


static func _resource_path(value: Variant) -> String:
	if not value is String or value.is_empty():
		return ""
	var path: String = value.trim_prefix("res://")
	if path.is_absolute_path() or ".." in path.replace("\\", "/").split("/"):
		return ""
	return "res://" + path.simplify_path()


static func _scene(value: Variant) -> Node:
	var path: String = _resource_path(value)
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		return null
	var scene: PackedScene = load(path) as PackedScene
	return scene.instantiate() if scene != null else null


static func _control(spec: Variant, depth: int = 0) -> Control:
	if not spec is Dictionary or depth > 32:
		return null
	var children: Variant = spec.get("children", [])
	if not children is Array:
		return null
	var control: Control
	match spec.get("type"):
		"Control": control = Control.new()
		"VBoxContainer": control = VBoxContainer.new()
		"HBoxContainer": control = HBoxContainer.new()
		"CenterContainer": control = CenterContainer.new()
		"Label":
			var label: Label = Label.new()
			label.text = str(spec.get("text", ""))
			if spec.get("role") is String and spec.get("color") is String:
				Tokens.apply_label(label, spec["role"], spec["color"])
			control = label
		"Button":
			var button: Button = Button.new()
			button.text = str(spec.get("text", ""))
			control = button
		"TextureRect":
			var image: Image = Assets.png(_resource_path(spec.get("texture")))
			if image == null:
				return null
			var texture: TextureRect = TextureRect.new()
			texture.texture = ImageTexture.create_from_image(image)
			texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			texture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			texture.size_flags_vertical = Control.SIZE_EXPAND_FILL
			control = texture
		_:
			return null
	for child_spec: Variant in children:
		var child: Control = _control(child_spec, depth + 1)
		if child == null:
			control.free()
			return null
		control.add_child(child)
		if not control is Container:
			child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control


static func _save_png(image: Image, out: String) -> Error:
	if image == null or image.is_empty():
		return ERR_UNAVAILABLE
	var path: String = ProjectSettings.globalize_path(out)
	var result: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if result != OK:
		return result
	var pending: String = path + ".%d.pending.png" % OS.get_process_id()
	result = image.save_png(pending)
	if result == OK:
		result = DirAccess.rename_absolute(pending, path)
	if FileAccess.file_exists(pending):
		DirAccess.remove_absolute(pending)
	return result


static func _error(detail: String) -> Dictionary:
	return {"ok": false, "error": detail}
