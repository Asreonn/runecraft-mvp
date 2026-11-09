extends RefCounted
## Loads data/vfx_styles_v1.json once per process: element palettes, layer recipes, quality rows, status
## priorities, death and event recipes. View data only: nothing here is read by combat, waves or saves.

const PATH := "res://data/vfx_styles_v1.json"
const FALLBACK_ELEMENT := "arcane"

static var _data: Dictionary = {}
static var _colors: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {"elements": {}, "statuses": {}, "deaths": {}, "events": {}, "quality": {}, "budget": {}}
	return _data


static func element(el: String) -> Dictionary:
	var els: Dictionary = data().elements
	return els.get(el, els.get(FALLBACK_ELEMENT, {}))


static func has_element(el: String) -> bool:
	return data().elements.has(el)


## Palette lookup: "hot" / "core" / "mid" / "dark" / "smoke" or a literal "#RRGGBB".
static func color(el: String, key: String) -> Color:
	var ck := el + "|" + key
	if _colors.has(ck):
		return _colors[ck]
	var c := Color.WHITE
	if key.begins_with("#"):
		c = Color(key)
	else:
		var pal: Dictionary = element(el).get("palette", {})
		c = Color(str(pal.get(key, pal.get("core", "#FFFFFF"))))
	_colors[ck] = c
	return c


static func layers(el: String, key: String) -> Array:
	return element(el).get(key, [])


static func quality(name: String) -> Dictionary:
	var rows: Dictionary = data().quality
	return rows.get(name, rows.get("high", {}))


static func budget() -> Dictionary:
	return data().get("budget", {})


static func status(kind: String) -> Dictionary:
	return data().statuses.get(kind, {})


static func status_kinds() -> Array:
	return data().statuses.keys()


static func death(cause: String) -> Array:
	return data().deaths.get(cause, data().deaths.get("poof", []))


static func event(name: String):
	return data().events.get(name, [])
