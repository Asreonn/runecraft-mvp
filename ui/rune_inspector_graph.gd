extends Control
## Read-only Rune Language recipe graph. Uses the craft layout without consulting the craft table state.
## Every RuneView item retains its canonical path and its own hit target, including filled-slot ability glyphs.
## Natural expanded coordinates are separated before fitting uniformly into the inspector at any panel size.

signal picked(item)
signal hovered(item)

const Layout := preload("res://ui/craft_graph_layout.gd")
const GraphDraw := preload("res://ui/craft_graph_draw.gd")
const Icon := preload("res://ui/rune_icon.gd")
const UISkin := preload("res://ui/skin.gd")
const V8 := preload("res://ui/style_v8.gd")
const S := preload("res://ui/style.gd")
const RU := preload("res://ui/rune_ui.gd")

var game
var compact := false             # Compatibility with the former tree; inspector always shows every depth.
var root_item = null
var selected = null
var hover_item = null
var graph_layout := {}
var _nodes: Array = []
var _edges: Array = []
var _by_uid := {}
var _rune_positions := {}
var _ability_positions := {}
var _dirty := true
var _zoom := 1.0
var _pan := Vector2.ZERO


func _init(g = null) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func set_item(it) -> void:
	root_item = it
	selected = it
	hover_item = null
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_dirty = true
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_dirty = true
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT and hover_item != null:
		hover_item = null
		hovered.emit(null)
		queue_redraw()


func _key(it: Dictionary) -> String:
	return str(it.path) + (":" + str(it.ability) if it.kind == "ability" else "")


## Layout donor IDs follow the stored graft order; RuneView paths follow sorted_kids.
## Resolve by source identity within each parent slot, then retain the canonical model path (never a rune name).
func _index_source(it: Dictionary, source_path: Array = []) -> void:
	for ab in it.kids:
		var raw: Array = it.node.grafts.get(ab.ability, [])
		var used := {}
		for child in ab.kids:
			for i in raw.size():
				if not used.has(i) and is_same(raw[i], child.node):
					used[i] = true
					var path := source_path + [ab.ability, i]
					_by_uid["/".join(path.map(func(x): return str(x)))] = child
					_index_source(child, path)
					break


func _layout() -> void:
	_dirty = false
	_nodes.clear()
	_edges.clear()
	_by_uid.clear()
	_rune_positions.clear()
	_ability_positions.clear()
	graph_layout.clear()
	if root_item == null or game == null:
		return
	var tree := Layout.extract_tree(game, root_item.node, {})
	# A picked root can be inspected directly; RuneView is authoritative about which abilities it exposes.
	var shown := {}
	for ab in root_item.kids:
		shown[str(ab.ability)] = ab
	tree.branches = tree.branches.filter(func(b): return shown.has(str(b.ability_id)))
	graph_layout = Layout.compute_layout(tree, size, true)
	_index_source(root_item)
	_rune_positions[str(root_item.path)] = {"c": graph_layout.center, "s": float(graph_layout.host_d), "half": float(graph_layout.host_d) * 0.5 + 17.0}
	for rs in graph_layout.root_slots:
		var ab: Dictionary = shown[str(rs.ability_id)]
		_ability_positions[_key(ab)] = rs.center
		if rs.primary != null and _by_uid.has(str(rs.primary.uid)):
			var it: Dictionary = _by_uid[str(rs.primary.uid)]
			_rune_positions[str(it.path)] = {"c": rs.center, "s": float(rs.size), "half": float(rs.collar_r) + 3.0}
	for nd in graph_layout.nodes:
		if _by_uid.has(str(nd.uid)):
			var it: Dictionary = _by_uid[str(nd.uid)]
			_rune_positions[str(it.path)] = {"c": nd.center, "s": float(nd.r) * 1.56, "half": float(nd.r) + 3.0}
	_add_rune(root_item, null)
	_separate()
	var content := _rect(_nodes[0])
	for n in _nodes:
		content = content.merge(_rect(n))
	var track_half := Vector2(float(graph_layout.slot_r) * float(graph_layout.x_aspect) + 12.0, float(graph_layout.slot_r) + 12.0)
	content = content.merge(Rect2(graph_layout.center - track_half, track_half * 2.0)).grow(12.0)
	_zoom = minf(1.0, minf(maxf(1.0, size.x - 8.0) / content.size.x, maxf(1.0, size.y - 8.0) / content.size.y))
	_pan = size * 0.5 - content.get_center() * _zoom


func _add_rune(it: Dictionary, parent) -> Dictionary:
	var fallback: Vector2 = graph_layout.center if parent == null else parent.c + Vector2(0, -110)
	var pos: Dictionary = _rune_positions.get(str(it.path), {"c": fallback, "s": 36.0, "half": 27.0})
	var n := {"item": it, "c": pos.c, "s": pos.s, "half": pos.half, "parent": parent}
	_nodes.append(n)
	if parent != null:
		_edges.append({"a": parent, "b": n})
	for ab in it.kids:
		var p: Vector2 = _ability_positions.get(_key(ab), n.c + Vector2(0, -80))
		if not ab.kids.is_empty():
			var target := Vector2.ZERO
			for d in ab.kids:
				target += _rune_positions.get(str(d.path), {"c": p}).c
			target /= float(ab.kids.size())
			p = (n.c + target) * 0.5
		var d := 54.0 if ab.kids.is_empty() else 28.0
		var a := {"item": ab, "c": p, "s": d, "half": d * 0.5 + (16.0 if ab.kids.is_empty() else 6.0), "parent": n}
		_nodes.append(a)
		_edges.append({"a": n, "b": a})
		for child in ab.kids:
			_add_rune(child, a)
	return n


## Separate complete stone footprints in unbounded space; fitting later preserves every clearance.
func _separate() -> void:
	for _pass in 192:
		var moved := false
		for i in _nodes.size():
			var a: Dictionary = _nodes[i]
			for j in range(i + 1, _nodes.size()):
				var b: Dictionary = _nodes[j]
				var delta: Vector2 = b.c - a.c
				var need: float = a.half + b.half + 6.0
				var px := need - absf(delta.x)
				var py := need - absf(delta.y)
				if px <= 0.0 or py <= 0.0:
					continue
				var push := Vector2(signf(delta.x) if absf(delta.x) > 0.01 else 1.0, 0) * (px + 0.1)
				if py < px:
					push = Vector2(0, signf(delta.y) if absf(delta.y) > 0.01 else -1.0) * (py + 0.1)
				if i == 0:
					b.c += push
				else:
					a.c -= push * 0.5
					b.c += push * 0.5
				moved = true
		if not moved:
			break

	# Pathological fans can outlive the relaxation budget. Keep all items, with a deterministic clear lane.
	for i in range(1, _nodes.size()):
		var n: Dictionary = _nodes[i]
		for j in i:
			if _rect(n).grow(1.0).intersects(_rect(_nodes[j]).grow(1.0)):
				var right := float(_nodes[0].c.x) + float(_nodes[0].half)
				for k in i:
					right = maxf(right, float(_nodes[k].c.x) + float(_nodes[k].half))
				n.c.x = right + float(n.half) + 6.0
				break


func _rect(n: Dictionary) -> Rect2:
	return Rect2(n.c - Vector2.ONE * float(n.half), Vector2.ONE * float(n.half) * 2.0)


func _screen_rect(n: Dictionary) -> Rect2:
	var r := _rect(n)
	return Rect2(_pan + r.position * _zoom, r.size * _zoom)


func _hit(p: Vector2):
	if _dirty:
		_layout()
	for n in _nodes:
		if _screen_rect(n).has_point(p):
			return n.item
	return null


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var it = _hit(ev.position)
		if not is_same(it, hover_item):
			hover_item = it
			hovered.emit(it)
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if it != null else Control.CURSOR_ARROW
			queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var it = _hit(ev.position)
		if it != null:
			selected = it
			picked.emit(it)
			queue_redraw()
			accept_event()


func _family(it: Dictionary) -> Color:
	return S.FAMILY_TINT.get(str(it.rune), Color(game.rune_colors(it.rune).glow))


func _draw() -> void:
	if _dirty:
		_layout()
	if _nodes.is_empty():
		return
	draw_set_transform(_pan, 0.0, Vector2.ONE * _zoom)
	# Reuse the approved Penpot ritual track, behind the family-colored spokes.
	var r := float(graph_layout.slot_r) + 10.0
	var c: Vector2 = graph_layout.center
	var xa := float(graph_layout.x_aspect)
	draw_texture_rect(UISkin.tex("craft_circle"), Rect2(c - Vector2(r * xa, r), Vector2(r * xa, r) * 2.0), false, Color(1, 1, 1, 0.68))
	for edge in _edges:
		var a: Dictionary = edge.a
		var b: Dictionary = edge.b
		var dir: Vector2 = (b.c - a.c).normalized()
		var start: Vector2 = a.c + dir * float(a.half)
		var end: Vector2 = b.c - dir * float(b.half)
		var mid := (start + end) * 0.5
		var ctrl := mid.lerp((a.c + c) * 0.5, 0.12)
		GraphDraw.draw_curve(self, start, ctrl, end, Color("#141520"), 6.0, _family(b.item), 2.0, 12)
	for n in _nodes:
		_draw_node(n)
	draw_set_transform(Vector2.ZERO)


func _draw_node(n: Dictionary) -> void:
	var it: Dictionary = n.item
	var r := Rect2(n.c - Vector2.ONE * float(n.s) * 0.5, Vector2.ONE * float(n.s))
	var collar := _rect(n).grow(-3.0)
	var locked: bool = it.state == "locked"
	RU.draw_oct_poly(self, collar.grow(2.0), collar.size.x * Icon.OUTER_CHAMFER, Color("#141520"))
	RU.draw_oct_poly(self, collar, collar.size.x * Icon.OUTER_CHAMFER, RU.FIELD_ALT if locked else RU.FIELD_LIT)
	var rim: Color = Icon.grade_bevel_color(int(it.grade)) if it.kind == "rune" else Color("#464C64", 0.50)
	var active: bool = is_same(it, selected) or is_same(it, hover_item)
	if active:
		rim = RU.GOLD if is_same(it, selected) else RU.RUNE
	RU.draw_oct_poly(self, collar.grow(-1.5), collar.size.x * Icon.OUTER_CHAMFER, Color.TRANSPARENT, rim, 2.2 if active else 1.4)
	# QA polish (22 Kas): hovered node lifts like the craft table, inactive ("off") nodes read dimmed.
	var hov := 1.0 if is_same(it, hover_item) else 0.0
	var off: bool = str(it.get("state", "")) == "off"
	if it.kind == "rune":
		Icon.draw_rune_socket(self, r, it.node, off, hov, Icon.HOST_ICON_RATIO if it.depth == 0 else Icon.RUNE_ICON_RATIO, true)
	else:
		GraphDraw.draw_ability_socket(self, r, V8.tex("icon_ab_" + str(it.ability)), _family(it) if not off else Color(_family(it), 0.45), locked, is_same(it, selected), hov)


func all_items() -> Array:
	if _dirty:
		_layout()
	return _nodes.map(func(n): return n.item)


func node_center(it) -> Vector2:
	if _dirty:
		_layout()
	for n in _nodes:
		if is_same(it, n.item):
			return get_global_transform_with_canvas() * (_pan + n.c * _zoom)
	return Vector2(-1, -1)


func overlaps() -> int:
	if _dirty:
		_layout()
	var total := 0
	for i in _nodes.size():
		for j in range(i + 1, _nodes.size()):
			if _screen_rect(_nodes[i]).intersects(_screen_rect(_nodes[j])):
				total += 1
	return total


func out_of_bounds() -> int:
	if _dirty:
		_layout()
	var total := 0
	for n in _nodes:
		if not Rect2(Vector2.ZERO, size).encloses(_screen_rect(n)):
			total += 1
	return total
