extends Control
## Run v3 unified loading & map-transition screen (D10 / H21 / K38).
## One single instance across menu -> game and map -> map transitions (lives on a top-level CanvasLayer
## under SceneTree.root so it survives scene changes without flashing a second screen).
## Never freezes: runs with PROCESS_MODE_ALWAYS, pulses silhouette & crest every frame, and advances its
## stone groove progress bar across >= 4 concrete steps. No tips, no flavour/helper lines.

const T := preload("res://ui/i18n.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const Tokens := preload("res://ui/tokens.gd")
const LAYER_NAME := "V3TransitionLayer"

const BG := Color("#0f1115")
const ROAD := Color("#c9b27a")
const CASTLE := Color("#e8c46a")
const CAMP := Color("#d9534f")
const ELEMENT := Color("#8fd8ff")
const TEXT := Color("#f1ebdd")
const DIM := Color("#9e988c")

var _title := ""
var _seal := ""
var _stage := ""
var _map: Dictionary = {}
var _progress := 0.0
var _shown := 0.0
var _reveal := 0.0
var _pulse_t := 0.0
var _closing := false
var _steps_seen: Array[float] = []


static func current_root(tree: SceneTree):
	if tree == null or tree.root == null:
		return null
	var layer := tree.root.get_node_or_null(LAYER_NAME)
	return layer.get_node_or_null("V3Transition") if layer != null else null


static func open_root(tree: SceneTree, map_index: int = 1, seal: Dictionary = {}, biome: Dictionary = {}):
	if tree == null or tree.root == null:
		return null
	if "--script" in OS.get_cmdline_args() and OS.get_environment("RC_FORCE_LOADING") != "1":
		return null
	var layer := tree.root.get_node_or_null(LAYER_NAME) as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = LAYER_NAME
		layer.layer = 200
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child(layer)
	var view = layer.get_node_or_null("V3Transition")
	if view == null:
		view = load("res://ui/v3_transition.gd").new()
		view.name = "V3Transition"
		view.process_mode = Node.PROCESS_MODE_ALWAYS
		layer.add_child(view)
	view.open(map_index, seal, biome)
	return view


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func open(map_index: int, seal: Dictionary = {}, biome: Dictionary = {}) -> void:
	_closing = false
	modulate.a = 1.0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	if get_parent() != null:
		get_parent().move_child(self, -1)
	mouse_filter = Control.MOUSE_FILTER_STOP
	update_header(map_index, seal, biome)
	_map = {}
	_progress = 0.08
	_shown = 0.0
	_reveal = 0.0
	_pulse_t = 0.0
	_steps_seen = [0.08]
	_stage = T.t("v3_loading_stage_gen") if T.has("v3_loading_stage_gen") else T.t("loading")
	visible = true
	queue_redraw()


func update_header(map_index: int, seal: Dictionary = {}, biome: Dictionary = {}) -> void:
	_title = T.t("v3_loading_title", {"n": maxi(1, map_index), "total": RunV3.map_count()})
	var lang := T.lang if T.lang in ["tr", "en"] else "tr"
	var bname := str(biome.get("name_" + lang, biome.get("name_en", "")))
	if bname != "":
		_title += "  ·  " + bname
	_seal = _seal_caption(seal)
	queue_redraw()


static func _seal_caption(seal: Dictionary) -> String:
	if seal.is_empty():
		return ""
	var mods_raw: Array = seal.get("mods", [])
	var t_add := int(seal.get("tier_add", 0))
	if mods_raw.is_empty() and t_add == 0:
		return T.t("v3_seal_plain")
	var head := T.t("v3_seal_name_t%d" % clampi(t_add, 0, 2)) if T.has("v3_seal_name_t%d" % clampi(t_add, 0, 2)) else T.t("v3_seal_plain")
	var mods: Array[String] = []
	for id in mods_raw:
		var k := "v3_seal_" + str(id)
		if T.has(k):
			mods.append(T.t(k))
	return head if mods.is_empty() else ("%s  ·  %s" % [head, " · ".join(mods)])


func set_map(m: Dictionary) -> void:
	_map = m
	_reveal = 0.0
	queue_redraw()


func set_stage(stage_text: String) -> void:
	_stage = stage_text
	queue_redraw()


func set_progress(f: float, stage_text := "") -> void:
	var next_p := clampf(f, 0.0, 1.0)
	if next_p > _progress + 0.01:
		_steps_seen.append(next_p)
	_progress = maxf(_progress, next_p)
	if stage_text != "":
		_stage = stage_text
	queue_redraw()


func step_count() -> int:
	return _steps_seen.size()


func close() -> void:
	_closing = false
	visible = false
	modulate.a = 1.0
	_map = {}


func finish() -> void:
	if _closing or not visible:
		return
	_closing = true
	_progress = 1.0
	_shown = 1.0
	queue_redraw()
	var tw := create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 0.0, 0.30)
	tw.tween_callback(func():
		close())


func _process(dt: float) -> void:
	if not visible:
		return
	var rdt := clampf(dt, 0.0, 0.1)
	_pulse_t += rdt
	_shown = lerpf(_shown, _progress, clampf(rdt * 7.0, 0.0, 1.0))
	if not _map.is_empty():
		_reveal = minf(1.0, _reveal + rdt / 0.55)
	queue_redraw()


func _draw() -> void:
	var sz := size
	if sz.x <= 1.0 or sz.y <= 1.0:
		sz = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), BG)
	var head_font: Font = Tokens.font("panel_title")
	var body_font: Font = Tokens.font("body_strong")
	var tw := head_font.get_string_size(_title, HORIZONTAL_ALIGNMENT_CENTER, -1, 36).x
	draw_string(head_font, Vector2((sz.x - tw) * 0.5, sz.y * 0.15), _title, HORIZONTAL_ALIGNMENT_CENTER, -1, 36, TEXT)
	if _seal != "":
		var sw := body_font.get_string_size(_seal, HORIZONTAL_ALIGNMENT_CENTER, -1, 18).x
		draw_string(body_font, Vector2((sz.x - sw) * 0.5, sz.y * 0.15 + 36.0), _seal, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, DIM)
	var sil_rect := Rect2(sz.x * 0.2, sz.y * 0.25, sz.x * 0.6, sz.y * 0.48)
	if not _map.is_empty():
		_draw_silhouette(sil_rect)
	else:
		_draw_waiting_crest(sil_rect.get_center())
	# Stone groove progress bar
	var bar := Rect2(sz.x * 0.28, sz.y * 0.81, sz.x * 0.44, 14.0)
	draw_rect(bar, Color("#242228"))
	var fill_w := (bar.size.x - 4.0) * clampf(_shown, 0.0, 1.0)
	if fill_w > 0.5:
		draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2(fill_w, bar.size.y - 4.0)), CASTLE)
	draw_rect(bar, Color("#5a5245"), false, 2.0)
	if _stage != "":
		var stw := body_font.get_string_size(_stage, HORIZONTAL_ALIGNMENT_CENTER, -1, 15).x
		draw_string(body_font, Vector2((sz.x - stw) * 0.5, bar.end.y + 28.0), _stage, HORIZONTAL_ALIGNMENT_CENTER, -1, 15, DIM)


func _draw_waiting_crest(center: Vector2) -> void:
	var pulse := 0.5 + 0.5 * sin(_pulse_t * 3.4)
	var r_outer := 44.0 + 4.0 * pulse
	var pts := PackedVector2Array()
	for i in 9:
		var ang := deg_to_rad(-67.5 + 45.0 * i) + _pulse_t * 0.35
		pts.append(center + Vector2(cos(ang), sin(ang)) * r_outer)
	draw_polyline(pts, Color(CASTLE, 0.45 + 0.35 * pulse), 2.5, true)
	draw_circle(center, 9.0 + 2.5 * pulse, Color(ELEMENT, 0.45 + 0.4 * pulse))


func _draw_silhouette(area: Rect2) -> void:
	var net: Dictionary = _map.get("road_net", {})
	if net.is_empty():
		_draw_waiting_crest(area.get_center())
		return
	var rect: Rect2i = _map.get("v3", {}).get("strip_rect", Rect2i(0, 0, 48, 48))
	var sc := minf(area.size.x / float(maxi(1, rect.size.x)), area.size.y / float(maxi(1, rect.size.y)))
	var off := area.position + (area.size - Vector2(rect.size) * sc) * 0.5
	var to := func(c: Vector2i) -> Vector2: return off + (Vector2(c - rect.position) + Vector2(0.5, 0.5)) * sc
	var pulse := 0.5 + 0.5 * sin(_pulse_t * 3.8)
	for route: Array in net.get("routes", []):
		var n := maxi(2, int(route.size() * maxf(0.15, _reveal)))
		for i in range(1, mini(n, route.size())):
			draw_line(to.call(route[i - 1]), to.call(route[i]), ROAD, maxf(2.0, sc * 0.45), true)
	for camp: Dictionary in net.get("camps", []):
		var cp: Vector2 = to.call(camp.cell)
		draw_circle(cp, sc * (1.25 + 0.35 * pulse), Color(CAMP, 0.22 + 0.16 * pulse))
		draw_circle(cp, sc * 0.9, CAMP)
	var kp: Vector2 = to.call(net.castle)
	draw_circle(kp, sc * (1.7 + 0.4 * pulse), Color(CASTLE, 0.24 + 0.18 * pulse))
	draw_circle(kp, sc * 1.3, CASTLE)
	if _reveal >= 0.85:
		for el in _map.get("v3", {}).get("elements", []):
			for c in el.get("cells", []):
				draw_rect(Rect2(to.call(c) - Vector2(sc, sc) * 0.35, Vector2(sc, sc) * 0.7), Color(ELEMENT, 0.75 + 0.25 * pulse))
