extends RefCounted
## UI strings. They live in the "ui" section of scripts/locale/<lang>.json, next to the rune texts, so one locale
## file carries the whole game. Placeholders are named: "{n} mana". A missing key shows the key itself (visible in
## captures), never crashes.

static var _ui: Dictionary = {}
static var lang := ""


static func load_lang(code: String) -> void:
	var path := "res://scripts/locale/%s.json" % code
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and data.get("ui") is Dictionary:
		_ui = data.ui
		lang = code


static func t(key: String, vals: Dictionary = {}) -> String:
	if _ui.is_empty():
		load_lang("en")
	var s: String = str(_ui.get(key, key))
	var resolved := vals.duplicate()
	if key.begins_with("artifact_") and key.ends_with("_desc"):
		var aid := key.trim_prefix("artifact_").trim_suffix("_desc")
		var artifacts_script = load("res://scripts/artifacts.gd")
		if artifacts_script != null:
			var data = artifacts_script.data().artifacts.get(aid, {})
			if data is Dictionary and data.has("params"):
				for param_key in data.params:
					if not resolved.has(param_key):
						var val = data.params[param_key]
						if val is int or val is float:
							resolved[param_key] = artifacts_script._number(float(val))
					if not resolved.has(str(param_key) + "_pct"):
						var val = data.params[param_key]
						if val is int or val is float:
							resolved[str(param_key) + "_pct"] = artifacts_script._number(float(val) * 100.0)
	for k in resolved:
		s = s.replace("{%s}" % k, str(resolved[k]))
	return s


static func has(key: String) -> bool:
	if _ui.is_empty():
		load_lang("en")
	return _ui.has(key)
