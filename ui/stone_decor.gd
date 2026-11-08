extends Node2D
## Seeded stone decals laid over a surface, never tiled (user, 2026-11-04):
## - cracks on the brick buttons ("add varied cracks to the buttons, like the moss");
## - moss in the joints between the frame bricks ("smaller, between the bricks, maybe hanging; design the vertical
##   and the horizontal separately"): Penpot sprites rcui / moss15_h_* (top band), moss15_b_* (bottom band) and moss14_v_* (side
##   bands), placed on the real joints of rcui / panel13_thin (ui/panel13_seams.json) mapped through the nine-slice.
## A Node2D so containers (the wave plaque is a PanelContainer) never lay it out; it draws in its host's coordinates.
const UISkin := preload("res://ui/skin.gd")
const CRACKS := ["crack13_a", "crack13_b", "crack13_c", "crack13_d"]
## Moss v16 (user, 2026-11-08): "use the big moss rarely, don't crowd the corners, decor is not an important piece,
## never repeat the same moss in one panel; left/right/bottom need moss too". Small pieces carry the look; one big
## Penpot piece (moss13 cushions, hanging moss14) appears on some panels only. Each sprite is used once per panel.
const MOSS_H := ["moss15_h_1", "moss15_h_2", "moss15_h_3", "moss15_h_4", "moss15_h_5", "moss15_h_6", "moss15_h_7", "moss15_h_8",
	"moss14_h_1", "moss14_h_2", "moss14_h_5"]
const MOSS_B := ["moss15_b_1", "moss15_b_2", "moss15_b_3", "moss15_b_4", "moss15_b_5", "moss15_b_6",
	"moss16_b_1", "moss16_b_2", "moss16_b_3"]
const MOSS_V := ["moss14_v_1", "moss14_v_2", "moss14_v_3", "moss16_v_1", "moss16_v_2", "moss16_v_3", "moss16_v_4"]
const MOSS_BIG_TOP := ["moss13_top_1", "moss13_top_2", "moss13_top_3", "moss13_top_4", "moss13_top_5", "moss13_top_6",
	"moss13_tuft_s", "moss13_tuft_l", "moss14_h_3", "moss14_h_4"]
const MOSS_BIG_SIDE := ["moss13_side_1", "moss13_clump"]
const BIG_CHANCE := 0.35       # share of panels that get one big piece
const CORNER_CLEAR := 30.0     # px kept free at every corner
const BAND := 8.0          # frame air: the stone bands start 8 px inside the 160 board (and the panel)

var mode := "cracks"        # "cracks" (buttons) | "moss" (frames)
var seed_value := 0
var host: Control
static var _seams: Dictionary = {}


static func attach(target: Control, kind: String, key: String) -> Node2D:
	var decor: Node2D = target.get_node_or_null("StoneDecor")
	if decor == null:
		decor = load("res://ui/stone_decor.gd").new()
		decor.name = "StoneDecor"
		target.add_child(decor)
		target.resized.connect(decor.queue_redraw)
		target.visibility_changed.connect(decor.queue_redraw)
	decor.host = target
	decor.mode = kind
	decor.seed_value = abs(hash(key))
	decor.queue_redraw()
	return decor


func _draw() -> void:
	if host == null or not is_instance_valid(host):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if mode == "cracks":
		_cracks(rng, host.size)
	else:
		_moss(rng, host.size)


## 1–2 hairline cracks near the button's ends (the middle carries the label).
func _cracks(rng: RandomNumberGenerator, size: Vector2) -> void:
	if size.x < 30.0 or size.y < 20.0:
		return
	for i in 1 + rng.randi() % 2:
		var tex: Texture2D = UISkin.tex(CRACKS[rng.randi() % CRACKS.size()])
		if tex == null:
			continue
		var s: Vector2 = tex.get_size() * 0.5            # 2x exports
		var left: bool = (i == 0) == (rng.randf() < 0.5)
		var x: float = 6.0 + rng.randf() * maxf(1.0, size.x * 0.22) if left else size.x - 6.0 - s.x - rng.randf() * maxf(1.0, size.x * 0.22)
		var y: float = 6.0 if rng.randf() < 0.6 else size.y - 8.0 - s.y
		draw_texture_rect(tex, Rect2(Vector2(x, y).round(), s), false, Color(1, 1, 1, 0.85))


static func seams() -> Dictionary:
	if _seams.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://ui/panel13_seams.json"))
		_seams = parsed if parsed is Dictionary else {"board": 160, "margin": 24, "top": [], "bottom": [], "left": [], "right": []}
	return _seams


## Where a board joint `s` (0..160) lands on an edge of `length`, following TexBox: the margins are drawn once, the
## middle repeats in whole copies fitted to the length (tile_details). `copy` picks which repeat.
static func map_joint(s: float, length: float, copy: int) -> float:
	var d: Dictionary = seams()
	var board: float = float(d.board)
	var m: float = float(d.margin)
	if s < m:
		return s
	if s > board - m:
		return length - (board - s)
	var natural := board - 2.0 * m
	var middle := length - 2.0 * m
	var count := maxi(1, roundi(middle / natural))
	var step := middle / float(count)
	return m + float(clampi(copy, 0, count - 1)) * step + (s - m) * step / natural


## Build the exact draw plan without consuming gameplay RNG. Small pieces only: top, bottom and both sides, spaced
## along the real brick joints, at most one big piece, corners kept clear, no sprite twice in a panel.
static func moss_layout(panel_seed: int, size: Vector2) -> Array:
	var out: Array = []
	if size.x < 48.0 or size.y < 48.0: return out
	var rng := RandomNumberGenerator.new()
	rng.seed = panel_seed
	var d := seams()
	var bags := {"top": _shuffled(MOSS_H, rng), "bottom": _shuffled(MOSS_B, rng), "side": _shuffled(MOSS_V, rng)}
	var used_sprites := {}
	var big_edge := ""
	if size.x >= 160.0 and rng.randf() < BIG_CHANCE:
		big_edge = "top" if rng.randf() < 0.7 or size.y < 200.0 else ("left" if rng.randf() < 0.5 else "right")
	for edge: String in ["top", "bottom", "left", "right"]:
		var horizontal := edge in ["top", "bottom"]
		var length := size.x if horizontal else size.y
		var natural: float = float(d.board) - 2.0 * float(d.margin)
		var copies := maxi(1, roundi((length - 2.0 * float(d.margin)) / natural))
		var positions: Array = []
		for copy in copies:
			for joint in d.get(edge, []):
				var at := map_joint(float(joint), length, copy)
				if at >= CORNER_CLEAR and at <= length - CORNER_CLEAR and not positions.has(at): positions.append(at)
		positions = _shuffled(positions, rng)
		# sparse: decor never competes with content
		var count := 0
		match edge:
			"top": count = clampi(roundi(length / 200.0), 1, 5)
			"bottom": count = clampi(roundi(length / 280.0), 0, 3)
			_: count = clampi(roundi(length / 260.0), 0, 3)
		var bag_key: String = edge if horizontal else "side"
		var used: Array = []
		var want_big := edge == big_edge
		for at: float in positions:
			if used.size() >= count + (1 if want_big else 0): break
			if used.any(func(previous): return absf(float(previous) - at) < 56.0): continue
			var sprite := ""
			if want_big:
				var pool: Array = MOSS_BIG_TOP if horizontal else MOSS_BIG_SIDE
				sprite = pool[rng.randi() % pool.size()]
				want_big = false
			elif not bags[bag_key].is_empty():
				sprite = bags[bag_key].pop_back()
			if sprite == "" or used_sprites.has(sprite): continue
			var tex: Texture2D = UISkin.tex(sprite)
			if tex == null: continue
			used_sprites[sprite] = true
			var ts := tex.get_size() * 0.5
			var pos := Vector2.ZERO
			var flip := false
			match edge:
				"top": pos = Vector2(at - ts.x * 0.5, BAND - 6.0)
				"bottom":
					# v16 drips hang from the bottom band; the small v15 tufts rest across its lower edge
					pos = Vector2(at - ts.x * 0.5, size.y - 7.0 if sprite.begins_with("moss16") else size.y - BAND - ts.y + 3.0)
				"left": pos = Vector2(BAND - ts.x * 0.5, at - ts.y * 0.5)
				"right":
					pos = Vector2(size.x - BAND - ts.x * 0.5, at - ts.y * 0.5)
					flip = true          # side moss grows towards the panel on both sides
			out.append({"sprite": sprite, "edge": edge, "rect": Rect2(pos.round(), ts), "flip": flip})
			used.append(at)
	return out

static func _shuffled(values: Array, rng: RandomNumberGenerator) -> Array:
	var out := values.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var value = out[i]
		out[i] = out[j]
		out[j] = value
	return out

func _moss(_rng: RandomNumberGenerator, size: Vector2) -> void:
	for piece in moss_layout(seed_value, size):
		var r: Rect2 = piece.rect
		if piece.get("flip", false):
			r = Rect2(r.position + Vector2(r.size.x, 0.0), Vector2(-r.size.x, r.size.y))
		draw_texture_rect(UISkin.tex(piece.sprite), r, false)
