extends RefCounted
## Real pack-only paths catch OS-path regressions without an export template.
## Run last: a mounted PCK cannot be unmounted, and its directory listings replace
## loose directory listings for the same paths for the rest of this process.

const Assets := preload("res://scripts/runtime_assets.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const GLB := preload("res://scripts/glb.gd")
const Body := preload("res://scripts/body_view.gd")
const VFX := preload("res://scripts/vfx/vfx_kit.gd")
const TAG := "__packed_export_test"

func run(_game: Node, t) -> void:
	t.context = "runtime_assets"
	# Assemble paths dynamically so verify_layout.py does not treat pack-only paths as missing loose files.
	var prefix: String = "res://assets/ui/rune/%s" % TAG
	var pack_font: String = "res://fonts/%s.ttf" % TAG
	var pack_body: String = "res://assets/units/bodies/%s_g1.glb" % TAG
	var pack: PCKPacker = PCKPacker.new()
	var path: String = "res://tests/artifacts/runtime-assets.pck"
	t.check(pack.pck_start(path) == OK, "create raw asset pack")
	var sources: Dictionary = {
		prefix + ".png": "res://assets/ui/rune/resource__icon__krp.png",
		pack_font: "res://fonts/NotoSans-Regular.ttf",
		pack_body: "res://assets/units/bodies/hunter_g1.glb",
	}
	for dest: String in sources:
		t.check(not Assets.exists(dest), "pack path has no loose file: " + dest)
		t.check(pack.add_file(dest, sources[dest]) == OK, "pack real asset: " + dest)
	t.check(pack.flush() == OK, "flush raw asset pack")
	t.check(ProjectSettings.load_resource_pack(path), "mount raw asset pack")
	for dest: String in sources:
		t.check(Assets.exists(dest) and UISkin.res_exists(dest), "virtual path exists: " + dest)
		t.check(Assets.bytes(dest) == Assets.bytes(sources[dest]), "packed bytes equal source: " + dest)
	var expected: Image = Assets.png(sources[prefix + ".png"])
	var actual: Image = Assets.png(prefix + ".png")
	t.check(actual != null and actual.get_size() == expected.get_size() and actual.get_data() == expected.get_data(), "packed PNG preserves pixels")
	t.check(RU.has_rune_tex(TAG), "Rune UI sees packed-only texture")
	var tex: Texture2D = UISkin.tex("rune/" + TAG)
	t.check(Vector2i(tex.get_size()) == expected.get_size(), "UI loads packed-only PNG without fallback")
	t.check(UISkin.tex("rune/" + TAG) == tex, "UI keeps texture cache")
	var kit: VFX = VFX.new()
	var vtex: Texture2D = kit._load_texture(prefix + ".png")
	t.check(Vector2i(vtex.get_size()) == expected.get_size() and kit.missing.is_empty(), "VFX loads packed-only PNG without fallback")
	kit.free()
	var font: FontFile = Assets.font(pack_font)
	t.check(font.data == Assets.bytes("res://fonts/NotoSans-Regular.ttf") and font.get_char_size(65, 20).x > 0.0, "packed font retains bytes and glyph metrics")
	t.check(Body.has_model(TAG), "body sees packed-only model")
	var rel: String = "units/bodies/%s_g1.glb" % TAG
	var model: Node3D = GLB.instance(rel)
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	t.check(not meshes.is_empty(), "GLB decodes packed-only model with geometry")
	var second: Node3D = GLB.instance(rel)
	t.check(second != model and second.find_children("*", "MeshInstance3D", true, false).size() == meshes.size(), "GLB keeps prototype duplication")
	model.free()
	second.free()
	t.check(DirAccess.get_files_at("res://assets/ui/rune").has(TAG + ".png"), "virtual directory enumerates packed-only asset")
	t.check(not Assets.exists(prefix + "_missing.png") and Assets.png(prefix + "_missing.png") == null, "missing texture stays absent")
	t.finish()
