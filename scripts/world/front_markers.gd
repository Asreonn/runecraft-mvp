extends Node3D
## Threat ranks (3 Dec) stay above their fronts. During preparation,
## Duet pins identify revealed exits and ground arrows trace the next wave.
## For every road the director sends the next wave on, ONE billboard rank badge (2D Factory `hudv3.threat`, states
## default/r1–r4) floats over the road where it leaves the explored area (the fog edge, or the road's far end):
##   R0 raid (one camp, an early attack)        bright red shield, one gold chevron
##   R1 warband (one camp, its 3rd+ attack)      deeper red, two chevrons
##   R2 converging (two or more camps)           crimson, three chevrons, gold rim
##   R3 champion (one camp's final attack)       dark crimson, gold side spikes, a skull
##   R4 champions (two or more final attacks)    black, gold crown and rim, two skulls
## (user 3 Dec: the chevron counts stay; the colours run from red to black as the threat grows)
## R2+ breathe a soft rank-coloured halo; the badge grows a little with the rank. View only: derived from the public
## schedule (`camps.plan`, attack numbers), never read by gameplay.

const Kit := preload("res://ui/f2d.gd")
const Tokens := preload("res://ui/tokens.gd")
const UISkin := preload("res://ui/skin.gd")
const BADGE_PX := 0.02            # world units per badge pixel at the reference zoom (68×90 px ≈ 1.4×1.8 u)
const REF_ZOOM := 24.0
const HOVER := 1.7                # badge centre height over the road
const RANK_SCALE := [0.86, 0.93, 1.0, 1.1, 1.2]
const RANK_STATE := ["default", "r1", "r2", "r3", "r4"]
const RANK_GLOW := [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color("#E04040"), Color("#B0202A"), Color("#FF3B2E")]

var game
var _marks: Array = []            # {road, rank, root, badge, halo, skulls}
var _sig := ""
var _route_view: Node3D
var _pins: Array[Sprite3D] = []
var _arrows := {}  # cell -> outgoing step, shared stretches drawn once


func setup(g) -> void:
	game = g
	name = "FrontMarkers"


## Show marks for `roads` (road ids) of wave `wave`. Cheap when nothing changed.
func show_roads(roads: Array, wave := -1) -> void:
	var parts: PackedStringArray = []
	var cells := {}
	for road: int in roads:
		var ats := _mark_cells(road, wave)
		cells[road] = ats
		for at in ats:
			parts.append("%d:%s:%d" % [road, str(at.get("cell", "-")), rank_for(road, wave)])
	if game != null and game.camps != null and not roads.is_empty():
		parts.append("%d:%d:%d:%s" % [game.camps.get_instance_id(), wave, game.world_rt.vis.revision, game.wave_state])
	var sig := ",".join(parts)
	if sig == _sig:
		return
	_sig = sig
	for m in _marks:
		(m.root as Node3D).queue_free()
	_marks.clear()
	_pins.clear()
	_arrows.clear()
	if _route_view != null:
		_route_view.hide()
		_route_view.queue_free()
		_route_view = null
	if game == null or not game.map.has("road_net"):
		return
	for road: int in roads:
		for at: Dictionary in cells[road]:
			if at.is_empty():
				continue
			_marks.append(_build(road, at.cell, rank_for(road, wave), bool(at.get("camp", false))))
	if not roads.is_empty() and wave > 0 and game.wave_state == "build":
		_show_routes(roads, wave)
	set_process(not _marks.is_empty() or not _pins.is_empty())


func _show_routes(roads: Array, wave: int) -> void:
	_route_view = Node3D.new()
	_route_view.name = "NextRoutes"
	add_child(_route_view)
	var planned: Array = game.camps.plan(wave)
	var batches := {}
	for camp: Dictionary in game.camps.camps:
		if camp.status in ["destroyed", "routed"] or int(camp.attacks_left) <= 0: continue
		var route: Array = game.map.road_net.routes[camp.route]
		if route.size() < 2: continue
		var active: bool = camp.id in planned and camp.road in roads
		if game.cell_visible(route[0]) and game.cell_visible(route[1]):
			var waves: Array = game.camps.camp_waves[camp.id]
			var boss: bool = active and not waves.is_empty() and waves[-1] == wave
			var state := ("boss" if boss else "next") if active else "later"
			# Factory camp_exit_badge already embeds icon.ui.camp_exit at 24 px.
			var pin := _sprite(Kit.tex("hudv3.camp_exit_badge", state), BADGE_PX, 13)
			pin.offset.y = 22.0  # 40x48, tip at (20,46)
			pin.name = "Exit%d" % int(camp.id)
			pin.set_meta("state", state)
			_route_view.add_child(pin)
			pin.global_position = game.cell_world(route[1]) + Vector3.UP * 0.06
			_pins.append(pin)
		if not active: continue
		# Start at the castle and stop at the first unknown cell. No
		# isolated segment beyond fog may disclose the attacking branch.
		for i in range(route.size() - 2, 0, -1):
			var c: Vector2i = route[i]
			if not game.cell_visible(c) or not game.cell_visible(route[i + 1]): break
			if _arrows.has(c) or (i == 1 and game.cell_visible(route[0])): continue
			var step: Vector2i = route[i + 1] - c
			var bend: bool = game.cell_visible(route[i - 1]) and c - route[i - 1] != step
			var kind := "dot" if bend else ("chevron_double" if i == 2 else "chevron")
			if not bend and i % 2 != 0: continue
			_arrows[c] = step
			var at: Vector3 = game.cell_world(c) + Vector3.UP * 0.055
			if not batches.has(kind): batches[kind] = []
			batches[kind].append(Transform3D(Basis(Vector3.UP, atan2(float(step.y), float(step.x))), at))
	for kind: String in batches:
		_draw_arrows(kind, batches[kind])


## One depth-tested ground draw per factory state. Nothing through enemies.
func _draw_arrows(kind: String, poses: Array) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 1.28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = Kit.tex("world.path_arrow", kind)
	mat.albedo_color = Color("#F06A5A")
	plane.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = plane
	mm.instance_count = poses.size()
	for i in poses.size(): mm.set_instance_transform(i, poses[i])
	var draw := MultiMeshInstance3D.new()
	draw.name = kind
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.multimesh = mm
	_route_view.add_child(draw)


## Threat rank of `road` in wave `wave` from the director's public schedule.
func rank_for(road: int, wave: int) -> int:
	if game == null or game.camps == null or wave < 0 or not game.camps.roads_v1:
		return 0
	var on_road := 0
	var finals := 0
	var latest := 1
	for id: int in game.camps.plan(wave):
		var c: Dictionary = game.camps.camps[id]
		if int(c.road) != road:
			continue
		on_road += 1
		var waves: Array = game.camps.camp_waves[id]
		var number := int(c.attacks_total) - int(c.attacks_left) + waves.find(wave) + 1
		latest = maxi(latest, number)
		if number >= int(c.attacks_total):
			finals += 1
	if finals >= 2: return 4
	if finals == 1: return 3
	if on_road >= 2: return 2
	if latest >= 3: return 1
	return 0


## One badge per distinct route the wave takes on this road (user 6 Dec notes: "the indicator shows the side right but
## not the branching — show the real path"): every attacking camp walks its own route (road_net.routes[camp.route],
## camp → castle); its badge sits over the camp when revealed, else on the outermost explored cell of THAT route, so
## a wave that turns off at a fork is marked on its own branch. Camps whose marks land on the same cell share one.
func _mark_cells(road: int, wave := -1) -> Array:
	var out: Array = []
	var seen := {}
	if wave >= 0 and game.camps != null and game.camps.roads_v1 and game.map.has("road_net"):
		var net: Dictionary = game.map.road_net
		for id: int in game.camps.plan(wave):
			var c: Dictionary = game.camps.camps[id]
			if int(c.road) != road:
				continue
			var at := {}
			if c.has("cell"):
				var cc = c.cell
				var cell: Vector2i = cc if cc is Vector2i else Vector2i(int(cc[0]), int(cc[1]))
				if game.cell_visible(cell):
					at = {"cell": cell, "camp": true}
			if at.is_empty() and c.has("route") and int(c.route) >= 0 and int(c.route) < net.routes.size():
				var route: Array = net.routes[int(c.route)]
				for i in range(route.size() - 1, -1, -1):          # castle end first, walking out to the camp
					if game.cell_visible(route[i]):
						at = {"cell": route[i]}
					else:
						break
			if not at.is_empty() and not seen.has(at.cell):
				seen[at.cell] = true
				out.append(at)
	if out.is_empty():
		var at := _mark_cell(road, wave)
		if not at.is_empty():
			out.append(at)
	return out


## Where the badge floats (user 4 Dec: "if the camp is revealed, over the camp, independent of the road"): over the
## first revealed camp that attacks on this road in `wave`; otherwise the outermost explored cell of the road's
## principal line (walking out from the castle gate).
func _mark_cell(road: int, wave := -1) -> Dictionary:
	if wave >= 0 and game.camps != null and game.camps.roads_v1:
		for id: int in game.camps.plan(wave):
			var c: Dictionary = game.camps.camps[id]
			if int(c.road) != road or not c.has("cell"):
				continue
			var cc = c.cell
			var cell: Vector2i = cc if cc is Vector2i else Vector2i(int(cc[0]), int(cc[1]))
			if game.cell_visible(cell):
				return {"cell": cell, "camp": true}
	var net: Dictionary = game.map.road_net
	if road < 0 or road >= net.roads.size():
		return {}
	var line: Array = net.roads[road].get("principal", [])
	var last := -1
	for i in line.size():
		if game.cell_visible(line[i]):
			last = i
		else:
			break
	if last < 0:
		return {}
	return {"cell": line[last]}


func _sprite(tex: Texture2D, px: float, priority: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = priority
	s.shaded = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # a UI badge never casts a sun shadow
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.pixel_size = px
	return s


func _build(road: int, cell: Vector2i, rank: int, over_camp := false) -> Dictionary:
	var root := Node3D.new()
	root.name = "Front%d" % road
	add_child(root)
	root.global_position = game.cell_world(cell) + Vector3(0.0, 1.3 if over_camp else 0.0, 0.0)   # above the camp's tents
	var px: float = BADGE_PX * float(RANK_SCALE[rank])
	var badge := _sprite(Kit.tex("hudv3.threat", RANK_STATE[rank]), px, 11)
	badge.position.y = HOVER
	root.add_child(badge)
	var halo: Sprite3D = null
	if rank >= 2:
		halo = _sprite(UISkin.tex("vfx_glow"), px * 1.25, 10)
		halo.modulate = Color(RANK_GLOW[rank], 0.0)
		badge.add_child(halo)
	var skulls: Array = []
	var n := 2 if rank == 4 else (1 if rank == 3 else 0)
	if n > 0:
		# 4 Dec (user: "the middle icon has a scale problem"): shown 1:1, never a stretched glyph (UI_RULES 1:1).
		# 13 Dec (user: "the old and new icon clash"): Duet's `icon.ui.skull_badge` carries its own white shield plate,
		# which sat on top of the threat shield; the plain skull glyph goes on the badge face instead.
		var skull_tex: Texture2D = Kit.icon_tight("ui", "skull", Color("#FFE9A8"))
		for k in n:
			var sk := _sprite(skull_tex, px, 12)
			# the shield face centre sits 2 badge px above the texture centre (68×90 badge); two skulls side by side
			sk.position = Vector3((float(k) - 0.5 * float(n - 1)) * 17.0 * px, 2.0 * px, 0.0)
			badge.add_child(sk)
			skulls.append(sk)
	return {"road": road, "rank": rank, "root": root, "badge": badge, "halo": halo, "skulls": skulls}


func _process(_dt: float) -> void:
	if (_marks.is_empty() and _pins.is_empty()) or game == null:
		set_process(false)
		return
	var t := Time.get_ticks_msec() * 0.001
	var zoom: float = game.cam.size if game.cam != null else REF_ZOOM
	var s := clampf(zoom / REF_ZOOM, 0.85, 2.2)          # a UI element: about the same size on screen at every zoom
	var px: float = zoom / maxf(1.0, get_viewport().get_visible_rect().size.y)
	for pin in _pins:
		pin.pixel_size = px
		if pin.get_meta("state") == "next": pin.modulate.a = 0.92 + 0.08 * sin(t * 2.0)
	for m in _marks:
		var badge: Sprite3D = m.badge
		var rank: int = m.rank
		badge.position.y = HOVER * s + 0.06 * sin(t * (2.0 + 0.4 * rank))
		badge.scale = Vector3.ONE * s
		# Q/E can project the exit just behind its gate. Keep the rank
		# above the native-size pin while leaving the tip on the exit.
		if not _pins.is_empty() and game.cam != null:
			var center: Vector2 = game.cam.unproject_position(badge.global_position)
			var half := Vector2(badge.texture.get_size()) * (badge.pixel_size * s * 0.5 / px)
			var shift := 0.0
			for pin in _pins:
				var tip: Vector2 = game.cam.unproject_position(pin.global_position)
				if absf(tip.x - center.x) < half.x + 22.0 and tip.y >= center.y - half.y:
					shift = maxf(shift, center.y + half.y + 50.0 - tip.y)
			badge.position.y += shift * px * sqrt(2.0)
		var halo: Sprite3D = m.halo
		if halo != null:
			halo.modulate.a = 0.28 + 0.18 * sin(t * (2.2 + 1.2 * float(rank - 2)))
