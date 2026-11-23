extends RefCounted
## UI strings. They live in the "ui" section of scripts/locale/<lang>.json, next to the rune texts, so one locale
## file carries the whole game. Placeholders are named: "{n} mana". A missing key shows the key itself (visible in
## captures), never crashes.

static var _ui: Dictionary = {}
static var _meta_en: Dictionary = {}
static var _artifact_params: Dictionary = {}
static var lang := ""


static func _fmt_param(value: float) -> String:
	var out := ("%.3f" % value).rstrip("0").rstrip(".")
	return out.replace(".", ",") if lang == "tr" else out


static func _ensure_artifact_params() -> void:
	if not _artifact_params.is_empty():
		return
	var parsed: Variant = preload("res://scripts/data_override.gd").load_json("res://data/artifacts_v1.json")
	if parsed is Dictionary and parsed.get("artifacts") is Dictionary:
		_artifact_params = parsed.artifacts


static func load_lang(code: String) -> void:
	var path := "res://scripts/locale/%s.json" % code
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and data.get("ui") is Dictionary:
		_ui = data.ui
		lang = code


static func _ensure_meta_en() -> void:
	if not _meta_en.is_empty():
		return
	var path := "res://scripts/locale/meta_en.json"
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_meta_en = parsed


static func meta_name(tree: String, id: String, fallback_tr: String = "") -> String:
	if lang == "tr":
		return fallback_tr if fallback_tr != "" else id
	_ensure_meta_en()
	var entry: Dictionary = _meta_en.get(tree, {}).get(id, {})
	return str(entry.get("name", fallback_tr if fallback_tr != "" else id))


static func meta_text(tree: String, id: String, fallback_tr: String = "") -> String:
	if lang == "tr":
		return fallback_tr
	_ensure_meta_en()
	var entry: Dictionary = _meta_en.get(tree, {}).get(id, {})
	return str(entry.get("text", fallback_tr))


static func t(key: String, vals: Dictionary = {}) -> String:
	if _ui.is_empty():
		load_lang("en")
	var s: String = str(_ui.get(key, key))
	var resolved := vals.duplicate()
	if key.begins_with("artifact_") and key.ends_with("_desc"):
		var aid := key.trim_prefix("artifact_").trim_suffix("_desc")
		_ensure_artifact_params()
		var data = _artifact_params.get(aid, {})
		if data is Dictionary and data.has("params"):
			for param_key in data.params:
				var val = data.params[param_key]
				if val is int or val is float:
					if not resolved.has(param_key):
						resolved[param_key] = _fmt_param(float(val))
					if not resolved.has(str(param_key) + "_pct"):
						resolved[str(param_key) + "_pct"] = _fmt_param(float(val) * 100.0)
	for k in resolved:
		s = s.replace("{%s}" % k, str(resolved[k]))
	return s


static func has(key: String) -> bool:
	if _ui.is_empty():
		load_lang("en")
	return _ui.has(key)
