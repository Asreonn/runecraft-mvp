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


## Small moss in a few joints: top band pieces (some hanging over the band), side pieces on the left / right joints.
func _moss(rng: RandomNumberGenerator, size: Vector2) -> void:
	var d: Dictionary = seams()
	var natural: float = float(d.board) - 2.0 * float(d.margin)
	var top_joints: Array = d.top
	var side_joints: Array = d.left + d.right
	if top_joints.is_empty():
		return
	# top: about one piece per 140 px, each on a distinct joint copy
	var copies_x := maxi(1, roundi((size.x - 2.0 * float(d.margin)) / natural))
	var n_top := clampi(roundi(size.x / 140.0), 1, 8)
	var used := {}
	for i in n_top:
		var s: float = float(top_joints[rng.randi() % top_joints.size()])
		var copy := rng.randi() % copies_x
		var x := map_joint(s, size.x, copy)
		var key := roundi(x / 12.0)
		if used.has(key):
			continue
		used[key] = true
		var tex: Texture2D = UISkin.tex(MOSS_H[rng.randi() % MOSS_H.size()])
		if tex != null:
			var ts: Vector2 = tex.get_size() * 0.5
			draw_texture_rect(tex, Rect2(Vector2(x - ts.x * 0.5, BAND - 6.0).round(), ts), false)   # base row on the band top
	# bottom: fewer pieces than the top, on the bottom band's joints, resting across its lower edge
	var bottom_joints: Array = d.get("bottom", [])
	if size.y >= 60.0 and not bottom_joints.is_empty():
		for i in clampi(roundi(size.x / 220.0), 1, 5):
			var x := map_joint(float(bottom_joints[rng.randi() % bottom_joints.size()]), size.x, rng.randi() % copies_x)
			var key := 10000 + roundi(x / 12.0)
			if used.has(key):
				continue
			used[key] = true
			var tex: Texture2D = UISkin.tex(MOSS_B[rng.randi() % MOSS_B.size()])
			if tex != null:
				var ts: Vector2 = tex.get_size() * 0.5
				draw_texture_rect(tex, Rect2(Vector2(x - ts.x * 0.5, size.y - BAND - ts.y + 3.0).round(), ts), false)
	# sides: 0–2 vertical pieces on side joints (tall panels only)
	if size.y >= 120.0 and not side_joints.is_empty():
		var copies_y := maxi(1, roundi((size.y - 2.0 * float(d.margin)) / natural))
		for i in rng.randi() % 3:
			var right: bool = rng.randf() < 0.5
			var joints: Array = d.right if right else d.left
			var y := map_joint(float(joints[rng.randi() % joints.size()]), size.y, rng.randi() % copies_y)
			var tex: Texture2D = UISkin.tex(MOSS_V[rng.randi() % MOSS_V.size()])
			if tex != null:
				var ts: Vector2 = tex.get_size() * 0.5
				var x: float = size.x - BAND - ts.x * 0.5 if right else BAND - ts.x * 0.5   # across the band's outer edge
				draw_texture_rect(tex, Rect2(Vector2(x, y - ts.y * 0.5).round(), ts), false)
