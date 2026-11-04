extends StyleBox
## 9-slice StyleBox for the Penpot-exported @2x textures. Margins are given in design pixels (1x);
## the source texture is sampled with doubled margins, so borders keep their designed thickness while
## the art stays HD (the canvas stretch then scales it up crisply on bigger screens).

var tile_center_x := false
var tile_center_y := false
var tile_details := false # panel stone blocks repeat at their exported size
var draw_center := true    # false: frame only (drawn as a top layer over a light / icon in the well, AN4)
var texture: Texture2D
var margin := Vector4(16, 16, 16, 16)       # left, top, right, bottom (1x)
var tex_scale := 2.0
var modulate := Color.WHITE
var expand := Vector4.ZERO                  # draw outside the rect (glows, drop shadows), 1x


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
				# panels: stone edges in whole runs, flat face repeated; faces (tile_center_x/y): the middle column/row
				# repeats at its exported size, top and bottom lips included, so no strip of the face is stretched
				var across: bool = i == 1 and (tile_details or tile_center_x)
				var down: bool = j == 1 and (tile_details or tile_center_y)
				if across or down:
					_draw_tiles(rid, dst, src, across, down, tile_details and not (i == 1 and j == 1))
				else:
					RenderingServer.canvas_item_add_texture_rect_region(rid, dst, rid_t, src, modulate)


## Whole stone runs only: the edge pattern repeats a whole number of times, each copy fitted slightly to the
## length, so a short side never ends in half a stone (user, 2026-11-03: broken stones on the small top plaques).
## The face (centre) repeats at its exact exported size instead: its grain must never stretch into streaks
## (user, 2026-11-03), and a cut copy at the far end is invisible on a speckled surface.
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
	# far shorter than one stone run (a slim bar's side): show the run's middle unsquashed instead of crushing it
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
