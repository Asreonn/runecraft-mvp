extends "res://tools/enemy_lane_benchmark.gd"
## Same existing combat sandbox and entry-relative placement. Optional read-only VFX baseline isolates cosmetics.
func _apply_spec(overrides: Dictionary) -> void:
	super._apply_spec(overrides)
	var args := OS.get_cmdline_user_args()
	var index := args.find("--vfx-baseline")
	if index < 0: return
	var source := GDScript.new()
	source.source_code = FileAccess.get_file_as_string(args[index + 1]) + "\nstatic func hit_point(e) -> Vector3:\n\treturn e.global_position + Vector3(0, 0.45, 0)\n"
	if source.reload() != OK:
		quit(1)
		return
	var old: Node = game.vfx
	game.remove_child(old); old.queue_free()
	game.vfx = source.new()
	game.add_child(game.vfx); game.vfx.setup(game, game.cam)
