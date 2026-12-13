extends RefCounted
## Optional accelerator for the two identical supersampled portrait filters.
## Only enabled for an explicit stage run with a locally compiled helper.
const DIR := "res://tests/artifacts/soft15/"
const EDGE := 768
var _verified := false
var _enabled := OS.get_cmdline_user_args().has("--duet-stage") and OS.get_cmdline_user_args().has("--native-post")


func process(source: Image, reference: Callable) -> Image:
	if not _enabled or source.get_size() != Vector2i(EDGE, EDGE) or source.get_format() != Image.FORMAT_RGBA8:
		return reference.call(source)
	var path := ProjectSettings.globalize_path(DIR + "frame-%s.rgba" % OS.get_process_id())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_enabled = false
		return reference.call(source)
	file.store_buffer(source.get_data())
	file.close()
	var status := OS.execute(ProjectSettings.globalize_path(DIR + "portrait"), [path])
	var bytes := FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(path)
	if status != 0 or bytes.size() != EDGE * EDGE * 4:
		_enabled = false
		push_warning("Native portrait filter unavailable. Using the original filter.")
		return reference.call(source)
	var result := Image.create_from_data(EDGE, EDGE, false, Image.FORMAT_RGBA8, bytes)
	result.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	if not _verified:
		var original: Image = reference.call(source)
		if original.get_data() != result.get_data():
			_enabled = false
			push_warning("Portrait filter comparison failed. Using the original filter.")
			return original
		_verified = true
		print("PORTRAIT_FILTER verified RGBA8 256x256")
	return result
