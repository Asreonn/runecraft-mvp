extends RefCounted
## UI strings. They live in the "ui" section of scripts/locale/<lang>.json, next to the rune texts, so one locale
## file carries the whole game. Placeholders are named: "{n} mana". A missing key shows the key itself (visible in
## captures), never crashes.

static var _ui: Dictionary = {}
static var _tower_names: Array = []
static var _runes: Dictionary = {}


static func tower_name_count() -> int:
	if _tower_names.is_empty():
		load_lang("en")
	return _tower_names.size()


static func tower_name(index: int) -> String:
	if _tower_names.is_empty():
		load_lang("en")
	return str(_tower_names[index])
static var lang := ""


static func _fmt_param(value: float) -> String:
	var out := ("%.3f" % value).rstrip("0").rstrip(".")
	return out.replace(".", ",") if lang == "tr" else out


static func load_lang(code: String) -> void:
	var path := "res://scripts/locale/%s.json" % code
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if data is Dictionary and data.get("ui") is Dictionary:
		_ui = data.ui
		_tower_names = data.get("tower_names", [])
		_runes = data.get("runes", {}) if data.get("runes") is Dictionary else {}
		lang = code


## A rune family's display name from the loaded locale (falls back to the id).
static func rune_name(family: String) -> String:
	if _ui.is_empty():
		load_lang("en")
	var r = _runes.get(family, {})
	return str(r.get("name", family)) if r is Dictionary else family


static func t(key: String, vals: Dictionary = {}) -> String:
	if _ui.is_empty():
		load_lang("en")
	var s: String = str(_ui.get(key, key))
	var resolved := vals.duplicate()
	if key.begins_with("artifact_") and (key.ends_with("_desc") or key.ends_with("_short")):
		var aid := key.trim_prefix("artifact_").trim_suffix("_desc").trim_suffix("_short")
		var catalog: Dictionary = load("res://scripts/artifacts.gd").data().get("artifacts", {})
		var data: Dictionary = catalog.get(aid, {})
		var params: Dictionary = data.get("params", {})
		var effect := str(data.get("grants_effect", ""))
		if not effect.is_empty():
			# Same registry defaults used when the artifact grants its combat effect.
			var spec_effects = load("res://scripts/meta/spec_effects.gd")
			params = spec_effects.params_of_effect(effect)
		for param_key in params:
			var val = params[param_key]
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
