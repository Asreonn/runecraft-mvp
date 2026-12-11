extends StyleBox
## 9-slice StyleBox for the Penpot-exported @2x textures. Margins are given in design pixels (1x);
## the source texture is sampled with doubled margins, so borders keep their designed thickness while
## the art stays HD (the canvas stretch then scales it up crisply on bigger screens).
## Decorative top-rim rune inscriptions and active corner keystones are rendered in independent
## unstretched vector layers matching production/ui_design/rune_lang/kit_v1.py (rune_frieze & keystones).

var tile_center_x := false
var tile_center_y := false
var tile_details := false   # panel stone blocks repeat at their exported size
var tile_edges_x := false   # top/bottom stone rims repeat horizontally without stretching carved glyphs
var clean_top_u := Vector2.ZERO # optional @2x u-range [u0, u1] for spotless top stone rim
var top_frieze := false     # stamp crisp 1:1 vector rune staves along the top 12px stone rim
var frieze_lit := 0         # number of centre staves glowing cyan (#7FE3F0) on active panels
var lit_keystones := false  # illuminate the 4 corner chamfer keystones in cyan (active panels)
var draw_center := true     # false: frame only (drawn as a top layer over a light / icon in the well, AN4)
var texture: Texture2D
var margin := Vector4(16, 16, 16, 16)       # left, top, right, bottom (1x)
var tex_scale := 2.0
var modulate := Color.WHITE
var expand := Vector4.ZERO                  # draw outside the rect (glows, drop shadows), 1x
## Scale all four borders with the drawn height (texture aspect kept): a banner drawn shorter than its art keeps
## its end emblems round instead of squashing the stretched middle row (2026-11-27 title banners).
var fit_height := false


func setup(t: Texture2D, m: Vector4, content := Vector4(-1, -1, -1, -1)) -> StyleBox:
	texture = t
	margin = m
	var c := m if content.x < 0 else content
	content_margin_left = c.x
	content_margin_top = c.y
	content_margin_right = c.z
	content_margin_bottom = c.w
	return self


func _draw(rid: RID, rect: Rect2) -> void:
	if texture == null:
		return
	var r := Rect2(rect.position - Vector2(expand.x, expand.y), rect.size + Vector2(expand.x + expand.z, expand.y + expand.w))
	var ts := texture.get_size()
	var s := tex_scale
	var l := minf(margin.x, r.size.x * 0.5)
	var t := minf(margin.y, r.size.y * 0.5)
	var rr := minf(margin.z, r.size.x * 0.5)
	var b := minf(margin.w, r.size.y * 0.5)
	if fit_height:
		var k := r.size.y / maxf(1.0, ts.y / s)
		l = margin.x * k
		t = margin.y * k
		rr = margin.z * k
		b = margin.w * k
	var xs := [0.0, l, r.size.x - rr, r.size.x]
	var ys := [0.0, t, r.size.y - b, r.size.y]
	var us := [0.0, l * s, ts.x - rr * s, ts.x]
	var vs := [0.0, t * s, ts.y - b * s, ts.y]
	var rid_t := texture.get_rid()
	for j in 3:
		for i in 3:
			var dst := Rect2(r.position + Vector2(xs[i], ys[j]), Vector2(xs[i + 1] - xs[i], ys[j + 1] - ys[j]))
			var src := Rect2(Vector2(us[i], vs[j]), Vector2(us[i + 1] - us[i], vs[j + 1] - vs[j]))
			if i == 1 and j == 1 and not draw_center:
				continue
			if dst.size.x > 0.01 and dst.size.y > 0.01 and src.size.x > 0.01 and src.size.y > 0.01:
				if i == 1 and j == 0 and clean_top_u.y > clean_top_u.x + 1.0:
					# Sample ONLY the spotless glyph-free stone strip so wide panels never repeat
					# the baked specular stripe or stretch ornaments (kit_v1.py panel_frame fidelity).
					var clean_src := Rect2(Vector2(clean_top_u.x, src.position.y), Vector2(clean_top_u.y - clean_top_u.x, src.size.y))
					_draw_tiles(rid, dst, clean_src, true, false, false)
					# Single left-side top specular bevel (kit_v1.py block highlight), fading out instead of ending in a hard
					# cut halfway along the rim (read as a missing piece of the border).
					var hi_w := minf(dst.size.x * 0.42, 220.0)
					if hi_w > 12.0:
						var hp := dst.position + Vector2(0.0, expand.y + 2.0)
						RenderingServer.canvas_item_add_polygon(rid, PackedVector2Array([hp, hp + Vector2(hi_w, 0), hp + Vector2(hi_w, 1.5), hp + Vector2(0, 1.5)]),
							PackedColorArray([Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.34)]))
					continue
				var is_edge_x: bool = i == 1 and (j == 0 or j == 2) and tile_edges_x
				var across: bool = i == 1 and (tile_details or tile_center_x or is_edge_x)
				var down: bool = j == 1 and (tile_details or tile_center_y)
				if across or down:
					# Rim edges repeat at their natural size (the last copy is cropped): their speckles and carved marks
					# keep their shape at any panel width instead of being stretched by a rounded tile count.
					_draw_tiles(rid, dst, src, across, down, tile_details and not is_edge_x and not (i == 1 and j == 1))
				else:
					RenderingServer.canvas_item_add_texture_rect_region(rid, dst, rid_t, src, modulate)

	# Crisp 1:1 vector rune frieze along the top 12px stone rim (kit_v1.py:rune_frieze)
	if top_frieze and rect.size.x >= 260.0:
		var ru := preload("res://ui/ui_primitives.gd")
		var x0 := rect.position.x + 30.0
		var x1 := rect.end.x - 30.0
		var span := x1 - x0
		var step := 34.0
		var n := int(floor(span / step))
		if n >= 2:
			var gsz := 9.0
			var gap := (span - float(n) * gsz) / float(n - 1)
			var gy := rect.position.y + 1.5
			var mid := float(n - 1) * 0.5
			for idx in n:
				var gx := x0 + float(idx) * (gsz + gap)
				var k_name: String = ru.FRIEZE_NAMES[(idx * 5 + 1) % ru.FRIEZE_NAMES.size()]
				var lit: bool = frieze_lit > 0 and absf(float(idx) - mid) < float(frieze_lit) * 0.5
				var stroke_col := Color("#141520") if lit else Color("#80899D")
				var glow_col := Color("#7FE3F0") if lit else Color(0, 0, 0, 0)
				ru.rs_draw_sigil(rid, k_name, Vector2(gx, gy), gsz, stroke_col, Color(1.0, 1.0, 1.0, 0.50), 3.0, glow_col)

	# Active panel corner keystones illuminated in cyan (kit_v1.py:keystones gems_lit=True)
	if lit_keystones and rect.size.x >= 200.0 and rect.size.y >= 120.0:
		var k := 7.2
		var bottom_y := rect.end.y - 8.0
		var corners := [
			Vector2(rect.position.x + k, rect.position.y + k),
			Vector2(rect.end.x - k, rect.position.y + k),
			Vector2(rect.end.x - k, bottom_y - k),
			Vector2(rect.position.x + k, bottom_y - k),
		]
		for pt in corners:
			var c: Vector2 = pt
			RenderingServer.canvas_item_add_circle(rid, c, 9.0, Color("#7FE3F0", 0.22))
			RenderingServer.canvas_item_add_polygon(rid, PackedVector2Array([
				c + Vector2(0, -6.5), c + Vector2(6.5, 0), c + Vector2(0, 6.5), c + Vector2(-6.5, 0)
			]), PackedColorArray([Color("#141520")]))
			RenderingServer.canvas_item_add_polygon(rid, PackedVector2Array([
				c + Vector2(0, -4.2), c + Vector2(4.2, 0), c + Vector2(0, 4.2), c + Vector2(-4.2, 0)
			]), PackedColorArray([Color("#7FE3F0")]))


func _draw_tiles(rid: RID, dst: Rect2, src: Rect2, horizontal: bool, vertical: bool, whole_runs := true) -> void:
	var natural := src.size / tex_scale
	if not whole_runs:
		var y := 0.0
		while y < dst.size.y - 0.01:
			var x := 0.0
			var tall := minf(natural.y, dst.size.y - y) if vertical else dst.size.y
			while x < dst.size.x - 0.01:
				var wide := minf(natural.x, dst.size.x - x) if horizontal else dst.size.x
				var sample := Vector2(wide * tex_scale if horizontal else src.size.x, tall * tex_scale if vertical else src.size.y)
				RenderingServer.canvas_item_add_texture_rect_region(rid, Rect2(dst.position + Vector2(x, y), Vector2(wide, tall)), texture.get_rid(), Rect2(src.position, sample), modulate)
				x += wide
			y += tall
		return
	var along := 0 if horizontal else 1
	if dst.size[along] < natural[along] * 0.75:
		var keep := src.size
		keep[along] = dst.size[along] * tex_scale
		RenderingServer.canvas_item_add_texture_rect_region(rid, dst, texture.get_rid(), Rect2(src.position + (src.size - keep) * 0.5, keep), modulate)
		return
	var count := Vector2i(maxi(1, roundi(dst.size.x / natural.x)) if horizontal else 1, maxi(1, roundi(dst.size.y / natural.y)) if vertical else 1)
	var step := Vector2(dst.size.x / count.x, dst.size.y / count.y)
	for j in count.y:
		for i in count.x:
			RenderingServer.canvas_item_add_texture_rect_region(rid, Rect2(dst.position + Vector2(i * step.x, j * step.y), step), texture.get_rid(), src, modulate)
