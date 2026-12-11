extends RefCounted
## Loads the HUD textures exported from Penpot (assets/ui/*.png, @2x; pulled by production/ui_design/pull_penpot_exports.sh)
## and builds StyleBoxes from them. Nothing here is drawn procedurally — Penpot is the design source.

const TexBox := preload("res://ui/tex_box.gd")
const Assets := preload("res://scripts/runtime_assets.gd")

## 9-slice margins (1x design px) for each exported piece
const NINE := {
	"card_tower": Vector4(30, 30, 30, 30),
	"tab_idle": Vector4(16, 12, 16, 8), "tab_hover": Vector4(16, 12, 16, 8), "tab_active": Vector4(16, 12, 16, 8),
	"btn": Vector4(14, 10, 14, 12), "coin": Vector4(12, 10, 12, 12), "slot": Vector4(14, 14, 14, 14),
	"well": Vector4(10, 8, 10, 8), "chip": Vector4(10, 10, 10, 10), "bar": Vector4(6, 4, 6, 4),
}

static var _tex: Dictionary = {}
static var _audited: Dictionary = {}


static func res_exists(path: String) -> bool:
	return Assets.exists(path)


static func load_png(path: String) -> Image:
	return Assets.png(path)


## The 18 Rune Kit vNext ability glyphs now have their own Penpot exports (02 Icons, 2026-11-22); the borrowed-icon
## fallback table is gone.

## 2D Factory icons referenced from data as "f2d:<set>.<name>" (e.g. the run v3 artifact sigils "f2d:artifact.v3_spoils",
## Claude 2026-12-08). Callers may have prefixed "icon_"; anything before "f2d:" is ignored. Tinted like the legacy
## pale relic glyphs and cropped tight (the glyph fills the socket like the legacy art) so old and new read as one set.
const F2D_TINT := Color("#efe6cf")

static func tex(name: String) -> Texture2D:
	var fi := name.find("f2d:")
	if fi >= 0:
		var key := name.substr(fi)
		if not _tex.has(key):
			var parts := name.substr(fi + 4).split(".", true, 1)
			var t: Texture2D = preload("res://ui/f2d.gd").icon_tight(parts[0], parts[1], F2D_TINT) if parts.size() == 2 else null
			if t == null: push_warning("missing f2d icon: " + key)
			_tex[key] = t if t != null else ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
		return _tex[key]
	_audit_requested_texture(name)
	if not _tex.has(name):
		if OS.has_environment("RC_TEX_LOG"): print("TEXLOAD ", name)     # Penpot kit audit: which exports the game really uses
		var img: Image = Assets.png("res://assets/ui/%s.png" % name)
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


static func _audit_requested_texture(name: String) -> void:
	if _audited.has(name):
		return
	_audited[name] = true
	if not OS.has_environment("RC_TEX_AUDIT"):
		return
	var path := OS.get_environment("RC_TEX_AUDIT")
	if path.is_empty():
		return
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(path, FileAccess.WRITE_READ)
	if file == null:
		push_warning("could not write UI texture audit: " + path)
		return
	file.seek_end()
	file.store_line(name)


## Rün Dili kiti (Argon, 20 Kas): eski panel anahtarı → [kit dokusu, 9-slice payları (1x), clean_top_u (@2x), top_frieze, frieze_lit, lit_keystones].
## clean_top_u samples ONLY the spotless glyph-free stone strip measured directly from the exported PNGs;
## top_frieze stamps crisp 1:1 vector rune staves matching kit_v1.py:rune_frieze (never black-background VFX sprites).
const RUNE_PANEL := {
	"hud8_craft_panel": ["rune/panel__hud-tall", Vector4(30, 30, 30, 34), Vector2(429, 464), true, 2, true],
	"hud8_merchant_panel": ["rune/panel__hud-tall", Vector4(30, 30, 30, 34), Vector2(429, 464), true, 2, true],
	"hud8_travel_panel": ["rune/panel__hud-tall", Vector4(30, 30, 30, 34), Vector2(429, 464), true, 2, true],
	"hud8_meta_panel": ["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 2, false],
	"hud8_resources": ["rune/panel__plaque", Vector4(18, 16, 18, 26), Vector2(440, 760), false, 0, false],
	"hud8_wave": ["rune/panel__plaque", Vector4(18, 16, 18, 26), Vector2(440, 760), false, 0, false],
	"hud8_tower": ["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 0, false],
	"hud8_inspector": ["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 2, false],
	"panel8": ["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 2, false],
	"panel9_v2": ["rune/panel__hud", Vector4(30, 30, 30, 34), Vector2(612, 654), true, 0, false],
	"panel13_thin": ["rune/panel__hud-small", Vector4(28, 28, 28, 32), Vector2(318, 362), false, 0, false],
}

## Nine-slice margins (1x) that fully contain each panel corner: outer chamfer, inner-well chamfer, corner gems and the
## carved crack. Measured on the @2x exports (2026-11-22): rows/columns settle at top 64 px, bottom 89 px for the HUD
## panels and 41 / 56 px for the plaque. Smaller margins cut the chamfer and stretched its remainder along the edges
## (the light notches and the smeared bottom the user saw on every panel).
const SAFE_SLICE := {
	"rune/panel__hud": Vector4(34, 34, 34, 46),
	"rune/panel__hud-tall": Vector4(34, 34, 34, 46),
	"rune/panel__hud-small": Vector4(34, 34, 34, 46),
	"rune/panel__plaque": Vector4(22, 21, 22, 28),
}

static func box(name: String, margins := Vector4(-1, -1, -1, -1), content := Vector4(-1, -1, -1, -1)) -> StyleBox:
	if RUNE_PANEL.has(name) and Assets.exists("res://assets/ui/%s.png" % RUNE_PANEL[name][0]):
		var entry: Array = RUNE_PANEL[name]
		var rp: Vector4 = entry[1]
		# Sampling margins come from the texture itself (SAFE_SLICE, measured on the @2x export) so no edge slice
		# carries a piece of the inner-well chamfer or the corner crack; the content padding keeps the old layout.
		var rb = TexBox.new().setup(tex(entry[0]), SAFE_SLICE.get(entry[0], rp), rp - Vector4(8, 8, 8, 8) if content.x < 0 else content)
		# Plaques (panel__plaque.png: 8px top pad, 6px bottom 3D stone depth + 14px shadow pad) hang their depth
		# cleanly below the 44px face so the inner dark well stays 30px tall and vertically centered.
		rb.expand = Vector4(8, 8, 8, 20) if entry[0] == "rune/panel__plaque" else Vector4(8, 8, 8, 8)
		rb.tile_edges_x = true
		rb.clean_top_u = entry[2]
		rb.top_frieze = bool(entry[3])
		rb.frieze_lit = int(entry[4])
		rb.lit_keystones = bool(entry[5])
		return rb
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
