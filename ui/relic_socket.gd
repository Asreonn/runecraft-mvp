extends Control
## Relic (artifact) socket — crafted pointy-top HEXAGONAL reliquary medallion.
## Distinct from runes (3D voxel renders in octagonal sockets) and towers (octagonal stone plates + carved glyphs):
##   - Pointy-top 6-faceted beveled bronze-stone hex frame with directional 45-deg facet shading
##   - Six gold rivets + inner gilded/rarity filigree collar
##   - Recessed jewel-enamel hex well with domed glow & pedestal shadow
##   - Embossed metallic artifact emblem (artifact-specific icon rendered with relief shadow + highlight)
## Shared across Camp-Warlord Relic Reward (ui/relic_reward.gd), Artifact Offers / Keeper / Replace
## (ui/structure_decision.gd), Relic Belt (ui/slot.gd), and Reward Fly-In (ui/reward_fly.gd).

const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const Tokens := preload("res://ui/tokens.gd")

const STONE := Color("#C2B8A3")    # warm antiqued bronze-stone (contrasts with towers' cool silver stone)
const RIVET := Color("#F4D27A")

var rarity := "common"
var dim := false
var cursed := false
var hover_t := 0.0
var icon: Texture2D
var icon_tint := Color("#FFF3D8")


static func hex(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 6:
		var a := deg_to_rad(-90.0 + 60.0 * k)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func colour(r: String) -> Color:
	return V8.RARITY.get(r, V8.RARITY.common)


## Draws the crafted hexagonal reliquary socket inside `rect`. Returns the inner well rect the emblem fills.
static func draw_socket(ci: CanvasItem, rect: Rect2, rar: String, is_dim := false, hover := 0.0) -> Rect2:
	var rcol := colour(rar)
	var c := rect.get_center()
	var R := minf(rect.size.x, rect.size.y) * 0.5
	var stone := STONE.lerp(rcol.lightened(0.28), 0.24 if rar == "common" else 0.48)
	if is_dim:
		stone = Color(stone.r * 0.50, stone.g * 0.50, stone.b * 0.54)

	# Drop shadow + dark carved silhouette
	ci.draw_colored_polygon(hex(c + Vector2(0, R * 0.07), R), Color(0, 0, 0, 0.42))
	ci.draw_colored_polygon(hex(c, R), Color("#11121B"))

	# Six directional beveled rim facets (top-left lit, bottom-right shaded -> real 3D medallion relief)
	var outer := hex(c, R - maxf(1.2, R * 0.05))
	var inner_rim := hex(c, R * 0.78)
	# Facet light multipliers around the 6 edges (edge k connects vertex k to k+1; vertex 0 is top)
	var facet_k := [0.16, -0.06, -0.24, -0.20, 0.06, 0.24]
	for k in 6:
		var nk := (k + 1) % 6
		var fk: float = facet_k[k]
		var col: Color = stone.lightened(fk) if fk >= 0.0 else stone.darkened(-fk)
		ci.draw_colored_polygon(PackedVector2Array([outer[k], outer[nk], inner_rim[nk], inner_rim[k]]), col)

	# Crisp top-left bevel catchlight along upper hex edges
	ci.draw_polyline(
		PackedVector2Array([outer[4], outer[5], outer[0], outer[1]]),
		stone.lightened(0.42), maxf(1.0, R * 0.036), true
	)
	# Dark inner groove separating metal rim from recessed bezel
	var groove := hex(c, R * 0.785)
	groove.append(groove[0])
	ci.draw_polyline(groove, Color("#10111A", 0.9), maxf(1.0, R * 0.035), true)

	# Recessed jewel-enamel hex well
	var wr := R * 0.72
	var base := Color("#161825").lerp(rcol.darkened(0.50), 0.60)
	if is_dim:
		base = base.darkened(0.35).lerp(Color("#141620"), 0.5)
	ci.draw_colored_polygon(hex(c, wr), base)

	# Concentric stepped enamel bezel inside well (gives reliquary depth without double-frame clutter)
	var inner_well := hex(c, wr * 0.86)
	ci.draw_colored_polygon(inner_well, base.darkened(0.14))

	# Domed rarity luster + top jewel highlight + subtle bottom contact shadow under the relic crest
	var k_lit := (0.45 if is_dim else 0.85) * (1.0 + 0.18 * hover)
	RU.draw_soft_glow(ci, c - Vector2(0.0, wr * 0.16), Vector2.ONE * wr * 1.18, rcol, clampf(0.40 * k_lit, 0.0, 0.56))
	RU.draw_soft_glow(ci, c - Vector2(0.0, wr * 0.34), Vector2.ONE * wr * 0.64, rcol.lightened(0.42), clampf(0.22 * k_lit, 0.0, 0.36))
	if not is_dim:
		RU.draw_soft_glow(ci, c + Vector2(0.0, wr * 0.14), Vector2.ONE * wr * 0.60, Color("#07080F"), 0.36)

	# Rarity-coloured inner collar ring
	var col_a := 0.66 if rar == "common" else 0.96
	if is_dim:
		col_a *= 0.52
	var collar := hex(c, R * 0.76)
	collar.append(collar[0])
	ci.draw_polyline(collar, Color(rcol.lightened(0.15), col_a), clampf(R * 0.068, 1.5, 3.0), true)

	# Six raised gold rivets at hex vertices (signature relic hardware — towers have none)
	var rv := maxf(1.2, R * 0.062)
	for p in hex(c, R * 0.885):
		ci.draw_circle(p + Vector2(0, maxf(0.7, R * 0.02)), rv * 1.12, Color("#11121B", 0.85))
		ci.draw_circle(p, rv, RIVET.darkened(0.45) if is_dim else RIVET)
		if not is_dim and rv >= 2.0:
			ci.draw_circle(p - Vector2(rv * 0.28, rv * 0.28), rv * 0.38, Color("#FFF7D6", 0.85))

	var side := wr * 1.44
	return Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side))


## Empty (or locked) relic belt slot — the same pointy-top hexagon as a filled relic, carved and unlit, so the belt
## reads as relic sockets even before anything is in it (final polish 2026-11-27; runes/towers keep the octagon).
static func draw_empty(ci: CanvasItem, rect: Rect2, is_locked := false, hover := 0.0, lock_tex: Texture2D = null, rim := Color.TRANSPARENT) -> void:
	var c := rect.get_center()
	var R := minf(rect.size.x, rect.size.y) * 0.5
	var stone := Color("#6E7182") if not is_locked else Color("#4A4C58")
	if rim.a > 0.0: stone = rim
	stone = stone.lightened(0.10 * hover)
	ci.draw_colored_polygon(hex(c + Vector2(0, R * 0.06), R), Color(0, 0, 0, 0.30))
	ci.draw_colored_polygon(hex(c, R), Color("#11121B"))
	var outer := hex(c, R - maxf(1.2, R * 0.05))
	var inner_rim := hex(c, R * 0.80)
	var facet_k := [0.12, -0.05, -0.18, -0.15, 0.05, 0.18]
	for k in 6:
		var nk := (k + 1) % 6
		var fk: float = facet_k[k]
		var col: Color = stone.lightened(fk) if fk >= 0.0 else stone.darkened(-fk)
		ci.draw_colored_polygon(PackedVector2Array([outer[k], outer[nk], inner_rim[nk], inner_rim[k]]), col)
	ci.draw_colored_polygon(hex(c, R * 0.74), Color("#1A1C28") if not is_locked else Color("#15161F"))
	ci.draw_colored_polygon(hex(c, R * 0.62), Color("#202332") if not is_locked else Color("#17181F"))
	var groove := hex(c, R * 0.80)
	groove.append(groove[0])
	ci.draw_polyline(groove, Color("#0E0F17", 0.9), maxf(1.0, R * 0.03), true)
	if is_locked and lock_tex != null:
		var s := R * 0.72
		ci.draw_texture_rect(lock_tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color("#9C9EA8", 0.75))

static func draw_cursed(ci: CanvasItem, rect: Rect2, hover := 0.0) -> void:
	draw_empty(ci, rect, true, hover, null, Tokens.color("color.red.700"))
	var skull: Texture2D = preload("res://ui/f2d.gd").tex("icon.ui.skull")
	if skull != null:
		ci.draw_texture(skull, rect.get_center() - skull.get_size() * 0.5, Tokens.color("color.red.300"))


## Embossed metallic relic emblem filling the hex well: drop shadow + subtle highlight bevel + crisp main glyph.
static func draw_icon(ci: CanvasItem, well: Rect2, tex: Texture2D, tint: Color, fill := 0.72) -> void:
	if tex == null:
		return
	var s := well.size.x * fill
	var dst := Rect2(well.get_center() - Vector2(s, s) * 0.5, Vector2(s, s))
	var sh := maxf(1.1, s * 0.042)
	# Deep carved drop shadow so the relic emblem floats in relief above the enamel
	ci.draw_texture_rect(tex, Rect2(dst.position + Vector2(0.0, sh * 1.15), dst.size), false, Color("#080912", 0.82))
	ci.draw_texture_rect(tex, Rect2(dst.position + Vector2(sh * 0.5, sh * 0.6), dst.size), false, Color("#0B0C16", 0.52))
	# Warm metallic top-edge catchlight
	var hi_a := 0.32 * tint.a
	if hi_a > 0.02:
		ci.draw_texture_rect(tex, Rect2(dst.position - Vector2(0.0, maxf(0.6, sh * 0.45)), dst.size), false, Color(1.0, 0.96, 0.84, hi_a))
	# Main relic crest
	ci.draw_texture_rect(tex, dst, false, tint)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(r: String, tex: Texture2D = null) -> void:
	rarity = r
	icon = tex
	queue_redraw()


func _draw() -> void:
	if cursed:
		draw_cursed(self, Rect2(Vector2.ZERO, size), hover_t)
		return
	var well := draw_socket(self, Rect2(Vector2.ZERO, size), rarity, dim, hover_t)
	var col := colour(rarity)
	var warm_tint := icon_tint if rarity in ["common", "rare"] else icon_tint.lerp(col.lightened(0.55), 0.22)
	draw_icon(self, well, icon, Color(warm_tint, 0.55) if dim else warm_tint)
