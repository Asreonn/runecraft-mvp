extends RefCounted
## Loads the HUD textures exported from Penpot (assets/ui/*.png, @2x; pulled by production/ui_design/pull_penpot_exports.sh)
## and builds StyleBoxes from them. Nothing here is drawn procedurally — Penpot is the design source.

const TexBox := preload("res://ui/tex_box.gd")

## 9-slice margins (1x design px) for each exported piece
const NINE := {
	"card_tower": Vector4(30, 30, 30, 30),
	"tab_idle": Vector4(16, 12, 16, 8), "tab_hover": Vector4(16, 12, 16, 8), "tab_active": Vector4(16, 12, 16, 8),
	"btn": Vector4(14, 10, 14, 12), "coin": Vector4(12, 10, 12, 12), "slot": Vector4(14, 14, 14, 14),
	"well": Vector4(10, 8, 10, 8), "chip": Vector4(10, 10, 10, 10), "bar": Vector4(6, 4, 6, 4),
}

static var _tex: Dictionary = {}


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		if OS.has_environment("RC_TEX_LOG"): print("TEXLOAD ", name)     # Penpot kit audit: which exports the game really uses
		var path := ProjectSettings.globalize_path("res://assets/ui/%s.png" % name)
		var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if img == null:
			push_warning("missing UI texture: " + name)
			img = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		var t: Texture2D = ImageTexture.create_from_image(img)
		if name.begins_with("rune_"):
			# rune icons are 256 px renders shown at ~56–130 px: minify through mipmaps wherever they are drawn
			var ct := CanvasTexture.new()
			ct.diffuse_texture = t
			ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			t = ct
		_tex[name] = t
	return _tex[name]


const MOSS_VARIANT := {"hud8_resources": "a", "hud8_wave": "b", "hud8_tower": "c", "panel8": "b"}

static func box(name: String, margins := Vector4(-1, -1, -1, -1), content := Vector4(-1, -1, -1, -1)) -> StyleBox:
	var m := margins
	if m.x < 0:
		var key := name
		for k in NINE:
			if name.begins_with(k):
				key = k
		m = NINE.get(key, Vector4(12, 12, 12, 12))
	# All resizable panels share the repaired Penpot export: its full bottom lip is inside the SVG.
	# Keep content padding independent from the source sampling margins.
	var panel := name == "panel8" or name == "panel9_v2" or name.begins_with("hud8_") and name != "hud8_hotkey"
	# thin calm frame (Penpot rcui / panel13_thin, user 2026-11-04: "frames must not draw attention"): 8 px stone
	# band + 14 px corner stones in a 160 board with 8 px air -> 24 px nine-slice margins; one flat face colour
	var source_name := "panel13_thin" if panel else name
	var draw_margins := Vector4(24, 24, 24, 24) if panel else m
	# moss variants (user, 2026-11-04): moss only on the corners (drawn once, never repeated along an edge); each
	# fixed HUD panel gets its own corner set. Corner art is 40 px; tooltips keep the plain 24 px frame (small sizes).
	# moss is no longer baked into corner variants: small seam moss is laid on the real brick joints by
	# ui/stone_decor.gd (user, 2026-11-04: "smaller, between the bricks")
	var inset := (m if content.x < 0 else content)
	var result = TexBox.new().setup(tex(source_name), draw_margins, inset)
	result.tile_details = panel
	# light-stone faces (tabs, buttons) repeat across instead of stretching their grain; heights stay authored
	result.tile_center_x = true
	return result


## Button skin from Penpot states: kind = "btn" | "btn_rune" | "btn_gold" | "btn_bad" | "coin"
static func button(b: Button, kind := "btn", font_col := Color("#1E1D24")) -> void:
	var states := {"normal": "normal", "hover": "hover", "pressed": "pressed", "hover_pressed": "pressed", "disabled": "disabled"}
	for st in states:
		var tname: String
		if kind == "coin":
			tname = "coin_%s" % {"normal": "normal", "hover": "hover", "pressed": "active", "disabled": "normal"}[states[st]]
		elif states[st] == "disabled":
			tname = "btn13_disabled"
		else:   # every rectangular button is the btn13 stone brick (AN3)
			tname = "btn13_%s_%s" % [{"btn_gold": "gold", "btn_bad": "danger"}.get(kind, "stone"), states[st]]
		var c := Vector4(14, 6, 14, 10) if kind != "coin" else Vector4(4, 4, 4, 6)
		b.add_theme_stylebox_override(st, box(tname, Vector4(14, 14, 14, 14) if kind != "coin" else Vector4(-1, -1, -1, -1), c))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE          # mouse UI: no keyboard focus that could swallow Space (AO8)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, font_col)
	b.add_theme_color_override("font_disabled_color", Color("#3E3C44"))
	b.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.25))
	b.add_theme_constant_override("outline_size", 0)
