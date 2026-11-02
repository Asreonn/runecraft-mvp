extends Control
## Which grafts are working, shown at the tower that owns them (user, 2026-11-02: "group the triggers that come in
## the same short window and show, above the tower's rune, a small sign of the rune family that fired; no separate
## ring per trigger; on the target only the important results stay visible").
## Above each tower's rune: one small rune icon per donor family that triggered in the last LINGER seconds
## (combat.graft_recent), at most MAX icons plus "+N". A burst of triggers inside combat.GRAFT_GROUP_S is one pop.
## One Control draws every badge; it only redraws while a badge is alive.

const UISkin := preload("res://ui/skin.gd")
const S := preload("res://ui/style.gd")
const SIZE := 24.0          # icon px at rest
const GAP := 3.0
const MAX := 4
const LINGER := 1.6         # s of game time a family stays after its last trigger
const FADE := 0.6           # last part of LINGER fades out
const POP := 0.22           # s of the pop at the start of a burst

var game
var last_plates: Array = []  # what the last draw showed: {tid, rect, shown, extra} (tests / capture tools)
var _was_drawing := false
var _chip: StyleBox         # Penpot rcui / chip: the row reads as a sign, not as the 3D donor cubes orbiting the rune


func setup(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_chip = UISkin.box("chip", Vector4(-1, -1, -1, -1), Vector4(6, 3, 6, 3))


func _process(_dt: float) -> void:
	if game == null or game.combat == null:
		return
	size = get_viewport_rect().size                 # the HUD root has no size; draw over the whole view
	for tid in game.combat.graft_recent.keys():   # also drops sold towers' records
		var per: Dictionary = game.combat.graft_recent[tid]
		for rid in per.keys():
			if game.now - float(per[rid].t) > LINGER:
				per.erase(rid)
		if per.is_empty():
			game.combat.graft_recent.erase(tid)
	var live: bool = not game.combat.graft_recent.is_empty()
	if live or _was_drawing:
		queue_redraw()
	_was_drawing = live


## Families to show for one tower, oldest first (stable order: icons do not jump around), expired ones dropped.
func badges(tower_id: int) -> Array:
	var per: Dictionary = game.combat.graft_recent.get(tower_id, {})
	var out := []
	for rid in per.keys():
		var rec: Dictionary = per[rid]
		var age: float = game.now - float(rec.t)
		if age > LINGER or age < 0.0:
			per.erase(rid)
			continue
		out.append({"rune": rid, "grade": int(rec.g), "age": age, "pop": game.now - float(rec.pop)})
	if per.is_empty():
		game.combat.graft_recent.erase(tower_id)
	out.sort_custom(func(a, b): return a.rune < b.rune)
	return out


func _draw() -> void:
	if game == null or game.cam == null:
		return
	var vp := get_viewport_rect()
	var font := S.font("bold")
	last_plates.clear()
	for t in game.towers:
		if not is_instance_valid(t) or t == game.selected_tower:      # the selected tower shows its world menu instead
			continue
		var list := badges(int(t.tid))
		if list.is_empty():
			continue
		var at: Vector3 = t.global_position + Vector3(0, t.RUNE_Y + 1.15, 0)   # clear of the orbiting donor cubes
		if game.cam.is_position_behind(at):
			continue
		var c: Vector2 = game.cam.unproject_position(at)
		if not vp.grow(40).has_point(c):
			continue
		var n := mini(list.size(), MAX)
		var w := n * SIZE + (n - 1) * GAP + (22.0 if list.size() > MAX else 0.0)
		var x0 := c.x - w * 0.5
		var fade := 0.0
		for b in list.slice(0, n):
			fade = maxf(fade, clampf((LINGER - float(b.age)) / FADE, 0.0, 1.0))
		if _chip is StyleBoxTexture:
			(_chip as StyleBoxTexture).modulate_color = Color(1, 1, 1, 0.95 * fade)
		var plate := Rect2(x0 - 7, c.y - SIZE * 0.5 - 4, w + 14, SIZE + 8)
		draw_style_box(_chip, plate)
		last_plates.append({"tid": int(t.tid), "rect": plate, "shown": n, "extra": maxi(0, list.size() - MAX)})
		for i in n:
			var b: Dictionary = list[i]
			var a := clampf((LINGER - float(b.age)) / FADE, 0.0, 1.0)
			var k := clampf(float(b.pop) / POP, 0.0, 1.0)
			var sc := 1.0 + 0.45 * (1.0 - k) * (1.0 - k)          # quick swell, eases back
			var sz := SIZE * sc
			var ctr := Vector2(x0 + i * (SIZE + GAP) + SIZE * 0.5, c.y)
			draw_texture_rect(UISkin.tex("rune_%s_g%d" % [b.rune, clampi(int(b.grade), 1, 5)]),
				Rect2(ctr - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, a))
		if list.size() > MAX:
			draw_string_outline(font, Vector2(x0 + n * (SIZE + GAP), c.y + 5), "+%d" % (list.size() - MAX), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color("#100F14"))
			draw_string(font, Vector2(x0 + n * (SIZE + GAP), c.y + 5), "+%d" % (list.size() - MAX), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, S.TRIM_LIGHT)
