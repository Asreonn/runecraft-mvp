@tool
extends EditorExportPlugin
## Include filters skip .gdignore directories. Add only shipped runtime formats,
## preserving their res:// names; source assets and import metadata stay out.

const ROOTS: Dictionary = {
	"res://assets": ["png", "glb", "json", "ogg", "ogv"],
	"res://fonts": ["ttf", "otf", "txt"],
}

func _get_name() -> String:
	return "RuneCraftRawAssets"

func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	var count: int = 0
	for folder: String in ROOTS:
		count += _add_folder(folder, ROOTS[folder])
	print("RUNTIME_ASSETS_EXPORT files=%d" % count)

func _add_folder(folder: String, extensions: Array) -> int:
	var count: int = 0
	for file: String in DirAccess.get_files_at(folder):
		if file.begins_with(".") or not extensions.has(file.get_extension().to_lower()):
			continue
		var path: String = folder.path_join(file)
		var data: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if data.is_empty():
			push_error("Empty or unreadable runtime export asset: " + path)
			continue
		add_file(path, data, false)
		count += 1
	for subdir: String in DirAccess.get_directories_at(folder):
		if not subdir.begins_with("."):
			count += _add_folder(folder.path_join(subdir), extensions)
	return count
