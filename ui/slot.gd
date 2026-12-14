extends Control

const AudioDirector := preload("res://scripts/audio/audio_director.gd")
## A rune slot: square well + rune icon on its grade (rarity) light. Drag source and drop target via callbacks.
## kind: "inv" | "base" | "graft" | "pending" | "output" | "socket" | "shop"

const Motion := preload("res://ui/ui_motion.gd")
const Fx := preload("res://ui/ui_fx.gd")
const Prim := preload("res://ui/ui_primitives.gd")

const W := preload("res://ui/widgets.gd")
const S := preload("res://ui/style.gd")
const Icon := preload("res://ui/rune_icon.gd")
const RelicSocket := preload("res://ui/relic_socket.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")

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
var invalid_flash := 0.0
var bad_t := 0.0                   # 0..1 "the hovered drag cannot land here" (incompatible / locked)
var no_effect: bool = false:
	set(value):
		if no_effect != value:
			no_effect = value
			queue_redraw()
var glyph: Texture2D = null           # an icon drawn instead of the rune (ability choices on the graft ring)
var glyph_tint := Color.WHITE
## Relic belt (2026-11-27): a glyph slot with a rarity draws the rarity-ringed frame and lit well (same as the
## reward cards' sockets) instead of the plain armory well, so a relic's tier reads at a glance.
var rarity := ""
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
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(hover or get_viewport().gui_is_dragging())


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN or what == NOTIFICATION_DRAG_END:
		set_process(true)
		if what == NOTIFICATION_DRAG_END and hover and not get_viewport().gui_is_drag_successful():
			_invalid_drop()


func _tip(on: bool) -> void:
	if on and (conceal or bool(get_meta("reward_pending", false))):
		return
	if game and game.hud:
		if on and node is Dictionary and node.has("tower"):
			game.hud.tips.show_body_tip(node, self)
		elif on and tooltip_fn.is_valid():
			game.hud.show_tip(tooltip_fn.call(), self)
		elif not on:
			game.hud.hide_tip(self)


func _process(_dt: float) -> void:
	var dt := preload("res://ui/ui_motion.gd").real_delta(self)
	var motion_dt := 1.0 if Motion.reduced_motion else dt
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
		bad_t = move_toward(bad_t, bad_target, motion_dt * 10.0)
		changed = true
	if absf(hover_t - target) > 0.01:
		hover_t = move_toward(hover_t, target, motion_dt * 9.0)
		changed = true
	if absf(drop_t - dt_target) > 0.01:
		drop_t = move_toward(drop_t, dt_target, motion_dt * 8.0)
		changed = true
	if drop_t > 0.01 or bad_t > 0.01:
		pulse += dt
		changed = true
	if changed:
		queue_redraw()
	elif not dragging:
		if has_meta(&"ui_frame_usec"):
			remove_meta(&"ui_frame_usec")
		set_process(false)


## Socket art uses the Rune Language (Rün Dili) octagonal Penpot exports mapped pixel-exact via Icon.slot_tex_rect().
func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var r := Rect2(Vector2.ZERO, size.round())
	var tex_r := Icon.slot_tex_rect(r)
	var well := Icon.slot_well_rect(r)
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
	if bad_t > 0.05 or invalid_flash > 0.01 or no_effect:
		st = "invalid"
	if drop_t > 0.01 or bad_t > 0.01:
		var a := maxf(drop_t, bad_t) * (0.7 if Motion.reduced_motion else (0.55 + 0.25 * sin(pulse * 6.0)))
		RU.draw_soft_glow(self, r.get_center(), r.size * 0.72, Color("#F06A5A") if bad_t > drop_t else Color("#7FE3F0"), a)
	if node != null and not conceal:
		# Unified 5-layer grade-driven slot rendering for both Rune and Tower items (outer frame + bevel + body + icon + beads)
		Icon.draw(self, well, node, game, dim, hover_t, func() -> void: _overlay_state(st, r), r)
	elif kind == "artifact" and bool(get_meta("cursed", false)):
		RelicSocket.draw_cursed(self, r, hover_t)
	elif glyph != null:
		if rarity != "" and not locked:
			# relic: hexagonal rarity socket (ui/relic_socket.gd), icon filling its well — towers keep the octagon
			var rw: Rect2 = RelicSocket.draw_socket(self, r, rarity, false, hover_t)
			RelicSocket.draw_icon(self, rw, glyph, glyph_tint.lerp(Color.WHITE, 0.15 * hover_t))
			if stack_existing > 0:
				W.badge(self, "%d" % stack_existing, Vector2(size.x - 1, 1), "badge8")
			return                                   # hover lifts the well light; the octagon state rim would not fit
		draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), tex_r, false)
		var gs := well.size.x * (0.52 if locked else 0.62)
		var gr := Rect2(well.get_center() - Vector2(gs, gs) * 0.5, Vector2(gs, gs))
		if locked:
			draw_texture_rect(glyph, gr, false, Color(S.TEXT_MUTED, 0.45))
		else:
			draw_texture_rect(glyph, gr, false, glyph_tint.lerp(Color.WHITE, 0.15 * hover_t))
			_overlay_state(st, r)
	elif kind == "artifact":
		# relic belt: empty / locked sockets keep the relic hexagon (final polish 2026-11-27)
		RelicSocket.draw_empty(self, r, locked, hover_t, UISkin.tex("icon_lock") if locked else null)
	elif kind == "armory":                             # tower places are the factory octagon (user 13 Dec 2026)
		var oct := Icon.tower_slot_tex("locked" if locked else "default", tex_r.size.x * 0.8)
		var os := oct.get_size() if oct != null else Vector2.ZERO
		if oct != null:
			draw_texture_rect(oct, Rect2((r.get_center() - os * 0.5).round(), os), false)
		if not locked:
			_overlay_state(st, r)
	elif locked:
		draw_texture_rect(UISkin.tex("rune/slot__locked"), tex_r, false, Color("#9C9EA8"))
	else:
		draw_texture_rect(UISkin.tex("rune/slot__armory__empty"), tex_r, false, Color("#8E94A6"))
		_overlay_state(st, r)
		if hint != "":
			var f := S.font("medium")
			var fs := 22 if hint.length() <= 1 else 12
			var ts := f.get_string_size(hint, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			draw_string(f, Vector2(roundf((size.x - ts.x) * 0.5), roundf(size.y * 0.5 + fs * 0.35)), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#7FE3F0", 0.85) if hint == "+" else Color(S.TEXT_MUTED, 0.8 + 0.2 * drop_t))
	if stack_pending > 0:
		W.badge(self, "+%d" % stack_pending, Vector2(size.x - 1, size.y - 16), "badge8")
	if stack_existing > 0:
		W.badge(self, "%d" % stack_existing, Vector2(size.x - 1, 1), "badge8")


func _overlay_state(st: String, r: Rect2) -> void:
	var col := Color(0, 0, 0, 0)
	var lw := 2.0
	if st == "selected":
		# Crisp warm-ivory outer rim + dark contrast groove keeps selected slots unmistakable even on G5 gold
		col = Color("#FFF7D6")
		lw = 2.5
	elif st == "drop":
		col = Color("#7FE3F0")
		lw = 2.2
	elif st == "invalid":
		col = Color("#F06A5A")
		lw = 2.2
	elif st == "hover":
		col = Color("#7FE3F0", 0.84)
		lw = 2.0
	if col.a <= 0.01:
		return
	var rr := r.grow(-0.5 if st == "selected" else -1.0)
	var c := minf(rr.size.x, rr.size.y) * Icon.OUTER_CHAMFER
	var pts := PackedVector2Array([
		Vector2(rr.position.x + c, rr.position.y), Vector2(rr.end.x - c, rr.position.y),
		Vector2(rr.end.x, rr.position.y + c), Vector2(rr.end.x, rr.end.y - c),
		Vector2(rr.end.x - c, rr.end.y), Vector2(rr.position.x + c, rr.end.y),
		Vector2(rr.position.x, rr.end.y - c), Vector2(rr.position.x, rr.position.y + c),
		Vector2(rr.position.x + c, rr.position.y)])
	if st == "selected":
		draw_polyline(pts, Color("#10111A", 0.90), lw + 2.0, true)
	draw_polyline(pts, col, lw, true)


func _gui_input(ev: InputEvent) -> void:
	if conceal or bool(get_meta("reward_pending", false)):
		return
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
		if node.has("tower"):
			_tip(true)
			accept_event()
			return
		game.hud.inspect(node, {"kind": "tower", "tower": game.selected_tower} if kind == "socket" else {})   # right-click: full tree
		accept_event()


func _get_drag_data(_p: Vector2) -> Variant:
	_table_click = false
	if node == null or conceal or bool(get_meta("reward_pending", false)) or kind in ["shop", "pick", "artifact"]:
		return null
	if game.has_method("guide_gate") and not game.guide_gate("drag_body" if kind == "armory" else "drag_rune"):
		return null
	if kind == "armory" and game.selected_body >= 0:
		game.selected_body = -1
		game.changed.emit()
	var prev := Control.new()
	prev.scale = Vector2.ONE * game.hud.ui_scale_factor
	prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.name = "DragPreviewArt"
	holder.set_script(load("res://ui/drag_preview.gd"))
	holder.game = game
	holder.node = node
	holder.size = Vector2(60, 60)
	holder.position = Vector2(-30, -30)
	prev.add_child(holder)
	set_drag_preview(prev)
	game.hud.on_drag_start(kind)
	AudioDirector.emit_at(self, "ui.drag_pick")
	return {"src": kind, "idx": index, "node": node, "from": self}


func _can_drop_data(_p: Vector2, data: Variant) -> bool:
	if conceal or bool(get_meta("reward_pending", false)):
		return false
	var ok: bool = data is Dictionary and data.has("src") and can_drop.is_valid() and can_drop.call(data)
	if game and game.hud and data is Dictionary and data.get("from") != self:
		var t := ""
		var cost := 0
		var currency := ""
		var hint_ok := ok
		if drop_hint.is_valid():
			var res: Variant = drop_hint.call(data)
			if res is Dictionary:
				t = str(res.get("text", ""))
				cost = int(res.get("cost", 0))
				currency = str(res.get("currency", ""))
				if res.has("ok"):
					hint_ok = bool(res.ok)
			else:
				t = str(res)
		game.hud.set_drag_hint(self, t, hint_ok, cost, currency)
	return ok


func _invalid_drop() -> void:
	Prim.nudge_invalid(self)
	Motion.stop(self, "invalid_flash_tw")
	invalid_flash = 1.0
	queue_redraw()
	var tw := create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	set_meta("invalid_flash_tw", tw)
	tw.tween_interval(Motion.CLOSE)
	tw.tween_method(func(value: float): invalid_flash = value; queue_redraw(), 1.0, 0.0, Motion.duration(Motion.CLOSE))


func _drop_data(_p: Vector2, data: Variant) -> void:
	if not _can_drop_data(_p, data) or not on_drop.is_valid():
		_invalid_drop()
		return
	on_drop.call(data)
	AudioDirector.emit_at(self, "ui.drag_drop")
	Fx.pop(self, 0.08)
	Fx.land(self, size * 0.5, Color("#7FE3F0"), size.x * 0.85)
