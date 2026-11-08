extends Node2D
## Seeded stone decals laid over a surface, never tiled (user, 2026-11-04):
## - cracks on the brick buttons ("add varied cracks to the buttons, like the moss");
## - moss in the joints between the frame bricks ("smaller, between the bricks, maybe hanging; design the vertical
##   and the horizontal separately"): Penpot sprites rcui / moss15_h_* (top band), moss15_b_* (bottom band) and moss14_v_* (side
##   bands), placed on the real joints of rcui / panel13_thin (ui/panel13_seams.json) mapped through the nine-slice.
## A Node2D so containers (the wave plaque is a PanelContainer) never lay it out; it draws in its host's coordinates.
const UISkin := preload("res://ui/skin.gd")
const CRACKS := ["crack13_a", "crack13_b", "crack13_c", "crack13_d"]
## v15 (user, 2026-11-05: "moss smaller and nicer, more top and bottom variants"): 8 small top pieces, 6 bottom ones
const MOSS_H := ["moss15_h_1", "moss15_h_2", "moss15_h_3", "moss15_h_4", "moss15_h_5", "moss15_h_6", "moss15_h_7", "moss15_h_8"]
const MOSS_B := ["moss15_b_1", "moss15_b_2", "moss15_b_3", "moss15_b_4", "moss15_b_5", "moss15_b_6"]
const MOSS_V := ["moss14_v_1", "moss14_v_2", "moss14_v_3"]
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


## Build the exact draw plan without consuming gameplay RNG. Bags are shared across
## both sides, so a panel never repeats a sprite, including left/right pieces.
static func moss_layout(panel_seed: int, size: Vector2) -> Array:
	var out: Array = []
	if size.x < 48.0 or size.y < 48.0: return out
	var rng := RandomNumberGenerator.new()
	rng.seed = panel_seed
	var d := seams()
	var bags := {"top": _shuffled(MOSS_H, rng), "bottom": _shuffled(MOSS_B, rng), "side": _shuffled(MOSS_V, rng)}
	var edges := _shuffled(["top", "bottom", "left", "right"], rng)
	# Reserve one sprite for each side; a third can decorate a tall panel.
	var extra_side: String = "left" if rng.randf() < 0.5 else "right"
	for edge: String in edges:
		var horizontal := edge in ["top", "bottom"]
		var length := size.x if horizontal else size.y
		var natural: float = float(d.board) - 2.0 * float(d.margin)
		var copies := maxi(1, roundi((length - 2.0 * float(d.margin)) / natural))
		var positions: Array = []
		for copy in copies:
			for joint in d.get(edge, []):
				var at := map_joint(float(joint), length, copy)
				if at >= 18.0 and at <= length - 18.0 and not positions.has(at): positions.append(at)
		positions = _shuffled(positions, rng)
		var count := clampi(roundi(length / 180.0), 1, 6) if horizontal else (2 if size.y >= 360.0 and edge == extra_side else 1)
		var bag_key: String = edge if horizontal else "side"
		var used: Array = []
		for at: float in positions:
			if used.size() >= count or bags[bag_key].is_empty(): break
			if used.any(func(previous): return absf(float(previous) - at) < 44.0): continue
			var sprite: String = bags[bag_key].pop_back()
			var tex: Texture2D = UISkin.tex(sprite)
			if tex == null: continue
			var ts := tex.get_size() * 0.5
			var pos := Vector2.ZERO
			match edge:
				"top": pos = Vector2(at - ts.x * 0.5, BAND - 6.0)
				"bottom": pos = Vector2(at - ts.x * 0.5, size.y - BAND - ts.y + 3.0)
				"left": pos = Vector2(BAND - ts.x * 0.5, at - ts.y * 0.5)
				"right": pos = Vector2(size.x - BAND - ts.x * 0.5, at - ts.y * 0.5)
			out.append({"sprite": sprite, "edge": edge, "rect": Rect2(pos.round(), ts)})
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
		draw_texture_rect(UISkin.tex(piece.sprite), piece.rect, false)
