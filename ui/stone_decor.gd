extends Control
## Seeded stone decals laid over a surface, never tiled (user, 2026-11-04): cracks on the brick buttons ("add varied
## cracks to the buttons, like the moss") and moss along the edges of big panels ("the big right panel only has two
## moss tufts"). Penpot sprites rcui / crack13_a..d and moss13_*; positions come from a seed, so every button and panel
## breaks / grows differently and nothing repeats as a pattern. Purely visual: ignores the mouse.
const UISkin := preload("res://ui/skin.gd")
const CRACKS := ["crack13_a", "crack13_b", "crack13_c", "crack13_d"]

var mode := "cracks"        # "cracks" (buttons) | "moss" (big panels)
var seed_value := 0
var inset := Vector4(6, 6, 6, 8)   # keep decals on the stone (left, top, right, bottom)


static func attach(host: Control, kind: String, key: String) -> Control:
	var decor: Control = host.get_node_or_null("StoneDecor")
	if decor == null:
		decor = load("res://ui/stone_decor.gd").new()
		decor.name = "StoneDecor"
		host.add_child(decor)
	decor.mode = kind
	decor.seed_value = abs(hash(key))
	decor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	decor.queue_redraw()
	return decor


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if mode == "cracks":
		_cracks(rng)
	else:
		_moss(rng)


## 1–2 hairline cracks near the button's ends (the middle carries the label).
func _cracks(rng: RandomNumberGenerator) -> void:
	if size.x < 30.0 or size.y < 20.0:
		return
	var n := 1 + rng.randi() % 2
	for i in n:
		var tex: Texture2D = UISkin.tex(CRACKS[rng.randi() % CRACKS.size()])
		if tex == null:
			continue
		var s: Vector2 = tex.get_size() * 0.5            # 2x exports
		var left: bool = (i == 0) == (rng.randf() < 0.5)
		var x: float = inset.x + rng.randf() * maxf(1.0, size.x * 0.22) if left else size.x - inset.z - s.x - rng.randf() * maxf(1.0, size.x * 0.22)
		var y: float = inset.y if rng.randf() < 0.6 else size.y - inset.w - s.y
		draw_texture_rect(tex, Rect2(Vector2(x, y).round(), s), false, Color(1, 1, 1, 0.85))


## Moss tufts along the top band (every 110–220 px), a clump on one side, grass on the bottom band.
func _moss(rng: RandomNumberGenerator) -> void:
	var tufts := ["moss13_tuft_s", "moss13_tuft_l"]
	var x := 30.0 + rng.randf() * 60.0
	while x < size.x - 60.0:
		var tex: Texture2D = UISkin.tex(tufts[rng.randi() % 2])
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2(x, -4.0).round(), tex.get_size() * 0.5), false)
		x += 110.0 + rng.randf() * 110.0
	var clump: Texture2D = UISkin.tex("moss13_clump")
	if clump != null and size.y > 160.0:
		var cs: Vector2 = clump.get_size() * 0.5
		var right: bool = rng.randf() < 0.5
		var cy := 60.0 + rng.randf() * maxf(1.0, size.y - 160.0)
		draw_texture_rect(clump, Rect2(Vector2(size.x - cs.x - 1.0 if right else 1.0, cy).round(), cs), false)
	var grass: Texture2D = UISkin.tex("moss13_grass")
	if grass != null:
		var gs: Vector2 = grass.get_size() * 0.5
		var gx := 40.0 + rng.randf() * maxf(1.0, size.x - 80.0 - gs.x)
		draw_texture_rect(grass, Rect2(Vector2(gx, size.y - gs.y - 2.0).round(), gs), false)
