class_name F2D
extends RefCounted
## Raw, factory-published game textures. Shared resources should be treated as immutable.

const Assets := preload("res://scripts/runtime_assets.gd")
const ROOT := "res://assets/ui/f2d/"
const MANIFEST := ROOT + "manifest.json"

static var _loaded := false
static var _entries: Dictionary = {}
static var _textures: Dictionary = {}
static var _boxes: Dictionary = {}
static var _icons: Dictionary = {}


static func tex(id: String, state := "default") -> Texture2D:
	var key := id.trim_prefix("component.") + "/" + state
	if not _textures.has(key):
		var entry := _entry(id, state)
		if entry.is_empty():
			return null
		var image := Assets.png(ROOT + str(entry.path))
		if image == null:
			push_error("Cannot load factory texture " + key)
			return null
		_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]


static func box(id: String, state := "default") -> StyleBox:
	var key := id.trim_prefix("component.") + "/" + state
	if not _boxes.has(key):
		var source := tex(id, state)
		if source == null:
			return null
		var entry := _entry(id, state)
		var result := StyleBoxTexture.new()
		result.texture = source
		var margins: Array = entry.get("margins", [0, 0, 0, 0])
		var rect: Array = entry.content_rect
		var dimensions: Array = entry.size
		var content := [rect[0], rect[1], dimensions[0] - rect[0] - rect[2], dimensions[1] - rect[1] - rect[3]]
		for i in 4:
			result.set_texture_margin(i, float(margins[i]))
			result.set_content_margin(i, float(content[i]))
		if entry.get("edges") == "tile":
			result.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
			result.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		_boxes[key] = result
	return _boxes[key]


static func icon(set: String, name: String, color: Color) -> Texture2D:
	var id := "icon.%s.%s" % [set, name.to_lower()]
	if color == Color.WHITE:
		return tex(id)
	var key := id + "/" + color.to_html()
	if not _icons.has(key):
		var entry := _entry(id, "default")
		if entry.is_empty():
			return null
		var image := Assets.png(ROOT + str(entry.path))
		if image == null:
			push_error("Cannot load factory sigil " + id)
			return null
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				var original := image.get_pixel(x, y)
				if original.a > 0.0:
					image.set_pixel(x, y, Color(color.r, color.g, color.b, original.a * color.a))
		_icons[key] = ImageTexture.create_from_image(image)
	return _icons[key]


## The same tinted sigil cropped to its drawn pixels (+pad): factory sigil canvases are ~60 % empty padding, so UI
## that sizes an icon to a slot (keys, chips) uses the tight texture.
static func icon_tight(set: String, name: String, color: Color, pad := 2) -> Texture2D:
	var key := "tight/%s/%s/%s/%d" % [set, name, color.to_html(), pad]
	if _icons.has(key):
		return _icons[key]
	var source := icon(set, name, color)
	if source == null:
		return null
	var image := source.get_image()
	var used := image.get_used_rect().grow(pad).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var side := maxi(used.size.x, used.size.y)
	var square := Rect2i(used.get_center() - Vector2i(side, side) / 2, Vector2i(side, side)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	_icons[key] = ImageTexture.create_from_image(image.get_region(square))
	return _icons[key]


static func size(id: String, state := "default") -> Vector2:
	var dimensions: Array = _entry(id, state).get("size", [0, 0])
	return Vector2(dimensions[0], dimensions[1])


static func _entry(id: String, state: String) -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(Assets.text(MANIFEST))
		if parsed is Dictionary and parsed.get("version") == 1 and parsed.get("entries") is Dictionary:
			_entries = parsed.entries
		else:
			push_error("Cannot load factory runtime manifest " + MANIFEST)
	return _entries.get(id.trim_prefix("component."), {}).get(state, {}).get("1", {})
