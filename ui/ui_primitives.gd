extends RefCounted

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## Zero-dependency UI drawing & micro-motion primitives shared across low-level StyleBoxes (tex_box.gd),
## button skins (style_v8.gd), slots (rune_icon.gd), and composite Rune Language builders (rune_ui.gd).
## Keeping this module free of skin/style_v8/rune_ui imports guarantees an acyclic UI dependency graph.

## Authentic RuneCraft rune staves on 24x24 grid (verbatim from production/ui_design/rune_lang/sigils_v1.py).
## Each entry is an array of polylines: Array[Array[Vector2]].
const SIGIL_PATHS := {
	"hunter": [[[12, 3], [12, 21]], [[6, 8], [12, 12], [18, 8]], [[6, 16], [12, 12], [18, 16]]],
	"ricochet": [[[12, 3], [12, 21]], [[5, 6], [19, 10], [5, 14], [19, 18]]],
	"prism": [[[12, 3], [12, 21]], [[12, 11], [6, 5]], [[12, 11], [18, 5]]],
	"bell": [[[12, 3], [12, 21]], [[7, 7], [12, 12], [7, 17]], [[4, 9], [7, 12], [4, 15]]],
	"piercer": [[[12, 3], [12, 21]], [[7, 8], [12, 3], [17, 8]], [[7, 13], [12, 8], [17, 13]]],
	"marker": [[[12, 3], [12, 21]], [[12, 5], [17, 9], [12, 13], [7, 9], [12, 5]]],
	"resonance": [[[12, 3], [12, 21]], [[5, 8], [12, 4], [19, 8], [19, 16], [12, 20], [5, 16], [5, 8]]],
	"harvest": [[[12, 3], [12, 21]], [[12, 6], [17, 6], [19, 9]], [[12, 14], [7, 14], [5, 17]]],
	"trapper": [[[12, 3], [12, 21]], [[6, 13], [12, 19], [18, 13]], [[8, 11], [12, 15], [16, 11]]],
	"sentinel": [[[12, 3], [12, 21]], [[6, 6], [18, 6], [18, 12], [12, 17], [6, 12], [6, 6]]],
	"rhythm": [[[12, 3], [12, 21]], [[12, 6], [17, 6]], [[12, 11], [17, 11]], [[12, 16], [17, 16]]],
	"current": [[[12, 3], [12, 21]], [[7, 10], [12, 7], [17, 10]], [[7, 15], [12, 12], [17, 15]]],
	"disruptor": [[[12, 3], [12, 10]], [[12, 14], [12, 21]], [[8, 10], [16, 14]], [[7, 6], [10, 8]], [[14, 16], [17, 18]]],
	"executioner": [[[12, 3], [12, 21]], [[12, 4], [19, 2], [19, 13], [12, 11]], [[12, 4], [5, 2], [5, 13], [12, 11]]],
	# UI icons on 24x24 grid (meta_section.py + web_section.py)
	"fit": [[[4, 9], [4, 4], [9, 4]], [[15, 4], [20, 4], [20, 9]], [[20, 15], [20, 20], [15, 20]], [[9, 20], [4, 20], [4, 15]]],
	"search": [[[10, 3.5], [14.6, 5.4], [16.5, 10], [14.6, 14.6], [10, 16.5], [5.4, 14.6], [3.5, 10], [5.4, 5.4], [10, 3.5]], [[15, 15], [20.5, 20.5]]],
	"tree": [[[12, 3], [12, 21]], [[12, 8], [7, 4]], [[12, 8], [17, 4]], [[12, 13], [6, 9]], [[12, 13], [18, 9]], [[8, 21], [16, 21]]],
	"gate": [[[5, 21], [5, 9], [12, 3], [19, 9], [19, 21]], [[9, 21], [9, 13], [12, 10.5], [15, 13], [15, 21]]],
	"reset": [[[7.5, 7.5], [12, 5.5], [16.8, 7.5], [18.5, 12], [16.5, 16.8], [12, 18.5], [7.2, 16.5], [5.8, 12.5]], [[4, 5], [9.5, 6], [6, 10.5], [4, 5]]],
	"profile": [[[8, 4], [16, 4], [16, 10], [14, 12], [10, 12], [8, 10], [8, 4]], [[4, 21], [4, 17], [8, 14], [16, 14], [20, 17], [20, 21]]],
	"pen": [[[5, 19], [6.5, 14], [15, 5.5], [18.5, 9], [10, 17.5], [5, 19]], [[13.5, 7], [17, 10.5]]],
	"trash": [[[6, 8], [18, 8], [17, 21], [7, 21], [6, 8]], [[4, 6], [20, 6]], [[9.5, 3.5], [14.5, 3.5]], [[10, 11], [10, 18]], [[14, 11], [14, 18]]],
	"door": [[[6, 3], [16, 3], [16, 21], [6, 21], [6, 3]], [[12.5, 11.5], [14, 11.5]], [[16, 21], [19.5, 21]]],
	"plus": [[[12, 5], [12, 19]], [[5, 12], [19, 12]]],
	"minus": [[[5, 12], [19, 12]]],
	"check": [[[4.5, 12.5], [9.5, 17.5], [19.5, 6.5]]],
	"lock": [[[6, 11], [18, 11], [18, 20], [6, 20], [6, 11]], [[8.5, 11], [8.5, 7.5], [10.5, 5.5], [13.5, 5.5], [15.5, 7.5], [15.5, 11]]],
	"hourglass": [[[6, 4], [18, 4]], [[6, 20], [18, 20]], [[7, 4], [17, 4], [12, 12], [7, 4]], [[12, 12], [17, 20], [7, 20], [12, 12]]],
}

const FRIEZE_NAMES := [
	"hunter", "prism", "bell", "piercer", "marker", "resonance", "harvest",
	"trapper", "sentinel", "rhythm", "current", "disruptor", "executioner", "ricochet"
]

## Global accessibility preference mirrored from game.settings["reduced_motion"].
const Motion := preload("res://ui/ui_motion.gd")
static var reduced_motion: bool:
	get: return Motion.reduced_motion
	set(value): Motion.reduced_motion = value
static var _soft_glow: Texture2D = null


static func normalize_sigil(key: String) -> String:
	var k := key
	if k.begins_with("rune/vfx__glyph__"):
		k = k.trim_prefix("rune/vfx__glyph__")
	elif k.begins_with("vfx__glyph__"):
		k = k.trim_prefix("vfx__glyph__")
	return k if SIGIL_PATHS.has(k) else ""


static func oct_points(r: Rect2, c: float) -> PackedVector2Array:
	var k := minf(c, minf(r.size.x, r.size.y) * 0.45)
	return PackedVector2Array([
		Vector2(r.position.x + k, r.position.y),
		Vector2(r.end.x - k, r.position.y),
		Vector2(r.end.x, r.position.y + k),
		Vector2(r.end.x, r.end.y - k),
		Vector2(r.end.x - k, r.end.y),
		Vector2(r.position.x + k, r.end.y),
		Vector2(r.position.x, r.end.y - k),
		Vector2(r.position.x, r.position.y + k),
	])


static func draw_oct_poly(ci: CanvasItem, r: Rect2, c: float, fill: Color, stroke := Color(0, 0, 0, 0), sw := 1.0) -> void:
	var pts := oct_points(r, c)
	if fill.a > 0.005:
		ci.draw_colored_polygon(pts, fill)
	if stroke.a > 0.005 and sw > 0.1:
		var loop := PackedVector2Array(pts)
		loop.append(pts[0])
		ci.draw_polyline(loop, stroke, sw, true)


## Draw a crisp vector rune stave / UI glyph onto any CanvasItem.
static func draw_sigil(ci: CanvasItem, name: String, pos: Vector2, sz: float, col: Color, lip_col := Color(0, 0, 0, 0), line_w := 2.6, glow_col := Color(0, 0, 0, 0)) -> void:
	var k := normalize_sigil(name)
	if k == "":
		return
	var sc := sz / 24.0
	var sw := maxf(1.1, line_w * sc)
	var polys: Array = SIGIL_PATHS[k]
	if lip_col.a > 0.01:
		for poly in polys:
			var pts := PackedVector2Array()
			for pt in poly:
				pts.append(pos + Vector2(float(pt[0]) * sc, float(pt[1]) * sc + 1.0))
			ci.draw_polyline(pts, lip_col, sw, true)
	for poly in polys:
		var pts := PackedVector2Array()
		for pt in poly:
			pts.append(pos + Vector2(float(pt[0]) * sc, float(pt[1]) * sc))
		ci.draw_polyline(pts, col, sw, true)
		if glow_col.a > 0.01:
			ci.draw_polyline(pts, glow_col, maxf(1.0, sw * 0.52), true)


## Same crisp vector rune stave drawn via RenderingServer (for TexBox StyleBox._draw).
static func rs_draw_sigil(rid: RID, name: String, pos: Vector2, sz: float, col: Color, lip_col := Color(0, 0, 0, 0), line_w := 2.8, glow_col := Color(0, 0, 0, 0)) -> void:
	var k := normalize_sigil(name)
	if k == "":
		return
	var sc := sz / 24.0
	var sw := maxf(1.0, line_w * sc)
	var polys: Array = SIGIL_PATHS[k]
	if lip_col.a > 0.01:
		for poly in polys:
			for i in range(poly.size() - 1):
				var p0 := pos + Vector2(float(poly[i][0]) * sc, float(poly[i][1]) * sc + 1.0)
				var p1 := pos + Vector2(float(poly[i + 1][0]) * sc, float(poly[i + 1][1]) * sc + 1.0)
				RenderingServer.canvas_item_add_line(rid, p0, p1, lip_col, sw, true)
	for poly in polys:
		for i in range(poly.size() - 1):
			var p0 := pos + Vector2(float(poly[i][0]) * sc, float(poly[i][1]) * sc)
			var p1 := pos + Vector2(float(poly[i + 1][0]) * sc, float(poly[i + 1][1]) * sc)
			RenderingServer.canvas_item_add_line(rid, p0, p1, col, sw, true)
			if glow_col.a > 0.01:
				RenderingServer.canvas_item_add_line(rid, p0, p1, glow_col, maxf(0.9, sw * 0.52), true)


class SigilIconControl extends Control:
	var sigil_name := "prism"
	var color := Color("#ECE6D6")
	var lip := Color("#141520")
	var stroke_w := 2.6

	func _init(sn := "prism", sz := 20.0, col := Color("#ECE6D6"), lp := Color("#141520"), sw := 2.6) -> void:
		sigil_name = sn
		color = col
		lip = lp
		stroke_w = sw
		custom_minimum_size = Vector2(sz, sz)
		size = Vector2(sz, sz)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var side := minf(size.x, size.y)
		var off := (size - Vector2(side, side)) * 0.5
		preload("res://ui/ui_primitives.gd").draw_sigil(self, sigil_name, off, side, color, lip, stroke_w)


## Smooth radial-alpha atmospheric glow texture (C² Gaussian-like falloff reaching exact alpha=0 at r>=0.96).
static func soft_glow_tex() -> Texture2D:
	if _soft_glow != null:
		return _soft_glow
	const S_SZ := 256
	var img := Image.create(S_SZ, S_SZ, false, Image.FORMAT_RGBA8)
	var half := float(S_SZ - 1) * 0.5
	for y in S_SZ:
		var dy := (float(y) - half) / half
		for x in S_SZ:
			var dx := (float(x) - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := 0.0
			if d < 0.96:
				var t := clampf(1.0 - d / 0.96, 0.0, 1.0)
				a = t * t * (3.0 - 2.0 * t) * exp(-2.1 * d * d)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	var base := ImageTexture.create_from_image(img)
	var ct := CanvasTexture.new()
	ct.diffuse_texture = base
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_soft_glow = ct
	return _soft_glow


static func draw_soft_glow(ci: CanvasItem, center: Vector2, radius: Vector2, col: Color, strength := 0.14) -> void:
	if strength <= 0.001 or radius.x < 1.0 or radius.y < 1.0:
		return
	var r := Rect2(center - radius, radius * 2.0)
	ci.draw_texture_rect(soft_glow_tex(), r, false, Color(col.r, col.g, col.b, clampf(strength, 0.0, 1.0)))


## Consistent subtle hover brighten & tactile press micro-animation shared across every button.
## Safe on disabled buttons, interruptible across rapid clicks, reduced-motion aware, never shifts layout rects.
static func attach_button_fx(b: Button, allow_scale := true) -> void:
	if b == null or b.has_meta("btn_fx_bound"):
		return
	b.set_meta("btn_fx_bound", true)
	AudioDirector.bind_button(b)
	allow_scale = allow_scale and Motion.SCALE_MOTION     # 1:1 UI: hover / press tint only
	var base: Vector2 = Motion.rest_scale(b)
	var run_fx := func(target_scale: Vector2, target_mod: Color, dur: float) -> void:
		if not is_instance_valid(b):
			return
		if b.has_meta("btn_fx_tween"):
			var prev = b.get_meta("btn_fx_tween")
			if prev is Tween and (prev as Tween).is_valid():
				(prev as Tween).kill()
		Motion.stop(b, "motion_pop")
		Motion.stop(b, "motion_pulse")
		if reduced_motion:
			if allow_scale: b.scale = base
			b.modulate = target_mod
			return
		if allow_scale:
			b.pivot_offset = b.size * 0.5
		var tw := b.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		b.set_meta("btn_fx_tween", tw)
		if allow_scale:
			tw.tween_property(b, "scale", base * target_scale, dur)
		tw.tween_property(b, "modulate", target_mod, dur)
	b.mouse_entered.connect(func():
		if not b.disabled:
			run_fx.call(Vector2(1.02, 1.02), Color(1.07, 1.07, 1.09, 1.0), Motion.HOVER))
	b.mouse_exited.connect(func():
		run_fx.call(Vector2.ONE, Color.WHITE, Motion.HOVER))
	b.button_down.connect(func():
		if not b.disabled:
			run_fx.call(Vector2(0.97, 0.97), Color(0.95, 0.95, 0.97, 1.0), Motion.PRESS))
	b.button_up.connect(func():
		# a button released while its panel closes is already out of the tree (no viewport: engine error)
		var hovered := b.is_inside_tree() and b.get_parent_control() != null and b.get_rect().has_point(b.get_parent_control().get_local_mouse_position())
		if not b.disabled and hovered:
			run_fx.call(Vector2(1.02, 1.02), Color(1.07, 1.07, 1.09, 1.0), Motion.HOVER)
		else:
			run_fx.call(Vector2.ONE, Color.WHITE, Motion.HOVER))


## Subtle, interruptible horizontal nudge for invalid/blocked actions (never stacks, restores exact origin, respects reduced_motion).
static func nudge_invalid(c: Control, amp := 3.5) -> void:
	if not is_instance_valid(c):
		return
	if c.has_meta("nudge_tw"):
		var prev = c.get_meta("nudge_tw")
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
			if c.has_meta("nudge_orig_x"):
				c.position.x = float(c.get_meta("nudge_orig_x"))
	if reduced_motion: return
	var orig := c.position.x
	c.set_meta("nudge_orig_x", orig)
	var tw := c.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	c.set_meta("nudge_tw", tw)
	tw.tween_property(c, "position:x", orig - amp, Motion.CLOSE / 3.0)
	tw.tween_property(c, "position:x", orig + amp, Motion.CLOSE / 3.0)
	tw.tween_property(c, "position:x", orig, Motion.CLOSE / 3.0)
	tw.tween_callback(func():
		if is_instance_valid(c):
			c.remove_meta("nudge_orig_x"))
