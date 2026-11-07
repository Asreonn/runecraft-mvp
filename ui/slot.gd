extends Control
## A rune slot: square well + rune icon on its grade (rarity) light. Drag source and drop target via callbacks.
## kind: "inv" | "base" | "graft" | "pending" | "output" | "socket" | "shop"

const W := preload("res://ui/widgets.gd")
const S := preload("res://ui/style.gd")
const Icon := preload("res://ui/rune_icon.gd")
const UISkin := preload("res://ui/skin.gd")

var game
var kind := "inv"
var index: Variant = -1
var node = null
var selected := false
var _table_click := false
var _table_double := false
var hover := false
var hint: String = "":
	set(value):
		if hint != value:
			hint = value
			queue_redraw()
var dim: bool = false:
	set(value):
		if dim != value:
			dim = value
			queue_redraw()
var on_click: Callable
var on_drop: Callable              # func(data) -> void
var can_drop: Callable             # func(data) -> bool
var tooltip_fn: Callable           # func() -> String
var stack_existing: int = 0:
	set(value):
		if stack_existing != value:
			stack_existing = value
			queue_redraw()
var stack_pending: int = 0:
	set(value):
		if stack_pending != value:
			stack_pending = value
			queue_redraw()
var hover_t := 0.0
var drop_t := 0.0                  # 0..1 "can accept the current drag" glow
var drop_hint: Callable            # func(data) -> String shown next to the dragged rune
var pulse := 0.0
var bad_t := 0.0                   # 0..1 "the hovered drag cannot land here" (incompatible / locked)
var no_effect: bool = false:
	set(value):
		if no_effect != value:
			no_effect = value
			queue_redraw()
var glyph: Texture2D = null           # an icon drawn instead of the rune (ability choices on the graft ring)
var glyph_tint := Color.WHITE
var locked: bool = false:
	set(value):
		if locked != value:
			locked = value
			queue_redraw()
var conceal: bool = false:           # an arriving item is still in flight (craft ritual): keep the well empty
	set(value):
		if conceal != value:
			conceal = value
			queue_redraw()


func _init(g, k: String, i: Variant = -1, sz := Vector2(58, 58)) -> void:
	game = g
	kind = k
	index = i
	custom_minimum_size = sz
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): hover = true; set_process(true); _tip(true))
	mouse_exited.connect(func():
		hover = false
		set_process(true)
		_tip(false)
		if game and game.hud:
			game.hud.clear_drag_hint(self))


var _content_version := -1


func set_node(n, sel := false) -> void:
	var changed: bool = not is_same(n, node)
	var version: int = game.store.inventory_version + game.store.craft_version + game.store.armory_version if game and game.store else 0
	var content_changed: bool = _content_version != version
	if not changed and selected == sel and not content_changed:
		return
	_content_version = version
	node = n
	selected = sel
	queue_redraw()
	# the open tooltip follows the slot's content (e.g. right after a drop onto the hovered slot)
	if (changed or content_changed) and game and game.hud and game.hud.tip_owner == self and tooltip_fn.is_valid():
		game.hud.show_tip(tooltip_fn.call(), self)


func _ready() -> void:
	set_process(hover or get_viewport().gui_is_dragging())


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END:
		set_process(true)


func _tip(on: bool) -> void:
	if game and game.hud:
		if on and tooltip_fn.is_valid():
			game.hud.show_tip(tooltip_fn.call(), self)
		elif not on:
			game.hud.hide_tip(self)


func _process(dt: float) -> void:
	var target := 1.0 if hover else 0.0
	var vp := get_viewport()
	var dragging := vp.gui_is_dragging()
	var dt_target := 0.0
	if dragging and kind != "shop" and can_drop.is_valid():
		var d = vp.gui_get_drag_data()
		if d is Dictionary and d.get("from") != self and can_drop.call(d):
			dt_target = 1.0
	var bad_target := 0.0
	if dragging and hover and dt_target == 0.0 and kind != "shop":
		var d2 = vp.gui_get_drag_data()
		if d2 is Dictionary and d2.get("from") != self:
			bad_target = 1.0
	if dragging:
		target = 0.0 if dt_target == 0.0 else target
	var changed := false
	if absf(bad_t - bad_target) > 0.01:
		bad_t = move_toward(bad_t, bad_target, dt * 10.0)
		changed = true
	if absf(hover_t - target) > 0.01:
		hover_t = move_toward(hover_t, target, dt * 9.0)
		changed = true
	if absf(drop_t - dt_target) > 0.01:
		drop_t = move_toward(drop_t, dt_target, dt * 8.0)
		changed = true
	if drop_t > 0.01 or bad_t > 0.01:
		pulse += dt
		changed = true
	if changed:
		queue_redraw()
	elif not dragging:
		set_process(false)


## Socket art is the Penpot export for the current state (slot5_normal / hover / selected / drop / invalid / output /
## pending / locked): square wells with one rim colour per state — nothing round behind the rune.
func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var r := Rect2(Vector2.ZERO, size.round())
	var st := "normal"
	if hover_t > 0.5:
		st = "hover"
	if selected:
		st = "selected"
	if kind in ["pending"]:
		st = "pending"
	if locked:
		st = "locked"
	if kind == "output" and node != null:
		st = "output"
	if drop_t > 0.05:
		st = "drop"
	if bad_t > 0.05 or no_effect:
		st = "invalid"
	# square slots (user, 2026-11-03: "it put diamonds everywhere, the earlier squares were good")
	if drop_t > 0.01 or bad_t > 0.01:          # square rune light around a slot that can (or cannot) take the drag
		var a := maxf(drop_t, bad_t) * (0.55 + 0.25 * sin(pulse * 6.0))
		draw_texture_rect(UISkin.tex("slot5_glow_bad" if bad_t > drop_t else "slot5_glow"), r.grow(r.size.x * 0.25), false, Color(1, 1, 1, a))
	# slot15 layers (user, 2026-11-05): background (full cell) → grade light (full cell, under the rim) → icon →
	# frame (same outer size, centre empty) on top.
	draw_texture_rect(UISkin.tex("slot15_bg"), r, false)
	var well := r.grow(-r.size.x * 5.0 / 64.0)
	var framed := false
	if glyph != null:
		var gs := size.x * 0.56
		var gr := Rect2(r.get_center() - Vector2(gs, gs) * 0.5, Vector2(gs, gs))
		draw_texture_rect(glyph, gr, false, Color(S.TEXT_MUTED, 0.6) if locked else glyph_tint.lerp(Color.WHITE, 0.15 * hover_t))
		if locked:
			var ls := minf(14.0, size.x * 0.3)
			draw_texture_rect(UISkin.tex("icon_lock"), Rect2(r.end - Vector2(ls + 3.0, ls + 3.0), Vector2(ls, ls)), false, Color(1, 1, 1, 0.7))
	elif node != null and not conceal:
		# the frame is a separate top layer: the grade light / icon stay behind it, never over the rim (user, 2026-11-04);
		# graft marks and the tier numeral still sit above the frame
		Icon.draw(self, well, node, game, dim, hover_t, func() -> void: _frame(st, r), r)
		framed = true
	elif locked:
		var ls := minf(22.0, size.x * 0.4)
		draw_texture_rect(UISkin.tex("icon_lock"), Rect2(r.get_center() - Vector2(ls, ls) * 0.5, Vector2(ls, ls)), false, Color(1, 1, 1, 0.55))
	elif hint != "":
		var f := S.font("medium")
		var fs := 22 if hint.length() <= 1 else 12
		var ts := f.get_string_size(hint, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(f, Vector2(roundf((size.x - ts.x) * 0.5), roundf(size.y * 0.5 + fs * 0.35)), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(S.TEXT_MUTED, 0.8 + 0.2 * drop_t))
	if not framed:
		_frame(st, r)
	if stack_pending > 0:
		W.badge(self, "+%d" % stack_pending, Vector2(size.x - 1, size.y - 16), "badge8")
	if stack_existing > 0:
		W.badge(self, "%d" % stack_existing, Vector2(size.x - 1, 1), "badge8")


static var _boxes: Dictionary = {}

## The frame is exported at the cell's full size (128 board, 2x of 64), so it is stretched as one picture into the cell:
## a nine-slice with 12 px margins drew the 15 px band about twice as thick and covered the icon's grade bead (AV10).
func _frame(st: String, r: Rect2) -> void:
	draw_texture_rect(UISkin.tex("slot15_frame_" + st), r, false)


func _box(st: String) -> StyleBox:
	if not _boxes.has(st):
		_boxes[st] = UISkin.box("slot5_" + st, Vector4(12, 12, 12, 12))
	return _boxes[st]




func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if kind in ["base", "pending", "graft"] and node != null:
			_table_click = true
			_table_double = ev.double_click
			accept_event()
		elif on_click.is_valid():
			on_click.call(ev.double_click)
			accept_event()
	elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _table_click:
		_table_click = false
		if on_click.is_valid():
			on_click.call(_table_double)
		accept_event()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and node != null:
		if node.has("passive") or node.has("tower"):
			_tip(true)
			accept_event()
			return
		game.hud.inspect(node, {"kind": "tower", "tower": game.selected_tower} if kind == "socket" else {})   # right-click: full tree
		accept_event()


func _get_drag_data(_p: Vector2) -> Variant:
	_table_click = false
	if node == null or kind in ["shop", "pick", "artifact"]:
		return null
	if kind == "armory" and game.selected_body >= 0:
		game.selected_body = -1
		game.changed.emit()
	var prev := Control.new()
	prev.scale = Vector2.ONE * game.hud.ui_scale_factor
	prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.set_script(load("res://ui/drag_preview.gd"))
	holder.game = game
	holder.node = node
	holder.size = Vector2(60, 60)
	holder.position = Vector2(-30, -30)
	prev.add_child(holder)
	set_drag_preview(prev)
	game.hud.on_drag_start(kind)
	return {"src": kind, "idx": index, "node": node, "from": self, "tower": game.selected_tower if kind == "passive" else null}


func _can_drop_data(_p: Vector2, data: Variant) -> bool:
	var ok: bool = data is Dictionary and data.has("src") and can_drop.is_valid() and can_drop.call(data)
	if game and game.hud and data is Dictionary and data.get("from") != self:
		var t := ""
		if drop_hint.is_valid():
			t = drop_hint.call(data)
		game.hud.set_drag_hint(self, t, ok)
	return ok


func _drop_data(_p: Vector2, data: Variant) -> void:
	if on_drop.is_valid():
		on_drop.call(data)
