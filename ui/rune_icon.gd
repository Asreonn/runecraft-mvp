extends RefCounted
## Centralized RuneCraft slot renderer for Inventory (Rune & Tower), Craft Arena sockets,
## Nested Graft satellites, and Tower Card sockets.
##
## Every occupied slot shares one exact 5-layer octagonal composition (all sharing one center):
##   1. Outer stone frame (Penpot 184x192 slot__armory__empty mapped pixel-exact with zero drift)
##   2. Inner recessed groove + grade-tinted bevel lip
##   3. Main slot body / rich dark jewel enamel interior + soft radial depth + contact shadow
##   4. Crisp slightly-reduced item icon (Rune 3D voxel render or Tower emblem)
##   5. Crisp grade pips (card__grade-beads__g1..g5) & distinct interactive state rims.
##
## Preserves Rune family identity, keeps Tower rarity (outer collar) separate from real Grade
## (never inventing a grade), and keeps empty / locked slots completely neutral.

const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const MerchantSkin := preload("res://ui/merchant_skin.gd")


## Pixel-exact geometry of Penpot 184x192 slot textures (slot__armory__empty, slot__rune__empty, slot__locked):
##   Outer stone face: x=[16..167] (152px), y=[16..167] (152px) + 8px 3D stone bottom lip [168..175]
##   Dark inner well:  x=[28..155] (128px), y=[28..155] (128px), exact center (91.5, 91.5)
const TEX_W := 184.0
const TEX_H := 192.0
const FACE_PX := 152.0
const FACE_ORIGIN := 16.0
const WELL_INSET_RATIO := 12.0 / 152.0     # exact 12px bevel margin on all 4 sides
const OUTER_CHAMFER := 28.0 / 152.0        # 0.184 — matches Penpot outer octagon chamfer
const WELL_CHAMFER := 21.0 / 128.0         # 0.164 — matches Penpot inner dark well chamfer

const RUNE_ICON_RATIO := 0.72              # balanced breathing room so grade-styled slot body shines
const HOST_ICON_RATIO := 0.74              # slightly stronger hero presence for Craft host socket
const TOWER_ICON_RATIO := 0.49             # balanced breathing room for Tower emblems inside rarity+grade well

## G1–G5 grade light (user 9 Dec 2026: "rarity and grade colours are different things; for grade the light can grow
## stronger without the colour changing"). Grade never recolours a slot: the frame and well stay the same stone, and
## only the strength of the item's OWN light grows (a rune's element colour, a tower's rarity colour; see
## item_light). The numbers here are the light ramp; `glow`/`bevel` are a neutral warm light for callers that have no
## item colour. Rank marks (chevrons, a crown at G5) sit on the frame's top lip, see draw_grade_beads.
const GRADE_VISUALS := [
	{
		"frame_mod": Color("#B6BCCB"),
		"body_bg": Color("#191C28"),
		"glow": Color("#FFF1C8"), "glow_a": 0.0, "glow_r": 0.50,
		"core": Color("#FFF8E4"), "core_a": 0.0,
		"bevel": Color("#FFF1C8"), "bevel_a": 0.3, "bevel_w": 1.2,
		"top_hi": Color("#FFF8E4"), "top_hi_a": 0.0,
		"lift": 1.0,
	},
	{
		"frame_mod": Color("#BCC2D0"),
		"body_bg": Color("#191C28"),
		"glow": Color("#FFF1C8"), "glow_a": 0.26, "glow_r": 0.56,
		"core": Color("#FFF8E4"), "core_a": 0.0,
		"bevel": Color("#FFF1C8"), "bevel_a": 0.42, "bevel_w": 1.4,
		"top_hi": Color("#FFF8E4"), "top_hi_a": 0.0,
		"lift": 1.01,
	},
	{
		"frame_mod": Color("#C2C8D5"),
		"body_bg": Color("#191C28"),
		"glow": Color("#FFF1C8"), "glow_a": 0.46, "glow_r": 0.62,
		"core": Color("#FFF8E4"), "core_a": 0.08,
		"bevel": Color("#FFF1C8"), "bevel_a": 0.56, "bevel_w": 1.6,
		"top_hi": Color("#FFF8E4"), "top_hi_a": 0.18,
		"lift": 1.02,
	},
	{
		"frame_mod": Color("#C8CDDA"),
		"body_bg": Color("#191C28"),
		"glow": Color("#FFF1C8"), "glow_a": 0.64, "glow_r": 0.68,
		"core": Color("#FFF8E4"), "core_a": 0.16,
		"bevel": Color("#FFF1C8"), "bevel_a": 0.72, "bevel_w": 1.8,
		"top_hi": Color("#FFF8E4"), "top_hi_a": 0.36,
		"lift": 1.04,
	},
	{
		"frame_mod": Color("#CED3DF"),
		"body_bg": Color("#191C28"),
		"glow": Color("#FFF1C8"), "glow_a": 0.80, "glow_r": 0.74,
		"core": Color("#FFF8E4"), "core_a": 0.26,
		"bevel": Color("#FFF1C8"), "bevel_a": 0.88, "bevel_w": 2.0,
		"top_hi": Color("#FFF8E4"), "top_hi_a": 0.58,
		"lift": 1.06,
	},
]


## Maps a Penpot 184x192 slot texture onto logical slot square `r` so its 152x152 stone octagon face
## and 128x128 dark well align EXACTLY to `r.get_center()` with zero vertical shift or aspect squash.
static func slot_tex_rect(r: Rect2) -> Rect2:
	var s := minf(r.size.x, r.size.y)
	var k := s / FACE_PX
	var c := r.get_center()
	var face_center := FACE_ORIGIN + FACE_PX * 0.5   # 92.0 in 184x192 texture space
	return Rect2(c - Vector2(face_center * k, face_center * k), Vector2(TEX_W * k, TEX_H * k))


## Exact centered inner dark well rectangle inside logical slot square `r`.
static func slot_well_rect(r: Rect2) -> Rect2:
	var s := minf(r.size.x, r.size.y)
	var c := r.get_center()
	var ws := s * (1.0 - 2.0 * WELL_INSET_RATIO)
	return Rect2(c - Vector2(ws, ws) * 0.5, Vector2(ws, ws))


static func grade_cfg(grade: int) -> Dictionary:
	return GRADE_VISUALS[clampi(grade, 1, 5) - 1]


static func grade_bevel_color(grade: int) -> Color:
	return grade_cfg(grade).bevel


static func grade_glow_color(grade: int) -> Color:
	return grade_cfg(grade).glow


static var _rune_light: Dictionary = {}
static var _glyph_rects: Dictionary = {}


## The used (non-transparent) region of a glyph texture, cached.
static func _glyph_rect(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2(0, 0, 1, 1)
	var key := tex.get_rid()
	if not _glyph_rects.has(key):
		var img := tex.get_image()
		var r := Rect2(Vector2.ZERO, tex.get_size())
		if img != null:
			if img.is_compressed(): img.decompress()
			var u := img.get_used_rect()
			if u.size.x > 0 and u.size.y > 0: r = Rect2(u)
		_glyph_rects[key] = r
	return _glyph_rects[key]


## The item's own light colour: a rune's element glow, a tower's rarity colour. Grade only scales its strength.
static func item_light(node) -> Color:
	if node is Dictionary and node.has("tower"):
		var Bodies := preload("res://scripts/bodies.gd")
		return MerchantSkin.colour(Bodies.rarity(str(node.tower)) if preload("res://scripts/towers.gd").is_v2_body(node) else str(node.get("rarity", "common")))
	var rid := str(node.get("rune", "mana")) if node is Dictionary else str(node)
	if _rune_light.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_colors_v4.json"))
		_rune_light = j.get("runes", {}) if j is Dictionary else {}
	var cid: String = preload("res://scripts/game.gd").COLOR_ID.get(rid, rid)
	var c: Dictionary = _rune_light.get(cid, _rune_light.get("mana", {}))
	return Color(str(c.get("core", "#FFF1C8")))


static func draw_outer_frame(ci: CanvasItem, slot_rect: Rect2, mod: Color, grade := 1, dim := false, show_grade_sheen := true) -> void:
	var m := mod
	if dim:
		m = Color(m.r * 0.52, m.g * 0.52, m.b * 0.56, m.a)
	ci.draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), slot_tex_rect(slot_rect), false, m)
	# Subtle upper-bevel light catch on G4/G5 frames so higher grades look crafted & metallic
	var g := clampi(grade, 1, 5)
	if show_grade_sheen and g >= 4 and not dim:
		var cfg := grade_cfg(g)
		var fr := slot_rect.grow(-maxf(1.2, slot_rect.size.x * 0.032))
		var ch := minf(fr.size.x, fr.size.y) * OUTER_CHAMFER
		var sc: Color = cfg.top_hi
		var sa := 0.34 if g == 4 else 0.58
		var pts := PackedVector2Array([
			Vector2(fr.position.x + 0.5, fr.position.y + ch),
			Vector2(fr.position.x + ch, fr.position.y + 0.5),
			Vector2(fr.end.x - ch, fr.position.y + 0.5),
			Vector2(fr.end.x - 0.5, fr.position.y + ch),
		])
		ci.draw_polyline(pts, Color(sc.r, sc.g, sc.b, sa), 1.35, true)


## Clean Penpot stone slot with rarity collar and recessed well, for non-rune/tower icons.
static func draw_rarity_frame(ci: CanvasItem, full: Rect2, rarity: String, dim := false) -> void:
	var rcol: Color = MerchantSkin.colour(rarity)
	var rarity_stone := Color("#B8BECC").lerp(rcol.lightened(0.32), 0.30 if rarity == "common" else 0.52)
	draw_outer_frame(ci, full, rarity_stone, 1, dim, false)
	var collar := full.grow(-maxf(1.8, full.size.x * 0.042))
	var chamfer := minf(collar.size.x, collar.size.y) * OUTER_CHAMFER
	var alpha := 0.58 if rarity == "common" else 0.94
	if dim:
		alpha *= 0.52
	RU.draw_oct_poly(ci, collar, chamfer, Color(0, 0, 0, 0), Color(rcol.r, rcol.g, rcol.b, alpha), clampf(full.size.x * 0.048, 1.8, 3.0))
	draw_rarity_fill(ci, slot_well_rect(full), rcol, dim)


## Tower / item slot background: the recessed well filled with a soft rarity colour (dark base, top-lit rarity
## bloom, faint pedestal behind the emblem). No inner rim or groove, so the frame stays the only outline.
static func draw_rarity_fill(ci: CanvasItem, well: Rect2, rcol: Color, dim := false, hover_t := 0.0) -> void:
	var inner := well.grow(-0.5)
	var side := minf(inner.size.x, inner.size.y)
	if side < 6.0:
		return
	var ch := side * WELL_CHAMFER
	var c := inner.get_center()
	var base := Color("#151722").lerp(rcol.darkened(0.55), 0.55)
	if dim:
		base = base.darkened(0.35).lerp(Color("#151720"), 0.5)
	RU.draw_oct_poly(ci, inner, ch, base)
	var k := (0.42 if dim else 0.78) * (1.0 + 0.18 * hover_t)
	RU.draw_soft_glow(ci, c - Vector2(0.0, side * 0.10), Vector2.ONE * side * 0.62, rcol, clampf(0.34 * k, 0.0, 0.5))
	RU.draw_soft_glow(ci, c - Vector2(0.0, side * 0.16), Vector2.ONE * side * 0.34, rcol.lightened(0.35), clampf(0.16 * k, 0.0, 0.3))
	if not dim:
		RU.draw_soft_glow(ci, c + Vector2(0.0, side * 0.04), Vector2.ONE * side * 0.30, Color("#080910"), 0.30)


## Draws the slot background inside the centered octagonal well: one grade-coloured fill, a soft top-lit glow and
## crown bloom, and a contact-shadow pedestal so the item icon pops. The stone frame is the only outline.
static func draw_grade_well(ci: CanvasItem, well: Rect2, grade: int, dim := false, hover_t := 0.0, for_tower := false, tint := Color("#FFF1C8")) -> void:
	# ONE canvas (user 2026-11-22: "every inventory slot looks like two nested canvases, one frame only"): the well is a
	# single grade-coloured fill up to the frame's inner edge — no dark groove, no inner bevel ring, no rim catchlight or
	# corner glints that drew a second frame inside the stone one. The glow and pedestal stay so the item still pops.
	var g := clampi(grade, 1, 5)
	var cfg := grade_cfg(g)
	var inner := well.grow(-0.5)
	var side := minf(inner.size.x, inner.size.y)
	if side < 6.0:
		return
	var ch := side * WELL_CHAMFER
	var c := inner.get_center()
	var dim_k := 0.34 if dim else 1.0
	var hov_k := 1.0 + 0.14 * hover_t
	var tower_k := 0.90 if for_tower else 1.0
	var bg: Color = cfg.body_bg
	if dim:
		bg = bg.darkened(0.45).lerp(Color("#151720"), 0.5)
	RU.draw_oct_poly(ci, inner, ch, bg)
	var ga := float(cfg.glow_a) * dim_k * hov_k * tower_k
	if ga > 0.008:
		RU.draw_soft_glow(ci, c, Vector2.ONE * (side * 0.40), tint, clampf(ga, 0.0, 0.82))
	var ca := float(cfg.core_a) * dim_k * hov_k * tower_k
	if ca > 0.008:
		RU.draw_soft_glow(ci, c - Vector2(0.0, side * 0.08), Vector2.ONE * (side * 0.38), tint.lerp(cfg.core, 0.5), clampf(ca, 0.0, 0.48))
	if g >= 2 and not dim:
		RU.draw_soft_glow(ci, c + Vector2(0.0, side * 0.03), Vector2.ONE * (side * 0.35), Color("#080910"), 0.42 if g <= 4 else 0.48)


## Unified occupied Rune socket renderer used by Craft Host, Craft Ability sockets,
## Nested Craft Satellites, Expanded Craft Graph satellites, and Mini Tower Ring donors.
## Everything shares the exact center of `slot_rect`.
static func draw_rune_socket(
	ci: CanvasItem,
	slot_rect: Rect2,
	node,
	dim := false,
	hover_t := 0.0,
	icon_ratio := RUNE_ICON_RATIO,
	show_beads := true,
	icon_y_offset := 0.0,
	state_cb := Callable()
) -> void:
	if node == null or not (node is Dictionary) or not node.has("rune"):
		return
	var g := clampi(int(node.get("grade", 1)), 1, 5)
	var cfg := grade_cfg(g)
	var well := slot_well_rect(slot_rect)

	var tint := item_light(node)
	# Layer 1: Outer stone frame (the same stone at every grade; a higher grade only catches more light)
	draw_outer_frame(ci, slot_rect, cfg.frame_mod, g, dim, true)
	# Layers 2 & 3: the well lit by the rune's own colour, stronger per grade
	draw_grade_well(ci, well, g, dim, hover_t, false, tint)
	draw_grade_trim(ci, slot_rect, g, dim, true)
	# Layer 4: Crisp 3D voxel rune centered cleanly inside the well
	var side := minf(well.size.x, well.size.y) * icon_ratio
	var bead_bias := -well.size.y * 0.025 if show_beads else 0.0
	var icon_c := well.get_center() + Vector2(0.0, bead_bias + icon_y_offset - 1.2 * hover_t)
	var contrast := float(cfg.lift)
	var mod := Color(0.55, 0.55, 0.60) if dim else Color(contrast, contrast, contrast, 1.0)
	ci.draw_texture_rect(UISkin.tex("rune_%s_g%d" % [str(node.rune), g]), Rect2(icon_c - Vector2(side, side) * 0.5, Vector2(side, side)), false, mod)
	# Optional interactive state rim (selected / hover / drop / invalid)
	if state_cb.is_valid():
		state_cb.call()
	# Layer 5: rank marks on the top stone lip
	if show_beads:
		draw_grade_beads(ci, slot_rect, g)


## Draws an occupied Inventory or Tower-Card slot (both Rune and Tower items).
## `well` is kept for API compatibility; full slot geometry is derived cleanly from `light` (or `well`).
## The factory tower slot octagon (`hudv3.tower_slot` <state>) at the native size closest to `width` (48 / 64 / 92).
static func tower_slot_tex(state: String, width: float) -> Texture2D:
	var best := 48
	for w in [64, 92]:
		if absf(float(w) - width) < absf(float(best) - width): best = w
	var F := preload("res://ui/f2d.gd")
	var t: Texture2D = F.tex("hudv3.tower_slot", state if best == 48 else "%s_%d" % [state, best])
	return t if t != null else F.tex("hudv3.tower_slot", state)


static func draw(ci: CanvasItem, well: Rect2, node, game, dim := false, lift := 0.0, frame := Callable(), light := Rect2()) -> void:
	if node == null:
		return
	var full := light if light.has_area() else well
	var exact_well := slot_well_rect(full)
	if node.has("tower"):
		var skin := preload("res://ui/merchant_skin.gd")
		var Bodies := preload("res://scripts/bodies.gd")
		var is_v2: bool = preload("res://scripts/towers.gd").is_v2_body(node)
		var rarity: String = Bodies.rarity(str(node.tower)) if is_v2 else str(node.rarity)
		# Never invent a grade that a legacy non-v2 item does not actually possess.
		var has_grade: bool = is_v2 and node.has("grade")
		var grade: int = clampi(int(node.get("grade", 1)), 1, 5) if has_grade else 1
		var icon: String = str(Bodies.def(str(node.tower)).get("icon", "icon_cl_" + str(node.tower))) if is_v2 else "icon_cl_" + str(node.tower)
		var rcol: Color = skin.colour(rarity)

		# Layer 1: the Penpot Rune Language tower slot (13 Rün Dili · Kit `rune / slot / tower / r-<rarity>`, exported
		# without its baked glyph / beads): stone frame, rarity ring with glow rays, and a grey rune stone plate — the
		# tower "carries a rune" (user 2026-11-22). Board 124x128, frame (8,8)-(116,120), plate centre (62,62).
		var k := full.size.x / 108.0
		var tex_r := Rect2(full.position - Vector2(8.0, 8.0) * k, Vector2(124.0, 128.0) * k)
		var plate_mod := Color(0.55, 0.55, 0.6) if dim else Color.WHITE.lerp(Color(1.12, 1.12, 1.12), clampf(lift, 0.0, 1.0))
		# the rare+ plates bake glow rays into the ring; the user rejected them (9 Dec 2026): neutral plate + a plain
		# rarity ring at the same place (R1 of tools/rarity_grade_alts.gd) until the chosen rarity mark is in the factory
		# Duet (rounds 3 / 13, user 13 Dec 2026 "tower places octagonal"): the factory tower slot octagon with its grade
		# baked in (`hudv3.tower_slot` g1-g5, 48 / 64 / 92 px), drawn 1:1 centred on the plate.
		var duet_slot := tower_slot_tex("g%d" % grade, full.size.x)
		if duet_slot != null:
			var ds := duet_slot.get_size()
			ci.draw_texture_rect(duet_slot, Rect2((tex_r.position + Vector2(62.0, 62.0) * k - ds * 0.5).round(), ds), false, plate_mod)
		else:
			ci.draw_texture_rect(UISkin.tex("rune/slot__tower__plate__r-common"), tex_r, false, plate_mod)
		if rarity != "common":
			var rc := tex_r.position + Vector2(62.0, 62.0) * k
			var rr := Rect2(rc - Vector2.ONE * full.size.x * 0.28, Vector2.ONE * full.size.x * 0.56)
			var chm := rr.size.x * 0.30
			var ring := PackedVector2Array([Vector2(rr.position.x + chm, rr.position.y), Vector2(rr.end.x - chm, rr.position.y),
				Vector2(rr.end.x, rr.position.y + chm), Vector2(rr.end.x, rr.end.y - chm), Vector2(rr.end.x - chm, rr.end.y),
				Vector2(rr.position.x + chm, rr.end.y), Vector2(rr.position.x, rr.end.y - chm), Vector2(rr.position.x, rr.position.y + chm)])
			ring.append(ring[0])
			ci.draw_polyline(ring, rcol.darkened(0.45) if dim else rcol, maxf(2.0, full.size.x * 0.07), true)
		if has_grade and duet_slot == null:
			draw_grade_trim(ci, full, grade, dim, false)

		# Layer 2: the tower's own rune glyph carved into the plate (dark cut shadow + cream stroke, as in the Penpot
		# tower collection); the Penpot glyph is 28 board units tall, the icon art fills 19/24 of its 48 px texture.
		var side := 32.0 * k * 24.0 / 19.0 * (1.0 + 0.04 * lift)    # ~15% over the Penpot glyph so it reads at inventory size
		var icon_c := tex_r.position + Vector2(62.0, 62.0) * k - Vector2(0.0, 1.0 * lift)
		var g_lift: float = float(grade_cfg(grade).lift) if has_grade and not dim else 1.0
		var emb_col := Color("#ECE6D6")
		if dim:
			emb_col = emb_col.darkened(0.45)
		elif g_lift > 1.0:
			emb_col = Color(minf(1.0, emb_col.r * g_lift), minf(1.0, emb_col.g * g_lift), minf(1.0, emb_col.b * g_lift), emb_col.a)
		var glyph := UISkin.tex(icon)
		var cut := Vector2(1.0, 1.0) * maxf(0.8, k * 1.0)
		# every glyph's art is fitted to the same box (user 9 Dec 2026: two towers' glyphs had different sizes —
		# their textures carry different empty margins)
		var src := _glyph_rect(glyph)
		var gs := side * 19.0 / 24.0
		var fit := gs / maxf(src.size.x, src.size.y)
		var dst := Rect2(icon_c - src.size * fit * 0.5, src.size * fit)
		ci.draw_texture_rect_region(glyph, Rect2(dst.position + cut, dst.size), src, Color("#1E1C22", 0.9))
		ci.draw_texture_rect_region(glyph, dst, src, emb_col)
		if frame.is_valid():
			frame.call()
		# Layer 5: rank marks (a legacy item without a grade shows none: rarity is the ring colour)
		if has_grade:
			draw_grade_beads(ci, full, grade)
		return

	# Rune: full 5-layer unified grade socket
	draw_rune_socket(ci, full, node, dim, lift, RUNE_ICON_RATIO, true, 0.0, frame)

	# Graft marks: small diamonds in donors' family colours (top-right) + "+N" when >3
	var donors := []
	for ab in node.get("grafts", {}):
		for d in node.grafts[ab]:
			donors.append(d)
	if donors.is_empty():
		return
	for i in mini(donors.size(), 3):
		var dc: Dictionary = game.rune_colors(donors[i].rune)
		var p := Vector2(full.end.x - 6.0 - i * 7.0, full.position.y + 6.0)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3.5), p + Vector2(3.5, 0), p + Vector2(0, 3.5), p + Vector2(-3.5, 0)]), Color(dc.core))
	var total: int = game.rl.node_size(node) - 1
	if total > 3:
		var f := preload("res://ui/style.gd").font("bold")
		var t := "+%d" % total
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var at := Vector2(full.end.x - w - 2.0, full.position.y + 19.0)
		ci.draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color("#100F14"))
		ci.draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#7FE3F0"))


## Grade mark (user 9 Dec 2026, option "G2 + G3": a Roman numeral tab + the frame's material): a dark chamfered tab on
## the lower stone lip with I–V in cream. Name kept for the existing callers (cards, rewards, decisions).
static func draw_grade_beads(ci: CanvasItem, full: Rect2, grade: int) -> void:
	var g := clampi(grade, 1, 5)
	var f: Font = preload("res://ui/style.gd").font("bold")
	var t: String = ["I", "II", "III", "IV", "V"][g - 1]
	var s := minf(full.size.x, full.size.y)
	var fs := clampi(int(round(s * 0.16)), 9, 22)
	var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var th := maxf(float(fs) + 3.0, s * 0.17)
	var w := maxf(tw + s * 0.16, s * 0.30)
	var tr := Rect2(Vector2(full.get_center().x - w * 0.5, full.end.y - th * 0.55), Vector2(w, th))
	if s < 8.0 or tr.size.x < 6.0 or tr.size.y < 6.0:
		return                                   # a tiny socket (layout pass at size 0): nothing readable to draw
	var ch := minf(th * 0.32, minf(tr.size.x, tr.size.y) * 0.45)   # keep the octagon convex (Godot refuses degenerate polygons)
	ci.draw_colored_polygon(_oct_pts(tr.grow(1.5), ch + 0.5), Color("#0E0F15"))
	ci.draw_colored_polygon(_oct_pts(tr, ch), Color("#2A2C36"))
	var asc := f.get_ascent(fs) - f.get_descent(fs)
	ci.draw_string(f, Vector2(tr.get_center().x - tw * 0.5, tr.get_center().y + asc * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#FFF1C8"))


static func _oct_pts(r: Rect2, ch: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(r.position.x + ch, r.position.y), Vector2(r.end.x - ch, r.position.y),
		Vector2(r.end.x, r.position.y + ch), Vector2(r.end.x, r.end.y - ch), Vector2(r.end.x - ch, r.end.y),
		Vector2(r.position.x + ch, r.end.y), Vector2(r.position.x, r.end.y - ch), Vector2(r.position.x, r.position.y + ch)])


## The frame's material per grade (same stone, no colour; user 9 Dec 2026): G1 plain; G2 four rivets; G3 + dark iron
## caps on the four corner chamfers; G4 brighter rivets, steel caps and a steel inner rim; G5 white-silver caps and rim,
## a keystone on top and studs on both sides. `inner_rim` is off for tower plates (their own ring sits there).
static func draw_grade_trim(ci: CanvasItem, r: Rect2, grade: int, dim := false, inner_rim := true) -> void:
	var g := clampi(grade, 1, 5)
	if g < 2:
		return
	var s := minf(r.size.x, r.size.y)
	var ch := s * OUTER_CHAMFER
	var k := 0.55 if dim else 1.0
	# user 9 Dec 2026: "make II and III clearer", "the dots are not nice": II = narrow light steel bands across the
	# four corner chamfers, III = thick dark iron caps, IV = steel caps, V = white silver caps
	var o := r.position
	var e := r.position + Vector2(s, s)
	var cap_t := s * (0.06 if g == 2 else 0.12) * 0.7071
	var cap: Color = [Color("#C9CFDB"), Color("#3E4351"), Color("#A9B2C4"), Color("#EEF1F6")][g - 2]
	for q in [[Vector2(o.x, o.y + ch), Vector2(o.x + ch, o.y), Vector2(cap_t, cap_t)], [Vector2(e.x - ch, o.y), Vector2(e.x, o.y + ch), Vector2(-cap_t, cap_t)],
			[Vector2(e.x, e.y - ch), Vector2(e.x - ch, e.y), Vector2(-cap_t, -cap_t)], [Vector2(o.x + ch, e.y), Vector2(o.x, e.y - ch), Vector2(cap_t, -cap_t)]]:
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var n: Vector2 = q[2]
		ci.draw_colored_polygon(PackedVector2Array([a - n * 0.15, b - n * 0.15, b + n * 1.15, a + n * 1.15]), Color("#121319"))
		ci.draw_colored_polygon(PackedVector2Array([a, b, b + n, a + n]), cap.darkened(1.0 - k))
		ci.draw_polyline(PackedVector2Array([a, b]), cap.lightened(0.5).darkened(1.0 - k), maxf(1.2, s * 0.016), true)
	if g >= 4 and inner_rim:
		var inner := slot_well_rect(Rect2(r.position, Vector2(s, s))).grow(maxf(1.0, s * 0.012))
		var pts := _oct_pts(inner, inner.size.x * WELL_CHAMFER)
		pts.append(pts[0])
		ci.draw_polyline(pts, (Color("#CDD4E2") if g == 4 else Color.WHITE).darkened(1.0 - k), maxf(1.2, s * 0.018), true)
	if g >= 5:
		var c := Vector2(r.position.x + s * 0.5, r.position.y + s * 0.02)
		var kw := s * 0.16
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-kw, -kw * 0.15), c + Vector2(kw, -kw * 0.15), c + Vector2(kw * 0.6, kw * 0.55), c + Vector2(-kw * 0.6, kw * 0.55)]), Color("#14121A"))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-kw * 0.85, -kw * 0.05), c + Vector2(kw * 0.85, -kw * 0.05), c + Vector2(kw * 0.5, kw * 0.45), c + Vector2(-kw * 0.5, kw * 0.45)]), Color("#F2F4F8").darkened(1.0 - k))
		for sx in [-1.0, 1.0]:
			var p := Vector2(r.position.x + s * 0.5 + sx * s * 0.5, r.position.y + s * 0.5)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 0.08), p + Vector2(sx * s * 0.05, 0), p + Vector2(0, s * 0.08), p + Vector2(-sx * s * 0.02, 0)]), Color("#F2F4F8").darkened(1.0 - k))
