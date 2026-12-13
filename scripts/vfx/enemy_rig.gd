extends RefCounted
## A sampler per model, shared by all ordinary actors of this variant.
## Sample the authored clips at their native rate. Never advance on wall time.
const FPS := 24.0
var player: AnimationPlayer
var parts: Array[Node]
var _joints: Array[Node3D] = []
var _rest: Array[Transform3D] = []
var _frames := {}
var _model: Node3D


func _init(model: Node3D) -> void:
	_model = model
	parts.assign(model.find_children("*", "MeshInstance3D", true, false).filter(
		func(p): return (p as MeshInstance3D).mesh != null))  # a mesh-less node has nothing to draw
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	player = players[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for joint: Node3D in model.find_children("*", "Node3D", true, false):
		_joints.append(joint)
		_rest.append(joint.transform)


func duration(clip: StringName) -> float:
	return player.get_animation(clip).length if player != null and player.has_animation(clip) else 0.0


func pose(clip: StringName, seconds: float) -> void:
	if player == null or not player.is_inside_tree() or not player.has_animation(clip):
		return
	if player.current_animation != clip or seconds < player.current_animation_position:
		# Some clips omit scale or rotation tracks. Clear the previous pose, including pooled hits.
		player.stop()
		for i in _joints.size():
			_joints[i].transform = _rest[i]
		player.play(clip)
	player.seek(seconds, true)


var _rest_cache: Array = []


func _rest_parts() -> Array:
	if _rest_cache.is_empty():
		for i in _joints.size():
			_joints[i].transform = _rest[i]
		for part: Node3D in parts:
			var xf := part.transform
			var parent := part.get_parent()
			while parent != _model:
				xf = (parent as Node3D).transform * xf
				parent = parent.get_parent()
			_rest_cache.append(xf)
	return _rest_cache


func sample(clip: StringName, seconds: float) -> Array:
	var frame := floori(seconds * FPS)
	if not _frames.has(clip):
		_frames[clip] = {}
	var frames: Dictionary = _frames[clip]
	if not frames.has(frame):
		if player == null or not player.has_animation(clip):
			return _rest_parts()  # no such clip: the rest pose, never a stale snapshot
		pose(clip, frame / FPS)
		var transforms: Array[Transform3D] = []
		for part: Node3D in parts:
			var xf := part.transform
			var parent := part.get_parent()
			while parent != _model:
				xf = (parent as Node3D).transform * xf
				parent = parent.get_parent()
			transforms.append(xf)
		frames[frame] = transforms
	return frames[frame]
