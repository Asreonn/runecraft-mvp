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


## Two existing palette keys for the carried element. Ice uses its cyan core;
## water keeps its blue body and wind never borrows the near-white core.
static func duo(el: String, crest := false) -> Color:
	var keys: Array = {
		"ice": ["mid", "core"], "water": ["body", "mid"],
		"wind": ["body", "mid"], "physical": ["mid", "core"],
		"impact": ["mid", "core"], "fire": ["body", "mid"],
		"lava": ["body", "mid"]
	}.get(el, ["body", "mid"])
	return color(el, keys[1] if crest else keys[0])


static func layers(el: String, key: String) -> Array:
	return element(el).get(key, [])


## Family overlay layers (hit / area / burst): shape by event family, colours from the element palette.
static func family(kind: String) -> Array:
	return data().get("families", {}).get(kind, [])


## Toon flipbook registry (data/vfx_flipbooks_v1.json, built by tools/vfx_packs/build_flipbooks.py).
static var _flip: Dictionary = {}
static func flipbook(id: String) -> Dictionary:
	if _flip.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx_flipbooks_v1.json"))
		_flip = parsed.get("books", {}) if parsed is Dictionary else {"_": {}}
	return _flip.get(id, {})


## The element's own flipbook layers for an event family ("hit" / "area" / "burst"): families.element_flip[el][kind],
## falling back to families.element_flip["*"][kind]. One row per element, never per combination.
static func element_flip(kind: String, el: String) -> Array:
	var ef: Dictionary = data().get("families", {}).get("element_flip", {})
	var row: Dictionary = ef.get(el, ef.get("*", {}))
	return row.get(kind, ef.get("*", {}).get(kind, []))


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
