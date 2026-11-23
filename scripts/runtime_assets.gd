extends RefCounted
## Raw runtime assets stay unimported. FileAccess keeps res:// virtual in both the
## editor and exported PCKs; OS paths cannot address files inside a pack.

static func exists(path: String) -> bool:
	return FileAccess.file_exists(path)


static func bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if exists(path) else PackedByteArray()


static func text(path: String) -> String:
	return bytes(path).get_string_from_utf8()


static func png(path: String) -> Image:
	var data: PackedByteArray = bytes(path)
	if data.is_empty():
		return null
	var image: Image = Image.new()
	return image if image.load_png_from_buffer(data) == OK else null


static func font(path: String) -> FontFile:
	var result: FontFile = FontFile.new()
	result.data = bytes(path)
	return result
