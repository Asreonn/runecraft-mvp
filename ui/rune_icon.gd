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

## Centralized G1–G5 loot-grade visual palette aligned with RV.grade_color & Fx.GRADE_LIGHT:
##   G1 = ordinary (neutral slate stone & dark well)
##   G2 = slightly better (subtle emerald-tinted frame, deep jade interior & soft green inner bevel)
##   G3 = meaningful (sapphire-washed stone frame, deep cobalt interior & bright sapphire bevel)
##   G4 = premium (amethyst-silver frame, deep velvet-purple interior, crown glow & bright top bevel)
##   G5 = exciting / high-value (burnished gilded frame, rich amber-gold interior, warm heart glow & corner glints)
const GRADE_VISUALS := [
	# G1 — ordinary neutral slate
	{
		"frame_mod": Color("#B6BCCB"),
		"body_bg": Color("#191C28"),
		"glow": Color("#8B95AC"), "glow_a": 0.12, "glow_r": 0.50,
		"core": Color("#D8DDE8"), "core_a": 0.00,
		"bevel": Color("#646C82"), "bevel_a": 0.36, "bevel_w": 1.2,
		"top_hi": Color("#AEB6CC"), "top_hi_a": 0.00,
		"lift": 1.00,
	},
	# G2 — slightly better (jade-emerald enamel & bevel)
	{
		"frame_mod": Color("#A9DEB2"),
		"body_bg": Color("#143022"),
		"glow": Color("#4AD46A"), "glow_a": 0.42, "glow_r": 0.62,
		"core": Color("#B6F8BE"), "core_a": 0.12,
		"bevel": Color("#62E07A"), "bevel_a": 0.72, "bevel_w": 1.5,
		"top_hi": Color("#B8F7C2"), "top_hi_a": 0.24,
		"lift": 1.01,
	},
	# G3 — meaningful (royal sapphire depth & luminous inner edge)
	{
		"frame_mod": Color("#9ECDFC"),
		"body_bg": Color("#122D4E"),
		"glow": Color("#42B2FF"), "glow_a": 0.56, "glow_r": 0.68,
		"core": Color("#BBE6FF"), "core_a": 0.22,
		"bevel": Color("#66C6FF"), "bevel_a": 0.84, "bevel_w": 1.7,
		"top_hi": Color("#C2EAFF"), "top_hi_a": 0.42,
		"lift": 1.02,
	},
	# G4 — premium (velvet amethyst enamel, rich lighting & crown highlight)
	{
		"frame_mod": Color("#D3B4FC"),
		"body_bg": Color("#2E184F"),
		"glow": Color("#C282FF"), "glow_a": 0.66, "glow_r": 0.72,
		"core": Color("#EDD8FF"), "core_a": 0.32,
		"bevel": Color("#D6A4FF"), "bevel_a": 0.92, "bevel_w": 1.9,
		"top_hi": Color("#F0E0FF"), "top_hi_a": 0.60,
		"lift": 1.03,
	},
	# G5 — exciting / high-value (burnished mythic gold enamel, radiant heart & gilded bevel)
	{
		"frame_mod": Color("#FFE096"),
		"body_bg": Color("#472A0B"),
		"glow": Color("#FFBE36"), "glow_a": 0.78, "glow_r": 0.76,
		"core": Color("#FFF3BF"), "core_a": 0.44,
		"bevel": Color("#FFDF6E"), "bevel_a": 0.98, "bevel_w": 2.1,
		"top_hi": Color("#FFF5C8"), "top_hi_a": 0.82,
		"lift": 1.04,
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


## Draws Layer 1: the Penpot octagonal outer stone frame (`slot__armory__empty`) with pixel-exact
## alignment and grade-driven stone modulation (or neutral/rarity tint for tower slots).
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
static func draw_grade_well(ci: CanvasItem, well: Rect2, grade: int, dim := false, hover_t := 0.0, for_tower := false) -> void:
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
		RU.draw_soft_glow(ci, c - Vector2(0.0, side * 0.06), Vector2.ONE * (side * float(cfg.glow_r) * 0.72), cfg.glow, clampf(ga, 0.0, 0.82))
	var ca := float(cfg.core_a) * dim_k * hov_k * tower_k
	if ca > 0.008:
		RU.draw_soft_glow(ci, c - Vector2(0.0, side * 0.08), Vector2.ONE * (side * 0.38), cfg.core, clampf(ca, 0.0, 0.48))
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

	# Layer 1: Outer stone frame (exact centered Penpot octagon, subtly tinted by grade)
	draw_outer_frame(ci, slot_rect, cfg.frame_mod, g, dim, true)
	# Layers 2 & 3: Inner bevel + grade-colored jewel slot body + soft depth
	draw_grade_well(ci, well, g, dim, hover_t, false)
	# Layer 4: Crisp 3D voxel rune centered cleanly inside the well
	var side := minf(well.size.x, well.size.y) * (icon_ratio + 0.035 * hover_t)
	var bead_bias := -well.size.y * 0.025 if show_beads else 0.0
	var icon_c := well.get_center() + Vector2(0.0, bead_bias + icon_y_offset - 1.2 * hover_t)
	var contrast := float(cfg.lift)
	var mod := Color(0.55, 0.55, 0.60) if dim else Color(contrast, contrast, contrast, 1.0)
	ci.draw_texture_rect(UISkin.tex("rune_%s_g%d" % [str(node.rune), g]), Rect2(icon_c - Vector2(side, side) * 0.5, Vector2(side, side)), false, mod)
	# Optional interactive state rim (selected / hover / drop / invalid)
	if state_cb.is_valid():
		state_cb.call()
	# Layer 5: Crisp white grade beads anchored symmetrically at the lower stone lip
	if show_beads:
		draw_grade_beads(ci, slot_rect, g)


## Draws an occupied Inventory or Tower-Card slot (both Rune and Tower items).
## `well` is kept for API compatibility; full slot geometry is derived cleanly from `light` (or `well`).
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
		ci.draw_texture_rect(UISkin.tex("rune/slot__tower__plate__r-" + (rarity if rarity in ["common", "uncommon", "rare", "epic", "legendary"] else "common")), tex_r, false, plate_mod)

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
		ci.draw_texture_rect(glyph, Rect2(icon_c - Vector2.ONE * side * 0.5 + cut, Vector2.ONE * side), false, Color("#1E1C22", 0.9))
		ci.draw_texture_rect(glyph, Rect2(icon_c - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, emb_col)
		if frame.is_valid():
			frame.call()
		# Layer 5: Single crisp grade beads (or legacy rarity tier beads)
		if has_grade:
			draw_grade_beads(ci, full, grade)
		else:
			draw_grade_beads(ci, full, skin.QUALITIES.find(rarity) + 1)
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


static func draw_grade_beads(ci: CanvasItem, full: Rect2, grade: int) -> void:
	var g := clampi(grade, 1, 5)
	var bkey := "rune/card__grade-beads__g%d" % g
	var bw := full.size.x * 0.86
	var bh := bw * (42.0 / 88.0)
	var bx := full.position.x + (full.size.x - bw) * 0.5
	var by := full.end.y - bh * 0.64
	ci.draw_texture_rect(UISkin.tex(bkey), Rect2(bx, by, bw, bh), false)
