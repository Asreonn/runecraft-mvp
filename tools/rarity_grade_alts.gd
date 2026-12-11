extends SceneTree
## Rarity / grade display alternatives (Claude, 9 Dec 2026; user: "no glow rays behind the legendary tower; give me a
## few alternatives for both the rarity display and the grade"). Exploration sheet only: the real slot textures from
## ui/rune_icon.gd with the candidate marks drawn on top. The chosen one is then built in the 2D Factory.
##   gamescope … godot --path . --script res://tools/rarity_grade_alts.gd -- OUT.png

const Icon := preload("res://ui/rune_icon.gd")
const UISkin := preload("res://ui/skin.gd")
const MSkin := preload("res://ui/merchant_skin.gd")
const RU := preload("res://ui/rune_ui.gd")

const RAR := ["common", "uncommon", "rare", "epic", "legendary"]
const W := 1500
const H := 1240


class Sheet extends Control:
	var font: Font

	func _oct(r: Rect2, ch: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(r.position.x + ch, r.position.y), Vector2(r.end.x - ch, r.position.y),
			Vector2(r.end.x, r.position.y + ch), Vector2(r.end.x, r.end.y - ch), Vector2(r.end.x - ch, r.end.y),
			Vector2(r.position.x + ch, r.end.y), Vector2(r.position.x, r.end.y - ch), Vector2(r.position.x, r.position.y + ch)])

	func _label(p: Vector2, t: String, size := 15, col := Color("#EDE3C8")) -> void:
		draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color("#0C0D12"))
		draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

	# ---------------------------------------------------------------- tower base: neutral plate (no rays) + glyph
	func _tower(r: Rect2, rarity: String, ring := true) -> void:
		var k := r.size.x / 108.0
		var tex_r := Rect2(r.position - Vector2(8.0, 8.0) * k, Vector2(124.0, 128.0) * k)
		draw_texture_rect(UISkin.tex("rune/slot__tower__plate__r-common"), tex_r, false)
		var c := tex_r.position + Vector2(62.0, 62.0) * k
		if ring:
			var rr := Rect2(c - Vector2.ONE * r.size.x * 0.335, Vector2.ONE * r.size.x * 0.67)
			var pts := _oct(rr, rr.size.x * 0.29)
			pts.append(pts[0])
			draw_polyline(pts, MSkin.colour(rarity), maxf(2.0, r.size.x * 0.055), true)
		var side := 32.0 * k * 24.0 / 19.0
		var glyph := UISkin.tex(str(preload("res://scripts/bodies.gd").def("sentinel").get("icon", "icon_cl_sentinel")))
		draw_texture_rect(glyph, Rect2(c - Vector2.ONE * side * 0.5 + Vector2.ONE, Vector2.ONE * side), false, Color("#1E1C22", 0.9))
		draw_texture_rect(glyph, Rect2(c - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color("#ECE6D6"))

	func _rune(r: Rect2, g: int, frame_mod := Color("#B6BCCB")) -> void:
		var node := {"rune": "fire", "grade": g}
		Icon.draw_outer_frame(self, r, frame_mod, 1, false, false)
		Icon.draw_grade_well(self, Icon.slot_well_rect(r), g, false, 0.0, false, Icon.item_light(node))
		var well := Icon.slot_well_rect(r)
		var side := well.size.x * 0.72
		draw_texture_rect(UISkin.tex("rune_fire_g%d" % g), Rect2(well.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)

	# ---------------------------------------------------------------- rarity marks
	func _corner_caps(r: Rect2, col: Color) -> void:
		var ch := r.size.x * 0.184
		var t := r.size.x * 0.075
		var o := r.position
		var e := r.end
		for q in [[Vector2(o.x, o.y + ch), Vector2(o.x + ch, o.y), Vector2(1, 1)], [Vector2(e.x - ch, o.y), Vector2(e.x, o.y + ch), Vector2(-1, 1)],
				[Vector2(e.x, e.y - ch), Vector2(e.x - ch, e.y), Vector2(-1, -1)], [Vector2(o.x + ch, e.y), Vector2(o.x, e.y - ch), Vector2(1, -1)]]:
			var a: Vector2 = q[0]
			var b: Vector2 = q[1]
			var n: Vector2 = q[2] * t * 0.7071
			draw_colored_polygon(PackedVector2Array([a, b, b + n, a + n]), col)
			draw_polyline(PackedVector2Array([a, b]), col.lightened(0.45), 1.2, true)

	func _gem(c: Vector2, s: float, col: Color) -> void:
		var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, 0), c + Vector2(0, s), c + Vector2(-s * 0.8, 0)])
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 1.25), c + Vector2(s * 1.05, 0), c + Vector2(0, s * 1.25), c + Vector2(-s * 1.05, 0)]), Color("#14121A"))
		draw_colored_polygon(pts, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, 0), c]), col.lightened(0.4))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, s), c + Vector2(-s * 0.8, 0), c]), col.darkened(0.3))

	func _tab(r: Rect2, col: Color, w: float) -> Rect2:
		var th := r.size.x * 0.17
		var tr := Rect2(Vector2(r.get_center().x - w * 0.5, r.end.y - th * 0.55), Vector2(w, th))
		draw_colored_polygon(_oct(tr.grow(1.5), th * 0.35), Color("#0E0F15"))
		draw_colored_polygon(_oct(tr, th * 0.3), col)
		return tr

	func _diamonds(tr: Rect2, n: int, col: Color) -> void:
		var s := tr.size.y * 0.26
		var step := s * 2.4
		var x0 := tr.get_center().x - step * float(n - 1) * 0.5
		for i in n:
			var c := Vector2(x0 + step * i, tr.get_center().y)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), col)

	# ---------------------------------------------------------------- grade marks
	func _numeral(r: Rect2, g: int) -> void:
		var t: String = ["I", "II", "III", "IV", "V"][g - 1]
		var fs := int(r.size.x * 0.17)
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tr := _tab(r, Color("#2A2C36"), maxf(tw + r.size.x * 0.16, r.size.x * 0.3))
		draw_string(font, Vector2(tr.get_center().x - tw * 0.5, tr.get_center().y + fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#FFF1C8"))

	func _material(r: Rect2, g: int) -> void:
		# G2 rivets, G3 + dark iron corner brackets, G4 + steel inner rim, G5 + bright silver keystone and side studs
		var s := r.size.x
		var ch := s * 0.184
		var rv := maxf(1.6, s * 0.03)
		if g >= 2:
			for p in [Vector2(ch * 0.62, ch * 0.62), Vector2(s - ch * 0.62, ch * 0.62), Vector2(s - ch * 0.62, s - ch * 0.62), Vector2(ch * 0.62, s - ch * 0.62)]:
				draw_circle(r.position + p, rv * 1.3, Color("#1A1B22"))
				draw_circle(r.position + p, rv, Color("#D9DEE8") if g >= 4 else Color("#8E95A6"))
		if g >= 3:
			_corner_caps(r, Color("#3A3E4A") if g == 3 else (Color("#9AA3B6") if g == 4 else Color("#E6EAF2")))
		if g >= 4:
			var inner := Icon.slot_well_rect(r).grow(maxf(1.0, s * 0.012))
			var pts := _oct(inner, inner.size.x * 0.164)
			pts.append(pts[0])
			draw_polyline(pts, Color("#CDD4E2") if g == 4 else Color("#FFFFFF"), maxf(1.2, s * 0.018), true)
		if g >= 5:
			var c := Vector2(r.get_center().x, r.position.y + s * 0.02)
			var kw := s * 0.16
			draw_colored_polygon(PackedVector2Array([c + Vector2(-kw, -kw * 0.15), c + Vector2(kw, -kw * 0.15), c + Vector2(kw * 0.6, kw * 0.55), c + Vector2(-kw * 0.6, kw * 0.55)]), Color("#14121A"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-kw * 0.85, -kw * 0.05), c + Vector2(kw * 0.85, -kw * 0.05), c + Vector2(kw * 0.5, kw * 0.45), c + Vector2(-kw * 0.5, kw * 0.45)]), Color("#F2F4F8"))
			for sx in [-1.0, 1.0]:
				var p := Vector2(r.get_center().x + sx * s * 0.5, r.get_center().y)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 0.08), p + Vector2(sx * s * 0.05, 0), p + Vector2(0, s * 0.08), p + Vector2(-sx * s * 0.02, 0)]), Color("#F2F4F8"))

	func _notches(r: Rect2, g: int) -> void:
		var s := r.size.x
		var h := s * 0.07
		var step := s * 0.1
		for side in [0, 1]:
			var x := r.position.x + (s * 0.035 if side == 0 else s - s * 0.035)
			var y0 := r.get_center().y - step * float(g - 1) * 0.5
			for i in g:
				var c := Vector2(x, y0 + step * i)
				draw_rect(Rect2(c - Vector2(s * 0.03, h * 0.5) - Vector2.ONE, Vector2(s * 0.06, h) + Vector2.ONE * 2), Color("#14121A"))
				draw_rect(Rect2(c - Vector2(s * 0.03, h * 0.5), Vector2(s * 0.06, h)), Color("#FFF1C8"))

	func _draw() -> void:
		font = preload("res://ui/style.gd").font("bold")
		draw_rect(Rect2(Vector2.ZERO, size), Color("#14161E"))
		var S := 84.0
		var G := 104.0
		_label(Vector2(24, 34), "NADİRLİK — kule (common → legendary). Hepsinde ışın/ışık yok.", 20, Color("#FFD872"))
		var rows := ["R1  Sade renkli halka", "R2  Renkli köşe taşları", "R3  Üstte renkli mücevher", "R4  Alt şerit renkli"]
		for ri in rows.size():
			var y := 60.0 + ri * 112.0
			_label(Vector2(24, y + S * 0.55), rows[ri], 16)
			for i in 5:
				var r := Rect2(Vector2(300 + i * G, y), Vector2(S, S))
				var col := MSkin.colour(RAR[i])
				match ri:
					0: _tower(r, RAR[i], true)
					1:
						_tower(r, RAR[i], false)
						_corner_caps(r, col)
					2:
						_tower(r, RAR[i], false)
						_gem(Vector2(r.get_center().x, r.position.y + 3), S * 0.085, col)
					3:
						_tower(r, RAR[i], false)
						_tab(r, col, S * 0.5)
		_label(Vector2(24, 530), "DERECE — rün (G1 → G5). Işık yalnız rünün arkasında, renk değişmez.", 20, Color("#FFD872"))
		var grows := ["G1  Boncuk (şimdiki)", "G2  Roma rakamı tabı", "G3  Çerçeve malzemesi", "G4  Yan çentikler", "G5  Malzeme + rakam"]
		for gi in grows.size():
			var y := 556.0 + gi * 112.0
			_label(Vector2(24, y + S * 0.55), grows[gi], 16)
			for i in 5:
				var g := i + 1
				var r := Rect2(Vector2(300 + i * G, y), Vector2(S, S))
				_rune(r, g)
				match gi:
					0: Icon.draw_grade_beads(self, r, g)
					1: _numeral(r, g)
					2: _material(r, g)
					3: _notches(r, g)
					4:
						_material(r, g)
						_numeral(r, g)
		# combined proposals on the right: rarity + grade together on towers
		_label(Vector2(860, 34), "BİRLİKTE (kule, nadirlik + derece)", 20, Color("#FFD872"))
		var combos := ["A  Halka + rakam", "B  Köşe taşı + boncuk", "C  Mücevher + malzeme", "D  Renkli şerit içinde boncuk"]
		for ci in combos.size():
			var y := 60.0 + ci * 150.0
			_label(Vector2(860, y + 12), combos[ci], 16)
			for i in 5:
				var g := i + 1
				var r := Rect2(Vector2(860 + i * G, y + 26), Vector2(S, S))
				var col := MSkin.colour(RAR[i])
				match ci:
					0:
						_tower(r, RAR[i], true)
						_numeral(r, g)
					1:
						_tower(r, RAR[i], false)
						_corner_caps(r, col)
						Icon.draw_grade_beads(self, r, g)
					2:
						_tower(r, RAR[i], false)
						_material(r, g)
						_gem(Vector2(r.get_center().x, r.position.y + 3), S * 0.085, col)
					3:
						_tower(r, RAR[i], false)
						_diamonds(_tab(r, col.darkened(0.15), S * 0.62), g, Color("#FFF8E4"))
		# inventory size check for the combos
		_label(Vector2(860, 680), "Envanter boyu (52 px)", 16)
		for ci in 4:
			for i in 5:
				var g := i + 1
				var r := Rect2(Vector2(860 + i * 62, 706 + ci * 66), Vector2(52, 52))
				var col := MSkin.colour(RAR[i])
				match ci:
					0:
						_tower(r, RAR[i], true)
						_numeral(r, g)
					1:
						_tower(r, RAR[i], false)
						_corner_caps(r, col)
						Icon.draw_grade_beads(self, r, g)
					2:
						_tower(r, RAR[i], false)
						_material(r, g)
						_gem(Vector2(r.get_center().x, r.position.y + 2), 52 * 0.085, col)
					3:
						_tower(r, RAR[i], false)
						_diamonds(_tab(r, col.darkened(0.15), 52 * 0.62), g, Color("#FFF8E4"))
			_label(Vector2(1180, 740 + ci * 66), ["A", "B", "C", "D"][ci], 16)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "tests/artifacts/rarity_grade_alts.png"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(W, H)
	var s := Sheet.new()
	s.size = Vector2(W, H)
	root.add_child(s)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + out))
	quit(0)
