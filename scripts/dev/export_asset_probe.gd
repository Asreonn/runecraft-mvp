extends SceneTree
## Headless probe usable with --main-pack from an empty directory. This exercises
## the shipped virtual filesystem without borrowing loose assets from the editor.

const Assets := preload("res://scripts/runtime_assets.gd")
const UISkin := preload("res://ui/skin.gd")
const Style := preload("res://ui/style.gd")
const GLB := preload("res://scripts/glb.gd")
const Body := preload("res://scripts/body_view.gd")
const VFX := preload("res://scripts/vfx/vfx_kit.gd")

var checks: int = 0
var passed: int = 0
var failures: Array[String] = []
var pngs: int = 0
var models: int = 0
var metadata: int = 0
var fonts: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		passed += 1
	else:
		failures.append(label)
		push_error("EXPORT_ASSET_FAIL " + label)

func _scan(folder: String) -> void:
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file)
		match file.get_extension():
			"png":
				pngs += 1
				var image: Image = Assets.png(path)
				_check(image != null and not image.is_empty(), path)
			"glb":
				models += 1
				_check(not Assets.bytes(path).is_empty(), path)
			"json":
				metadata += 1
				_check(JSON.parse_string(Assets.bytes(path).get_string_from_utf8()) != null, path)
			"ttf", "otf":
				fonts += 1
				var font: FontFile = Assets.font(path)
				_check(font.get_char_size(65, 20).x > 0.0, path)
	for subdir: String in DirAccess.get_directories_at(folder):
		_scan(folder.path_join(subdir))

func _run() -> void:
	_scan("res://assets")
	_scan("res://fonts")
	_check(pngs > 0 and models > 0 and fonts > 0 and metadata > 0, "runtime asset categories present")
	var tex: Texture2D = UISkin.tex("rune/resource__icon__krp")
	_check(tex.get_width() > 4, "UI texture does not use missing fallback")
	for kind: String in ["head", "body", "story", "bold", "medium"]:
		_check(Style.font(kind).get_string_size("RuneCraft", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > 0.0, "font " + kind)
	_check(Body.has_model("hunter") and Body.idle_y("hunter", 1) > 0.0, "tower model and raw metadata")
	for rel: String in ["units/bodies/hunter_g1.glb", "units/bodies/hunter_g1_idle.glb", "tiles/grass.glb", "vfx/meshes/impact.glb"]:
		var model: Node3D = GLB.instance(rel)
		_check(not model.find_children("*", "MeshInstance3D", true, false).is_empty(), "GLB geometry " + rel)
		model.free()
	var kit: VFX = VFX.new()
	var noise: Texture2D = kit._load_texture("res://assets/vfx/vfx_noise.png")
	_check(noise.get_width() > 4 and kit.missing.is_empty(), "VFX texture does not use missing fallback")
	kit.free()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: int = args.find("--out")
	var file: FileAccess = null
	if out >= 0 and out + 1 < args.size():
		file = FileAccess.open(args[out + 1], FileAccess.WRITE)
		_check(file != null, "write probe report")
	var report: Dictionary = {"passed": passed, "checks": checks, "failures": failures,
		"pngs": pngs, "models": models, "metadata": metadata, "fonts": fonts,
		"editor_binary": OS.has_feature("editor"), "resource_root": ProjectSettings.globalize_path("res://")}
	if file != null:
		file.store_string(JSON.stringify(report, "\t") + "\n")
		file.close()
	print("EXPORT_ASSET_RESULT " + JSON.stringify(report))
	print("%d/%d export asset checks passed" % [passed, checks])
	quit(0 if passed == checks else 1)
