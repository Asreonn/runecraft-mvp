extends RefCounted
## Factory tokens are raw data, available in both an unimported checkout and the export pack.

const Assets = preload("res://scripts/runtime_assets.gd")
const PATH: String = "res://data/ui/ui_tokens_v1.json"

static var _loaded: bool = false
static var _values: Dictionary = {}
static var _faces: Dictionary = {}
static var _fonts: Dictionary = {}


static func color(id: String) -> Color:
	var value: Variant = _token_value(id)
	if value is String and Color.html_is_valid(value):
		return Color.html(value)
	_invalid(id, "color")
	return Color.MAGENTA


static func px(id: String) -> float:
	var value: Variant = _token_value(id)
	if value is float or value is int:
		return float(value)
	_invalid(id, "number")
	return 0.0


static func font(role: String) -> Font:
	var id: String = _role_id(role)
	return _font(id, _typography(id))


static func font_size(role: String) -> int:
	return _size(_typography(_role_id(role)))


static func apply_label(label: Label, role: String, color_id: String) -> void:
	var id: String = _role_id(role)
	var type_token: Dictionary = _typography(id)
	label.add_theme_font_override("font", _font(id, type_token))
	label.add_theme_font_size_override("font_size", _size(type_token))
	var text_color: Color = color(color_id)
	label.add_theme_color_override("font_color", Color.MAGENTA if type_token.is_empty() else text_color)


static func _token_value(id: String) -> Variant:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(Assets.text(PATH))
		if parsed is Dictionary:
			_values = parsed
		else:
			push_error("Cannot load UI tokens: " + PATH)
	return _values.get(id)


static func _invalid(id: String, expected: String) -> void:
	push_error("UI token '%s' is missing or is not a %s" % [id, expected])


static func _role_id(role: String) -> String:
	return role if role.contains(".") else "type." + role


static func _typography(id: String) -> Dictionary:
	var value: Variant = _token_value(id)
	if value is Dictionary and value.has_all(["family_file", "weight", "size"]):
		return value
	_invalid(id, "typography token")
	return {}


static func _size(type_token: Dictionary) -> int:
	if type_token.is_empty():
		return ThemeDB.fallback_font_size
	return maxi(1, roundi(float(type_token["size"])))


static func _font(id: String, type_token: Dictionary) -> Font:
	if type_token.is_empty():
		return ThemeDB.fallback_font
	if not _fonts.has(id):
		var path: String = type_token["family_file"]
		if not _faces.has(path):
			if not Assets.exists(path):
				push_error("UI token '%s' font file is missing: %s" % [id, path])
				return ThemeDB.fallback_font
			var face: FontFile = Assets.font(path)
			face.hinting = TextServer.HINTING_LIGHT
			face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			_faces[path] = face
		var variation: FontVariation = FontVariation.new()
		variation.base_font = _faces[path]
		var text_server: TextServer = TextServerManager.get_primary_interface()
		variation.variation_opentype = {text_server.name_to_tag("wght"): int(type_token["weight"])}
		# The legacy name includes the default instance even for other weights.
		if variation.get_font_name() == "Nunito ExtraLight":
			for rid: RID in variation.get_rids():
				text_server.font_set_name(rid, "Nunito")
		_fonts[id] = variation
	return _fonts[id]
