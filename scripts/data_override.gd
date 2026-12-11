extends RefCounted
## Optional measurement overlay. Python twin: rules/python/data_override.py.
## Without the environment variable this is the ordinary immutable JSON load.

static func merge(base: Variant, patch: Variant) -> Variant:
	if base is Dictionary and patch is Dictionary:
		var result: Dictionary = base.duplicate(true)
		for key in patch:
			result[key] = merge(result.get(key), patch[key])
		return result
	return patch.duplicate(true) if patch is Dictionary or patch is Array else patch

static func load_json(path: String) -> Variant:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var overlay := OS.get_environment("RUNECRAFT_BALANCE_OVERRIDE")
	if overlay.is_empty() or not "--script" in OS.get_cmdline_args() or DisplayServer.get_name() != "headless":
		return data
	var changes: Variant = JSON.parse_string(FileAccess.get_file_as_string(overlay))
	assert(changes is Dictionary, "Balance override must be an object")
	if changes.has("files"):
		assert(changes.size() == 1 and changes.files is Dictionary, "Invalid files overlay")
		changes = changes.files
	else:
		var named := false
		for key in changes:
			if str(key).begins_with("data/"): named = true
		if not named: changes = {"data/rune_mechanics_v1.json": changes}
	for key in changes:
		assert(str(key).begins_with("data/") and str(key).split("/").size() == 2 and str(key).ends_with(".json") and FileAccess.file_exists("res://" + str(key)) and changes[key] is Dictionary, "Invalid balance override target")
	var target := path.trim_prefix("res://")
	if path.is_absolute_path() and not path.begins_with("res://"):
		target = path.trim_prefix(ProjectSettings.globalize_path("res://"))
	return merge(data, changes[target]) if changes.has(target) else data
