extends RefCounted

const Assets = preload("res://scripts/runtime_assets.gd")
const Tokens = preload("res://ui/tokens.gd")


func run(_game: Node, t: SceneTree) -> void:
	t.context = "f2d_tokens"
	var parsed: Variant = JSON.parse_string(Assets.text(Tokens.PATH))
	if not t.check(parsed is Dictionary, "exported token file is raw JSON"):
		t.finish()
		return
	var values: Dictionary = parsed
	t.check(values.has("type.body") and values.has("type.story"), "ships title and body roles")
	t.check(Tokens.color("material.granite.groove_light").to_html() == "78809866", "RGBA preserves alpha")
	t.check(Tokens.px("panel.main.padding") == 24.0, "dimension exposed as pixels")
	for id: String in values:
		if not id.begins_with("type."):
			continue
		var role: Dictionary = values[id]
		var selected: Font = Tokens.font(id)
		var expected_name: String = String(role["family_file"]).get_file().get_basename()
		var reported_name: String = selected.get_font_name() if selected != null else ""
		t.check(reported_name == expected_name, id + " font " + expected_name, "Godot reported " + reported_name)
		t.check(Tokens.font_size(id) == int(role["size"]), id + " size")
	var label: Label = Label.new()
	Tokens.apply_label(label, "body", "material.granite.groove_light")
	t.check(label.get_theme_font("font") == Tokens.font("type.body"), "label uses cached role font")
	t.check(label.get_theme_font_size("font_size") == Tokens.font_size("body"), "label applies role size")
	t.check(label.get_theme_color("font_color").to_html() == "78809866", "label applies color token")
	label.free()
	t.finish()
