extends RefCounted

const Assets = preload("res://scripts/runtime_assets.gd")
const Tokens = preload("res://ui/tokens.gd")


func run(_game: Node, t: SceneTree) -> void:
	t.context = "f2d_fonts"
	var values: Dictionary = JSON.parse_string(Assets.text(Tokens.PATH))
	var weight_tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	for id: String in ["type.lintel", "type.body"]:
		var variation: FontVariation = Tokens.font(id) as FontVariation
		if not t.check(variation != null and variation.base_font is FontFile, id + " wraps a raw font"):
			continue
		var face: FontFile = variation.base_font
		var name: String = face.get_font_name()
		t.check(face.get_supported_variation_list().has(weight_tag), name + " has a real wght axis")
		t.check(variation.variation_opentype.get(weight_tag) == int(values[id]["weight"]), id + " applies wght")
		t.check(face.hinting == TextServer.HINTING_LIGHT, name + " light hinting")
		t.check(face.subpixel_positioning == TextServer.SUBPIXEL_POSITIONING_DISABLED, name + " subpixel disabled")
		for codepoint in "ĞŞİıçö".length():
			t.check(face.has_char("ĞŞİıçö".unicode_at(codepoint)), name + " has " + "ĞŞİıçö"[codepoint])
		var file: String = values[id]["family_file"]
		t.check(Assets.text(file.get_basename() + "-OFL.txt").contains("SIL OPEN FONT LICENSE"), name + " OFL included")
	t.finish()
