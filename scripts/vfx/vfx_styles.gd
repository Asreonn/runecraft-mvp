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
	var bucket: Dictionary = _colors.get(el, {})
	if bucket.has(key):
		return bucket[key]
	var c := Color.WHITE
	if key.begins_with("#"):
		c = Color(key)
	else:
		var pal: Dictionary = element(el).get("palette", {})
		c = Color(str(pal.get(key, pal.get("core", "#FFFFFF"))))
	if not _colors.has(el):
		_colors[el] = {key: c}
	else:
		_colors[el][key] = c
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


const QUALITY_RANKS := {"low": 0, "medium": 1, "high": 2, "ultra": 3}


static func quality_rank(name: String) -> int:
	return QUALITY_RANKS.get(name, 2)


static func texture_path(name: String) -> String:
	if name.begins_with("gk:"):
		return "res://assets/vfx/gatekeeper/textures/%s.png" % name.trim_prefix("gk:")
	return "res://assets/vfx/textures/%s.png" % name


static func ramp_path(el: String) -> String:
	if el.begins_with("gk:"):
		return "res://assets/vfx/gatekeeper/textures/%s.png" % el.trim_prefix("gk:")
	var path := "res://assets/vfx/textures/ramps/ramp_%s.png" % el
	if FileAccess.file_exists(path):
		return path
	return "res://assets/vfx/textures/ramps/ramp_%s.png" % FALLBACK_ELEMENT


static func mesh_kit_path(name: String) -> String:
	if name.begins_with("gk:"):
		return "vfx/gatekeeper/meshes/%s.glb" % name.trim_prefix("gk:")
	return "vfx/mesh_kit/%s.glb" % name


static func abilities() -> Dictionary:
	return data().get("abilities", {})


static func has_ability(ability_id: String) -> bool:
	return not ability_id.is_empty() and abilities().has(ability_id)


static func ability(ability_id: String) -> Dictionary:
	var row = abilities().get(ability_id, {})
	return row if row is Dictionary else {}


static func ability_layers(ability_id: String, key := "layers") -> Array:
	var row := ability(ability_id)
	var arr = row.get(key, [])
	return arr if arr is Array else []


static func crit_layers(el: String, ability_id := "") -> Array:
	if not ability_id.is_empty():
		var ab_crit := ability_layers(ability_id, "crit")
		if not ab_crit.is_empty():
			return ab_crit
	var custom = element(el).get("crit_impact", [])
	if custom is Array and not custom.is_empty():
		return custom
	var shared = event("crit_hit")
	return shared if shared is Array else []


static var _hit_accents: Dictionary = {}


## Damage-only contacts retain the smaller existing accent and add authored v2/v3 accent & ember layers.
static func hit_accent(el: String) -> Array:
	if not _hit_accents.has(el):
		var impact: Array = layers(el, "impact")
		var accent: Array = []
		var has_explicit := false
		for L in impact:
			if L is Dictionary and bool(L.get("accent", false)):
				has_explicit = true
				break
		if has_explicit:
			for L in impact:
				if L is Dictionary and (bool(L.get("accent", false)) or L.get("layer") == "uber_embers"):
					accent.append(L)
		else:
			for i in impact.size():
				if i == 0 or i == 2 or impact[i].get("layer") == "uber_embers":
					accent.append(impact[i])
		_hit_accents[el] = accent
	return _hit_accents[el]
